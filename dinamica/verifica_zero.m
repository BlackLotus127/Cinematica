function verifica_zero(expr,mensagem)
% Compartilhada pelos testes e validacoes de modelos.
if nargin<2, mensagem='Expressao deveria ser identicamente nula.'; end
ok=isAlways(simplify(expr)==0);
assert(all(ok(:)),mensagem);
end
