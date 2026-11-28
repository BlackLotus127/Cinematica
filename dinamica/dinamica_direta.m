function ddq = dinamica_direta(M,h,G,D,tau,Qext,Qdis)
% Entradas numericas avaliadas no estado e parametros atuais.
n=size(M,1);
assert(isequal(size(M),[n n]) && n>0,'M deve ser quadrada.');
if nargin<7, Qdis=zeros(n,1); end
v={h,G,D,tau,Qext,Qdis};
for j=1:numel(v)
    assert(isnumeric(v{j}) && isreal(v{j}) && numel(v{j})==n && all(isfinite(v{j}(:))), ...
        'Vetores devem ser numericos, finitos e ter n componentes.');
end
assert(isnumeric(M) && isreal(M) && all(isfinite(M(:))),'M deve ser numerica e finita.');
assert(rcond(M)>1e-12,'M singular ou mal condicionada; confira modelo, unidades e parametros.');
ddq=M\(tau(:)+Qext(:)+Qdis(:)-h(:)-G(:)-D(:));
end
