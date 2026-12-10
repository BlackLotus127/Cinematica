function verificar_stewart(incluirTesteGrafico)
% PAPEL DESTE ARQUIVO: Verificacao de desenvolvimento: Fechamento de pernas, direta/inversa,
% offsets, normal/tangente e dominio geometrico.
% SE O PROFESSOR PERGUNTAR: Testes verificam casos especificos; passar neles nao certifica todas
% as trajetorias nem colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% VERIFICAR_STEWART - verificacao numerica basica da plataforma 6-UPS.
% Nao abre a interface. Confere geometria, IK, Jacobiano e limites do
% exemplo padrao usado por app_stewart.

% true acrescenta regressao grafica com uma unica janela oculta.
if nargin<1,incluirTesteGrafico=false;end
validateattributes(incluirTesteGrafico,{'logical'},{'scalar'});
[B,P]=geometriaPadrao(.40,.24,deg2rad(20),deg2rad(10));
par=struct('B',B,'P',P,'L0',zeros(6,1));
X=[-.08;-.064;.416;0;0;0];
q=funcoes_stewart('inversa',X,par);
J=funcoes_stewart('jacobiano',X,par);

assert(all(isfinite(q)) && all(q>0),'A IK produziu comprimento de perna invalido.');
assert(isequal(size(J),[6 6]) && all(isfinite(J(:))),'Jacobiano Stewart invalido.');
assert(norm(J(1:3,1:3),'fro')>0,'Jacobiano sem parte linear.');
assert(abs(det(J))>1e-9,'Geometria padrao esta singular na pose inicial.');
[ok,q2,J2]=funcoes_stewart('valido',X,par,.28*ones(6,1),.72*ones(6,1));
assert(ok && norm(q-q2)<1e-12 && norm(J-J2,'fro')<1e-12,...
    'A pose padrao nao respeita os limites ou IK/Jacobiano divergem.');

% A orientacao ZYX deve produzir comprimentos finitos e positivos.
Xrot=[0;0;.464;.08;-.06;.10];
qrot=funcoes_stewart('inversa',Xrot,par);
assert(all(isfinite(qrot)) && all(qrot>0),'Pose orientada gerou perna invalida.');

% Plano horizontal padrão: Pi, Pf e C pertencem ao plano z=0 de {F};
% O_F desloca a trajetória para z=0.416 m no referencial da base.
OF=[0;0;.416]; Pi=[-.08;-.064;0]; Pf=[.096;.08;0]; C=[0;.144;0];
assert(abs(Pi(3))<eps && abs(Pf(3))<eps && abs(C(3))<eps,...
    'Os pontos de planejamento não pertencem ao plano padrão.');
for s=linspace(0,1,31)
    p=OF+(1-s)*Pi+s*Pf;
    Xtraj=[p; s*[.08;-.06;.10]];
    [ok,qtraj,Jtraj]=funcoes_stewart('valido',Xtraj,par,.28*ones(6,1),.72*ones(6,1));
    assert(cond(Jtraj)<1e4,'Reta padrao Stewart aproximou-se excessivamente da singularidade.');
    assert(ok && all(isfinite(qtraj)),...
        'A reta padrão possui uma amostra fora dos limites dos atuadores.');
end
conferirCenaRigida(par);
if incluirTesteGrafico,conferirRedesenhoSemRastro();end
conferirTarefaSuperficie(par);
conferirDominioGeometrico(par);
conferirOrientacaoEspecial();
conferirHistoricoPoses();
conferirCorteWorkspace(par);
conferirRecuperacaoIndependente(par);
conferirCatalogoPlanarStewart(par);
fprintf('[OK] Stewart 6-UPS: IK, Jacobiano, limites, plano e trajetória padrão validados.\n');
end

