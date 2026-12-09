function verificar_simulador_robotica
% VERIFICAR_SIMULADOR_ROBOTICA - valida todos os robos do pacote unificado.
% Executa as verificacoes numericas da familia aberta e da Stewart 6-UPS.

raiz=fileparts(mfilename('fullpath'));
addpath(raiz,'-begin');
verificar_referencial_ferramenta;
fprintf('--- Regressões de interface e dados ---\n');
verificar_regressoes;
fprintf('--- Superficies espaciais ---\n');
verificar_superficies;
fprintf('--- Cadeias abertas ---\n');
verificar_simulador_cadeias_abertas;
fprintf('\n--- Cadeias abertas com pulso (4/6 GL) ---\n');
verificar_simulador_6gl;
verificar_planejamento_rrr_robusto;
fprintf('\n--- Plataforma de Stewart 6-UPS ---\n');
verificar_stewart;
fprintf('\nVerificacao global concluida: todos os robos passaram.\n');
end
