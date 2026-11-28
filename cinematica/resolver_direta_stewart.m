function [X,info]=resolver_direta_stewart(q,X0,par,tol,lambda,maxIter)
% RESOLVER_DIRETA_STEWART Recuperacao local da pose pelas seis pernas.
% Residuo em metros; DLS com busca de passo. Nao usa a pose desejada
% como resposta nem certifica unicidade do modo de montagem da plataforma.
if nargin<4,tol=1e-8;end
if nargin<5,lambda=.01;end
if nargin<6,maxIter=100;end
X=X0(:);q=q(:);amortecimento=max(lambda,1e-8);
info=struct('convergiu',false,'iteracoes',0,'residuo',inf);
for it=1:maxIter
    [f,A]=avaliar(X);erro=norm(f,inf);
    info.iteracoes=it;info.residuo=erro;
    if erro<=tol,info.convergiu=true;return,end
    passo=-(A.'*A+amortecimento^2*eye(6))\(A.'*f);
    % Uma correcao nao deve saltar livremente para outro modo de montagem.
    escala=max([1;norm(passo(1:3))/.05;norm(passo(4:6))/.20]);
    passo=passo/escala;aceito=false;
    for j=0:12
        candidato=X+passo/(2^j);novo=avaliar(candidato);
        if norm(novo)<norm(f)
            X=candidato;aceito=true;amortecimento=max(1e-8,amortecimento/2);break
        end
    end
    if ~aceito
        amortecimento=min(1,10*amortecimento);
        if norm(passo)<1e-12,break,end
    end
end
f=avaliar(X);info.residuo=norm(f,inf);info.convergiu=info.residuo<=tol;

    function [f,A]=avaliar(pose)
        R=funcoes_stewart('rotacao',pose(4),pose(5),pose(6));
        r=R*par.P;s=pose(1:3)+r-par.B;comprimentos=sqrt(sum(s.^2,1));
        f=comprimentos.'-par.L0(:)-q;
        if nargout<2,return,end
        A=zeros(6);theta=pose(5);psi=pose(6);
        E=[cos(psi)*cos(theta) -sin(psi) 0;sin(psi)*cos(theta) cos(psi) 0;-sin(theta) 0 1];
        for k=1:6
            u=s(:,k)/max(comprimentos(k),eps);
            A(k,:)=[u.' cross(r(:,k),u).'*E];
        end
    end
end
