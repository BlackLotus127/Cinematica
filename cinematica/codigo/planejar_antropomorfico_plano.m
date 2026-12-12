function out = planejar_antropomorfico_plano(cfg)
% PAPEL DESTE ARQUIVO: Resolve e analisa o RRR sem pulso, incluindo offsets e ramos.
% SE O PROFESSOR PERGUNTAR: Cap. 2: cadeia Z-Y-Y e lei dos cossenos; Cap. 3: refinamento DLS por
% Jacobiano. As funcoes direta, sementesAnaliticas e ikNumerica detalham as contas.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% TEORIA - Cap. 2: cadeia aberta RRR com eixos locais Z-Y-Y,
% transformacoes homogeneas e inversa geometrica no plano do ombro.
% A lei dos cossenos fornece sementes de cotovelo/ombro; ikNumerica
% refina a direta completa, incluindo excentricidades, por DLS (Cap. 3).
% Nao e a cinematica DH completa de um UR5e: apenas escala dimensional.
% 3 GL controlam posicao; orientacao resulta das juntas, nao e livre.
% Veja docs/GUIA_APRESENTACAO.md para a deducao nominal e limitacoes.
% PLANEJAR_ANTROPOMORFICO_PLANO
% Planejamento de uma reta no plano {F} para o manipulador antropomorfico
% R(z)-R(y)-R(y). A funcao e independente do app para que possa ser
% validada antes da integracao na interface. Perfis: cubica, quinta,
% setima e reta_parabola_reta (LSPB).
%
% Uso minimo:
%   out = planejar_antropomorfico_plano;
%
% Exemplo de plano vertical paralelo a XZ:
%   cfg.plano.origem = [0; 0; 0.30];
%   cfg.plano.normal = [0; 1; 0];
%   cfg.plano.x = [1; 0; 0];
%   cfg.piF = [0.35; -0.05; 0]; cfg.pfF = [0.15; 0.20; 0];
%   cfg.caminho = 'reta'; cfg.perfil = 'quinta';
%   out = planejar_antropomorfico_plano(cfg);
%
% Convencao geometrica das excentricidades (todas em metros):
% T01 = Rz(q1)*Tz(l1)*Trans(e1)
% T12 = Ry(q2)*Tx(l2)*Trans(e2)
% T23 = Ry(q3)*Tx(l3)*Trans(e3)
% TTCP = T03*Trans(eTCP)
% Cada vetor e expresso no referencial local imediatamente a sua esquerda.
% Com e1=e2=e3=eTCP=[0;0;0], o modelo coincide com o RRR ja usado no app.

if nargin < 1 || isempty(cfg), cfg = struct; end
cfg = valoresPadrao(cfg);
if ~isfield(cfg,'superficie'),cfg.superficie=struct;end
cfg.l=cfg.l(:); cfg.m=cfg.m(:); cfg.e1=cfg.e1(:); cfg.e2=cfg.e2(:); cfg.e3=cfg.e3(:);
cfg.eTCP=cfg.eTCP(:); cfg.qmin=cfg.qmin(:); cfg.qmax=cfg.qmax(:);
cfg.qInicial=cfg.qInicial(:); cfg.piF=cfg.piF(:); cfg.pfF=cfg.pfF(:); cfg.cF=cfg.cF(:);
cfg.mundo.origemBase=cfg.mundo.origemBase(:); cfg.mundo.eulerBaseZYX=cfg.mundo.eulerBaseZYX(:);
cfg.mundo.min=cfg.mundo.min(:); cfg.mundo.max=cfg.mundo.max(:);
validar(cfg);

