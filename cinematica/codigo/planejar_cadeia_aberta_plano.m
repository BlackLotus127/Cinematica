function out=planejar_cadeia_aberta_plano(cfg)
% PAPEL DESTE ARQUIVO: Planeja PPP, cilindrico, esferico e SCARA de 3 GL.
% SE O PROFESSOR PERGUNTAR: Direta por transformacoes; inversa cartesiana/polar/esferica e lei
% dos cossenos. Localize matrizesModelo, ikModelo e refinarTCP.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% TEORIA (materiais da disciplina, Cap. 2: analise de posicao):
% Coordenadas homogeneas e composicao de movimentos rigidos em cadeia aberta.
% PPP: tres translacoes ortogonais; RPP: coordenadas cilindricas;
% RRP esferico: coordenadas esfericas com Ry positivo levando x para -z;
% SCARA: mecanismo planar 2R e deslocamento vertical P.
% Direta em matrizesModelo; inversa geometrica em ikModelo, com ramos e
% refinamento DLS em resolverModelo/refinarTCP para incluir o offset do TCP.
% Cap. 3: J=d(p_TCP)/dq liga velocidades articulares/cartesianas.
% Cap. 5: o perfil temporal parametriza o caminho, nao altera a geometria.
% Sao transformacoes elementares explicitas, nao uma tabela DH automatica.
% Guia de apresentacao: docs/GUIA_APRESENTACAO.md.
% PLANEJAR_CADEIA_ABERTA_PLANO - planejador comum para PPP, RPP, RRP e SCARA.
% Mantem o contrato de saida do planejador do RRR: plano {F}, base {0},
% celula {W}, trajetoria, cinematica, Jacobianos e dados para os graficos.

if ~isfield(cfg,'superficie'),cfg.superficie=struct;end
tipo=char(cfg.tipo);l=cfg.l(:);m=cfg.m(:);e=cfg.eTCP(:);
if numel(l)~=3||numel(m)~=3||numel(e)~=3,error('l, massas e eTCP devem possuir tres componentes.');end
if ~ismember(tipo,{'Cartesiano PPP','Cilindrico RPP','Esferico RRP','SCARA RRP'})
    error('O planejador generico nao atende o tipo "%s".',tipo);
end
if ~isfield(cfg,'cF') || isempty(cfg.cF),cfg.cF=(cfg.piF(:)+cfg.pfF(:))/2;end
if ~isfield(cfg,'pontosF'),cfg.pontosF=[];end
cfg.cF=cfg.cF(:);
if ~isfield(cfg,'maxPassoAngular'),cfg.maxPassoAngular=pi/4;end
validateattributes(cfg.maxPassoAngular,{'numeric'},{'real','finite','scalar','positive'});
validar_entradas_cinematicas(cfg);
if ~startsWith(char(cfg.caminho),'superficie_') && norm(cfg.pfF-cfg.piF)<1e-12 && ~ismember(lower(char(cfg.caminho)),{'circunferencia','circulo','elipse','triangulo','quadrado','hexagono','polilinha','curva_interpolada','polilinha_com_paradas'}),error('Pi e Pf devem ser pontos diferentes.');end
if ~startsWith(char(cfg.caminho),'superficie_') && (abs(cfg.piF(3))>1e-10||abs(cfg.pfF(3))>1e-10||abs(cfg.cF(3))>1e-10),error('Pi, Pf e C devem ter z_F=0 para permanecer no plano {F}.');end
if ismember(lower(char(cfg.caminho)),{'parabola','reta_parabola_reta','rpr'}) && (norm(cfg.cF-cfg.piF)<1e-12 || norm(cfg.cF-cfg.pfF)<1e-12)
    error('Para parabola ou reta-parabola-reta, C deve ser diferente de Pi e de Pf.');
end
if ismember(lower(char(cfg.caminho)),{'polilinha','curva_interpolada','polilinha_com_paradas'}) && (size(cfg.pontosF,1)~=3 || size(cfg.pontosF,2)<2 || any(abs(cfg.pontosF(3,:))>1e-10))
    error('pontosF do caminho por pontos deve ser 3xN, N >= 2, com z_F=0.');
