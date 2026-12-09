function ativo=objeto_grafico_ativo(objeto)
% PAPEL DESTE ARQUIVO: Confere se um objeto grafico ainda pode ser usado.
% SE O PROFESSOR PERGUNTAR: Previne callbacks em janelas fechadas; nao calcula cinematica.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% OBJETO_GRAFICO_ATIVO Consulta defensiva para classes graficas heterogeneas.
% Objetos internos podem ser graficos sem expor a propriedade BeingDeleted.
ativo=isscalar(objeto) && isgraphics(objeto);
if ativo && isprop(objeto,'BeingDeleted')
    ativo=strcmp(objeto.BeingDeleted,'off');
end
end
