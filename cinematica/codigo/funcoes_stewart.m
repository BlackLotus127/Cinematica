function varargout = funcoes_stewart(acao,varargin)
% PAPEL DESTE ARQUIVO: Reune geometria, inversa, Jacobiano, tarefa e dominio do workspace.
% SE O PROFESSOR PERGUNTAR: Cap. 2: fechamento das seis pernas; Cap. 3: derivar comprimentos
% fornece dq=J*[v;omega]. As acoes e equacoes estao comentadas nas funcoes locais.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% FUNCOES_STEWART - funcoes numericas da plataforma de Stewart.
% Este arquivo nao deve ser executado sozinho.

switch lower(acao)
    case 'pose_plataforma'
        [varargout{1:nargout}]=pose_plataforma_stewart(varargin{:});
    case 'resolver_pose'
        [varargout{1:nargout}]=resolver_direta_stewart(varargin{:});
    case 'cena'
        varargout{1}=geometria_cena(varargin{:});
    case 'pose_caminho'
        [varargout{1:nargout}]=pose_caminho(varargin{:});
    case 'classificar_workspace'
        varargout{1}=classificar_workspace(varargin{:});
    case 'dominio_workspace'
        [varargout{1},varargout{2}]=dominio_workspace(varargin{:});
    case 'geometria'
        [varargout{1},varargout{2}]=geometria_ancoragens(varargin{:});
    case 'rotacao'
        varargout{1} = rotacao_zyx(varargin{1},varargin{2},varargin{3});
    case 'inversa'
        [varargout{1:nargout}] = cinematica_inversa(varargin{1},varargin{2});
    case 'jacobiano'
        varargout{1} = jacobiano_stewart(varargin{1},varargin{2});
    case 'valido'
        [varargout{1},varargout{2},varargout{3}] = ...
            ponto_valido(varargin{1},varargin{2},varargin{3},varargin{4});
    case 'direta'
        [varargout{1},varargout{2},varargout{3}] = ...
            cinematica_direta(varargin{1},varargin{2},varargin{3});
    case 'velocidades_pernas'
        [varargout{1},varargout{2}]=velocidades_pernas(varargin{:});
    otherwise
        error('Acao invalida.');
end
end

function R = rotacao_zyx(phi,theta,psi)
R = [cos(psi)*cos(theta), ...
     cos(psi)*sin(theta)*sin(phi)-sin(psi)*cos(phi), ...
     cos(psi)*sin(theta)*cos(phi)+sin(psi)*sin(phi);
     sin(psi)*cos(theta), ...
     sin(psi)*sin(theta)*sin(phi)+cos(psi)*cos(phi), ...
     sin(psi)*sin(theta)*cos(phi)-cos(psi)*sin(phi);
     -sin(theta), cos(theta)*sin(phi), cos(theta)*cos(phi)];
end

function [q,J] = cinematica_inversa(X,par)
% TEORIA - fechamento vetorial de cadeia paralela (Cap. 2, conceitos
% de posicao/orientacao): s_i=p+R*P_i-B_i. P_i e ancoragem local
% na plataforma; B_i e ancoragem fixa na base; L_i=norm(s_i).
% Atuador q_i=L_i-L0_i. As seis restricoes fecham as pernas 6-UPS.
% Nao e a inversa serial por lei dos cossenos nem um modelo dinamico.
p = X(1:3);
R = rotacao_zyx(X(4),X(5),X(6));
r=R*par.P;
s=p+r-par.B;
L=sqrt(sum(s.^2,1));
q=L.'-par.L0;
if nargout>1
    if any(L<1e-12),error('Configuracao degenerada: comprimento de perna nulo.');end
    J=jacobiano_das_pernas(r,s./L);
end
end

function J=jacobiano_das_pernas(r,u)
% Cap. 3: derivar o comprimento fornece uma linha por atuador.
% O produto vetorial usa cada coluna (ancoragem e direcao da mesma perna).
J=[u.' cross(r,u,1).'];
end