end
N=round(cfg.intervalos)+1;t=linspace(0,cfg.tempo,N);

% Referencial do plano. x_F e projetado para garantir ortogonalidade com z_F.
zF=cfg.plano.normal(:);zF=zF/norm(zF);xF=cfg.plano.x(:);xF=xF-zF*(zF.'*xF);
if norm(xF)<1e-10,error('x_F nao pode ser paralelo a normal do plano.');end
xF=xF/norm(xF);yF=cross(zF,xF);R0F=[xF yF zF];T0F=[R0F cfg.plano.origem(:);0 0 0 1];
RW0=rotZYX(cfg.mundo.eulerBaseZYX(:));TW0=[RW0 cfg.mundo.origemBase(:);0 0 0 1];

S=zeros(1,N);SD=S;SDD=S;JERK=S;PF=zeros(3,N);P0=PF;V0=PF;A0=PF;
NormaisF=zeros(3,N);
for k=1:N
    [S(k),SD(k),SDD(k),JERK(k)]=perfilTemporal(char(cfg.perfil),t(k),cfg.tempo);
    [pF,psF,pssF,nF]=caminho_plano(cfg.caminho,cfg.piF,cfg.pfF,cfg.cF,S(k),cfg.pontosF,cfg.superficie);PF(:,k)=pF;NormaisF(:,k)=nF;
    P0(:,k)=R0F*PF(:,k)+cfg.plano.origem(:);
    V0(:,k)=R0F*(psF*SD(k));A0(:,k)=R0F*(pssF*SD(k)^2+psF*SDD(k));
end

Q=zeros(3,N);DQ=Q;DDQ=Q;Preal=zeros(3,N);Rreal=zeros(3,3,N);
T01Hist=zeros(4,4,N);T12Hist=T01Hist;T23Hist=T01Hist;T03Hist=T01Hist;TTCPHist=T01Hist;
JL=zeros(3,3,N);JA=zeros(3,3,N);condJ=zeros(1,N);sigmaMin=zeros(1,N);detJ=zeros(1,N);
status=repmat("ok",1,N);qAnterior=min(max(cfg.qInicial(:),cfg.qmin(:)),cfg.qmax(:));
rejeitada=false(1,N);passos=zeros(1,N);descontinuos=false(1,N);
rotativas=[false;false;false];
if strcmp(tipo,'Cilindrico RPP'),rotativas(1)=true;elseif ~strcmp(tipo,'Cartesiano PPP'),rotativas(1:2)=true;end
for k=1:N
    [q,ok]=resolverModelo(tipo,P0(:,k),l,e,qAnterior,cfg,rotativas);
    if ~ok
        status(k)="IK sem solucao nos limites ou sem convergencia";q=qAnterior;rejeitada(k)=true;
    end
    if k>1 && any(rotativas)
        passos(k)=max(abs(q(rotativas)-qAnterior(rotativas)));
        if passos(k)>cfg.maxPassoAngular
            status(k)="passo articular excessivo; refine amostras ou revise limites";
            q=qAnterior;rejeitada(k)=true;descontinuos(k)=true;
        end
    end
    qAnterior=q;
    Q(:,k)=q;[T01,T12,T23]=matrizesModelo(tipo,q,l);T03=T01*T12*T23;TTCP=T03*translacao(e);
    J=jacTCP(tipo,q,l,e);Jang=jacAngular(tipo,q);
    T01Hist(:,:,k)=T01;T12Hist(:,:,k)=T12;T23Hist(:,:,k)=T23;T03Hist(:,:,k)=T03;TTCPHist(:,:,k)=TTCP;
    Preal(:,k)=TTCP(1:3,4);Rreal(:,:,k)=TTCP(1:3,1:3);JL(:,:,k)=J;JA(:,:,k)=Jang;
    svals=svd(J);sigmaMin(k)=min(svals);condJ(k)=cond(J);detJ(k)=det(J);
    lam=0;
    if sigmaMin(k)<cfg.limiarSingular||~isfinite(condJ(k))
        lam=.02;
        if status(k)=="ok",status(k)="proximo de singularidade (DLS)";end
    end
    if ~rejeitada(k),DQ(:,k)=J'*((J*J'+lam^2*eye(3))\V0(:,k));end
