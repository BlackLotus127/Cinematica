function fig=app_robotica_integrada()
% Entrada unica. Cinematica e dinamica conservam suas interfaces proprias.
raiz=fileparts(mfilename('fullpath'));
cd(raiz); % Evita que a pasta atual dinamica tenha precedencia sobre app_stewart.
addpath(fullfile(raiz,'dinamica'),'-end');
addpath(fullfile(raiz,'cinematica'),'-begin');
addpath(fullfile(raiz,'integracao'),'-begin');
fig=app_simulador_robotica;
end