function Jq=jacobiano_stewart(X,par)
[~,Jq]=cinematica_inversa(X,par);
end

function [ok,q,Jq] = ponto_valido(X,par,qmin,qmax)
[q,Jq]=cinematica_inversa(X,par);
ok = all(q >= qmin) && all(q <= qmax) && rank(Jq,1e-8) == 6;
end

function [Xsol,residuo,saida] = cinematica_direta(q,Xinicial,par)
[Xsol,info]=resolver_direta_stewart(q,Xinicial,par,1e-10,.01);
residuo=residuo_direta(Xsol,q,par);
saida=2*double(info.convergiu)-1;
end

function F = residuo_direta(X,q,par)
p = X(1:3);
R = rotacao_zyx(X(4),X(5),X(6));
F = zeros(6,1);

for i = 1:6
    si = p + R*par.P(:,i) - par.B(:,i);
    F(i) = si.'*si - (q(i)+par.L0(i))^2;
end
end

function [B,P]=geometria_ancoragens(rb,rp,ab,ap)
% TEORIA - seis fechamentos vetoriais B_i -> p+R*P_i.
% Pares na base centrados em 0/120/240 graus; na plataforma em 60/180/300.
% A ordem das COLUNAS define a ligacao fisica das pernas, nao o contorno.
% Permutar [6 1 2 3 4 5] alterna os desvios angulares das pernas;
% usar as duas listas ordenadas ligava todas no mesmo sentido azimutal.
validateattributes(rb,{'numeric'},{'real','finite','scalar','positive'});
validateattributes(rp,{'numeric'},{'real','finite','scalar','positive'});
validateattributes(ab,{'numeric'},{'real','finite','scalar','>',0,'<',pi/3});
validateattributes(ap,{'numeric'},{'real','finite','scalar','>',0,'<',pi/3});
aB=[-ab ab 2*pi/3-ab 2*pi/3+ab 4*pi/3-ab 4*pi/3+ab];
aP=[pi/3-ap pi/3+ap pi-ap pi+ap 5*pi/3-ap 5*pi/3+ap];
aP=aP([6 1 2 3 4 5]);
B=[rb*cos(aB);rb*sin(aB);zeros(1,6)];
P=[rp*cos(aP);rp*sin(aP);zeros(1,6)];
end

function [X,n,vS,aS,wS,wSS]=pose_caminho(u,d)
% TEORIA: tarefa em {F}, pose e twist em {0}. Ferramenta axial Z na Stewart:
% z_TCP=normal e x_TCP=tangente. Aproximacao da superficie ao longo de -z.
[p,dp,ddp,n]=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,u,d.pontosF,d.superficie);
vS=d.R0F*dp;aS=d.R0F*ddp;
if isfield(d,'orientacaoFerramenta') && strcmp(d.orientacaoFerramenta,'superficie')
    R=rotacao_superficie(u,d);h=1e-4;
    if u<h
        R1=rotacao_superficie(u+h,d);R2=rotacao_superficie(u+2*h,d);R3=rotacao_superficie(u+3*h,d);
        dR=(-3*R+4*R1-R2)/(2*h);ddR=(2*R-5*R1+4*R2-R3)/h^2;
    elseif u>1-h
        R1=rotacao_superficie(u-h,d);R2=rotacao_superficie(u-2*h,d);R3=rotacao_superficie(u-3*h,d);
        dR=(3*R-4*R1+R2)/(2*h);ddR=(2*R-5*R1+4*R2-R3)/h^2;
    else
        Rm=rotacao_superficie(u-h,d);Rp=rotacao_superficie(u+h,d);
        dR=(Rp-Rm)/(2*h);ddR=(Rp-2*R+Rm)/h^2;
    end
    % dR/du * R' e a matriz antissimetrica de omega por unidade de u.
    W=dR*R.';A=ddR*R.'+dR*dR.';
    wS=vetor_antissimetrico(W);wSS=vetor_antissimetrico(A);