end

Vreal=zeros(3,N);Wreal=Vreal;PFrames=zeros(3,5,N);WFrames=zeros(3,5,N);JAFrames=zeros(3,3,5,N);JLFrames=zeros(3,3,5,N);
Pcm=zeros(3,4,N);PFramesW=PFrames;PcmW=Pcm;
for k=1:N
    Vreal(:,k)=JL(:,:,k)*DQ(:,k);Wreal(:,k)=JA(:,:,k)*DQ(:,k);
    T01=T01Hist(:,:,k);T02=T01*T12Hist(:,:,k);T03=T03Hist(:,:,k);TT=TTCPHist(:,:,k);
    PFrames(:,:,k)=[[0;0;0],T01(1:3,4),T02(1:3,4),T03(1:3,4),TT(1:3,4)];
    PFramesW(:,:,k)=RW0*PFrames(:,:,k)+cfg.mundo.origemBase(:);
    Pcm(:,1,k)=(PFrames(:,1,k)+PFrames(:,2,k))/2;
    Pcm(:,2,k)=(PFrames(:,2,k)+PFrames(:,3,k))/2;
    Pcm(:,3,k)=(PFrames(:,3,k)+PFrames(:,5,k))/2;
    % O quarto ponto e o CM total; ele e a media ponderada somente dos
    % tres CM dos elos (colunas 1, 2 e 3), pelas tres massas informadas.
    Pcm(:,4,k)=Pcm(:,1:3,k)*m/sum(m);
    PcmW(:,:,k)=RW0*Pcm(:,:,k)+cfg.mundo.origemBase(:);
    for r=1:5
        JLFrames(:,:,r,k)=jacLinearFrame(tipo,Q(:,k),l,e,r);
        JAFrames(:,:,r,k)=jacAngularFrame(tipo,Q(:,k),r);
        WFrames(:,r,k)=JAFrames(:,:,r,k)*DQ(:,k);
    end
end
VFramesW=derivada(PFramesW,t);AFramesW=derivada(VFramesW,t);
WFramesW=reshape(RW0,3,3)*reshape(WFrames,3,5*N);WFramesW=reshape(WFramesW,3,5,N);
AlphaFramesW=derivada(WFramesW,t);Areal=zeros(3,N);Aangular=Areal;
eulerReal=zeros(3,N);erroOrientacao=zeros(1,N);
for k=1:N
    eulerReal(:,k)=eulerZYX(Rreal(:,:,k));Re=R0F.'*Rreal(:,:,k);
    erroOrientacao(k)=acos(max(-1,min(1,(trace(Re)-1)/2)));
end
PWd=RW0*P0+cfg.mundo.origemBase(:);PWr=RW0*Preal+cfg.mundo.origemBase(:);
dentroSala=all(PWd>=cfg.mundo.min(:)&PWd<=cfg.mundo.max(:),1);
for k=find(~dentroSala)
    if status(k)=="ok" || status(k)=="proximo de singularidade (DLS)"
        status(k)="fora da celula W";
    end
end
indicesInvalidos=find(status~="ok"&status~="proximo de singularidade (DLS)");
JdotL=derivada(JL,t);JdotA=derivada(JA,t);
% Aceleracao articular: J*ddq + Jdot*dq = a_desejada. O termo Jdot
% impede que o grafico de ddq ignore a variacao geometrica do braco.
for k=1:N
    lam=0;if sigmaMin(k)<cfg.limiarSingular||~isfinite(condJ(k)),lam=.02;end
    if ~rejeitada(k),DDQ(:,k)=JL(:,:,k)'*((JL(:,:,k)*JL(:,:,k)'+lam^2*eye(3))\(A0(:,k)-JdotL(:,:,k)*DQ(:,k)));end
    Areal(:,k)=JL(:,:,k)*DDQ(:,k)+JdotL(:,:,k)*DQ(:,k);
    Aangular(:,k)=JA(:,:,k)*DDQ(:,k)+JdotA(:,:,k)*DQ(:,k);
