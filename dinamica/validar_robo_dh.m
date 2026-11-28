function validar_robo_dh(r)
% Verifica dados numericos do modelo rigido serial, sem limitar a 3 juntas.
n=numel(r.tipo);
assert(n>0 && all(ismember(r.tipo,'RP')),'tipo deve conter apenas R ou P.');
assert(isequal(size(r.dh),[n 4]),'DH deve ser n x 4: theta0,d0,a,alpha.');
assert(numel(r.sentido)==n && all(abs(r.sentido(:))==1),'sentido deve ser +1 ou -1 por junta.');
assert(numel(r.massas)==n && all(r.massas(:)>=0) && any(r.massas(:)>0), ...
 'Massas devem ser nao negativas, com pelo menos uma massa positiva.');
assert(isequal(size(r.cm),[3 n]),'cm deve ter dimensao 3 x n.');
assert(size(r.inercias,1)==3 && size(r.inercias,2)==3 && size(r.inercias,3)==n, ...
 'inercias deve ter dimensao 3 x 3 x n.');
if isfield(r,'pre_rotacoes')
 A=r.pre_rotacoes;
 assert(isnumeric(A)&&isreal(A)&&size(A,1)==3&&size(A,2)==3&&size(A,3)==n&&all(isfinite(A(:))), ...
  'pre_rotacoes deve ser 3 x 3 x n real finita, sem translacoes.');
 for i=1:n
  R=A(:,:,i);assert(norm(R.'*R-eye(3),'fro')<1e-10&&abs(det(R)-1)<1e-10,'Pre-rotacao de junta invalida.');
 end
end
if isfield(r,'pos_transformacoes')
 A=r.pos_transformacoes;
 assert(isnumeric(A)&&isreal(A)&&size(A,1)==4&&size(A,2)==4&&size(A,3)==n&&all(isfinite(A(:))), ...
  'pos_transformacoes deve ser 4 x 4 x n real finita.');
 for i=1:n
  T=A(:,:,i);R=T(1:3,1:3);
  assert(norm(T(4,:)-[0 0 0 1])<1e-12 && norm(R.'*R-eye(3),'fro')<1e-10 && abs(det(R)-1)<1e-10,...
   'Transformacao fixa posterior invalida.');
 end
end
assert(numel(r.gravidade)==3,'gravidade deve ter tres componentes.');
assert(isequal(size(r.B),[n n]),'B deve ser n x n.');
dados=[r.dh(:);r.sentido(:);r.massas(:);r.cm(:);r.inercias(:); ...
 r.gravidade(:);r.base(:);r.ferramenta(:);r.B(:)];
assert(isnumeric(dados) && isreal(dados) && all(isfinite(dados)), ...
 'Modelo numerico requer valores reais finitos.');
for i=1:n
 I=r.inercias(:,:,i);
 if r.massas(i)==0,assert(all(I(:)==0),'Elo ideal sem massa deve ter tensor de inercia nulo.');end
 tol=1e-10*max(norm(I,'fro'),eps);
 assert(norm(I-I.','fro')<tol,'Tensor de inercia deve ser simetrico.');
 v=sort(eig((I+I.')/2));
 assert(min(v)>=-tol,'Tensor de inercia deve ser semidefinido positivo.');
 assert(v(3)<=v(1)+v(2)+tol,'Momentos principais violam desigualdade triangular.');
end
assert(norm(r.B-r.B.','fro')<1e-10*max(1,norm(r.B,'fro')) && ...
 min(eig((r.B+r.B.')/2))>=-1e-12,'B deve ser simetrica e semidefinida positiva.');
for T={r.base,r.ferramenta}
 A=T{1}; assert(isequal(size(A),[4 4]),'Transformacao deve ser 4 x 4.');
 R=A(1:3,1:3);
 assert(norm(A(4,:)-[0 0 0 1])<1e-12 && norm(R.'*R-eye(3),'fro')<1e-10 ...
  && abs(det(R)-1)<1e-10,'Transformacao rigida invalida.');
end
end