% Referencial {F}: zF e normal ao plano; xF e projetado no plano. Isso
% garante R0F ortonormal e com determinante positivo.
[R0F, T0F] = referencialPlano(cfg.plano);
[RW0,TW0]=referencialMundo(cfg.mundo);
N = cfg.intervalos + 1;                 % 100 intervalos = 101 pontos
t = linspace(0,cfg.tempo,N);
P0 = zeros(3,N); PF = zeros(3,N);
S = zeros(1,N); SD = zeros(1,N); SDD = zeros(1,N); JERK = zeros(1,N);
Preal = nan(3,N);
PWd = nan(3,N); PWr = nan(3,N);
V0 = zeros(3,N); A0 = zeros(3,N);
Q = nan(3,N); DQ = nan(3,N); DDQ = nan(3,N);
JL = nan(3,3,N); JA = nan(3,3,N); detJ = nan(1,N);
condJ = nan(1,N); sigmaMin = nan(1,N); erro = nan(1,N);
Rreal = nan(3,3,N); eulerReal = nan(3,N);
T01Hist=nan(4,4,N); T12Hist=nan(4,4,N); T23Hist=nan(4,4,N);
T03Hist=nan(4,4,N); TTCPHist=nan(4,4,N); erroOrientacao=nan(1,N);
% Historico dos pontos e Jacobianos de cada referencial. Os pontos sao
% {0}, {1}, {2}, {3} e TCP; os tres ultimos representam os elos 1, 2 e 3.
PFrames0=nan(3,5,N); JLFrames=nan(3,3,5,N); JAFrames=nan(3,3,5,N);
% Centros de massa geometricos: cada elo e considerado uniforme; as
% massas configuradas entram somente no centro de massa total do RRR.
Pcm0=nan(3,4,N);
status = strings(1,N);

NormaisF=zeros(3,N);
passosPropostos=zeros(1,N);descontinuos=false(1,N);
qAnterior = min(max(cfg.qInicial(:),cfg.qmin),cfg.qmax);
for k = 1:N
    [s,sd,sdd,jerk] = perfil(cfg.perfil,t(k),cfg.tempo);
    S(k)=s; SD(k)=sd; SDD(k)=sdd; JERK(k)=jerk;
    [pF,psF,pssF,nF] = caminho_plano(cfg.caminho,cfg.piF,cfg.pfF,cfg.cF,s,cfg.pontosF,cfg.superficie);
    PF(:,k) = pF;NormaisF(:,k)=nF;
    p0h = T0F*[pF;1]; P0(:,k) = p0h(1:3);
    pwh=TW0*[P0(:,k);1]; PWd(:,k)=pwh(1:3);
    V0(:,k) = R0F*(psF*sd);
    A0(:,k) = R0F*(pssF*sd^2 + psF*sdd);

    cfgAlcance=cfg;cfgAlcance.e3=cfg.e3+cfg.eTCP;
    alcancePonto=GeometriaWorkspace.diagnosticar_alcance_rrr(cfgAlcance,P0(:,k));
    if alcancePonto.aplicavel && ~isempty(alcancePonto.indices_fora)
        q=qAnterior;ok=false;info=alcancePonto.mensagens{1};
    else
        [q,ok,info] = ikNumerica(P0(:,k),cfg,qAnterior,k==1);
    end
    if ~ok
        status(k) = "inalcancavel: " + info;
        % Mantem a ultima pose valida para permitir comparar a trajetoria
        % pedida com a que o robô de fato consegue executar.
        q=min(max(qAnterior,cfg.qmin),cfg.qmax);
    else
        % Uma mesma junta revoluta pode ser escrita como q, q+2*pi, ... .
        % Escolhe a representacao equivalente que pertence aos limites antes
        % de rejeitar o ramo (fundamental para o ombro esquerdo).
        [q,dentroDosLimites] = angulosNosLimites(q,cfg.qmin,cfg.qmax,qAnterior);
        if ~dentroDosLimites
            status(k) = "limite de junta";
            % A proposta invalida nao pode mover o desenho para outra
            % postura: preserva a ultima pose fisicamente permitida.
            q=min(max(qAnterior,cfg.qmin),cfg.qmax);
        end
    end
    if k>1
        passosPropostos(k)=max(abs(q-qAnterior));
        if passosPropostos(k)>cfg.maxPassoAngular
            descontinuos(k)=true;
            status(k)=sprintf('passo articular excessivo: %.2f graus; %s',passosPropostos(k)*180/pi,info);
            q=qAnterior;
        end
    end
    qAnterior = q;
    Q(:,k) = q;
    J = jacobiano(q,cfg); JL(:,:,k) = J;
    JA(:,:,k) = jacobianoAngular(q,cfg);
    sv = svd(J); sigmaMin(k) = sv(end); condJ(k) = sv(1)/max(sv(end),eps);
    detJ(k) = det(J);
    lambda = 0;
    if sigmaMin(k) < cfg.limiarSingular, lambda = cfg.lambdaDLS; end
    if status(k)==""
        DQ(:,k)=inversaVelocidade(J,V0(:,k),lambda);
    else
        DQ(:,k)=zeros(3,1);
    end
    % DDQ depende de Jdot*dq e sera calculado apos obter J em todas as amostras.
    [pReal,R,T01,T12,T23,TTCP] = direta(q,cfg);
    Preal(:,k)=pReal;
    pwh=TW0*[pReal;1]; PWr(:,k)=pwh(1:3);
    Rreal(:,:,k) = R; eulerReal(:,k) = eulerZYX(R);
    T01Hist(:,:,k)=T01; T12Hist(:,:,k)=T12; T23Hist(:,:,k)=T23;
    T02=T01*T12; T03=T02*T23;
    T03Hist(:,:,k)=T03; TTCPHist(:,:,k)=TTCP;
    PFrames0(:,:,k)=[zeros(3,1),T01(1:3,4),T02(1:3,4),T03(1:3,4),TTCP(1:3,4)];
    Tcm1=Rz(q(1))*Tr([0;0;cfg.l(1)/2]);
    Tcm2=T01*Ry(q(2))*Tr([cfg.l(2)/2;0;0]);
    Tcm3=T02*Ry(q(3))*Tr([cfg.l(3)/2;0;0]);
    Pcm0(:,1:3,k)=[Tcm1(1:3,4),Tcm2(1:3,4),Tcm3(1:3,4)];
    Pcm0(:,4,k)=Pcm0(:,1:3,k)*cfg.m/sum(cfg.m);
    % Jacobianos dos pontos/referenciais obtidos pelos eixos das juntas.
    % Apenas juntas a montante afetam cada ponto.
    eixos=[[0;0;1],zeros(3,2)];
    eixos(:,2)=T01(1:3,1:3)*[0;1;0];
    eixos(:,3)=T02(1:3,1:3)*[0;1;0];
    origens=[zeros(3,1),T01(1:3,4),T02(1:3,4)];
    maxJ=[0 1 2 3 3]; Jp=zeros(3,3,5); Jw=zeros(3,3,5);
    for r=1:5
        for j=1:maxJ(r)
            Jp(:,j,r)=cross(eixos(:,j),PFrames0(:,r,k)-origens(:,j));
            Jw(:,j,r)=eixos(:,j);
        end
    end
    JLFrames(:,:,:,k)=Jp; JAFrames(:,:,:,k)=Jw;
    erro(k) = norm(P0(:,k)-pReal);
    Re=R0F.'*R; erroOrientacao(k)=acos(max(-1,min(1,(trace(Re)-1)/2)));
    if status(k)~=""
        % Mantem a causa principal (inalcancavel ou limite) no resumo.
    elseif sigmaMin(k) < cfg.limiarSingular
        status(k) = "proximo de singularidade (DLS)";
    else
        status(k) = "ok";
    end
