function diagnosticar_compatibilidade
% PAPEL DESTE ARQUIVO: Confere versao MATLAB, recursos e arquivos necessarios.
% SE O PROFESSOR PERGUNTAR: Um ambiente compativel nao comprova que a cinematica esta correta;
% execute tambem as verificacoes numericas.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% DIAGNOSTICAR_COMPATIBILIDADE - confere requisitos do simulador neste PC.
% Execute antes da apresentacao em outro computador ou use o botao da
% central. Nao altera configuracoes nem abre janelas.

raiz=fileparts(mfilename('fullpath'));
fprintf('--- Diagnostico do simulador de robotica ---\n');
fprintf('MATLAB: %s (release %s)\n',version,version('-release'));

% uigridlayout e o recurso mais novo indispensavel a este projeto.
if verLessThan('matlab','9.7')
    error(['Este simulador requer MATLAB R2019b ou mais novo. ', ...
        'A versao instalada nao possui todos os recursos de layout usados pelo app.']);
end
fprintf('[OK] Versao atende ao minimo base R2019b; conferindo recursos da interface.\n');

recursos={'uifigure','uigridlayout','uiaxes','tiledlayout','timer','uiconfirm','readmatrix','uispinner','vecnorm'};
for k=1:numel(recursos)
    % Em MATLAB Online, algumas funcoes de graficos podem ser entregues
    % como P-code, class method ou recurso interno; seus codigos de EXIST
    % nao sao necessariamente 2 (arquivo M) nem 5 (builtin). Qualquer
    % valor diferente de zero significa que o recurso foi localizado.
    if exist(recursos{k},'file')==0 && exist(recursos{k},'builtin')==0
        error('Recurso MATLAB ausente: %s.',recursos{k});
    end
end
% Metadados publicos: nao cria figuras nem inicia renderer/timers.
conferirPropriedades('matlab.ui.container.Panel',{'Scrollable','AutoResizeChildren','SizeChangedFcn'});
conferirPropriedades('matlab.ui.control.Label',{'WordWrap'});
conferirPropriedades('matlab.ui.container.GridLayout',{'RowHeight','ColumnWidth','Padding'});
fprintf('[OK] Componentes e propriedades essenciais disponiveis (sem abrir janelas).\n');

% Reusa o inventario unico, sem duplicar listas que podem divergir.
arquivos=verificar_simulador_robotica('listar');
for k=1:numel(arquivos)
    if exist(fullfile(raiz,arquivos{k}),'file')~=2
        error('Arquivo obrigatorio ausente: %s.',arquivos{k});
    end
end
fprintf('[OK] Todos os arquivos essenciais estao na mesma pasta.\n');

try
    tela=get(groot,'ScreenSize');
    fprintf('Area grafica informada pelo MATLAB: %.0f x %.0f pixels.\n',tela(3),tela(4));
catch
    fprintf('Area grafica: nao informada por este ambiente remoto.\n');
end

if exist('exportgraphics','file')==0 && exist('exportgraphics','builtin')==0
    fprintf('[AVISO] Exportar imagem PNG pode nao estar disponivel nesta versao; a simulacao continua funcionando.\n');
end
fprintf('[INFO] Tamanhos usam pixels reportados pelo MATLAB; polegadas nao definem a area util.\n');
fprintf('[INFO] Janelas iniciam limitadas e sem maximizacao automatica. Zoom/DPI e navegador requerem conferencia visual.\n');
fprintf(['[INFO] Layout com grids e areas rolaveis disponivel. Execute ', ...
    'verificar_simulador_robotica(''interface'') e confira a interface no seu MATLAB.\n']);
fprintf('Diagnostico concluido. Pode executar app_simulador_robotica.\n');
end

function conferirPropriedades(nome,requeridas)
c=meta.class.fromName(nome);
if isempty(c),error('robotica:RecursoAusente','Classe de interface ausente: %s.',nome);end
p=c.PropertyList;if iscell(p),p=[p{:}];end
nomes={p.Name};ausentes=setdiff(requeridas,nomes);
if ~isempty(ausentes)
    error('robotica:RecursoAusente','Esta instalacao nao oferece %s em %s. Atualize o MATLAB; versao minima nao substitui recursos.',strjoin(ausentes,', '),nome);
end
end
