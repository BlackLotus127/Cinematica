function s = complementar_dinamica(s,Rayleigh,cargas,Qdis)
% Acrescenta dissipacao viscosa e cargas aplicadas AO mecanismo.
% Rayleigh: funcao dissipativa, p.ex. dq.'*B*dq/2, B simetrica PSD.
% cargas(j): ponto (3x1), Jangular (3xn), F (3x1), momento (3x1).
% Ponto, forca, momento e Jacobiano angular no mesmo referencial fixo.
% Momento: binario aplicado ao corpo, sem duplicar o momento da forca.
if nargin<2, Rayleigh=sym(0); end
if nargin<3, cargas=struct([]); end
assert(isscalar(Rayleigh),'Rayleigh deve ser escalar.');
assert(~any(any(has(Rayleigh,s.ddq.'))),'Rayleigh nao pode depender de aceleracoes.');
n=numel(s.q); Qext=sym(zeros(n,1));
if nargin<4, Qdis=sym(zeros(n,1)); end
Qdis=sym(Qdis(:));
assert(numel(Qdis)==n,'Qdis deve ter n componentes.');
assert(~any(any(has(Qdis,s.ddq.'))),'Qdis nao pode depender de ddq.');
for j=1:numel(cargas)
    c=cargas(j);
    assert(numel(c.ponto)==3 && numel(c.F)==3 && numel(c.momento)==3, ...
        'Ponto, forca e momento precisam de 3 componentes.');
    JL=jacobian(c.ponto(:),s.q);
    assert(isequal(size(c.Jangular),[3 n]),'Jangular deve ter dimensao 3xn.');
    Qext=Qext+JL.'*c.F(:)+c.Jangular.'*c.momento(:);
end
s.Rayleigh=Rayleigh;
s.D=simplify(jacobian(Rayleigh,s.dq).');
s.Qext=simplify(Qext);
s.Qdis=Qdis;
s.tau=simplify(s.Q+s.D-s.Qext-s.Qdis);
% M*ddq + H1 + H2 + D + G = tau + Qext + Qdis.
% Qdis representa dissipacoes adicionais informadas diretamente (ex.: Coulomb).
end