end

if any(rejeitada),VFramesW(:,:,rejeitada)=0;AFramesW(:,:,rejeitada)=0;AlphaFramesW(:,:,rejeitada)=0;end
out=struct('cfg',cfg,'t',t,'T0F',T0F,'R0F',R0F,'TW0',TW0,'RW0',RW0,'TWF',TW0*T0F,...
    'pF',PF,'P_desejada',P0,'v_desejada',V0,'a_desejada',A0,'s',S,'sd',SD,'sdd',SDD,'jerk',JERK,...
    'P_TCP',Preal,'P_desejada_W',PWd,'P_TCP_W',PWr,'q',Q,'dq',DQ,'ddq',DDQ,'JL',JL,'JA',JA,...
    'detJ',detJ,'condJ',condJ,'sigmaMin',sigmaMin,'v_linear',Vreal,'omega',Wreal,'a_linear',Areal,'alpha',Aangular,...
    'JdotL',JdotL,'JdotA',JdotA,'P_frames_W',PFramesW,'v_frames_W',VFramesW,'a_frames_W',AFramesW,...
    'omega_frames_W',WFramesW,'alpha_frames_W',AlphaFramesW,'P_cm',Pcm,'P_cm_W',PcmW,...
    'nomes_cm',{{'CM elo 1','CM elo 2','CM elo 3','CM total'}},'JL_frames',JLFrames,'JA_frames',JAFrames,...
    'nomes_frames',{{'Base {0}','Ponto {1} / fim elo 1','Ponto {2} / fim elo 2','Ponto {3} / fim elo 3','Ponto terminal (TCP)'}},...
    'R_TCP',Rreal,'euler_ZYX',eulerReal,'euler_desejado_ZYX',repmat(eulerZYX(R0F),1,N),...
    'erro_posicao',sqrt(sum((Preal-P0).^2,1)),'erro_orientacao_rad',erroOrientacao,'T01',T01Hist,'T12',T12Hist,'T23',T23Hist,'T03',T03Hist,'TTCP',TTCPHist,...
    'status',status,'indices_singulares',find(sigmaMin<cfg.limiarSingular),'indices_invalidos',indicesInvalidos);
out.nomes_cm={'CM elo 1','CM elo 2','CM elo 3','CM total'};
out.nomes_frames={'Base {0}','Ponto {1} / fim elo 1','Ponto {2} / fim elo 2','Ponto {3} / fim elo 3','Ponto terminal (TCP)'};
out.dentro_sala=dentroSala;out.indices_fora_sala=find(~dentroSala);out.detJ_nominal='det(J_L) calculado numericamente';
out.metodo_jacobiano='Geometrico exato em {0}; Cap. 3, secao 3.10.';
out.metodo_derivadas='Estimativas diferenciais por Jacobiano, com DLS perto de singularidade; nao integracao de controlador dinamico.';
out.indices_descontinuos=find(descontinuos);out.passo_angular_proposto=passos;
out.normal_superficie_F=NormaisF;out.normal_superficie_0=R0F*NormaisF;
out.normal_superficie_W=RW0*out.normal_superficie_0;
end

