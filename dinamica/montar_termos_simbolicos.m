function s = montar_termos_simbolicos(q,dq,ddq,M,P,h,G,progresso)
% M vem da energia; h/G podem vir do balanco Newton-Euler equivalente.
% Se omitidos, h/G sao derivados por Euler-Lagrange vetorial.
% Evita expandir/simplificar globalmente modelos grandes.
% M depende apenas de q e parametros constantes. h e quadratico em dq.
% C=jacobian(h,dq)/2 equivale a convencao de Christoffel simetrica.
if nargin<8,progresso=[];end
n=numel(q);K=dq.'*M*dq/2;
if nargin<6,h=jacobian(M*dq,q)*dq-jacobian(K,q).';end
if ~isempty(progresso),progresso('Derivando a matriz C parametrica...');end
C=jacobian(h,dq)/2;
if ~isempty(progresso),progresso('Separando os termos H1 e H2...');end
H1=sym(zeros(n,1));
for j=1:n,H1=H1+diff(h,dq(j),2)*dq(j)^2/2;end
if nargin<7,G=jacobian(P,q).';end
if ~isempty(progresso),progresso('Organizando a equacao de movimento...');end
s=struct('q',q,'dq',dq,'ddq',ddq,'M',M,'C',C,'h',h,'H1',H1,'H2',h-H1, ...
 'G',G,'K',K,'P',P,'Q',M*ddq+h+G);
end
