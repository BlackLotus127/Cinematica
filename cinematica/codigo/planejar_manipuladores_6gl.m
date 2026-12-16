function out=planejar_manipuladores_6gl(cfg)
% PAPEL DESTE ARQUIVO: Planeja as cadeias abertas com pulso de 4/6 GL.
% SE O PROFESSOR PERGUNTAR: Cap. 2: recuar a ferramenta p_c=p_TCP-R*d e resolver Rrel=R03
% transposta*Rd. ikBase e ikPulso separam posicao e orientacao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% TEORIA - Cap. 2: desacoplamento de posicao e orientacao com
% pulso ideal cujos eixos rotativos se interceptam no centro do pulso.
% p_centro=p_TCP-R_TCP*d; primeiro resolve-se o braco, depois
% R_3T=R_03'*R_0Td. PPP/SCARA tem pulso Z (4 GL); cilindrico,
% esferico e RRR usam XYX por padrao (6 GL).
% A composicao e feita por rotacoes/translacoes explicitas, sem inferir DH.
% Cap. 3: Jacobiano diferencial da pose completa; a regularizacao e os
% limites de passo sao criterios numericos, nao um controlador dinamico.
% docs/GUIA_APRESENTACAO.md descreve cada arquitetura e os ramos.
% PLANEJAR_CADEIA_ABERTA_PULSO
% Planejador cinemático dos cinco manipuladores abertos com pulso.
% PPP e SCARA recebem um eixo Rz (4 GL). RPP, RRP e RRR recebem
% orientação por três eixos; a sequência padrão é X-Y-X.

cfgEntrada=cfg;
cfg=normalizarCfg(cfg);
nB=3;nP=numel(cfg.qPulso0);n=nB+nP;N=round(cfg.intervalos)+1;
t=linspace(0,cfg.tempo,N);
[R0F,T0F]=referencialPlano(cfg.plano.origem,cfg.plano.normal,cfg.plano.x);
RW0=rotZYX(cfg.mundo.eulerBaseZYX);TW0=[RW0 cfg.mundo.origemBase(:);0 0 0 1];

S=zeros(1,N);SD=S;SDD=S;Jerk=S;PF=zeros(3,N);PD=zeros(3,N);VD=zeros(3,N);AD=zeros(3,N);
RD=zeros(3,3,N);NormaisF=zeros(3,N);
for k=1:N
    [S(k),SD(k),SDD(k),Jerk(k)]=Trajetorias.perfil(cfg.perfil,t(k),cfg.tempo);
    [pF,psF,pssF,nF]=caminho_plano(cfg.caminho,cfg.piF,cfg.pfF,cfg.cF,S(k),cfg.pontosF,cfg.superficie);
    PF(:,k)=pF;NormaisF(:,k)=nF;PD(:,k)=R0F*pF+cfg.plano.origem(:);
    VD(:,k)=R0F*(psF*SD(k));AD(:,k)=R0F*(pssF*SD(k)^2+psF*SDD(k));
    if ~strcmp(cfg.orientacaoFerramenta,'manual')
        if norm(psF)<1e-12
            % Nas paradas, usa a tangente geometrica unilateral do trecho.
            sVizinho=min(1,S(k)+1e-4);if S(k)>=1,sVizinho=1-1e-4;end
            [~,psF]=caminho_plano(cfg.caminho,cfg.piF,cfg.pfF,cfg.cF,sVizinho,cfg.pontosF,cfg.superficie);
        end
        anterior=[];if k>1,anterior=RD(:,:,k-1);end
        RD(:,:,k)=referencial_ferramenta(R0F*psF,R0F*nF,anterior);
    elseif strcmp(cfg.interpolacaoOrientacao,'euler_zyx')
        e=(1-S(k))*cfg.eulerInicial(:)+S(k)*cfg.eulerFinal(:);
        RD(:,:,k)=rotZYX(e);
    else
        RD(:,:,k)=interpolarRotacao(rotZYX(cfg.eulerInicial),rotZYX(cfg.eulerFinal),S(k));
    end
    if strcmp(cfg.orientacaoFerramenta,'manual') && strcmp(char(cfg.tipo),'SCARA RRP')
        % No SCARA os angulos manuais partem da garra vertical: [0 0 0] e a
        % garra para baixo e o terceiro angulo (yaw) a gira em torno de z.
        RD(:,:,k)=RD(:,:,k)*Trajetorias.garraSCARA();
    end
end

% R_TCP = R_flange * R_montagem. O recuo usa o deslocamento fisico
% expresso na flange, inclusive para dados antigos com eTCP nao nulo.
Rflange=RD;centrosDesejados=PD;dTerminal=deslocamentoTerminal(cfg);
for k=1:N
    Rflange(:,:,k)=RD(:,:,k)*cfg.RmontagemTCP.';
    centrosDesejados(:,k)=PD(:,k)-Rflange(:,:,k)*dTerminal;
end
alcance=GeometriaWorkspace.diagnosticar_alcance_rrr(cfg,centrosDesejados);

Q=zeros(n,N);P=zeros(3,N);R=zeros(3,3,N);T=zeros(4,4,N);Pontos=zeros(3,7,N);
status=repmat("ok",1,N);
qBAnterior=min(max(cfg.qInicial(:),cfg.qmin),cfg.qmax);
qPAnterior=min(max(cfg.qPulso0(:),cfg.qPulsoMin),cfg.qPulsoMax);
rotativas=[juntasRotativasBase(cfg.tipo);true(nP,1)];
passoProposto=zeros(1,N);descontinuo=false(1,N);recuperado=false(1,N);
% Ao impor um ramo, usa a proxima pose como semente inicial para evitar
% escolher a representacao +/-pi que impede a continuidade logo no inicio.
if strcmp(cfg.tipo,'Antropomorfico RRR') && ramoImposto(cfg) && N>1
    pProximo=centrosDesejados(:,2);
    [semente,okSemente]=ikBase(cfg.tipo,pProximo,cfg.l,qBAnterior,cfg.qmin,cfg.qmax,cfg);
    if okSemente
        qBAnterior=semente;Tsemente=fkBase(cfg.tipo,semente,cfg.l,cfg);
        [sementePulso,okPulso]=ikPulso(cfg.tipo,Tsemente(1:3,1:3)'*Rflange(:,:,2),...
            qPAnterior,cfg.qPulsoMin,cfg.qPulsoMax,cfg.sequenciaPulso);
        if okPulso,qPAnterior=sementePulso;end
    end
end
if strcmp(cfg.tipo,'SCARA RRP') && nP==1 && N>1
    qPAnterior=voltaInicialGarraSCARA(cfg,centrosDesejados,Rflange,qBAnterior,qPAnterior);
end

