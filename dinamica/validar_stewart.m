function validar_stewart(p)
% Valida propriedades fisicas e geometria; nao certifica colisao/curso angular.
for campo={'base','plataforma'}
 A=p.(campo{1}); assert(isnumeric(A)&&isreal(A)&&isequal(size(A),[3 6])&&all(isfinite(A(:))), ...
  'Fixacoes devem ser matrizes reais finitas 3 x 6.');
end
assert(isnumeric(p.massa)&&isreal(p.massa)&&isscalar(p.massa)&&isfinite(p.massa)&&p.massa>0,'Massa deve ser positiva.');
for campo={'cm','gravidade'}
 a=p.(campo{1}); assert(isnumeric(a)&&isreal(a)&&isequal(size(a),[3 1])&&all(isfinite(a)),'Vetor deve ser 3 x 1 real finito.');
end
I=p.inercia;
assert(isnumeric(I)&&isreal(I)&&isequal(size(I),[3 3])&&all(isfinite(I(:))),'Inercia deve ser 3 x 3 real finita.');
t=1e-10*max(norm(I,'fro'),eps); v=sort(eig((I+I.')/2));
assert(norm(I-I.','fro')<=t&&min(v)>0&&v(3)<=v(1)+v(2)+t, ...
 'Tensor no CM deve ser simetrico, positivo definido e fisicamente realizavel.');
for campo={'b','k','l0','comprimento_min','comprimento_max'}
 a=p.(campo{1}); assert(isnumeric(a)&&isreal(a)&&isequal(size(a),[6 1])&&all(isfinite(a))&&all(a>=0), ...
  'Parametros dos atuadores devem ser 6 x 1 reais finitos nao negativos.');
end
assert(all(p.comprimento_max>p.comprimento_min),'Curso maximo deve superar minimo.');
if isfield(p,'pernas'),validar_pernas_stewart(p.pernas);end
end