end

% Cinematica diferencial de segunda ordem: a=J*ddq+Jdot*dq.
% Jdot e calculado nas amostras temporais para manter a mesma sequencia
% de calculo apresentada nas aulas: transformacoes -> Jacobiano ->
% velocidades -> aceleracoes.
Jdot=zeros(3,3,N);
JAdot=zeros(3,3,N);
JLFramesDot=zeros(3,3,5,N);
JAFramesDot=zeros(3,3,5,N);
for i=1:3
    for j=1:3
        serie=reshape(JL(i,j,:),1,N);
        Jdot(i,j,:)=reshape(derivadaSegura(serie,t),1,1,N);
        serieA=reshape(JA(i,j,:),1,N);
        JAdot(i,j,:)=reshape(derivadaSegura(serieA,t),1,1,N);
    end
end
for r=1:5
    for i=1:3
        for j=1:3
            serie=reshape(JLFrames(i,j,r,:),1,N);
            JLFramesDot(i,j,r,:)=reshape(derivadaSegura(serie,t),1,1,1,N);
            serie=reshape(JAFrames(i,j,r,:),1,N);
            JAFramesDot(i,j,r,:)=reshape(derivadaSegura(serie,t),1,1,1,N);
        end
    end
end
for k=1:N
    if status(k)~="ok" && status(k)~="proximo de singularidade (DLS)"
        DDQ(:,k)=zeros(3,1);continue
    end
    if all(isfinite(Q(:,k)))
        lambda=0;
        if sigmaMin(k)<cfg.limiarSingular,lambda=cfg.lambdaDLS;end
        DDQ(:,k)=inversaVelocidade(JL(:,:,k),A0(:,k)-Jdot(:,:,k)*DQ(:,k),lambda);
    end
end

