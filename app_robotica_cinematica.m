function fig=app_robotica_cinematica()
% PAPEL DESTE ARQUIVO: Entrada principal: carrega cinematica/codigo e abre a central.
% SE O PROFESSOR PERGUNTAR: este arquivo apenas abre o programa.
% Nao contem modelo matematico; veja cinematica/docs/GUIA_APRESENTACAO.md.
% Entrada do trabalho de cinematica, sem dependencias de dinamica.
raiz=fileparts(mfilename('fullpath'));
addpath(fullfile(raiz,'cinematica','codigo'),'-begin');
% Executar Run novamente no editor deve trazer a central existente para frente.
persistent central
if isscalar(central) && isgraphics(central,'figure')
    fig=central;
    figure(fig);
    return
end
fig=app_simulador_robotica;
central=fig;
end