function [s,sd,sdd,j]=perfilTemporal(nome,t,T)
% CAP. 5: percurso versus trajetoria (5.2); polinomios de terceira/quinta
% ordem e segmentos lineares com parabolas (5.5.2-5.5.3 para os dois ultimos).
% Aqui o perfil e aplicado ao avanco s do caminho, nao diretamente a cada
% junta: v=p_s*sd; a=p_ss*sd^2+p_s*sdd. A IK fornece q ao longo do caminho.
% O polinomio de setima ordem e uma extensao por condicoes de fronteira
% com jerk nulo; nao e apresentado como formula copiada do capitulo.
u=min(1,max(0,t/T));
switch lower(nome)
    case 'cubica',s=3*u^2-2*u^3;sd=(6*u-6*u^2)/T;sdd=(6-12*u)/T^2;j=-12/T^3;
    case 'setima',s=35*u^4-84*u^5+70*u^6-20*u^7;sd=(140*u^3-420*u^4+420*u^5-140*u^6)/T;sdd=(420*u^2-1680*u^3+2100*u^4-840*u^5)/T^2;j=(840*u-5040*u^2+8400*u^3-4200*u^4)/T^3;
    case 'reta_parabola_reta'
        % Perfil LSPB: aceleracao constante nas rampas e velocidade
        % constante no trecho central. O jerk e impulsivo nas transicoes;
        % exibimos zero entre elas e a interface as marca visualmente.
        tb=T/4;a=1/(tb*(T-tb));
        if t<=tb,s=.5*a*t^2;sd=a*t;sdd=a;
        elseif t<=T-tb,s=.5*a*tb^2+a*tb*(t-tb);sd=a*tb;sdd=0;
        else
            tt=T-t;
            s=1-.5*a*tt^2;
            sd=a*tt;
            sdd=-a;
        end
        j=0;
    otherwise,s=10*u^3-15*u^4+6*u^5;sd=(30*u^2-60*u^3+30*u^4)/T;sdd=(60*u-180*u^2+120*u^3)/T^2;j=(60-360*u+360*u^2)/T^3;
end
end
function [q,ok]=resolverModelo(tipo,p,l,e,anterior,cfg,rotativas)
semente=ikModelo(tipo,p,l,anterior);sementes=semente;
if norm(e)>1e-14,sementes=[sementes anterior];end
if strcmp(tipo,'SCARA RRP')
    q2=-semente(2);q1=atan2(p(2),p(1))-atan2(l(3)*sin(q2),l(2)+l(3)*cos(q2));
    sementes(:,end+1)=[q1;q2;semente(3)];
elseif strcmp(tipo,'Cilindrico RPP')
    sementes(:,end+1)=[semente(1)+pi;semente(2);-semente(3)];
elseif strcmp(tipo,'Esferico RRP')
    sementes(:,end+1)=[semente(1)+pi;atan2(l(1)-p(3),-hypot(p(1),p(2)));semente(3)];
end
q=anterior;ok=false;melhor=inf;
for i=1:size(sementes,2)
    [c,convergiu]=refinarTCP(tipo,sementes(:,i),l,e,p);
    if ~convergiu || any(~isfinite(c)),continue,end
    for j=find(rotativas).'
        a=ceil((cfg.qmin(j)-c(j)-1e-9)/(2*pi));b=floor((cfg.qmax(j)-c(j)+1e-9)/(2*pi));
        if a>b,c(j)=NaN;continue,end
        c(j)=c(j)+2*pi*min(b,max(a,round((anterior(j)-c(j))/(2*pi))));
    end
    if any(~isfinite(c)) || any(c<cfg.qmin(:)-1e-8) || any(c>cfg.qmax(:)+1e-8),continue,end
    c=min(max(c,cfg.qmin(:)),cfg.qmax(:));
    if norm(tcpModelo(tipo,c,l,e)-p)>1e-8,continue,end
    custo=norm(c-anterior);
    if custo<melhor-1e-12,q=c;ok=true;melhor=custo;end
end
end
function q=ikModelo(tipo,p,l,qAnterior)
% TEORIA - inversa nominal (Cap. 2). PPP: q=p. Cilindrico:
% q1=atan2(y,x), q2=z-l0, q3=hypot(x,y). Esferico:
% q2=atan2(l0-z,hypot(x,y)), q3=norm([x;y;l0-z])-a.
% SCARA: lei dos cossenos no triangulo de lados a,b e hypot(x,y);
% q2=+/-acos(c), q1=atan2(y,x)-atan2(b*sin(q2),a+b*cos(q2)).
% Esta funcao gera uma semente nominal; resolverModelo testa o outro ramo,
% limites, continuidade e residuo da direta. O clamp de c nao aprova alcance.
x=p(1);y=p(2);z=p(3);r=hypot(x,y);
switch tipo
    case 'Cartesiano PPP',q=p;
    case 'Cilindrico RPP',q=[atan2(y,x);z-l(1);r];
    case 'Esferico RRP',q=[atan2(y,x);atan2(l(1)-z,r);hypot(r,l(1)-z)-l(2)];
    case 'SCARA RRP'
        c=(x^2+y^2-l(2)^2-l(3)^2)/(2*l(2)*l(3));c=min(1,max(-1,c));q2=atan2(sqrt(max(0,1-c^2)),c);
        q=[atan2(y,x)-atan2(l(3)*sin(q2),l(2)+l(3)*cos(q2));q2;z-l(1)];
    otherwise,q=qAnterior;