function conferirCorteWorkspace(par)
% Audita o mesmo corte translacional que a janela de espaco de trabalho
% exibe: orientacao fixa e validacao por limites/condicionamento de J.
% Basta haver poses validas; poses fora dos limites nao fazem parte da nuvem.
xs=linspace(-.22,.22,5);ys=linspace(-.22,.22,5);zs=linspace(.35,.72,5);
nValidas=0;
for ix=1:numel(xs)
    for iy=1:numel(ys)
        for iz=1:numel(zs)
            X=[xs(ix);ys(iy);zs(iz);0;0;0];
            [ok,q,J]=funcoes_stewart('valido',X,par,.28*ones(6,1),.72*ones(6,1));
            assert(all(isfinite(q)) && all(isfinite(J(:))),...
                'Workspace Stewart: IK ou Jacobiano invalido em uma pose amostrada.');
            nValidas=nValidas+ok;
        end
    end
end
assert(nValidas>0,'Workspace Stewart: nenhuma pose valida no corte padrao.');
fprintf('[OK] Espaco de trabalho Stewart: corte translacional e projecoes possuem %d poses validas na malha de auditoria.\n',nValidas);
end

function [B,P]=geometriaPadrao(rb,rp,ab,ap)
[B,P]=funcoes_stewart('geometria',rb,rp,ab,ap);
% Confere o pareamento fisico independentemente da lista de permutacao.
assert(max(abs(sqrt(sum(B.^2,1))-rb))<1e-12);
assert(max(abs(sqrt(sum(P.^2,1))-rp))<1e-12);
delta=atan2(sin(atan2(P(2,:),P(1,:))-atan2(B(2,:),B(1,:))),...
    cos(atan2(P(2,:),P(1,:))-atan2(B(2,:),B(1,:))));
assert(all(delta(1:2:6)<0) && all(delta(2:2:6)>0),...
    'As pernas devem alternar o sentido azimutal na geometria padrao.');
assert(max(abs(abs(delta)-pi/6))<1e-12,...
    'Com ab=20 e ap=10 graus, desvios devem ser +/-30 graus.');
end

function conferirRecuperacaoIndependente(par)
% Recupera a pose a partir das pernas, nunca com a pose alvo como semente.
palpite=[-.077;-.066;.420;.005;-.004;.003];
eTCP=[.012;-.006;.008];
RW=funcoes_stewart('rotacao',.10,-.20,.30);OW=[.20;-.10;.05];
for s=linspace(0,1,151)
    alvo=[-.08+.176*s;-.064+.144*s;.416;.08*s;-.06*s;.10*s];
    R=funcoes_stewart('rotacao',alvo(4),alvo(5),alvo(6));
    plataforma=alvo;plataforma(1:3)=alvo(1:3)-R*eTCP;
    q=funcoes_stewart('inversa',plataforma,par);
    [recuperada,info]=funcoes_stewart('resolver_pose',q,palpite,par,1e-10,.01);
    assert(info.convergiu && info.residuo<=1e-10,'Direta local Stewart nao convergiu.');
    Rdir=funcoes_stewart('rotacao',recuperada(4),recuperada(5),recuperada(6));
    tcpW=RW*(recuperada(1:3)+Rdir*eTCP)+OW;
    assert(norm(tcpW-(RW*alvo(1:3)+OW))<2e-7,...
        'Comparacao Stewart usou centro da plataforma ou referencial errado.');
    assert(norm(Rdir-R,'fro')<2e-6,'Direta recuperou orientacao incorreta.');
    palpite=recuperada;
end
[~,falha]=funcoes_stewart('resolver_pose',-ones(6,1),palpite,par,1e-10,.01,3);
assert(~falha.convergiu && falha.residuo>1e-10,...
    'Passo pequeno ou fim de iteracoes nao podem certificar convergencia.');
fprintf('[OK] Direta Stewart independente: semente anterior, TCP excentrico, base movida e rejeicao sem convergencia.\n');
end

