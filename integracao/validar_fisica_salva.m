function f=validar_fisica_salva(pacote,salvo)
% Reutiliza propriedades somente quando a geometria coincide, nao pelo nome.
assert(isstruct(salvo)&&isfield(salvo,'pacote')&&isfield(salvo,'fisica')&&isfield(salvo,'modelo'),'MAT nao contem um resultado integrado completo.');
assert(strcmp(pacote.familia,salvo.pacote.familia),'Familias diferentes; propriedades nao aplicadas.');
f=salvo.fisica;
if strcmp(pacote.familia,'serial')
 r=modelo_cinematica_dinamica(pacote.origem.cfg,size(pacote.origem.q,1),f);
 for nome={'tipo','dh','sentido','pre_rotacoes','pos_transformacoes','base','ferramenta'}
  campo=nome{1};assert(isfield(salvo.modelo,campo),'Descricao geometrica salva incompleta.');
  a=r.(campo);b=salvo.modelo.(campo);
  if ischar(a),igual=isequal(a,b);else,igual=isequal(size(a),size(b))&&max(abs(a(:)-b(:)))<1e-10;end
  assert(igual,'Geometria, eixos ou ferramenta diferentes; reveja CM e inercia antes de reaproveitar dados.');
 end
else
 d=pacote.origem.d;s=salvo.pacote.origem.d;
 for nome={'B','P','e','RW0','OW0','L0','qmin','qmax'}
  campo=nome{1};a=d.(campo);b=s.(campo);
  assert(isequal(size(a),size(b))&&max(abs(a(:)-b(:)))<1e-10,'Geometria/base/cursos Stewart diferentes; propriedades nao aplicadas.');
 end
end
% Valida corpo, cargas, atrito e novos potenciais antes de modificar a tela.
calcular_integracao(pacote,f,1);
end
