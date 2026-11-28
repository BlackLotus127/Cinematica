function d = lagrange_geral(q,dq,ddq,K,P)
% LAGRANGE_GERAL Deriva equacoes autonomas em n coordenadas generalizadas.
% Restricoes geometricas opcionais sao tratadas por resolver_dinamica.
% Requer Symbolic Math Toolbox. q, dq, ddq: simbolos independentes.
% K e P: energias escalares. Sem dependencia explicita do tempo.
% Q = M*ddq + C*dq + G. C usa a convencao de Christoffel.
q=q(:); dq=dq(:); ddq=ddq(:); n=numel(q);
assert(numel(dq)==n && numel(ddq)==n,'Dimensoes incompatíveis.');
assert(n>0,'Informe pelo menos uma coordenada.');
todos=[q;dq;ddq]; nomes=cell(3*n,1);
for ii=1:3*n
    assert(isequal(symvar(todos(ii)),todos(ii)), ...
        'q,dq,ddq devem conter simbolos simples independentes.');
    nomes{ii}=char(todos(ii));
end
assert(numel(unique(nomes))==3*n,'Use simbolos distintos para q,dq,ddq.');
K=sym(K); P=sym(P);
assert(isscalar(K) && isscalar(P),'K e P devem ser escalares.');
assert(~any(any(has([K;P],ddq.'))),'Energias nao podem depender de aceleracoes.');
assert(~any(any(has(P,dq.'))),'P nao pode depender de velocidades.');
% Comecamos pela Hessiana da energia cinetica, nao por uma M pronta.
M=simplify(hessian(K,dq));
verifica_zero(K-dq.'*M*dq/2, ...
    'K deve ser homogenea quadratica nas velocidades (sistema autonomo).');
assert(~any(any(has(M,dq.'))),'M deve depender de q e parametros, nao de dq.');
L=K-P;
p=jacobian(L,dq).';
Q=simplify(jacobian(p,q)*dq+jacobian(p,dq)*ddq-jacobian(L,q).');
M_EL=simplify(jacobian(Q,ddq));
verifica_zero(M-M_EL,'Hessiana de K diverge do coeficiente de ddq.');
G=simplify(jacobian(P,q).');
C=sym(zeros(n));
for i=1:n
    for j=1:n
        for k=1:n
            C(i,j)=C(i,j)+(diff(M(i,j),q(k))+diff(M(i,k),q(j)) ...
                -diff(M(j,k),q(i)))*dq(k)/2;
        end
    end
end
C=simplify(C);
h=simplify(C*dq);
% H1: termos com velocidades ao quadrado; H2: produtos cruzados.
H1=sym(zeros(n,1));
for j=1:n
    H1=H1+simplify(diff(h,dq(j),2))*dq(j)^2/2;
end
H1=simplify(H1); H2=simplify(h-H1);
d=struct('q',q,'dq',dq,'ddq',ddq,'K',simplify(K),'P',simplify(P), ...
    'L',simplify(L),'Q',Q,'M',M,'C',C,'h',h,'H1',H1,'H2',H2,'G',G, ...
    'residuo',simplify(Q-M*ddq-C*dq-G));
end
