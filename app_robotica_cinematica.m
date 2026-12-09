function fig=app_robotica_cinematica()
% PAPEL DESTE ARQUIVO: Entrada principal: adiciona somente a pasta cinematica e abre a central.
% SE O PROFESSOR PERGUNTAR: este arquivo apenas abre o programa.
% Nao contem modelo matematico; veja cinematica/docs/GUIA_APRESENTACAO.md.
% Entrada do trabalho de cinematica, sem dependencias de dinamica.
raiz=fileparts(mfilename('fullpath'));
addpath(fullfile(raiz,'cinematica'),'-begin');
fig=app_simulador_robotica;
end