function conferirCatalogoPlanarStewart(par)
catalogo=catalogo_trajetorias();Pi=[.04;0;0];Pf=[0;.03;0];C=[0;0;0];pontos=[Pi [.02;.025;0] Pf];
RF=[cos(.25) 0 sin(.25);0 1 0;-sin(.25) 0 cos(.25)];OF=[0;0;.416];e=[.01;-.005;.007];
for i=1:numel(catalogo.plano.valores)
    tipo=catalogo.plano.valores{i};palpite=[];
    for s=linspace(0,1,9)
        [p,dp,ddp]=caminho_plano(tipo,Pi,Pf,C,s,pontos);
        assert(abs(p(3))<1e-12 && all(isfinite([p;dp;ddp])),'Percurso planar saiu do plano ou gerou derivadas invalidas.');
        alvo=OF+RF*p;X=[alvo-e;0;0;0];
        [ok,q,~]=funcoes_stewart('valido',X,par,.28*ones(6,1),.72*ones(6,1));
        assert(ok,'Percurso de teste do catalogo fora do alcance da Stewart.');
        if isempty(palpite),palpite=X+[.003;-.002;.002;.003;-.002;.001];end
        [recuperada,info]=funcoes_stewart('resolver_pose',q,palpite,par,1e-10,.01);
        R=funcoes_stewart('rotacao',recuperada(4),recuperada(5),recuperada(6));
        assert(info.convergiu && norm(recuperada(1:3)+R*e-alvo)<1e-7,'Stewart nao recuperou o TCP no percurso do catalogo.');
        palpite=recuperada;
    end
end
fprintf('[OK] Stewart: catalogo planar completo, plano inclinado, TCP excentrico e direta independente.\n');
end

function conferirOrientacaoEspecial()
Ri=funcoes_stewart('rotacao',0,0,179*pi/180);Rf=funcoes_stewart('rotacao',0,0,-179*pi/180);
for s=linspace(0,1,21)
    [R,w,a]=interpolar_orientacao(Ri,Rf,s);
    assert(abs(norm(w)-2*pi/180)<1e-12 && norm(a)==0 && abs(det(R)-1)<1e-12,'SO3 tomou volta longa artificial.');
end
R=interpolar_orientacao(Ri,Rf,1);assert(norm(R-Rf,'fro')<1e-12,'Orientacao final SO3 incorreta.');
[~,w,a]=interpolar_orientacao(zeros(3,1),[0;0;4*pi],.5,'euler_zyx');
assert(abs(w(3)-4*pi)<1e-12 && norm(a)==0,'Voltas Euler explicitas foram apagadas.');
e0=[.2;-.4;.7];ef=[-.1;.5;1.1];u=.4;h=1e-6;
[~,~,a]=interpolar_orientacao(e0,ef,u,'euler_zyx');
[~,wp]=interpolar_orientacao(e0,ef,u+h,'euler_zyx');[~,wm]=interpolar_orientacao(e0,ef,u-h,'euler_zyx');
assert(norm(a-(wp-wm)/(2*h))<1e-8,'Aceleracao angular Euler esqueceu a derivada da matriz E.');
[R,~,~]=interpolar_orientacao(eye(3),funcoes_stewart('rotacao',pi,0,0),1);
assert(norm(R-funcoes_stewart('rotacao',pi,0,0),'fro')<1e-12,'SO3 falhou em meia volta.');
fprintf('[OK] Orientacao: corte +/-pi, meia volta, voltas explicitas e aceleracao angular.\n');
end

function conferirHistoricoPoses()
% Orientacao deve variar tambem nos frames exportados e no recuo do TCP.
X=zeros(6,31);e=[.03;-.02;.01];primeira=eye(3);
for k=1:31
 s=(k-1)/30;X(:,k)=[-.08+.176*s;-.064+.144*s;.416;.08*s;-.06*s;.10*s];
 [p,Tbp,Tbtcp]=funcoes_stewart('pose_plataforma',X(:,k),e);
 R=funcoes_stewart('rotacao',X(4,k),X(5,k),X(6,k));
 assert(norm(Tbp(1:3,1:3)-R,'fro')<1e-12 && norm(Tbtcp(1:3,1:3)-R,'fro')<1e-12,...
  'Historico Stewart congelou orientacao na primeira amostra.');
 assert(norm(p(1:3)+R*e-X(1:3,k))<1e-12 && norm(Tbtcp(1:3,4)-X(1:3,k))<1e-12,...
  'Recuo do TCP ou translacao exportada inconsistente.');