Vreal = nan(3,N); Wreal = nan(3,N); Areal = nan(3,N); Aangular = nan(3,N);
PFramesW=nan(3,5,N); VFramesW=nan(3,5,N); AFramesW=nan(3,5,N);
WFramesW=nan(3,5,N); AlphaFramesW=nan(3,5,N);
PcmW=nan(3,4,N);
for k=1:N
    if all(isfinite(Q(:,k)))
        Vreal(:,k)=JL(:,:,k)*DQ(:,k);
        Wreal(:,k)=JA(:,:,k)*DQ(:,k);
        Areal(:,k)=JL(:,:,k)*DDQ(:,k)+Jdot(:,:,k)*DQ(:,k);
        Aangular(:,k)=JA(:,:,k)*DDQ(:,k)+JAdot(:,:,k)*DQ(:,k);
        for r=1:5
            PFramesW(:,r,k)=RW0*PFrames0(:,r,k)+TW0(1:3,4);
            VFramesW(:,r,k)=RW0*JLFrames(:,:,r,k)*DQ(:,k);
            AFramesW(:,r,k)=RW0*(JLFrames(:,:,r,k)*DDQ(:,k)+JLFramesDot(:,:,r,k)*DQ(:,k));
            WFramesW(:,r,k)=RW0*JAFrames(:,:,r,k)*DQ(:,k);
            AlphaFramesW(:,r,k)=RW0*(JAFrames(:,:,r,k)*DDQ(:,k)+JAFramesDot(:,:,r,k)*DQ(:,k));
        end
        for r=1:4,PcmW(:,r,k)=RW0*Pcm0(:,r,k)+TW0(1:3,4);end
    end
end
out = struct;
out.cfg = cfg; out.t = t; out.T0F = T0F; out.R0F = R0F;
out.TW0=TW0; out.RW0=RW0; out.TWF=TW0*T0F;
out.pF = PF; out.P_desejada = P0; out.v_desejada = V0; out.a_desejada = A0;
out.s=S; out.sd=SD; out.sdd=SDD; out.jerk=JERK;
out.P_TCP = Preal;
out.P_desejada_W=PWd; out.P_TCP_W=PWr;
out.metodo_derivadas='Estimativas diferenciais por Jacobiano, com DLS perto de singularidade; nao integracao de controlador dinamico.';
out.q = Q; out.dq = DQ; out.ddq = DDQ; out.JL = JL; out.JA = JA;
out.detJ = detJ; out.condJ = condJ; out.sigmaMin = sigmaMin;
out.v_linear = Vreal; out.omega = Wreal;
out.a_linear = Areal; out.alpha = Aangular;
out.JdotL=Jdot; out.JdotA=JAdot;
out.P_frames_W=PFramesW; out.v_frames_W=VFramesW; out.a_frames_W=AFramesW;
out.omega_frames_W=WFramesW; out.alpha_frames_W=AlphaFramesW;
out.P_cm=Pcm0; out.P_cm_W=PcmW; out.nomes_cm={'CM elo 1','CM elo 2','CM elo 3','CM total do RRR'};
out.JL_frames=JLFrames; out.JA_frames=JAFrames;
out.nomes_frames={'Base {0}','Junta 1 / elo 1 {1}','Junta 2 / elo 2 {2}','Junta 3 / elo 3 {3}','Ponto terminal (TCP)'};
out.R_TCP = Rreal; out.euler_ZYX = eulerReal; out.erro_posicao = erro;
out.euler_desejado_ZYX=repmat(eulerZYX(R0F),1,N);
out.erro_orientacao_rad=erroOrientacao;
out.T01=T01Hist; out.T12=T12Hist; out.T23=T23Hist;
out.T03=T03Hist; out.TTCP=TTCPHist;
cfgAlcance=cfg;cfgAlcance.e3=cfg.e3+cfg.eTCP;
out.diagnostico_alcance=GeometriaWorkspace.diagnosticar_alcance_rrr(cfgAlcance,P0);
out.status = status;
out.indices_singulares = find(sigmaMin < cfg.limiarSingular);
out.dentro_sala=all(PWd>=cfg.mundo.min & PWd<=cfg.mundo.max,1);
out.indices_fora_sala=find(~out.dentro_sala);
if ~isempty(out.indices_fora_sala)
    for k=out.indices_fora_sala
        if status(k)=="ok" || status(k)=="proximo de singularidade (DLS)",status(k)="fora da sala";end
    end
