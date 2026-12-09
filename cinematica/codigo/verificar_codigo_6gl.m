function verificar_codigo_6gl
% PAPEL DESTE ARQUIVO: Verificacao de desenvolvimento: Analise estatica do subconjunto com
% pulso; nao executa equacoes nem interface.
% SE O PROFESSOR PERGUNTAR: Testes verificam casos especificos; passar neles nao certifica todas
% as trajetorias nem colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% VERIFICAR_CODIGO_6GL - executa Code Analyzer no pacote de 4/6 GL.
arquivos={'simulador_6gl.m','planejar_manipuladores_6gl.m','caminho_plano.m','verificar_simulador_6gl.m','verificar_codigo_6gl.m'};
raiz=fileparts(mfilename('fullpath'));teve=false;
for i=1:numel(arquivos)
    a=checkcode(fullfile(raiz,arquivos{i}),'-id');
    if isempty(a),fprintf('[OK] %s: sem apontamentos do checkcode.\n',arquivos{i});continue,end
    teve=true;fprintf('[REVISAR] %s\n',arquivos{i});for j=1:numel(a),fprintf('  L %d: %s: %s\n',a(j).line,a(j).id,a(j).message);end
end
if teve,error('O checkcode encontrou apontamentos. Corrija-os antes de apresentar.');end
fprintf('Verificacao de codigo concluida: nenhum apontamento encontrado.\n');
end