end
if r<1e-10 && ismember(tipo,{'Cilindrico RPP','Esferico RRP'}),q(1)=qAnterior(1);end
end
function [q,ok]=refinarTCP(tipo,q,l,e,p)
% TEORIA - cinematica diferencial (Cap. 3) aplicada a IK numerica:
% erro=p_d-p(q); delta_q=J'*(J*J'+lambda^2*I)^(-1)*erro.
% DLS (minimos quadrados amortecidos) regulariza o passo perto de
% singularidades; e escolha numerica, nao prova de alcance/convergencia.
ok=false;
for it=1:80
    erro=p-tcpModelo(tipo,q,l,e);
    if norm(erro)<1e-8
        ok=true;
        return
    end
    J=jacTCP(tipo,q,l,e);
    dq=J'*((J*J'+.02^2*eye(3))\erro);
    if norm(dq)>.25
        dq=dq*.25/norm(dq);
    end
    q=q+dq;
end
end
function p=tcpModelo(tipo,q,l,e)
[a,b,c]=matrizesModelo(tipo,q,l);
T=a*b*c*translacao(e);
p=T(1:3,4);
end
function J=jacTCP(tipo,q,l,e)
% Cap. 3, secao 3.10: derivada geometrica exata da posicao do TCP.
% Para R, eixo cross (p_TCP-origem); para P, apenas o eixo unitario.
[T1,T12,~]=matrizesModelo(tipo,q,l);T2=T1*T12;p=tcpModelo(tipo,q,l,e);
z=[0;0;1];y=[0;1;0];x=[1;0;0];
switch char(tipo)
    case 'Cartesiano PPP',J=eye(3);
    case 'Cilindrico RPP',J=[cross(z,p),z,T2(1:3,1:3)*x];
    case 'Esferico RRP'
        eixo=T1(1:3,1:3)*y;
        J=[cross(z,p),cross(eixo,p-T1(1:3,4)),T2(1:3,1:3)*x];
    case 'SCARA RRP',J=[cross(z,p),cross(z,p-T1(1:3,4)),z];
    otherwise,error('Tipo desconhecido.');
end
end
function J=jacAngular(tipo,q)
z=[0;0;1];
switch tipo
    case 'Cartesiano PPP'
        J=zeros(3);
    case 'Cilindrico RPP'
        J=[z zeros(3,2)];
    case 'Esferico RRP'
        J=[z [-sin(q(1));cos(q(1));0] zeros(3,1)];
    case 'SCARA RRP'
        J=[z z zeros(3,1)];
end
end
function J=jacLinearFrame(tipo,q,l,e,indice)
% Cada origem tem seu proprio Jacobiano; a base fixa tem Jacobiano nulo.
J=zeros(3,3);if indice==1,return,end
h=1e-6;
for j=1:3
    qp=q;qm=q;qp(j)=qp(j)+h;qm(j)=qm(j)-h;
    [~,Pp]=fk_cadeia_aberta(tipo,qp,l,e);[~,Pm]=fk_cadeia_aberta(tipo,qm,l,e);
    J(:,j)=(Pp(:,indice)-Pm(:,indice))/(2*h);
end
end
function J=jacAngularFrame(tipo,q,indice)
% Jacobiano angular da origem de cada elo/TCP. Uma junta so atua nos
% referenciais posteriores a ela; juntas prismatica nao contribuem.
z=[0;0;1];J=zeros(3);
switch tipo
    case 'Cilindrico RPP'
        if indice>=2,J(:,1)=z;end
    case 'Esferico RRP'
        if indice>=2,J(:,1)=z;end
        if indice>=3,J(:,2)=[-sin(q(1));cos(q(1));0];end
    case 'SCARA RRP'
        if indice>=2,J(:,1)=z;end
        if indice>=3,J(:,2)=z;end
