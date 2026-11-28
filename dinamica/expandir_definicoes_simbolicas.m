function expr = expandir_definicoes_simbolicas(out,expr)
% Resolve abreviacoes na ordem inversa de suas definicoes.
% Necessario antes de diferenciar em q expressoes com ell/u/r auxiliares.
if ~isfield(out,'auxiliares'),return;end
a=out.auxiliares;
for k=numel(a.simbolos):-1:1,expr=subs(expr,a.simbolos(k),a.expressoes(k));end
end