end
out.indices_invalidos = find(status ~= "ok" & status ~= "proximo de singularidade (DLS)");
out.indices_descontinuos=find(descontinuos);out.passo_angular_proposto=passosPropostos;
out.indices_cruzamento_eixo=[];
% Para uma reta, a intersecao XY com o eixo e geometrica e pode ocorrer
% entre amostras sem que sigma_min de uma amostra chegue exatamente a zero.
if strcmpi(char(cfg.caminho),'reta')
    for k=2:N
        a=P0(1:2,k-1);d=P0(1:2,k)-a;
        if dot(d,d)>eps^2
            u=-dot(a,d)/dot(d,d);
            if u>0 && u<1 && norm(a+u*d)<1e-10*max(1,sum(cfg.l))
                out.indices_cruzamento_eixo(end+1)=k;
            end
        end
    end
end
out.detJ_nominal = 'l2*l3*sin(q3)*(l2*cos(q2)+l3*cos(q2+q3))';
out.normal_superficie_F=NormaisF;out.normal_superficie_0=R0F*NormaisF;
out.normal_superficie_W=RW0*out.normal_superficie_0;
end

function c = valoresPadrao(c)
c = campo(c,'l',[.30;.45;.35]);
c = campo(c,'m',[1;1;1]);
c = campo(c,'e1',[0;0;0]); c = campo(c,'e2',[0;0;0]);
c = campo(c,'e3',[0;0;0]); c = campo(c,'eTCP',[0;0;0]);
c = campo(c,'qmin',[-pi;-pi;-pi]); c = campo(c,'qmax',[pi;pi;pi]);
% Semente compativel com PiF no ramo direito/acima dos valores padrao.
c = campo(c,'qInicial',[0;-1.012647;2.258702]);
c = campo(c,'maxPassoAngular',pi/4);
validateattributes(c.maxPassoAngular,{'numeric'},{'real','finite','scalar','positive'});
c = campo(c,'ombro','direito'); c = campo(c,'cotovelo','acima');
c = campo(c,'caminho','reta'); c = campo(c,'perfil','quinta');
c = campo(c,'tempo',5); c = campo(c,'intervalos',100); c = campo(c,'sentido','anti-horario');
c = campo(c,'piF',[.35;-.05;0]); c = campo(c,'pfF',[.15;.20;0]); c = campo(c,'cF',[.15;-.05;0]);
c = campo(c,'pontosF',[]);
c = campo(c,'limiarSingular',1e-5); c = campo(c,'lambdaDLS',.02);
if ~isfield(c,'plano'), c.plano=struct; end
c.plano=campo(c.plano,'origem',[0;0;.30]);
c.plano=campo(c.plano,'normal',[0;1;0]);
c.plano=campo(c.plano,'x',[1;0;0]);
if ~isfield(c,'mundo'),c.mundo=struct;end
c.mundo=campo(c.mundo,'origemBase',[0;0;0]);
c.mundo=campo(c.mundo,'eulerBaseZYX',[0;0;0]);
c.mundo=campo(c.mundo,'min',[-1;-1;-.60]);
c.mundo=campo(c.mundo,'max',[1;1;1.40]);
end

function s=campo(s,n,v), if ~isfield(s,n)||isempty(s.(n)),s.(n)=v;end,end
function validar(c)
validar_entradas_cinematicas(c);
if numel(c.l)~=3 || any(c.l<=0), error('l deve conter [l1 l2 l3] positivos.'); end
if numel(c.m)~=3 || any(c.m<=0), error('m deve conter tres massas positivas [m1 m2 m3].'); end
if c.tempo<=0 || c.intervalos<2 || c.intervalos~=round(c.intervalos)
    error('tempo deve ser positivo e intervalos deve ser inteiro maior que 1.');
end
for nome={'e1','e2','e3','eTCP','piF','pfF','cF'}
    if numel(c.(nome{1}))~=3, error('%s deve ter tres componentes.',nome{1}); end
end
if ~startsWith(char(c.caminho),'superficie_') && (abs(c.piF(3))>1e-10 || abs(c.pfF(3))>1e-10 || abs(c.cF(3))>1e-10)
    error('Os pontos planejados em {F} devem ter zF=0.');
end
if ~startsWith(char(c.caminho),'superficie_') && norm(c.pfF-c.piF)<1e-12 && ~ismember(lower(char(c.caminho)),{'circunferencia','circulo','elipse','triangulo','quadrado','hexagono','polilinha','curva_interpolada','polilinha_com_paradas'})
    error('PiF e PfF devem ser distintos neste caminho.');
