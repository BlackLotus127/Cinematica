function fig=app_robotica_cinematica()
% Entrada do trabalho de cinematica, sem dependencias de dinamica.
raiz=fileparts(mfilename('fullpath'));
addpath(fullfile(raiz,'cinematica'),'-begin');
fig=app_simulador_robotica;
end
