function fig=app_simulador_robotica(mostrarJanela)
% PAPEL DESTE ARQUIVO: Central de escolha entre cadeias abertas e Stewart.
% SE O PROFESSOR PERGUNTAR: Este arquivo organiza a navegacao; os calculos ficam nos
% planejadores e funcoes_stewart.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% APP_SIMULADOR_ROBOTICA - entrada unica para os simuladores do projeto.
% Reune, em um mesmo pacote, a familia de cadeia aberta (3, 4 e 6 GL) e a
% plataforma de Stewart 6-UPS. Cada familia abre sua interface propria porque possuem
% cinematica, variaveis de junta e graficos fisicamente diferentes.

if verLessThan('matlab','9.7'),error('robotica:VersaoNaoSuportada','Requer MATLAB R2019b ou posterior; execute verificar_simulador_robotica(''ambiente'').');end
if nargin<1,mostrarJanela=true;end
validateattributes(mostrarJanela,{'logical'},{'scalar'});
inicioPreparacao=tic;
fig=[];
try
fig=uifigure('Visible','off','Resize','on','Name','Simulador de robótica - cadeia aberta 3/4/6 GL e Stewart', ...
    'Position',JanelasRobotica.posicao_janela_segura([1000 650]),'Color',[.10 .11 .13]);

try
    fig.AutoResizeChildren='off';
catch
end

canvas=JanelasRobotica.area_rolavel_responsiva(fig,[1000 650]);
g=uigridlayout(canvas,[3 1]);
g.RowHeight={96,'1x',52};
g.Padding=[18 18 18 18];
g.RowSpacing=12;

cab=uipanel(g,'BorderType','none','BackgroundColor',[.12 .12 .12]);
gc=uigridlayout(cab,[3 1]);
gc.RowHeight={34,24,22};
gc.Padding=[0 0 0 0];
uilabel(gc,'Text','Central do simulador de robotica', ...
    'FontSize',22,'FontWeight','bold','FontColor',[.92 .92 .92]);
uilabel(gc,'Text','Escolha a arquitetura do robo que deseja estudar.', ...
    'FontSize',13,'FontColor',[.75 .75 .75]);
uilabel(gc,'Text','Plano, trajetoria, espaco de trabalho, graficos, matrizes, Jacobianos e verificacoes permanecem no mesmo pacote.', ...
    'FontSize',11,'FontColor',[.55 .70 .82]);

% Dois cartões tornam a escolha direta, sem depender de um menu suspenso.
cards=uipanel(g,'BorderType','none','BackgroundColor',[.12 .12 .12]);
cards.Layout.Row=2;
gcards=uigridlayout(cards,[1 2]);
gcards.ColumnWidth={'1x','1x'};gcards.Padding=[0 0 0 0];gcards.ColumnSpacing=16;

abertas=uipanel(gcards,'Title','CADEIA ABERTA','ForegroundColor',[.25 .72 1], ...
    'BackgroundColor',[.14 .15 .18]);
ga=uigridlayout(abertas,[6 1]);ga.RowHeight={32,28,44,'1x',38,38};ga.Padding=[18 16 18 16];ga.RowSpacing=8;
uilabel(ga,'Text','PPP, RPP, RRP, SCARA e RRR','FontSize',17,'FontWeight','bold','FontColor',[.92 .92 .92]);
uilabel(ga,'Text','Escolha sem pulso (3 GL) ou com pulso (4/6 GL)','FontSize',12,'FontColor',[.35 .75 1]);
uilabel(ga,'Text','Selecione o modelo dentro do app e simule cinemática direta/inversa, plano, trajetória e orientação.', ...
    'WordWrap','on','FontColor',[.82 .82 .82]);
uilabel(ga,'Text','Sem pulso mantém a versão já validada de 3 GL. Com pulso adiciona Rz para PPP/SCARA e três rotações para RPP/RRP/RRR.', ...
    'WordWrap','on','FontColor',[.67 .67 .67]);
bAbrir3=uibutton(ga,'Text','Abrir cadeia aberta sem pulso (3 GL)','FontWeight','bold', ...
    'ButtonPushedFcn',@abrirAbertas);
bAbrirPulso=uibutton(ga,'Text','Abrir cadeia aberta com pulso (4/6 GL)','FontWeight','bold', ...
    'ButtonPushedFcn',@abrirAbertasComPulso);

stewart=uipanel(gcards,'Title','CADEIA FECHADA','ForegroundColor',[1 .68 .18], ...
    'BackgroundColor',[.14 .15 .18]);
gs=uigridlayout(stewart,[5 1]);gs.RowHeight={32,34,44,'1x',38};gs.Padding=[18 16 18 16];gs.RowSpacing=8;
uilabel(gs,'Text','Plataforma de Stewart 6-UPS','FontSize',17,'FontWeight','bold','FontColor',[.92 .92 .92]);
uilabel(gs,'Text','Seis atuadores prismáticos','FontSize',12,'FontColor',[1 .72 .25]);
uilabel(gs,'Text','Simule a plataforma móvel, pose, orientação, limites dos atuadores, plano e trajetória.', ...
    'WordWrap','on','FontColor',[.82 .82 .82]);
uilabel(gs,'Text','Inclui espaço de trabalho, animações 2D/3D, comparação, singularidade, perfil temporal, matrizes e Jacobiano.', ...
    'WordWrap','on','FontColor',[.67 .67 .67]);
bAbrirStewart=uibutton(gs,'Text','Abrir plataforma de Stewart','FontWeight','bold', ...
    'ButtonPushedFcn',@abrirStewart);