end
if ismember(lower(char(c.caminho)),{'parabola','reta_parabola_reta','rpr'}) && (norm(c.cF-c.piF)<1e-12 || norm(c.cF-c.pfF)<1e-12)
    error('Para parabola ou reta-parabola-reta, cF deve ser diferente de PiF e de PfF.');
end
if ismember(lower(char(c.caminho)),{'polilinha','curva_interpolada','polilinha_com_paradas'})
    if size(c.pontosF,1)~=3 || size(c.pontosF,2)<2 || any(abs(c.pontosF(3,:))>1e-10)
        error('pontosF do caminho por pontos deve ser 3xN, N >= 2, com z_F=0.');
    end
end
if numel(c.mundo.origemBase)~=3 || numel(c.mundo.eulerBaseZYX)~=3 || numel(c.mundo.min)~=3 || numel(c.mundo.max)~=3 || any(c.mundo.min>=c.mundo.max)
    error('Os dados da sala devem ter tres componentes e min < max.');
end
end

function [R,T]=referencialPlano(p)
if numel(p.origem)~=3 || numel(p.normal)~=3 || numel(p.x)~=3
    error('Origem, normal e direcao x do plano devem ter tres componentes.');
end
if norm(p.normal(:))<1e-10
    error('O vetor normal do plano deve ser diferente de zero.');
end
if norm(p.x(:))<1e-10
    error('A direcao x do plano deve ser diferente de zero.');