else
    modo='rotacao_minima';if isfield(d,'interpolacaoOrientacao'),modo=d.interpolacaoOrientacao;end
    if strcmp(modo,'euler_zyx')
        [R,wS,wSS]=interpolar_orientacao(d.Xi(4:6),d.Xf(4:6),u,modo);
    else
        Ri=rotacao_zyx(d.Xi(4),d.Xi(5),d.Xi(6));Rf=rotacao_zyx(d.Xf(4),d.Xf(5),d.Xf(6));
        [R,wS,wSS]=interpolar_orientacao(Ri,Rf,u);
    end
end
theta=atan2(-R(3,1),hypot(R(1,1),R(2,1)));
if abs(cos(theta))>1e-10
    e=[atan2(R(3,2),R(3,3));theta;atan2(R(2,1),R(1,1))];
else
    e=[0;theta;atan2(-R(1,2),R(2,2))];
end
X=[d.OF+d.R0F*p;e];
end

function R=rotacao_superficie(u,d)
[~,t,~,n]=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,u,d.pontosF,d.superficie);
if norm(t)<1e-12
    v=min(1,u+1e-4);if u>=1,v=1-1e-4;end
    [~,t]=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,v,d.pontosF,d.superficie);
end
% Reusa a ortonormalizacao; muda somente a montagem axial X -> Z.
Q=referencial_ferramenta(d.R0F*t,d.R0F*n);
R=[Q(:,3) Q(:,2) -Q(:,1)];
end

