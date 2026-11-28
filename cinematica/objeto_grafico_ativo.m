function ativo=objeto_grafico_ativo(objeto)
% OBJETO_GRAFICO_ATIVO Consulta defensiva para classes graficas heterogeneas.
% Objetos internos podem ser graficos sem expor a propriedade BeingDeleted.
ativo=isscalar(objeto) && isgraphics(objeto);
if ativo && isprop(objeto,'BeingDeleted')
    ativo=strcmp(objeto.BeingDeleted,'off');
end
end