end
z=p.normal(:)/norm(p.normal);
x=p.x(:)-z*(z.'*p.x(:));
if norm(x)<1e-10,error('O vetor x do plano nao pode ser paralelo ao normal.');end
x=x/norm(x); y=cross(z,x); y=y/norm(y); x=cross(y,z);
R=[x y z];
if norm(R.'*R-eye(3),'fro')>1e-10 || det(R)<0,error('Falha ao criar referencial ortonormal.');end
T=[R p.origem(:);0 0 0 1];
end
function [R,T]=referencialMundo(m)
% Pose da base {0} no mundo/sala {W}; Euler ZYX=[phi theta psi].
phi=m.eulerBaseZYX(1);theta=m.eulerBaseZYX(2);psi=m.eulerBaseZYX(3);
Rx=[1 0 0;0 cos(phi) -sin(phi);0 sin(phi) cos(phi)];
Ry3=[cos(theta) 0 sin(theta);0 1 0;-sin(theta) 0 cos(theta)];
Rz3=[cos(psi) -sin(psi) 0;sin(psi) cos(psi) 0;0 0 1];
R=Rz3*Ry3*Rx;T=[R m.origemBase(:);0 0 0 1];
end

function [s,sd,sdd,jerk]=perfil(nome,t,T)
% CAP. 5: percurso versus trajetoria (5.2); polinomios de terceira/quinta
% ordem e segmentos lineares com parabolas (5.5.2-5.5.3 para os dois ultimos).
% Aqui o perfil e aplicado ao avanco s do caminho, nao diretamente a cada
% junta: v=p_s*sd; a=p_ss*sd^2+p_s*sdd. A IK fornece q ao longo do caminho.
% O polinomio de setima ordem e uma extensao por condicoes de fronteira
% com jerk nulo; nao e apresentado como formula copiada do capitulo.
u=t/T;
switch lower(nome)
case 'cubica'
    s=3*u^2-2*u^3; sd=(6*u-6*u^2)/T; sdd=(6-12*u)/T^2;
    jerk=-12/T^3;
case {'quinta','quintica'}
    s=10*u^3-15*u^4+6*u^5; sd=(30*u^2-60*u^3+30*u^4)/T;
    sdd=(60*u-180*u^2+120*u^3)/T^2;
    jerk=(60-360*u+360*u^2)/T^3;
case {'setima','septima'}
    s=35*u^4-84*u^5+70*u^6-20*u^7;
    sd=(140*u^3-420*u^4+420*u^5-140*u^6)/T;
    sdd=(420*u^2-1680*u^3+2100*u^4-840*u^5)/T^2;
    jerk=(840*u-5040*u^2+8400*u^3-4200*u^4)/T^3;
case {'reta_parabola_reta','rpr','lspb'}
    % LSPB: posicao parabolica nos extremos e linear no trecho central.
    tb=T/4; v=1/(T-tb);
    if t<=tb
        s=v*t^2/(2*tb); sd=v*t/tb; sdd=v/tb; jerk=0;
    elseif t<=T-tb
        s=v*(t-tb/2); sd=v; sdd=0; jerk=0;
    else
        tau=T-t; s=1-v*tau^2/(2*tb); sd=v*tau/tb; sdd=-v/tb; jerk=0;
    end
otherwise, error('Perfil invalido: cubica, quinta, setima ou reta_parabola_reta.');
end
end

function [q,ok,motivo]=ikNumerica(pd,c,qAnterior,primeiro)
% As sementes respeitam os ramos permitidos. No automatico ha varias
% solucoes: seleciona a que continua a representacao fisica anterior.
Sramo=sementesAnaliticas(pd,c,qAnterior);
if isempty(Sramo)
    sementes=qAnterior(:);
else
    sementes=Sramo;
end
cruzamento=false;colisaoNoPasso=false;melhor=inf;melhorCusto=inf;melhorContinua=false;q=nan(3,1);motivo='sem convergencia';
for m=1:size(sementes,2)
    qc=sementes(:,m);
    for it=1:180
        [p,~]=direta(qc,c); e=pd-p;
        if norm(e)<1e-7,break,end
        J=jacobiano(qc,c); sv=svd(J); lam=.003;
        if sv(end)<c.limiarSingular,lam=c.lambdaDLS;end
        dq=J.'*((J*J.'+lam^2*eye(3))\e);
        dq=max(min(dq,.15),-.15); qc=qc+dq;
    end
    [qc,dentroDosLimites]=angulosNosLimites(qc,c.qmin,c.qmax,qAnterior);
    if ~dentroDosLimites,continue,end
    [p,pontos]=fk_cadeia_aberta('Antropomorfico RRR',qc,c.l,c.eTCP,c);
    res=norm(pd-p);
    continua=primeiro || max(abs(qc-qAnterior))<=c.maxPassoAngular;
    if res<1e-6 && GeometriaWorkspace.cruza_coluna_rrr(pontos)
        cruzamento=true;
        colisaoNoPasso=colisaoNoPasso || continua;
        continue
    end
    custo=norm(qc-qAnterior);
    % Entre solucoes com residuo aceito, prioriza deslocamento FISICO.
    % O indice do ramo de atan2 nao e uma identidade fisica persistente
    % ao atravessar x=y=0; escolher sempre a primeira semente girava q1 em pi.
    if (res<1e-6 && (melhor>=1e-6 || (continua && ~melhorContinua) || ...
            (continua==melhorContinua && custo<melhorCusto-1e-12))) || ...
            (res>=1e-6 && melhor>=1e-6 && res<melhor)
        melhor=res;melhorCusto=custo;melhorContinua=continua;q=qc;
    end
end
ok=melhor<1e-6;
if ok && ~melhorContinua
    if colisaoNoPasso
        motivo='elo distal cruza a coluna no ramo continuo';
    else
        motivo='ramo/limites sem continuacao nesta amostra';
    end
elseif ~ok && cruzamento
    motivo='elo distal cruza a coluna';
elseif ~ok
    motivo=sprintf('residuo %.3g m',melhor);
end
end

function S=sementesAnaliticas(p,c,qAnterior)
% TEORIA - triangulo planar do RRR (Cap. 2): v=l0-z e
% c3=(rho^2+v^2-a^2-b^2)/(2*a*b). Os sinais de rho e de sin(q3)
% distinguem ramos de ombro/cotovelo. Com offsets, servem como sementes;
% somente o residuo da direta completa permite aceitar a solucao.
x=p(1);y=p(2);z=p(3);r=hypot(x,y);h=c.l(1)-z;
co=(r^2+h^2-c.l(2)^2-c.l(3)^2)/(2*c.l(2)*c.l(3));
if abs(co)>1+1e-10,S=[];return,end
co=max(-1,min(1,co));q1Base=atan2(y,x);
if r<1e-12,q1Base=qAnterior(1);end
S=zeros(3,4);j=0;
for ombro=1:2
    if ombro==1,q1=q1Base;rAssinado=r;nomeO='direito';
    else,q1=wrapToPiLocal(q1Base+pi);rAssinado=-r;nomeO='esquerdo';end
    if ~strcmpi(char(c.ombro),'automatico') && ~strcmpi(char(c.ombro),nomeO),continue,end
    for sinal=[1 -1]
        nomeC='acima';if sinal<0,nomeC='abaixo';end
        if ~strcmpi(char(c.cotovelo),'automatico') && ~strcmpi(char(c.cotovelo),nomeC),continue,end
        q3=atan2(sinal*sqrt(max(0,1-co^2)),co);
        if r<1e-12 && abs(h)<1e-12 && abs(c.l(2)-c.l(3))<1e-12
            q2=qAnterior(2);
        else
            q2=atan2(h,rAssinado)-atan2(c.l(3)*sin(q3),c.l(2)+c.l(3)*cos(q3));
        end
        j=j+1;S(:,j)=[q1;q2;q3];
    end