end
assert(norm(Tbp(1:3,1:3)-primeira,'fro')>.01,'Teste nao exercitou orientacoes diferentes.');
% O app deve usar a mesma rotina com uma COLUNA do historico.
fonte=fileread(fullfile(fileparts(mfilename('fullpath')),'app_stewart.m'));
assert(contains(fonte,'funcoes_stewart(''pose_plataforma'',Xtcp(:,k),d.e)') && ...
 ~contains(fonte,'rotZYX(Xtcp(4),Xtcp(5),Xtcp(6))'),...
 'App Stewart nao usa a orientacao da amostra atual.');
fprintf('[OK] Stewart: historico com rotacao variavel, recuo TCP e frames por amostra.\n');
end

function conferirTarefaSuperficie(par)
d=par;d.e=[.01;-.005;.02];d.OF=[0;0;.416];d.R0F=eye(3);
d.PiF=[-.03;-.02;0];d.PfF=[.04;.02;0];d.CF=zeros(3,1);
d.pontosF=[];d.superficie=struct;d.caminho='reta';
d.Xi=[d.OF+d.PiF;0;0;0];d.Xf=[d.OF+d.PfF;.02;-.03;.04];
d.orientacaoFerramenta='superficie';
for tipo=1:2
    if tipo==2
        d.caminho='superficie_elipsoide';
        d.superficie=struct('centro',[0;0;0],'raios',[.05;.04;.03],...
            'uvInicial',[0;.1],'uvFinal',[0;.2]);
    end
    for u=linspace(0,1,11)
        [X,n,~,~,w,a]=funcoes_stewart('pose_caminho',u,d);
        R=funcoes_stewart('rotacao',X(4),X(5),X(6));
        assert(norm(R(:,3)-d.R0F*n)<1e-8,'Eixo Z nao acompanha a normal.');
        [~,t]=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,u,d.pontosF,d.superficie);
        assert(dot(R(:,1),d.R0F*t)>0 && abs(det(R)-1)<1e-10);
        assert(all(isfinite([w;a])),'Derivadas angulares invalidas.');
        if strcmp(d.caminho,'reta')
            assert(norm(w)<1e-7 && norm(a)<1e-5);
        else
            % Meridiano elipsoidal: inclinacao beta=atan2(c*sin(v),a*cos(v)).
            v=.1+.1*u;aa=.05;cc=.03;den=aa^2*cos(v)^2+cc^2*sin(v)^2;
            betaS=aa*cc*.1/den;
            betaSS=2*aa*cc*(aa^2-cc^2)*sin(v)*cos(v)*.1^2/den^2;
            assert(norm(w-[0;betaS;0])<1e-5 && norm(a-[0;betaSS;0])<1e-4,...
                'Derivadas da orientacao nao coincidem com o meridiano analitico.');
        end
        [Xp,~,~]=funcoes_stewart('pose_plataforma',X,d.e);
        q=funcoes_stewart('inversa',Xp,par);
        [rec,info]=funcoes_stewart('resolver_pose',q,Xp+[.002;-.001;.003;.004;-.003;.002],par);
        assert(info.convergiu && norm(rec(1:3)-Xp(1:3))<1e-5);
        Rrec=funcoes_stewart('rotacao',rec(4),rec(5),rec(6));
        assert(norm(Rrec-R,'fro')<1e-4,'Direta recuperou outro modo de montagem.');
    end
end
% Compatibilidade: modo manual ainda usa Euler inicial/final.
d.orientacaoFerramenta='manual';X=funcoes_stewart('pose_caminho',0,d);
assert(norm(X(4:6)-d.Xi(4:6))<1e-10);
fprintf('[OK] Stewart: normal/tangente, derivadas finitas e direta/inversa com offset.\n');
end

function conferirDominioGeometrico(par)
d=par;d.e=[.01;-.02;.03];d.qmin=.28*ones(6,1);d.qmax=.72*ones(6,1);
R=funcoes_stewart('rotacao',.1,-.08,.2);
[mn,mx]=funcoes_stewart('dominio_workspace',d,R);
% Nao fornece caminho ou pontos: o dominio deve depender so da geometria.
assert(all(mn<mx));
for x=linspace(-.5,.5,7)
    for y=linspace(-.5,.5,7)
        for z=linspace(.1,.8,7)
            centro=[x;y;z];A=centro+R*d.P;
            q=vecnorm(A-d.B).'-d.L0;
            if all(q>=d.qmin & q<=d.qmax) && all(A(3,:)>0)
                tcp=centro+R*d.e;
                assert(all(tcp>=mn-1e-10 & tcp<=mx+1e-10),'Caixa excluiu pose valida.');
            end
        end
    end