for k=1:N
    % O ponto planejado e a extremidade. Em todo modo com pulso, l_p e
    % l_e seguem a orientacao terminal; portanto a IK posiciona antes o
    % centro do pulso, recuando essa extensao fisica.
    pCentro=centrosDesejados(:,k);
    [qB,ok,ramosBase]=ikBase(cfg.tipo,pCentro,cfg.l,qBAnterior,cfg.qmin,cfg.qmax,cfg);
    if ~ok
        status(k)="posicao fora do alcance";
        if strcmp(cfg.tipo,'Antropomorfico RRR') && ramoImposto(cfg)
            status(k)="IK do ramo escolhido inviavel, fora dos limites ou nao convergiu";
        end
        if alcance.aplicavel
            if ismember(k,alcance.indices_fora)
                status(k)=string(alcance.mensagens{k});
            elseif ~ramoImposto(cfg)
                status(k)="alvo dentro da casca; IK sem solucao nos limites ou sem convergencia";
            end
        end
        qB=qBAnterior;
    end
    [Tb,pontosBase]=fkBase(cfg.tipo,qB,cfg.l,cfg);
    if ok && strcmp(cfg.tipo,'Antropomorfico RRR') && GeometriaWorkspace.cruza_coluna_rrr(pontosBase)
        ok=false;status(k)="elo distal cruza a coluna";
    end
    [qP,okPulso]=ikPulso(cfg.tipo,Tb(1:3,1:3)'*Rflange(:,:,k),qPAnterior,cfg.qPulsoMin,cfg.qPulsoMax,cfg.sequenciaPulso);
    if ~okPulso && status(k)=="ok",status(k)="orientacao fora dos limites";end
    q=[qB;qP];
    precisaRecuperar=~ok || ~okPulso;
    if k>1,precisaRecuperar=precisaRecuperar || max(abs(q(rotativas)-Q(rotativas,k-1)))>cfg.maxPassoAngular;end
    if precisaRecuperar && ...
            ~(alcance.aplicavel && ismember(k,alcance.indices_fora))
        % A solucao mais proxima do BRACO pode bloquear o pulso.
        % Avalia a pose completa sem relaxar limites ou continuidade.
        [alternativa,conseguiu]=recuperarPose(pCentro,Rflange(:,:,k),[qBAnterior;qPAnterior],cfg,k>1,ramosBase);
        if conseguiu
            q=alternativa;ok=true;okPulso=true;status(k)="ok";recuperado(k)=true;
        end
    end
    if any(q<cfg.qMinTotal-1e-8) || any(q>cfg.qMaxTotal+1e-8)
        status(k)="limite de junta";
    end
    if k>1
        passoProposto(k)=max(abs(q(rotativas)-Q(rotativas,k-1)));
        if ok && okPulso && passoProposto(k)>cfg.maxPassoAngular
            descontinuo(k)=true;status(k)="descontinuidade articular; refine a trajetoria";
        end
    end
    % Nao anima uma solucao de outro ramo ou uma aproximacao inviavel.
    % Mantem a pose fisica anterior para registrar o erro sem torcer o braco.
    if ~ok || ~okPulso || descontinuo(k)
        q=[qBAnterior;qPAnterior];
    end
    qB=q(1:3);qP=q(4:end);
    [Tk,pts]=fkTotal(cfg.tipo,q,cfg.l,dTerminal,cfg.lPulso,cfg.sequenciaPulso,cfg);
    Q(:,k)=q;P(:,k)=Tk(1:3,4);R(:,:,k)=Tk(1:3,1:3);T(:,:,k)=Tk;
    Pontos(:,1:size(pts,2),k)=pts;
    qBAnterior=qB;qPAnterior=qP;
end

J=zeros(6,n,N);condJ=zeros(1,N);sigma=zeros(1,N);erroP=zeros(1,N);erroR=zeros(1,N);
for k=1:N
    J(:,:,k)=jacobianoTotal(cfg.tipo,Q(:,k),cfg.l,deslocamentoTerminal(cfg),cfg.lPulso,cfg.sequenciaPulso,cfg);
    sv=svd(J(:,:,k));sigma(k)=min(sv);condJ(k)=max(sv)/max(min(sv),eps);
    erroP(k)=norm(P(:,k)-PD(:,k));erroR(k)=anguloRotacao(R(:,:,k)'*RD(:,:,k));
    if sigma(k)<cfg.limiarSingular && status(k)=="ok",status(k)="proximo de singularidade";end
end
% Relatorio, secoes 2.1, 2.2 e 6.3: resolvida a pose, as referencias
% articulares vem de J*dq=V_d e J*ddq=dV_d-dJ*dq. V_d=[v_d;w_d], com
% [w_d]x=dR_d*R_d' (secao 2.2) e dJ derivado no tempo. O passo e o DLS da
% secao 6.2 (mu=0 longe da singularidade). Amostras reprovadas ficam paradas.
dRD=reshape(derivada(reshape(RD,9,N),t),3,3,N);WD=zeros(3,N);
for k=1:N,WD(:,k)=veeAntissimetrica(dRD(:,:,k)*RD(:,:,k).');end
AlphaD=derivada(WD,t);
Jdot=reshape(derivada(reshape(J,6*n,N),t),6,n,N);
movimento=status=="ok" | status=="proximo de singularidade";
DQ=zeros(n,N);DDQ=zeros(n,N);V=zeros(3,N);W=V;A=V;Alpha=V;
for k=find(movimento)
    DQ(:,k)=passo_dls(J(:,:,k),[VD(:,k);WD(:,k)],cfg.limiarSingular,10*cfg.limiarSingular,0,.02);
end
for k=find(movimento)
    DDQ(:,k)=passo_dls(J(:,:,k),[AD(:,k);AlphaD(:,k)]-Jdot(:,:,k)*DQ(:,k),cfg.limiarSingular,10*cfg.limiarSingular,0,.02);
end
for k=1:N
    % Movimento realizado pela direta diferencial: V=J*dq e dV=J*ddq+dJ*dq.
    twist=J(:,:,k)*DQ(:,k);V(:,k)=twist(1:3);W(:,k)=twist(4:6);
    dTwist=J(:,:,k)*DDQ(:,k)+Jdot(:,:,k)*DQ(:,k);A(:,k)=dTwist(1:3);Alpha(:,k)=dTwist(4:6);
end
[OmegaBraco,AlphaBraco]=movimentoAngularBraco(cfg.tipo,Q,DQ,DDQ);
PWd=RW0*PD+cfg.mundo.origemBase(:);PWr=RW0*P+cfg.mundo.origemBase(:);
dentro=all(PWd>=cfg.mundo.min(:)&PWd<=cfg.mundo.max(:),1);
for k=find(~dentro)
    if status(k)=="ok" || status(k)=="proximo de singularidade",status(k)="fora da celula W";end
end
out=struct('cfg',cfg,'t',t,'s',S,'sd',SD,'sdd',SDD,'jerk',Jerk,'T0F',T0F,'R0F',R0F,...
    'diagnostico_alcance',alcance,'TW0',TW0,'pF',PF,'P_desejada',PD,'R_desejada',RD,'P_TCP',P,'R_TCP',R,'T_TCP',T,...
    'P_desejada_W',PWd,'P_TCP_W',PWr,'q',Q,'dq',DQ,'ddq',DDQ,'J',J,'condJ',condJ,'sigmaMin',sigma,...
    'v_desejada',VD,'a_desejada',AD,'v_linear',V,'omega',W,'a_linear',A,'alpha',Alpha,...
    'omega_braco',OmegaBraco,'alpha_braco',AlphaBraco,...
    'erro_posicao',erroP,'erro_orientacao_rad',erroR,'status',status,'dentro_sala',dentro,...
    'Pontos',Pontos,'indices_invalidos',find(status~="ok" & status~="proximo de singularidade"),...
    'indices_singulares',find(sigma<cfg.limiarSingular),...
    'indices_recuperados',find(recuperado),'indices_descontinuos',find(descontinuo),'passo_angular_proposto',passoProposto);
out.metodo_jacobiano='Geometrico exato em {0}; twist [v;omega]; Cap. 3, secao 3.10.';
out.metodo_derivadas='J*dq=V_d e J*ddq=dV_d-dJ*dq por DLS (secoes 2.1 e 6.3 do relatorio).';
out.omega_desejada=WD;out.alpha_desejada=AlphaD;out.Jdot=Jdot;
out.normal_superficie_F=NormaisF;out.normal_superficie_0=R0F*NormaisF;
out.normal_superficie_W=RW0*out.normal_superficie_0;
% Pulso de 3 eixos: q6 gira a ferramenta em torno do proprio eixo, e q6 e
% q6+-2*pi dao a MESMA pose. Se a trajetoria foi reprovada, tenta comecar
% q6 uma volta acima ou abaixo (dentro dos limites) e fica com a tentativa
% que reprova menos amostras. Trajetorias ja aprovadas nunca passam por
% aqui, entao o resultado delas nao muda.
if nP==3 && ~isempty(out.indices_invalidos) && ~isfield(cfgEntrada,'tentativaVoltaPulso')
    out=tentarOutraVoltaQ6(cfgEntrada,out);
end
end

function out=tentarOutraVoltaQ6(cfgEntrada,out)
inicio=out.q(4:6,1);
for volta=[-1 1]
    q0=inicio;q0(3)=q0(3)+2*pi*volta;
    if q0(3)<out.cfg.qPulsoMin(3)-1e-10 || q0(3)>out.cfg.qPulsoMax(3)+1e-10,continue,end
    c=cfgEntrada;c.qPulso0=q0;c.tentativaVoltaPulso=true;
    alternativa=planejar_manipuladores_6gl(c);
    if numel(alternativa.indices_invalidos)<numel(out.indices_invalidos)
        % cfg devolvido guarda o q6 inicial usado, para reproduzir o resultado.
        if isfield(alternativa.cfg,'tentativaVoltaPulso'),alternativa.cfg=rmfield(alternativa.cfg,'tentativaVoltaPulso');end
        out=alternativa;
    end
end
end

function cfg=normalizarCfg(cfg)
if ~isfield(cfg,'superficie'),cfg.superficie=struct;end
if ~isfield(cfg,'orientacaoFerramenta'),cfg.orientacaoFerramenta='manual';end
cfg.RmontagemTCP=eye(3);
if strcmp(cfg.orientacaoFerramenta,'contato_indexado') && strcmp(char(cfg.tipo),'SCARA RRP')
    % SCARA do livro: garra sempre vertical, sem montagem inclinada.
    cfg.orientacaoFerramenta='superficie';
elseif strcmp(cfg.orientacaoFerramenta,'contato_indexado') && strcmp(char(cfg.tipo),'Cartesiano PPP')
    % PPP: R_base=I e pulso Rz(q4); a montagem Rx(beta) fixa inclina a
    % ferramenta uma unica vez.
    cfg.RmontagemTCP=Trajetorias.montagemTCP(cfg.caminho);
elseif ~ismember(cfg.orientacaoFerramenta,{'manual','superficie'})
    error('robotica:OrientacaoInvalida','Orientacao deve ser manual ou superficie.');
end
obrig={'tipo','l','qInicial','qmin','qmax','eTCP','plano','mundo','piF','pfF','cF','caminho','perfil','tempo','intervalos'};
for i=1:numel(obrig),if ~isfield(cfg,obrig{i}),error('Campo obrigatorio ausente: %s.',obrig{i});end,end
cfg.l=cfg.l(:);cfg.qInicial=cfg.qInicial(:);cfg.qmin=cfg.qmin(:);cfg.qmax=cfg.qmax(:);cfg.eTCP=cfg.eTCP(:);
if numel(cfg.l)~=3 || numel(cfg.qInicial)~=3 || numel(cfg.qmin)~=3 || numel(cfg.qmax)~=3 || numel(cfg.eTCP)~=3,error('l, q inicial/limites e eTCP devem ter tres valores.');end
if ~isfield(cfg,'pontosF'),cfg.pontosF=[];end
if ~isfield(cfg,'ombro'),cfg.ombro='automatico';end
if ~isfield(cfg,'cotovelo'),cfg.cotovelo='automatico';end
if ~ismember(cfg.ombro,{'automatico','direito','esquerdo'}) || ...
        ~ismember(cfg.cotovelo,{'automatico','acima','abaixo'})
    error('Escolha ombro automatico/direito/esquerdo e cotovelo automatico/acima/abaixo.');
end
if ~isfield(cfg,'maxPassoAngular'),cfg.maxPassoAngular=pi/4;end
if ~isscalar(cfg.maxPassoAngular) || ~isfinite(cfg.maxPassoAngular) || cfg.maxPassoAngular<=0
    error('maxPassoAngular deve ser um escalar finito positivo em radianos.');
end
if ~isfield(cfg,'interpolacaoOrientacao'),cfg.interpolacaoOrientacao='rotacao_minima';end
if ~ismember(cfg.interpolacaoOrientacao,{'rotacao_minima','euler_zyx'})
    error('interpolacaoOrientacao deve ser rotacao_minima ou euler_zyx.');
end
if ~isfield(cfg,'limiarSingular'),cfg.limiarSingular=1e-5;end
if ~isfield(cfg,'eulerInicial'),cfg.eulerInicial=[0;0;0];end
if ~isfield(cfg,'eulerFinal'),cfg.eulerFinal=[0;0;0];end
if ~isfield(cfg,'lPulso'),cfg.lPulso=0;end
if ~isfield(cfg,'lEfetuador'),cfg.lEfetuador=0;end
if ~isscalar(cfg.lPulso) || ~isscalar(cfg.lEfetuador) || cfg.lPulso<0 || cfg.lEfetuador<0
    error('lPulso e lEfetuador devem ser escalares nao negativos.');
end
nP=numeroPulso(cfg.tipo);
if ~isfield(cfg,'sequenciaPulso') || isempty(cfg.sequenciaPulso)
    cfg.sequenciaPulso=sequenciaPadrao(cfg.tipo);
end
cfg.sequenciaPulso=upper(regexprep(char(cfg.sequenciaPulso),'[^XYZ]',''));
if numel(cfg.sequenciaPulso)~=nP
    error('A sequencia do pulso deste modelo deve conter %d eixo(s).',nP);
end
% Sequencias com inversa fechada (secao 3.1 e livro, secao 2.10).
if ~ismember(cfg.sequenciaPulso,{'Z','XYX','ZYX','ZYZ'})
    error('Sequencia de pulso %s nao suportada: use X-Y-X, Z-Y-X ou Z-Y-Z.',cfg.sequenciaPulso);
end
if ~isfield(cfg,'qPulso0'),cfg.qPulso0=zeros(nP,1);end
if ~isfield(cfg,'qPulsoMin'),cfg.qPulsoMin=-pi*ones(nP,1);end
if ~isfield(cfg,'qPulsoMax'),cfg.qPulsoMax=pi*ones(nP,1);end
cfg.qPulso0=cfg.qPulso0(:);cfg.qPulsoMin=cfg.qPulsoMin(:);cfg.qPulsoMax=cfg.qPulsoMax(:);
if any([numel(cfg.qPulso0),numel(cfg.qPulsoMin),numel(cfg.qPulsoMax)]~=nP),error('O pulso deste modelo exige %d junta(s).',nP);end
if any(cfg.qmin>cfg.qmax)||any(cfg.qPulsoMin>cfg.qPulsoMax),error('Limites minimo/maximo invalidos.');end
cfg.qMinTotal=[cfg.qmin;cfg.qPulsoMin];cfg.qMaxTotal=[cfg.qmax;cfg.qPulsoMax];
if ~isfield(cfg.mundo,'eulerBaseZYX'),cfg.mundo.eulerBaseZYX=[0;0;0];end
if ~isfield(cfg.mundo,'origemBase'),cfg.mundo.origemBase=[0;0;0];end
if ~isfield(cfg.mundo,'min'),cfg.mundo.min=[-1;-1;-1];end
if ~isfield(cfg.mundo,'max'),cfg.mundo.max=[1;1;1];end
if ~isfield(cfg.plano,'normal')||~isfield(cfg.plano,'x')||~isfield(cfg.plano,'origem'),error('Plano incompleto.');end
validar_entradas_cinematicas(cfg);
if cfg.tempo<=0||cfg.intervalos<2,error('Tempo deve ser positivo e intervalos >= 2.');end
end

function n=numeroPulso(tipo)
if ismember(char(tipo),{'Cartesiano PPP','SCARA RRP'}),n=1;else,n=3;end
end

function seq=sequenciaPadrao(tipo)
% Relatorio, secoes 1 e 3.1: pulsos de tres eixos usam X-Y-X (quadro de
% 31/08), com o primeiro eixo ao longo do braco. PPP e SCARA: um eixo Z.
switch char(tipo)
    case {'Cartesiano PPP','SCARA RRP'}
        seq='Z';
    otherwise
        seq='XYX';
end
end

function d=deslocamentoTerminal(cfg)
% l_p e l_e sao comprimentos geometricos positivos no eixo x terminal.
% eTCP continua disponivel para representar uma excentricidade livre.
d=[cfg.lPulso+cfg.lEfetuador;0;0]+cfg.eTCP(:);
end

function [R,T]=referencialPlano(o,n,x)
n=n(:);n=n/norm(n);x=x(:);x=x-n*(n'*x);
if norm(x)<1e-10,error('O eixo x_F nao pode ser paralelo a normal do plano.');end
x=x/norm(x);y=cross(n,x);R=[x y n];T=[R o(:);0 0 0 1];
end

function [q,ok,candidatos]=ikBase(tipo,p,l,q0,qmin,qmax,cfg)
% TEORIA - inversa de posicao (Cap. 2): projecao radial/altura no
% esferico e triangulo 2R por lei dos cossenos no SCARA/RRR nominal.
% Para os casos restantes ou com offsets, usa-se resolverBaseNumerica:
% Jacobiano geometrico exato e passo DLS, testando a direta completa.
% A solucao aceita precisa respeitar limites e o ramo solicitado.
% Para o SCARA, a IK analitica evita que a busca numerica fique presa na
% configuracao inicial totalmente estendida (uma singularidade do plano XY).
% Para o esferico RRP, a solucao analitica evita o mesmo problema quando
% o pulso recua a ponta desejada e a coordenada prismatica fica curta.
%% Deslocamento inverso pela ultima coluna de T03 (aulas de 12 e 17/08)
candidatos=zeros(3,0);
if strcmp(tipo,'Cartesiano PPP')
    q=p(:);
    ok=all(q>=qmin(:) & q<=qmax(:));
    return
end
if strcmp(tipo,'Cilindrico RPP')
    % x=q3*cos(q1), y=q3*sin(q1), z=l(1)+q2.
    % Um curso radial com sinal admite tambem o azimute oposto.
    raio=hypot(p(1),p(2));
    azimute=atan2(p(2),p(1));
    if raio<1e-10
        azimute=q0(1);
    end
    altura=p(3)-l(1);
    candidatos=[azimute,azimute+pi; altura,altura; raio,-raio];
    [q,ok]=selecionarContinua(candidatos,q0,qmin,qmax,[true;false;false]);
    return
end
if strcmp(char(tipo),'Esferico RRP')
    x=p(1);y=p(2);z=p(3);rho=hypot(x,y);
    v=l(1)-z;
    raio=hypot(rho,v);
    q1=atan2(y,x);
    if rho<1e-10,q1=q0(1);end
    if raio<1e-10
        candidatos=[q0(1);q0(2);-l(2)];
    else
        % A projecao horizontal muda de sinal ao ultrapassar o polo.
        % Inverter o raio total equivale a somar pi a elevacao.
        q2=atan2(v,rho);
        candidatos=[q1, q1+pi; q2, pi-q2; raio-l(2), raio-l(2)];
        opostos=candidatos;
        opostos(2,:)=opostos(2,:)+pi;
        opostos(3,:)=-raio-l(2);
        candidatos=[candidatos opostos];
    end
    [candidato,ok]=selecionarContinua(candidatos,q0,qmin,qmax,[true;true;false]);
    if ~ok,q=candidato;return,end
    Tteste=fkBase(tipo,candidato,l,cfg);
    q=candidato;ok=norm(Tteste(1:3,4)-p(:))<2e-6;
    return
end
% Relatorio, secao 3.7: com os offsets dos casos A/B/C (e1=[dr 0 0],
% e2=[0 0 dv], e3=0) a inversa e fechada, com dois ombros e dois
% cotovelos. Outros offsets seguem para a busca DLS abaixo (secao 3.4).
if strcmp(char(tipo),'Antropomorfico RRR') && GeometriaWorkspace.excentricidade_padrao_rrr(cfg)
    e1=campoOu(cfg,'e1',[0;0;0]);e2=campoOu(cfg,'e2',[0;0;0]);
    [todos,cotovelos,ombros]=GeometriaWorkspace.inversa_rrr(p,l,e1(1),e2(3),q0);
    candidatos=zeros(3,0);
    for jC=1:size(todos,2)
        okOmbro=strcmp(cfg.ombro,'automatico') || (strcmp(cfg.ombro,'direito') && ombros(jC)>0) || ...
            (strcmp(cfg.ombro,'esquerdo') && ombros(jC)<0);
        okCotovelo=strcmp(cfg.cotovelo,'automatico') || (strcmp(cfg.cotovelo,'acima') && cotovelos(jC)>0) || ...
            (strcmp(cfg.cotovelo,'abaixo') && cotovelos(jC)<0);
        if okOmbro && okCotovelo,candidatos(:,end+1)=todos(:,jC);end %#ok<AGROW>
    end
    if isempty(candidatos)
        q=min(max(q0(:),qmin(:)),qmax(:));ok=false;return
    end
    [q,ok]=selecionarContinua(candidatos,q0,qmin,qmax,true(3,1));
    if ok
        Tteste=fkBase(tipo,q,l,cfg);ok=norm(Tteste(1:3,4)-p(:))<2e-6;
    end
    return
end
if strcmp(char(tipo),'SCARA RRP')
    a=l(2);b=l(3);x=p(1);y=p(2);q3=p(3)-l(1);
    c2=(x^2+y^2-a^2-b^2)/(2*a*b);
    if abs(c2)>1+1e-10
        q=min(max(q0(:),qmin(:)),qmax(:));ok=false;return
    end
    % Relatorio (PDF), secao 3.3, Eqs. (9)-(11).
    c2=min(1,max(-1,c2));
    candidatos=zeros(3,2);
    for i=1:2
        sigma=3-2*i;q2=atan2(sigma*sqrt(1-c2^2),c2);
        q1=atan2(y,x)-atan2(b*sin(q2),a+b*cos(q2));
        % Elos iguais dobrados sobre a base deixam q1 livre para a posicao.
        if hypot(x,y)<1e-10 && abs(a-b)<1e-10,q1=q0(1);end
        candidatos(:,i)=[normalizarAngulo(q1);normalizarAngulo(q2);q3];
    end
    [q,ok]=selecionarContinua(candidatos,q0,qmin,qmax,[true;true;false]);
    if ~ok,return,end
    Tteste=fkBase(tipo,q,l,cfg);
    ok=norm(Tteste(1:3,4)-p(:))<2e-6;
    return
end
if strcmp(char(tipo),'Antropomorfico RRR') && ramoImposto(cfg)
    sementes=sementesRamoNominal(p,l,cfg);
    % Offsets podem deslocar uma solucao nominal de um lado de +/-pi
    % para o outro. Inclui sementes no limite oposto, sem permitir que
    % a solucao final ultrapasse o curso ou mude o ramo escolhido.
    originais=sementes;
    for kS=1:size(originais,2)
        for junta=1:3
            if abs(abs(originais(junta,kS))-pi)<.2
                oposta=originais(:,kS);oposta(junta)=-sign(oposta(junta))*pi;
                sementes(:,end+1)=min(max(oposta,qmin(:)),qmax(:)); %#ok<AGROW>
            end
        end
    end
    if ramoCompativel(q0,p,cfg),sementes=[q0(:) sementes];end
    q=min(max(q0(:),qmin(:)),qmax(:));ok=false;
    for iSemente=1:size(sementes,2)
        [candidato,convergiu]=resolverBaseNumerica(tipo,p,l,sementes(:,iSemente),qmin,qmax,cfg);
        if convergiu && ramoCompativel(candidato,p,cfg)
            q=candidato;ok=true;return
        end
    end
    return
end
[q,ok]=resolverBaseNumerica(tipo,p,l,q0,qmin,qmax,cfg);
end

function [q,ok]=resolverBaseNumerica(tipo,p,l,q0,qmin,qmax,cfg)
q=min(max(q0(:),qmin(:)),qmax(:));ok=false;
for it=1:140
    T=fkBase(tipo,q,l,cfg);e=p-T(1:3,4);
    if norm(e)<2e-6,ok=true;return,end
    % Mesma derivada geometrica exata, avaliada no centro do pulso.
    Jt=jacobianoTotal(tipo,[q;zeros(numeroPulso(tipo),1)],l,zeros(3,1),0,sequenciaPadrao(tipo),cfg);
    J=Jt(1:3,1:3);
    % DLS da secao 6.2. No RRR os limiares acompanham a escala do
    % Jacobiano (trocar comprimentos nao muda o criterio): mu vai de 1e-6
    % a 0.05*sigma_max quando sigma_min cai de 0.05*sigma_max a zero.
    if strcmp(tipo,'Antropomorfico RRR')
        sv=svd(J);limiar=.05*max(sv(1),1e-6);
        dq=passo_dls(J,e,0,limiar,1e-6,limiar);
    else
        dq=passo_dls(J,e,0,0,sqrt(1e-5),sqrt(1e-5));
    end
    if norm(dq)>.18,dq=.18*dq/norm(dq);end
    if strcmp(tipo,'Antropomorfico RRR')
        aceito=false;
        for reducao=0:10
            teste=min(max(q+dq/(2^reducao),qmin(:)),qmax(:));
            Tteste=fkBase(tipo,teste,l,cfg);
            if norm(p-Tteste(1:3,4))<norm(e),q=teste;aceito=true;break,end
        end
        if ~aceito,return,end
    else
        q=min(max(q+dq,qmin(:)),qmax(:));
    end
end
end

function [melhor,ok]=recuperarPose(p,Rd,anterior,cfg,limitarPasso,S)
rrr=strcmp(cfg.tipo,'Antropomorfico RRR');
refinar=false;
if rrr && GeometriaWorkspace.excentricidade_padrao_rrr(cfg)
    % Casos A/B/C: candidatos exatos da inversa fechada (secao 3.7).
    e1=campoOu(cfg,'e1',zeros(3,1));e2=campoOu(cfg,'e2',zeros(3,1));
    S=GeometriaWorkspace.inversa_rrr(p,cfg.l,e1(1),e2(3),anterior(1:3));
elseif rrr
    S=[anterior(1:3) sementesRamoNominal(p,cfg.l,cfg)];
    refinar=true;
end
rotBase=juntasRotativasBase(cfg.tipo);
rotativas=[rotBase;true(numel(anterior)-3,1)];
melhor=anterior;ok=false;custoMin=inf;
for j=1:size(S,2)
    if refinar
        [base,valida]=resolverBaseNumerica(cfg.tipo,p,cfg.l,S(:,j),cfg.qmin,cfg.qmax,cfg);
    else
        [base,valida]=selecionarContinua(S(:,j),anterior(1:3),cfg.qmin,cfg.qmax,rotBase);
    end
    if ~valida || (rrr && ~ramoCompativel(base,p,cfg)),continue,end
    [Tbase,pontosBase]=fkBase(cfg.tipo,base,cfg.l,cfg);
    if rrr && GeometriaWorkspace.cruza_coluna_rrr(pontosBase),continue,end
    if norm(Tbase(1:3,4)-p)>2e-6,continue,end
    [pulso,viavel]=ikPulso(cfg.tipo,Tbase(1:3,1:3)'*Rd,anterior(4:end),...
        cfg.qPulsoMin,cfg.qPulsoMax,cfg.sequenciaPulso);
    if ~viavel,continue,end
    candidato=[base;pulso];passo=candidato-anterior;
    if limitarPasso && max(abs(passo(rotativas)))>cfg.maxPassoAngular,continue,end
    custo=sum(passo.^2);
    if custo<custoMin,custoMin=custo;melhor=candidato;ok=true;end
end
end

function a=normalizarAngulo(a)
a=atan2(sin(a),cos(a));
end

function q4=voltaInicialGarraSCARA(cfg,centros,Rflange,qB0,q4inicial)
% Escolhe so a VOLTA (multiplo de 2*pi) do giro inicial q4 da garra.
% q4 e q4+2*pi dao a mesma orientacao (mesma matriz Rz); a geometria, a
% direta e o Jacobiano nao mudam. Percorre a trajetoria uma vez, acumula
% o giro pedido a q4 e, se a escolha mais proxima de q4inicial levaria q4
% para fora dos limites no meio do caminho, troca pela volta mais proxima
% que cabe do inicio ao fim. Se a escolha de sempre ja cabe, nada muda.
% O laco principal continua verificando cada amostra normalmente.
q4=q4inicial;qB=qB0;N=size(centros,2);giro=nan(1,N);
G=Trajetorias.garraSCARA();
for k=1:N
    [qk,ok]=ikBase(cfg.tipo,centros(:,k),cfg.l,qB,cfg.qmin,cfg.qmax,cfg);
    if ~ok,continue,end
    qB=qk;Tb=fkBase(cfg.tipo,qB,cfg.l,cfg);
    Rz4=Tb(1:3,1:3)'*Rflange(:,:,k)*G.';
    giro(k)=atan2(Rz4(2,1),Rz4(1,1));
end
validos=find(isfinite(giro));
if numel(validos)<2 || validos(1)~=1,return,end
% Giro acumulado continuo (desenrolado) a partir da primeira amostra valida.
g=giro(validos);d=diff(g);d=atan2(sin(d),cos(d));
perfil=[0 cumsum(d)];
inicio=g(1);
nMin=ceil((cfg.qPulsoMin-inicio-min(perfil)-1e-10)/(2*pi));
nMax=floor((cfg.qPulsoMax-inicio-max(perfil)+1e-10)/(2*pi));
if nMin>nMax,return,end
% Volta que o laco escolheria sozinho (mesma regra de selecionarContinua):
% a mais proxima de q4inicial que cabe nos limites so na primeira amostra.
nProximo=round((q4inicial-inicio)/(2*pi));
nAtual=min(floor((cfg.qPulsoMax-inicio+1e-10)/(2*pi)),max(ceil((cfg.qPulsoMin-inicio-1e-10)/(2*pi)),nProximo));
if nAtual>=nMin && nAtual<=nMax,return,end
nBom=min(nMax,max(nMin,nProximo));
q4=inicio+2*pi*nBom;
end

function [q,ok]=ikPulso(tipo,Rrel,q0,qmin,qmax,sequencia)
% TEORIA - orientacao relativa em SO(3), Cap. 2. Pulso axial:
% extrai yaw por atan2 e verifica a rotacao inteira (nao so esse angulo).
% Tres eixos: decomposicoes ZYX ou XYX, com ramos equivalentes.
% A verificacao usa o angulo de R_calculada'*R_pedida; a busca numerica
% residual nao transforma uma orientacao inviavel em solucao exata.
q0=min(max(q0(:),qmin(:)),qmax(:));
if isscalar(q0)
    % SCARA: Rrel=Rz(q4)*G, com G a garra vertical fixa; Rz sai de Rrel*G'.
    Rz4=Rrel;if strcmp(char(tipo),'SCARA RRP'),Rz4=Rrel*Trajetorias.garraSCARA().';end
    [q,achou]=selecionarContinua(atan2(Rz4(2,1),Rz4(1,1)),q0,qmin,qmax,true);
    if ~achou,ok=false;return,end
    ok=anguloRotacao(wristRotation(tipo,q,sequencia)'*Rrel)<1e-5;return
end
% Relatorio (PDF), secao 3.1, Eq. (2): pulso padrao B=Rx(q4)Ry(q5)Rx(q6).
% B11=cos q5, (B21,-B31)=sin q5 (sin q4, cos q4), (B12,B13)=sin q5 (sin q6, cos q6).
% Para sigma=+/-1: q5=atan2(sigma*sqrt(B12^2+B13^2),B11),
% q4=atan2(sigma*B21,-sigma*B31), q6=atan2(sigma*B12,sigma*B13).
% As opcoes Z-Y-X (RPY, Eqs. 2.41-2.43 do livro) e Z-Y-Z (Euler, sec. 2.10)
% usam a mesma ideia. Os dois ramos sao testados nos limites e escolhe-se
% o mais proximo da amostra anterior. Em sin q5=0 (ou cos B=0 no Z-Y-X)
% so a soma/diferenca dos angulos externos e determinada (pulsoSingular).
switch sequencia
    case 'XYX'
        sb=hypot(Rrel(1,2),Rrel(1,3));
        regular=sb>1e-8;
        if regular
            qa=[atan2(Rrel(2,1),-Rrel(3,1));atan2(sb,Rrel(1,1));atan2(Rrel(1,2),Rrel(1,3))];
            qb=[atan2(-Rrel(2,1),Rrel(3,1));atan2(-sb,Rrel(1,1));atan2(-Rrel(1,2),-Rrel(1,3))];
        end
    case 'ZYZ'
        % R=Rz(a)Ry(b)Rz(c): R33=cos b, (R13,R23)=sin b (cos a, sin a),
        % (R31,R32)=sin b (-cos c, sin c).
        sb=hypot(Rrel(1,3),Rrel(2,3));
        regular=sb>1e-8;
        if regular
            qa=[atan2(Rrel(2,3),Rrel(1,3));atan2(sb,Rrel(3,3));atan2(Rrel(3,2),-Rrel(3,1))];
            qb=[atan2(-Rrel(2,3),-Rrel(1,3));atan2(-sb,Rrel(3,3));atan2(-Rrel(3,2),Rrel(3,1))];
        end
    case 'ZYX'
        % R=Rz(a)Ry(b)Rx(c): ramo de cos b positivo e o ramo (a+pi,pi-b,c+pi).
        cb=hypot(Rrel(1,1),Rrel(2,1));
        regular=cb>1e-8;
        if regular
            qa=[atan2(Rrel(2,1),Rrel(1,1));atan2(-Rrel(3,1),cb);atan2(Rrel(3,2),Rrel(3,3))];
            qb=[atan2(-Rrel(2,1),-Rrel(1,1));atan2(-Rrel(3,1),-cb);atan2(-Rrel(3,2),-Rrel(3,3))];
        end
    otherwise
        error('Sequencia de pulso invalida.');
end
if ~regular
    [q,ok]=pulsoSingular(Rrel,q0,qmin,qmax,sequencia);
    return
end
[q,ok]=selecionarContinua([qa qb],q0,qmin,qmax,true(3,1));
if ok,ok=anguloRotacao(wristRotation(tipo,q,sequencia)'*Rrel)<1e-7;end
end

function [T,pts]=fkTotal(tipo,q,l,dTerminal,lPulso,sequencia,cfg)
q=q(:);[Tb,basePts]=fkBase(tipo,q(1:3),l,cfg);Tw=wristRotation(tipo,q(4:end),sequencia);Tw4=[Tw zeros(3,1);0 0 0 1];
T=Tb*Tw4*translacao(dTerminal);
T(1:3,1:3)=T(1:3,1:3)*cfg.RmontagemTCP;
c=Tb(1:3,4);Tflange=Tb*Tw4*translacao([lPulso;0;0]);
% 1--4: base/braco; 5: centro do pulso; 6: flange apos l_p; 7: terminal.
pts=[basePts c Tflange(1:3,4) T(1:3,4)];
end

function [T,pts,frames]=fkBase(tipo,q,l,cfg)
[~,pontos,T01,T12,~,T]=fk_cadeia_aberta(tipo,q,l,[],cfg);
pts=pontos(:,1:4);
if nargout>2
    frames=cat(3,T01,T01*T12,T);
end
end

function R=wristRotation(tipo,q,sequencia)
q=q(:);Rx=@(a)[1 0 0;0 cos(a) -sin(a);0 sin(a) cos(a)];Ry=@(a)[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];Rz=@(a)[cos(a) -sin(a) 0;sin(a) cos(a) 0;0 0 1];
R=eye(3);
for i=1:numel(q)
    switch sequencia(i)
        case 'X'
            Ri=Rx(q(i));
        case 'Y'
            Ri=Ry(q(i));
        otherwise
            Ri=Rz(q(i));
    end
    R=R*Ri;
end
% SCARA (livro, Fig. E.2.31): garra vertical para baixo depois do giro em z.
if strcmp(char(tipo),'SCARA RRP'),R=R*Trajetorias.garraSCARA();end
end

function J=jacobianoTotal(tipo,q,l,dTerminal,lPulso,sequencia,cfg)
% CAP. 3, secao 3.10: J e a derivada da pose em relacao as juntas.
% Forma GEOMETRICA exata em {0}, para twist [v;omega], nao taxas Euler:
% R: Jv=a_i cross (p_TCP-o_i), Jw=a_i; P: Jv=a_i, Jw=0.
% Os eixos/origens vem dos mesmos frames da FK, incluindo offsets.
n=numel(q);J=zeros(6,n);[T,~]=fkTotal(tipo,q,l,dTerminal,lPulso,sequencia,cfg);
[Tb,~,F]=fkBase(tipo,q(1:3),l,cfg);p=T(1:3,4);
x=[1;0;0];y=[0;1;0];z=[0;0;1];o=zeros(3,3);
switch char(tipo)
    case 'Cartesiano PPP'
        eixos=eye(3);rotativas=[false false false];
    case 'Cilindrico RPP'
        eixos=[z z F(1:3,1:3,2)*x];rotativas=[true false false];
    case 'Esferico RRP'
        eixos=[z F(1:3,1:3,1)*y F(1:3,1:3,2)*x];rotativas=[true true false];
        o(:,2)=F(1:3,4,1);
    case 'SCARA RRP'
        eixos=[z z z];rotativas=[true true false];o(:,2)=F(1:3,4,1);
    case 'Antropomorfico RRR'
        eixos=[z F(1:3,1:3,1)*y F(1:3,1:3,2)*y];rotativas=[true true true];
        o(:,2)=F(1:3,4,1);o(:,3)=F(1:3,4,2);
    otherwise,error('Tipo desconhecido.');
end
for i=1:3
    if rotativas(i),J(:,i)=[cross(eixos(:,i),p-o(:,i));eixos(:,i)];
    else,J(1:3,i)=eixos(:,i);end
end
% Pulso ideal: eixos concorrentes no centro. Cada eixo e transportado
% pelas rotacoes anteriores do pulso, sem diferencas finitas.
Rantes=Tb(1:3,1:3);centro=Tb(1:3,4);
for i=4:n
    switch sequencia(i-3)
        case 'X',local=x;
        case 'Y',local=y;
        case 'Z',local=z;
        otherwise,error('Eixo de pulso invalido.');
    end
    eixo=Rantes*local;J(:,i)=[cross(eixo,p-centro);eixo];
    Rantes=Rantes*wristRotation(tipo,q(i),sequencia(i-3));
end
end

function R=rotZYX(e)
e=e(:);Rx=[1 0 0;0 cos(e(1)) -sin(e(1));0 sin(e(1)) cos(e(1))];Ry=[cos(e(2)) 0 sin(e(2));0 1 0;-sin(e(2)) 0 cos(e(2))];Rz=[cos(e(3)) -sin(e(3)) 0;sin(e(3)) cos(e(3)) 0;0 0 1];R=Rz*Ry*Rx;
end
function T=translacao(v),T=[eye(3) v(:);0 0 0 1];end
function valor=campoOu(s,nome,padrao)
if isfield(s,nome),valor=s.(nome);else,valor=padrao;end
valor=valor(:);
end
function v=veeAntissimetrica(M)
% Vetor de [v]x, usando a parte antissimetrica para filtrar arredondamento.
M=(M-M.')/2;v=[M(3,2);M(1,3);M(2,1)];
end
function a=anguloRotacao(R)
% atan2 evita os picos artificiais de acos(trace) para rotacoes quase iguais.
vetor=[R(3,2)-R(2,3);R(1,3)-R(3,1);R(2,1)-R(1,2)]/2;
a=atan2(norm(vetor),max(-1,min(1,(trace(R)-1)/2)));
end
function D=derivada(Y,t)
D=zeros(size(Y));N=numel(t);D(:,1)=(Y(:,2)-Y(:,1))/(t(2)-t(1));D(:,N)=(Y(:,N)-Y(:,N-1))/(t(N)-t(N-1));for k=2:N-1,D(:,k)=(Y(:,k+1)-Y(:,k-1))/(t(k+1)-t(k-1));end
end

function mascara=juntasRotativasBase(tipo)
switch char(tipo)
    case 'Cartesiano PPP',mascara=false(3,1);
    case 'Cilindrico RPP',mascara=[true;false;false];
    case {'Esferico RRP','SCARA RRP'},mascara=[true;true;false];
    otherwise,mascara=true(3,1);
end
end

function [q,ok]=selecionarContinua(candidatos,q0,qmin,qmax,rotativas)
% Compara deslocamentos fisicos, nao distancias modulo 2*pi. Ajusta por
% voltas equivalentes somente quando a representacao cabe nos limites.
q0=q0(:);qmin=qmin(:);qmax=qmax(:);melhor=inf;
q=min(max(q0,qmin),qmax);ok=false;
for k=1:size(candidatos,2)
    c=candidatos(:,k);
    for j=find(rotativas(:)).'
        nMin=ceil((qmin(j)-c(j)-1e-10)/(2*pi));
        nMax=floor((qmax(j)-c(j)+1e-10)/(2*pi));
        if nMin>nMax,c(j)=NaN;continue,end
        volta=min(nMax,max(nMin,round((q0(j)-c(j))/(2*pi))));
        c(j)=c(j)+2*pi*volta;
    end
    if any(~isfinite(c)) || any(c<qmin-1e-10) || any(c>qmax+1e-10),continue,end
    distancia=sum((c-q0).^2);
    if distancia<melhor
        melhor=distancia;q=min(max(c,qmin),qmax);ok=true;
    end
end
end

function [q,ok]=pulsoSingular(R,q0,qmin,qmax,sequencia)
% Relatorio (PDF), secao 3.1: com sin q5=0 os eixos externos se alinham.
% X-Y-X e Z-Y-Z: em b=0 so a+c e observavel; em b=pi, so a-c.
% Z-Y-X: em b=-pi/2 so a+c; em b=+pi/2 so a-c. Distribui a rotacao
% entre os eixos externos com o menor deslocamento, sem busca livre.
switch sequencia
    case 'XYX'
        sinal=1;b=0;if R(1,1)<0,sinal=-1;b=pi;end
        angulo=atan2(R(3,2),R(2,2));
    case 'ZYZ'
        sinal=1;b=0;if R(3,3)<0,sinal=-1;b=pi;end
        angulo=atan2(-R(1,2),R(2,2));
    otherwise
        sinal=1;b=-pi/2;if R(3,1)<0,sinal=-1;b=pi/2;end
        angulo=atan2(-R(1,2),R(2,2));
end
if sinal==1
    minimo=qmin(1)+qmin(3);maximo=qmax(1)+qmax(3);
else
    minimo=qmin(1)-qmax(3);maximo=qmax(1)-qmin(3);
end
nMin=ceil((minimo-angulo-1e-10)/(2*pi));nMax=floor((maximo-angulo+1e-10)/(2*pi));
q=q0;ok=false;if nMin>nMax,return,end
n0=min(nMax,max(nMin,round((q0(1)+sinal*q0(3)-angulo)/(2*pi))));
voltas=unique(min(nMax,max(nMin,[n0-1 n0 n0+1])));candidatos=[];
for n=voltas
    soma=angulo+2*pi*n;
    if sinal==1
        lo=max(qmin(1),soma-qmax(3));hi=min(qmax(1),soma-qmin(3));
    else
        lo=max(qmin(1),soma+qmin(3));hi=min(qmax(1),soma+qmax(3));
    end
    if lo>hi+1e-10,continue,end
    a=min(hi,max(lo,(q0(1)+soma-sinal*q0(3))/2));c=sinal*(soma-a);
    candidatos=[candidatos [a;b;c]]; %#ok<AGROW>
end
[q,ok]=selecionarContinua(candidatos,q0,qmin,qmax,true(3,1));
if ok,ok=anguloRotacao(wristRotation('',q,sequencia)'*R)<1e-7;end
end

function R=interpolarRotacao(Ri,Rf,s)
R=interpolar_orientacao(Ri,Rf,s);
end

function [Omega,Alpha]=movimentoAngularBraco(tipo,Q,DQ,DDQ)
% Base {0} e tres elos, expressos em {0}. As translacoes/offsets nao
% alteram os eixos de rotacao. As juntas do pulso nao giram os elos do braco.
N=size(Q,2);Omega=zeros(3,4,N);Alpha=Omega;
rotativas=juntasRotativasBase(tipo);
for k=1:N
    eixoY=[-sin(Q(1,k));cos(Q(1,k));0];
    eixos=[[0;0;1],eixoY,eixoY];
    if strcmp(char(tipo),'SCARA RRP'),eixos(:,2)=[0;0;1];end
    w=zeros(3,1);a=w;
    for j=1:3
        if rotativas(j)
            eixo=eixos(:,j);
            a=a+eixo*DDQ(j,k)+cross(w,eixo)*DQ(j,k);
            w=w+eixo*DQ(j,k);
        end
        Omega(:,j+1,k)=w;Alpha(:,j+1,k)=a;
    end
end
end

function sim=ramoImposto(cfg)
sim=~strcmp(cfg.ombro,'automatico') || ~strcmp(cfg.cotovelo,'automatico');
end

function sim=ramoCompativel(q,p,cfg)
% Com offsets, os nomes de ramo seguem a convencao nominal do RRR. Nos
% casos A/B/C o cotovelo e o sinal de beta=q3+delta (secao 3.7).
r=cos(q(1))*p(1)+sin(q(1))*p(2);delta=0;
if GeometriaWorkspace.excentricidade_padrao_rrr(cfg)
    e2=campoOu(cfg,'e2',zeros(3,1));delta=atan2(e2(3),cfg.l(2));
end
c=sin(q(3)+delta);
sim=(strcmp(cfg.ombro,'automatico') || ...
    (strcmp(cfg.ombro,'direito') && r>=-1e-8) || (strcmp(cfg.ombro,'esquerdo') && r<=1e-8)) && ...
    (strcmp(cfg.cotovelo,'automatico') || ...
    (strcmp(cfg.cotovelo,'acima') && c>=-1e-8) || (strcmp(cfg.cotovelo,'abaixo') && c<=1e-8));
end

function S=sementesRamoNominal(p,l,cfg)
r=hypot(p(1),p(2));u=l(1)-p(3);co=(r^2+u^2-l(2)^2-l(3)^2)/(2*l(2)*l(3));
co=max(-1,min(1,co));S=zeros(3,0);
for o=[1 -1]
    if ~strcmp(cfg.ombro,'automatico') && ((o==1 && ~strcmp(cfg.ombro,'direito')) || (o==-1 && ~strcmp(cfg.ombro,'esquerdo'))),continue,end
    q1=atan2(p(2),p(1));if o==-1,q1=q1+pi;end
    for c=[1 -1]
        if ~strcmp(cfg.cotovelo,'automatico') && ((c==1 && ~strcmp(cfg.cotovelo,'acima')) || (c==-1 && ~strcmp(cfg.cotovelo,'abaixo'))),continue,end
        q3=c*acos(co);q2=atan2(u,o*r)-atan2(l(3)*sin(q3),l(2)+l(3)*cos(q3));
        S(:,end+1)=atan2(sin([q1;q2;q3]),cos([q1;q2;q3])); %#ok<AGROW>
    end
end
end
