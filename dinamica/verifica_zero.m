function verifica_zero(expr,mensagem)
% Compartilhada pelos testes e validacoes de modelos.
if nargin<2, mensagem='Expressao deveria ser identicamente nula.'; end
% Uma identidade nao demonstrada e rejeitada; evita aviso no teste negativo.
ok=isAlways(simplify(expr)==0,'Unknown','false');
assert(all(ok(:)),mensagem);
end