function v=vetor_antissimetrico(M)
M=(M-M.')/2;v=[M(3,2);M(1,3);M(2,1)];
end

function [mn,mx]=dominio_workspace(d,R)
% TEORIA: ||p_TCP-C_i|| <= Lmax_i, C_i=B_i-R*P_i+R*e.
% A intersecao das caixas dessas esferas limita TODO o corte translacional
% na orientacao fixa R, independentemente de qualquer trajeto.
L=d.L0(:)+d.qmax(:);
validateattributes(L,{'numeric'},{'real','finite','positive','numel',6});
C=d.B-R*d.P+R*d.e(:);
mn=max(bsxfun(@minus,C,L.'),[],2);mx=min(bsxfun(@plus,C,L.'),[],2);
% Modo de montagem superior: todas as ancoragens moveis acima da base.
r=R*d.P;off=R*d.e(:);mn(3)=max(mn(3),off(3)-min(r(3,:))+1e-6);
if any(mn>=mx),error('robotica:WorkspaceVazio','Sem dominio superior para os cursos e orientacao informados.');end
end

function classe=classificar_workspace(tcp,R,d)
% Corte de orientacao fixa. As seis esferas de curso usam o mesmo R em
% todas as amostras. Primeiro filtramos pelas pernas; so as poses que
% satisfazem os seis cursos precisam da decomposicao singular do Jacobiano.
centro=tcp-R*d.e(:);
r=R*d.P;
L=zeros(6,size(tcp,2));
for i=1:6
    L(i,:)=vecnorm(centro+r(:,i)-d.B(:,i),2,1);
end
q=L-d.L0(:);
dentro=all(q>=d.qmin(:) & q<=d.qmax(:),1) & centro(3,:)+min(r(3,:))>0;
classe=zeros(1,size(tcp,2));
for k=find(dentro)
    u=(centro(:,k)+r-d.B)./L(:,k).';
    sv=svd(jacobiano_das_pernas(r,u));
    condicao=inf;
    if sv(end)>eps,condicao=sv(1)/sv(end);end
    classe(k)=1+(condicao>d.condmax/10)+(condicao>d.condmax);
end
end

function g=geometria_cena(X,d)
% Geometria de UMA pose recuperada, comum a criacao e a animacao.
% Ancoragens, disco e pernas recebem a mesma transformacao rigida.
R=rotacao_zyx(X(4),X(5),X(6));p=X(1:3);p=p(:);
g.B=d.RW0*d.B+d.OW0;
g.A=d.RW0*(p+R*d.P)+d.OW0;
g.centro=d.RW0*p+d.OW0;g.tcp=g.centro+d.RW0*R*d.e;
a=linspace(0,2*pi,73);
g.disco=d.RW0*(p+R*[d.rp*cos(a);d.rp*sin(a);zeros(size(a))])+d.OW0;
s=g.A-g.B;g.comprimentos=sqrt(sum(s.^2,1));
if any(g.comprimentos<=1e-12),error('robotica:PernaDegenerada','Perna de comprimento nulo.');end
% Hipotese VISUAL: cilindro fixo com 85% do comprimento minimo de cada
% atuador, como num atuador linear real (camisa longa, haste que sai dela).
% O restante visivel e haste; nao modela dimensoes de fabricante.
g.corpos=.85*(d.L0(:)+d.qmin(:));
if any(g.corpos<=0) || any(g.corpos.'>=g.comprimentos)
    error('robotica:AtuadorVisualInvalido','Corpo do atuador nao cabe no comprimento da perna.');
end
g.transicao=g.B+bsxfun(@times,s,g.corpos.'./g.comprimentos);
end

%% Pose do disco a partir da ferramenta
function [Xplat,Tbp,Tbtcp]=pose_plataforma_stewart(Xtcp,e)
% PAPEL DESTE ARQUIVO: Converte a pose do TCP na pose do centro da plataforma.
% SE O PROFESSOR PERGUNTAR: Cap. 2: p_plataforma=p_TCP-R*e; ambas compartilham R neste modelo de
% montagem fixa.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% Uma unica amostra: recua o TCP com sua propria orientacao, em {0}.
% Usada pelo aplicativo e pelos testes; evita indexacao linear de historicos.
validateattributes(Xtcp,{'numeric'},{'real','finite','vector','numel',6});
validateattributes(e,{'numeric'},{'real','finite','vector','numel',3});
Xtcp=Xtcp(:);e=e(:);
R=rotacao_zyx(Xtcp(4),Xtcp(5),Xtcp(6));
Xplat=Xtcp;Xplat(1:3)=Xtcp(1:3)-R*e;
Tbp=[R Xplat(1:3);0 0 0 1];Tbtcp=[R Xtcp(1:3);0 0 0 1];
end

function [dl,ddl]=velocidades_pernas(Xtcp,twistTCP,dTwistTCP,par,e)
% Relatorio, secao 5.3: velocidade e aceleracao das pernas pela pose.
% O twist da ferramenta e passado ao centro do disco com d=R*e:
% v_P=v_E-w x d e a_P=a_E-dw x d-w x (w x d). Para cada perna,
% v_i=v_P+w x r_i, dl_i=u_i'*v_i e
% ddl_i=u_i'*(a_P+dw x r_i+w x (w x r_i))+v_i'*(I-u_i*u_i')*v_i/||s_i||.
Xtcp=Xtcp(:);twistTCP=twistTCP(:);dTwistTCP=dTwistTCP(:);
R=rotacao_zyx(Xtcp(4),Xtcp(5),Xtcp(6));d=R*e(:);p=Xtcp(1:3)-d;
w=twistTCP(4:6);dw=dTwistTCP(4:6);
vP=twistTCP(1:3)-cross(w,d);aP=dTwistTCP(1:3)-cross(dw,d)-cross(w,cross(w,d));
dl=zeros(6,1);ddl=zeros(6,1);
for i=1:6
    r=R*par.P(:,i);si=p+r-par.B(:,i);L=norm(si);u=si/L;
    v=vP+cross(w,r);
    dl(i)=u.'*v;
    ddl(i)=u.'*(aP+cross(dw,r)+cross(w,cross(w,r)))+(v.'*v-(u.'*v)^2)/L;
end
end

%% Direta pelas seis restricoes de comprimento
function [X,info]=resolver_direta_stewart(q,X0,par,tol,lambda,maxIter)
% PAPEL DESTE ARQUIVO: Recupera localmente seis coordenadas de pose a partir das pernas.
% SE O PROFESSOR PERGUNTAR: Resolve seis residuos de comprimento por Newton-Raphson (metodo numerico, nao mecanica de Newton) com passo DLS e
% busca de passo (secoes 5.2 e 9.3 do relatorio). Pode haver varios modos de montagem; convergencia nao prova unicidade.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% TEORIA - direta de cadeia fechada: resolver simultaneamente
% f_i(X)=norm(p+R(X)*P_i-B_i)-L0_i-q_i=0, i=1..6.
% Posicao/orientacao: Cap. 2; linearizacao por Jacobiano: Cap. 3.
% Passo: Jg*dxi=-Phi por DLS, p<-p+dp e R<-exp([dw]x)*R, com busca de passo.
% X0 seleciona uma vizinhanca/modo de montagem; pode haver outras poses.
% R=Rz(psi)*Ry(theta)*Rx(phi); a correcao angular dw e espacial (na base).
% Convergencia local nao prova unicidade, ausencia de colisao ou dinamica.
% RESOLVER_DIRETA_STEWART Recuperacao local da pose pelas seis pernas.
% Residuo em metros; DLS com busca de passo. Nao usa a pose desejada
% como resposta nem certifica unicidade do modo de montagem da plataforma.
if nargin<4,tol=1e-8;end
if nargin<5,lambda=.01;end
if nargin<6,maxIter=100;end
% Relatorio, secao 5.2: Jg*dxi=-Phi com dxi=[dp;dw] espacial, depois
% p <- p+dp e R <- exp([dw]x)*R. O passo usa o DLS da secao 6.2 (mu=0 em
% boa condicao, ate lambda perto da singularidade) e busca de passo
% alpha=1,1/2,1/4,... que exige reducao do residuo (secao 6.3).
X=X0(:);q=q(:);
info=struct('convergiu',false,'iteracoes',0,'residuo',inf);
for it=1:maxIter
    [f,A]=avaliar(X);erro=norm(f,inf);
    info.iteracoes=it;info.residuo=erro;
    if erro<=tol,info.convergiu=true;return,end
    passo=passo_dls(A,-f,1e-3,1e-2,0,max(lambda,1e-8));
    % Uma correcao nao deve saltar livremente para outro modo de montagem.
    escala=max([1;norm(passo(1:3))/.05;norm(passo(4:6))/.20]);
    passo=passo/escala;aceito=false;
    for jPasso=0:12
        candidato=atualizarPose(X,passo/(2^jPasso));novo=avaliar(candidato);
        if norm(novo)<norm(f)
            X=candidato;aceito=true;break
        end
    end
    if ~aceito,break,end
end
f=avaliar(X);info.residuo=norm(f,inf);info.convergiu=info.residuo<=tol;

    function Xn=atualizarPose(pose,d)
        % Rotacao finita pelo vetor dw (Rodrigues) aplicada na base.
        w=d(4:6);ang=norm(w);K=[0 -w(3) w(2);w(3) 0 -w(1);-w(2) w(1) 0];
        if ang<1e-14,E=eye(3)+K;else,K=K/ang;E=eye(3)+sin(ang)*K+(1-cos(ang))*(K*K);end
        Rn=E*rotacao_zyx(pose(4),pose(5),pose(6));
        e=[atan2(Rn(3,2),Rn(3,3));atan2(-Rn(3,1),hypot(Rn(1,1),Rn(2,1)));atan2(Rn(2,1),Rn(1,1))];
        % Mantem os angulos de Euler continuos com a iteracao anterior.
        e=pose(4:6)+atan2(sin(e-pose(4:6)),cos(e-pose(4:6)));
        Xn=[pose(1:3)+d(1:3);e];
    end

    function [f,A]=avaliar(pose)
        R=rotacao_zyx(pose(4),pose(5),pose(6));
        r=R*par.P;s=pose(1:3)+r-par.B;comprimentos=sqrt(sum(s.^2,1));
        f=comprimentos.'-par.L0(:)-q;
        if nargout<2,return,end
        % Linha i de Jg: [u_i' (r_i x u_i)'] (secao 5.2, Eq. 24).
        A=jacobiano_das_pernas(r,s./max(comprimentos,eps));
    end
end