end
fprintf('[OK] Stewart: dominio do workspace independente da trajetoria.\n');
end

function conferirCenaRigida(par)
d=par;d.rp=.24;d.qmin=.28*ones(6,1);d.e=[.01;-.005;.02];
d.RW0=funcoes_stewart('rotacao',.1,-.2,.3);d.OW0=[.2;-.1;.05];
for u=linspace(0,1,31)
    X=[-.08+.10*u;-.064+.05*u;.416;.08*u;-.06*u;.10*u];
    g=funcoes_stewart('cena',X,d);
    assert(max(abs(vecnorm(g.disco-g.centro)-d.rp))<1e-12,...
        'Disco deformado ou fora do centro da pose atual.');
    assert(max(abs(vecnorm(g.A-g.centro)-d.rp))<1e-12,...
        'Ancoragens nao acompanham o mesmo disco.');
    assert(max(abs(vecnorm(g.transicao-g.B)-.55*.28))<1e-12,...
        'Corpo fixo do atuador mudou de comprimento.');
    assert(max(abs(vecnorm(g.transicao-g.B)+vecnorm(g.A-g.transicao)-g.comprimentos))<1e-12,...
        'Haste/cilindro nao formam a perna entre as ancoragens.');
end
fprintf('[OK] Stewart: disco e ancoragens rigidos; corpos fixos e hastes colineares.\n');
end

function conferirRedesenhoSemRastro()
fig=app_stewart(false);limpar=onCleanup(@()fechar_janela_segura(fig));
sim=findall(fig,'Tag','SimularStewart');pausa=findall(fig,'Tag','PausarStewart');
ax=findall(fig,'Tag','EixoStewart3D');
% Primeiro clique: apenas workspace, sem disco de trajetoria calculado.
cb=sim.ButtonPushedFcn;cb(sim,[]);drawnow;
ws=getappdata(fig,'WorkspaceFigura');limparWS=onCleanup(@()fechar_janela_segura(ws));
assert(isgraphics(ws) && ~isempty(getappdata(fig,'WorkspaceConfiguracao')));
assert(isempty(findall(ax,'Tag','DiscoMovelStewart')),...
    'Primeiro SIMULAR planejou a trajetoria antes da etapa do workspace.');
for tentativa=1:2
    cb=sim.ButtonPushedFcn;cb(sim,[]);drawnow;
    cb=pausa.ButtonPushedFcn;cb(pausa,[]);
    assert(isscalar(findall(ax,'Tag','DiscoMovelStewart')),...
        'Simular novamente deixou mais de um disco movel.');
    assert(isscalar(findall(ax,'Tag','DiscoFixoStewart')),...
        'Redesenhar deixou mais de uma base fixa.');
    assert(isequal(getappdata(fig,'WorkspaceFigura'),ws),...
        'Recalculou workspace sem mudanca geometrica.');
end
% Uma geometria admissivel na leitura, mas sem fechamento, deve falhar
% de novo na tentativa seguinte; nunca pode liberar a etapa da trajetoria.
minimo=findall(fig,'Tag','CursoMinStewart');maximo=findall(fig,'Tag','CursoMaxStewart');
minimo.Value='[.001 .001 .001 .001 .001 .001]';maximo.Value='[.002 .002 .002 .002 .002 .002]';
for tentativa=1:2
    cb=sim.ButtonPushedFcn;cb(sim,[]);
    assert(isempty(getappdata(fig,'WorkspaceConfiguracao')),...
        'Uma falha de workspace ficou marcada como sucesso.');
end
fechar_janela_segura(fig);
fprintf('[OK] Stewart: simulacoes repetidas preservam um unico disco por plataforma.\n');
end
