function validar_pernas_stewart(p)
% O motor nunca infere massa ou tensor a partir dos comprimentos cinematicos.
assert(isstruct(p)&&isscalar(p)&&isfield(p,'ativo')&&islogical(p.ativo)&&isscalar(p.ativo),'Ativo das pernas deve ser logical escalar.');
campos={'massas','cm','inercias','referenciasU','massaRefletida'};
tamanhos={[6 2],[3 6 2],[3 3 6 2],[3 3 6],[6 1]};
for k=1:numel(campos)
 a=p.(campos{k});assert(isnumeric(a)&&isreal(a)&&isequal(size(a),tamanhos{k})&&all(isfinite(a(:))),...
  ['Propriedade das pernas invalida: ' campos{k}]);
end
assert(all(p.massas(:)>=0)&&all(p.massaRefletida>=0),'Massas das pernas/refletidas devem ser nao negativas.');
for i=1:6
 R=p.referenciasU(:,:,i);assert(norm(R.'*R-eye(3),'fro')<1e-9&&abs(det(R)-1)<1e-9,'Referencia U deve ser uma rotacao propria.');
 for j=1:2
  I=p.inercias(:,:,i,j);tol=1e-10*max(norm(I,'fro'),eps);ev=sort(eig((I+I.')/2));
  assert(norm(I-I.','fro')<=tol&&min(ev)>=-tol&&ev(3)<=ev(1)+ev(2)+tol,'Tensor da perna deve ser simetrico, PSD e realizavel.');
  assert(p.massas(i,j)>0||all(I(:)==0),'Corpo sem massa nao pode ter inercia propria; use massaRefletida para a transmissao.');
 end
end
% Desativado significa realmente ideal; evita descartar dados por engano.
if ~p.ativo
 assert(all(p.massas(:)==0)&&all(p.inercias(:)==0)&&all(p.massaRefletida==0),'Desative usando parametros_pernas_stewart; massas nao podem ser ignoradas silenciosamente.');
end
end