end
end
function [T01,T12,T23]=matrizesModelo(tipo,q,l)
% TEORIA - direta por produto de transformacoes (Cap. 2).
% T03=T01*T12*T23; translacoes sao expressas no referencial local vigente.
% PPP: Tx Ty Tz; cilindrico: Rz Tz Tx; esferico: Rz Tz Ry Tx;
% SCARA: Rz Tz Tx Rz Tx Tz. TCP acrescenta translacao local eTCP.
% l=[altura;a;b] no SCARA; no esferico l(2) e a extensao radial fixa.
Rz=@(a)[cos(a) -sin(a) 0 0;sin(a) cos(a) 0 0;0 0 1 0;0 0 0 1];Ry=@(a)[cos(a) 0 sin(a) 0;0 1 0 0;-sin(a) 0 cos(a) 0;0 0 0 1];
Dx=@(d)[1 0 0 d;0 1 0 0;0 0 1 0;0 0 0 1];Dy=@(d)[1 0 0 0;0 1 0 d;0 0 1 0;0 0 0 1];Dz=@(d)[1 0 0 0;0 1 0 0;0 0 1 d;0 0 0 1];
switch tipo
    case 'Cartesiano PPP',T01=Dx(q(1));T12=Dy(q(2));T23=Dz(q(3));
    case 'Cilindrico RPP',T01=Rz(q(1))*Dz(l(1));T12=Dz(q(2));T23=Dx(q(3));
    case 'Esferico RRP',T01=Rz(q(1))*Dz(l(1));T12=Ry(q(2))*Dx(l(2));T23=Dx(q(3));
    % l=[l0 l1 l2]: l0 e a altura fixa da base; l1/l2 sao os elos
    % horizontais. Assim a FK coincide com q3=z-l0 usado pela IK.
    case 'SCARA RRP',T01=Rz(q(1))*Dz(l(1))*Dx(l(2));T12=Rz(q(2))*Dx(l(3));T23=Dz(q(3));
end
end
function T=translacao(v),T=eye(4);T(1:3,4)=v(:);end
function R=rotZYX(e)
% Convencao unica do simulador: Euler ZYX informado como
% [phi theta psi] = [roll pitch yaw]. Portanto,
% R = Rz(psi)*Ry(theta)*Rx(phi), igual ao planejador RRR.
e=e(:);phi=e(1);theta=e(2);psi=e(3);
Rz=[cos(psi) -sin(psi) 0;sin(psi) cos(psi) 0;0 0 1];
Ry=[cos(theta) 0 sin(theta);0 1 0;-sin(theta) 0 cos(theta)];
Rx=[1 0 0;0 cos(phi) -sin(phi);0 sin(phi) cos(phi)];
R=Rz*Ry*Rx;
end
function e=eulerZYX(R),e=[atan2(R(3,2),R(3,3));atan2(-R(3,1),hypot(R(1,1),R(2,1)));atan2(R(2,1),R(1,1))];end
function D=derivada(Y,t)
D=zeros(size(Y));N=numel(t);
if ismatrix(Y)
    D(:,1)=(Y(:,2)-Y(:,1))/(t(2)-t(1));D(:,N)=(Y(:,N)-Y(:,N-1))/(t(N)-t(N-1));
    for k=2:N-1,D(:,k)=(Y(:,k+1)-Y(:,k-1))/(t(k+1)-t(k-1));end
else
    D(:,:,1)=(Y(:,:,2)-Y(:,:,1))/(t(2)-t(1));D(:,:,N)=(Y(:,:,N)-Y(:,:,N-1))/(t(N)-t(N-1));
    for k=2:N-1,D(:,:,k)=(Y(:,:,k+1)-Y(:,:,k-1))/(t(k+1)-t(k-1));end
end
end