end
S=S(:,1:j);
% atan2 pode devolver q2 fora da representacao principal para o ombro
% esquerdo. A FK e periodica, portanto esta normalizacao nao muda a pose.
S=wrapToPiLocal(S);
end

function [p,R,T01,T12,T23,TTCP]=direta(q,c)
% TEORIA - Cap. 2: T0T=T01*T12*T23*T3T. Cada rotacao/translacao
% atua no frame local; e1/e2/e3 sao offsets locais, nao vetores globais.
% Rz(q1) orienta o plano do braco; Ry(q2),Ry(q3) articulam os elos.
[p,~,T01,T12,T23,TTCP]=fk_cadeia_aberta('Antropomorfico RRR',q,c.l,c.eTCP,c);
R=TTCP(1:3,1:3);
end
function J=jacobiano(q,c)
% Jacobiano linear GEOMETRICO: para junta revoluta, Jv_i=z_(i-1)
% x (p_TCP-o_(i-1)). As origens e eixos sao extraidos de T01,T02,T03,
% portanto as excentricidades entram no calculo sem diferenciacao numerica.
[p,~,T01,T12]=direta(q,c);
T02=T01*T12;
z0=[0;0;1]; o0=[0;0;0];
z1=T01(1:3,1:3)*[0;1;0]; o1=T01(1:3,4);
z2=T02(1:3,1:3)*[0;1;0]; o2=T02(1:3,4);
J=[cross(z0,p-o0),cross(z1,p-o1),cross(z2,p-o2)];
end
function J=jacobianoAngular(q,c)
% Jacobiano angular geometrico: cada coluna e o eixo da junta revoluta em {0}.
[~,~,T01,T12]=direta(q,c); T02=T01*T12;
J=[[0;0;1],T01(1:3,1:3)*[0;1;0],T02(1:3,1:3)*[0;1;0]];
end
function qd=inversaVelocidade(J,v,lambda)
if lambda>0,qd=J.'*((J*J.'+lambda^2*eye(3))\v);else,qd=J\v;end
end
function T=Tr(v),T=[eye(3) v(:);0 0 0 1];end
function R=Rz(a),R=[cos(a) -sin(a) 0 0;sin(a) cos(a) 0 0;0 0 1 0;0 0 0 1];end
function R=Ry(a),R=[cos(a) 0 sin(a) 0;0 1 0 0;-sin(a) 0 cos(a) 0;0 0 0 1];end
function e=eulerZYX(R),e=[atan2(R(3,2),R(3,3));atan2(-R(3,1),hypot(R(1,1),R(2,1)));atan2(R(2,1),R(1,1))];end
function a=wrapToPiLocal(a),a=mod(a+pi,2*pi)-pi;end

function [q,ok]=angulosNosLimites(q,qmin,qmax,referencia)
% Equivalentes dentro dos limites, proximos da ultima representacao fisica.
if nargin<4,referencia=q;end
q=q(:);qmin=qmin(:);qmax=qmax(:);referencia=referencia(:);ok=true;
for i=1:numel(q)
    kmin=ceil((qmin(i)-q(i)-1e-10)/(2*pi));kmax=floor((qmax(i)-q(i)+1e-10)/(2*pi));
    if kmin>kmax,ok=false;return,end
    k=min(max(round((referencia(i)-q(i))/(2*pi)),kmin),kmax);
    q(i)=q(i)+2*pi*k;
end
end

function D=derivadaSegura(Y,t)
D=nan(size(Y));
for i=1:size(Y,1)
    valid=isfinite(Y(i,:));
    if nnz(valid)>=2,D(i,valid)=gradient(Y(i,valid),t(valid));end
end
end
