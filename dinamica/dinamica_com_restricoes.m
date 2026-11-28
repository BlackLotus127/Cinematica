function [ddq,lambda,info] = dinamica_com_restricoes(s,tau,dq,Jphi,dJphi,phi,tol)
% Resolve dinamica com restricoes geometricas holonomicas avaliadas no estado.
% [M Jphi.';Jphi 0]*[ddq;lambda] = [tau+Qext+Qdis-h-D-G;-dJphi*dq].
% Convencao de reacao: Qrestricao=-Jphi.'*lambda.
% Nao integra a trajetoria nem corrige deriva de posicao/velocidade.
if nargin<6, phi=[]; end
if nargin<7, tol=1e-8; end
n=size(s.M,1); m=size(Jphi,1); dq=dq(:); tau=tau(:);
assert(isscalar(tol) && isreal(tol) && isfinite(tol) && tol>0,'tol invalida.');
assert(n>0 && isequal(size(s.M),[n n]),'M deve ser quadrada.');
assert(m<=n && isequal(size(Jphi),[m n]) && isequal(size(dJphi),[m n]), ...
 'Jphi e dJphi devem ter dimensao m x n, com m<=n.');
Qdis=zeros(n,1); if isfield(s,'Qdis'), Qdis=s.Qdis(:); end
campos={dq,tau,s.h,s.D,s.G,s.Qext,Qdis};
for k=1:numel(campos)
 v=campos{k}; assert(isnumeric(v) && isreal(v) && numel(v)==n && ...
  all(isfinite(v(:))),'Vetores devem ser reais finitos de n componentes.');
end
for A={s.M,Jphi,dJphi}
 v=A{1}; assert(isnumeric(v) && isreal(v) && all(isfinite(v(:))),'Matrizes invalidas.');
end
assert(norm(s.M-s.M.','fro')<1e-10*max(1,norm(s.M,'fro')),'M deve ser simetrica.');
assert(rank(Jphi)==m,'Restricoes dependentes ou configuracao singular.');
assert(norm(Jphi*dq,inf)<=tol,'Velocidade inicial viola Jphi*dq=0.');
if ~isempty(phi)
 phi=phi(:); assert(isnumeric(phi) && isreal(phi) && numel(phi)==m && ...
  all(isfinite(phi)) && norm(phi,inf)<=tol,'Posicao viola phi(q)=0.');
end
K=[s.M Jphi.';Jphi zeros(m)];
btop=tau+s.Qext(:)+Qdis-s.h(:)-s.D(:)-s.G(:);
b=[btop;-dJphi*dq];
assert(rcond(K)>1e-12,'Sistema aumentado singular ou mal condicionado.');
x=K\b; ddq=x(1:n); lambda=x(n+1:end);
reacao=-Jphi.'*lambda;
info=struct('reacao',reacao,'potencia_reacao',dq.'*reacao, ...
 'residuo_dinamica',s.M*ddq+Jphi.'*lambda-btop, ...
 'residuo_restricao',Jphi*ddq+dJphi*dq);
end