rodape=uigridlayout(g,[1 4]);
rodape.ColumnWidth={'1x','1x','1x','1x'};
rodape.Padding=[0 0 0 0];
uibutton(rodape,'Text','Guia de apresentacao','ButtonPushedFcn',@(~,~)web(...
    'https://github.com/BlackLotus127/Cinematica/blob/main/cinematica/docs/GUIA_APRESENTACAO.md','-browser'));
bVerificar=uibutton(rodape,'Text','Verificar todos os calculos', ...
    'ButtonPushedFcn',@verificarTodos);
bDiagnosticar=uibutton(rodape,'Text','Diagnosticar ambiente', ...
    'ButtonPushedFcn',@diagnosticarAmbiente);
bFechar=uibutton(rodape,'Text','Fechar central','ButtonPushedFcn',@(~,~)JanelasRobotica.fechar_janela_segura(fig));
fig.CloseRequestFcn=@(~,~)JanelasRobotica.fechar_janela_segura(fig);
try
    bAbrir3.BackgroundColor=[.08 .36 .63];bAbrir3.FontColor=[1 1 1];
    bAbrirPulso.BackgroundColor=[.08 .48 .72];bAbrirPulso.FontColor=[1 1 1];
    bAbrirStewart.BackgroundColor=[.62 .35 .08];bAbrirStewart.FontColor=[1 1 1];
    bVerificar.BackgroundColor=[.16 .36 .28];bVerificar.FontColor=[1 1 1];
    bDiagnosticar.BackgroundColor=[.18 .24 .34];bDiagnosticar.FontColor=[1 1 1];
    bFechar.BackgroundColor=[.30 .16 .16];bFechar.FontColor=[1 1 1];
catch
end

JanelasRobotica.aplicar_tema_escuro(fig);

if mostrarJanela
    % Prepara o estado final antes de expor a janela ao usuario.
    % Tamanho inicial limitado; maximizar e uma escolha manual do usuario.
    drawnow nocallbacks;
    fig.Visible='on';
end
setappdata(fig,'TempoPreparacaoSegundos',toc(inicioPreparacao));
if mostrarJanela
    fprintf('[INFO] Interface preparada em %.2f s (tempo do codigo; renderizacao web adicional).\n',getappdata(fig,'TempoPreparacaoSegundos'));
end
catch ME
    JanelasRobotica.registrar_erro_simulador(ME,'Inicializacao: app_simulador_robotica.m');
    if isgraphics(fig),JanelasRobotica.fechar_janela_segura(fig);end
    rethrow(ME);
end

    function abrirAbertas(~,~)
        abrirModulo('SemPulso',@()app_cadeias_abertas_com_pulso('Sem pulso (3 GL)'));
    end

    function abrirAbertasComPulso(~,~)
        abrirModulo('ComPulso',@()app_cadeias_abertas_com_pulso('Com pulso (4/6 GL)'));
    end

    function abrirStewart(~,~)
        abrirModulo('Stewart',@()app_stewart());
    end

    function abrirModulo(chave,construir)
        if ~isgraphics(fig) || isequal(getappdata(fig,'AbrindoModulo'),true),return,end
        aberta=getappdata(fig,chave);
        if isscalar(aberta) && isgraphics(aberta,'figure')
            figure(aberta);
            return
        end
        setappdata(fig,'AbrindoModulo',true);
        botoes=[bAbrir3 bAbrirPulso bAbrirStewart];
        set(botoes,'Enable','off');
        liberar=onCleanup(@()liberarAbertura(botoes));
        try
            progresso=uiprogressdlg(fig,'Title','Abrindo simulador',...
                'Message','Preparando os paineis e graficos...','Indeterminate','on');
            limpar=onCleanup(@()delete(progresso));
            drawnow nocallbacks;
            aberta=construir();
            clear limpar
            if isgraphics(fig),setappdata(fig,chave,aberta);end
            figure(aberta);
            drawnow nocallbacks;
        catch ME
            if exist('limpar','var'),clear limpar,end
            JanelasRobotica.registrar_erro_simulador(ME,'Central do simulador');
            if isgraphics(fig),uialert(fig,ME.message,'Erro ao abrir simulador');end
        end
    end

    function liberarAbertura(botoes)
        if isgraphics(fig)
            setappdata(fig,'AbrindoModulo',false);
            set(botoes(isgraphics(botoes)),'Enable','on');
        end
    end

    function verificarTodos(~,~)
        if ~isgraphics(fig),return,end
        try
            verificar_simulador_robotica;
            uialert(fig,'Todas as verificacoes numericas foram concluidas sem erro. Consulte a Command Window para os detalhes.','Verificacao concluida');
        catch ME
            JanelasRobotica.registrar_erro_simulador(ME,'Central do simulador');
            if ~isgraphics(fig),return,end
            uialert(fig,sprintf('Uma verificacao encontrou problema:\n%s',ME.message), ...
                'Revisar verificacao');
        end
    end

    function diagnosticarAmbiente(~,~)
        if ~isgraphics(fig),return,end
        try
            verificar_simulador_robotica('ambiente');
            uialert(fig,'Diagnostico exibido na Command Window. Se houver alerta, leia-o antes de apresentar.','Diagnostico do ambiente');
        catch ME
            JanelasRobotica.registrar_erro_simulador(ME,'Central do simulador');
            if ~isgraphics(fig),return,end
            uialert(fig,ME.message,'Falha no diagnostico');
        end
    end
end
