classdef JanelasRobotica
% PAPEL DESTE ARQUIVO: Configuracao, ciclo de vida e diagnostico das janelas MATLAB.
methods (Static)
    %% aplicar_tema_escuro
    function aplicar_tema_escuro(fig)
    % PAPEL DESTE ARQUIVO: Ajusta cores dos controles e graficos.
    % SE O PROFESSOR PERGUNTAR: E somente apresentacao visual; nao altera juntas, pose nem
    % resultados.
    % APLICAR_TEMA_ESCURO Explicita o tema sem depender do tema do MATLAB/SO.
    % Preserva cores funcionais dos botoes e cores explicitas dos graficos.
    % Percorre apenas os filhos publicos dos conteineres. Entrar nos eixos
    % consulta primitivas internas do cliente grafico sem mudar o tema da UI.
    aplicarTemaFilhos(fig);
    end

    %% area_rolavel_responsiva
    function conteudo=area_rolavel_responsiva(pai,tamanhoMinimo)
    % PAPEL DESTE ARQUIVO: Cria area com rolagem para telas menores.
    % SE O PROFESSOR PERGUNTAR: Nao representa espaco fisico: o tamanho aqui e de controles em
    % pixels.
    % AREA_ROLAVEL_RESPONSIVA Mantem controles acessiveis em janelas pequenas.
    % Em telas maiores o conteudo acompanha a area disponivel. Abaixo do
    % tamanho util minimo, habilita rolagem em vez de comprimir/recortar campos.
    wrap=uigridlayout(pai,[1 1]);wrap.Padding=[0 0 0 0];
    viewport=uipanel(wrap,'BorderType','none','Scrollable','on',...
        'AutoResizeChildren','off','Tag','ViewportResponsivo');
    conteudo=uipanel(viewport,'BorderType','none','Units','pixels',...
        'Position',[1 1 tamanhoMinimo(1) tamanhoMinimo(2)],'Tag','CanvasResponsivo');
    setappdata(viewport,'LayoutEmAtualizacao',false);fig=ancestor(viewport,'figure');
    viewport.SizeChangedFcn=@redimensionar;
    redimensionar(viewport,[]);

        function redimensionar(src,~)
            if ~JanelasRobotica.objeto_grafico_ativo(src) || ~JanelasRobotica.objeto_grafico_ativo(conteudo) || ~JanelasRobotica.objeto_grafico_ativo(fig),return,end
            if isequal(getappdata(src,'LayoutEmAtualizacao'),true),return,end
            if isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
            area=src.InnerPosition;
            if numel(area)~=4 || any(~isfinite(area)) || any(area(3:4)<=0),return,end
            setappdata(src,'LayoutEmAtualizacao',true);
            liberar=onCleanup(@()liberarAtualizacao(src));
            % Reserva espaco para as barras sem depender da escala do SO.
            largura=max(tamanhoMinimo(1),area(3)-20);
            altura=max(tamanhoMinimo(2),area(4)-20);
            nova=[1 1 largura altura];
            if any(abs(conteudo.Position-nova)>.5),conteudo.Position=nova;end
        end
    end

    %% fechar_janela_segura
    function fechar_janela_segura(fig)
    % PAPEL DESTE ARQUIVO: Fecha janelas e limpa recursos associados.
    % SE O PROFESSOR PERGUNTAR: E suporte de interface, sem modelo cinematico.
    % FECHAR_JANELA_SEGURA Fecha somente uma figura, sem inspecionar suas primitivas.
    % DeleteFcn do app continua ativo para encerrar seus proprios timers.
    if ~JanelasRobotica.objeto_grafico_ativo(fig) || ~isgraphics(fig,'figure'),return,end
    setappdata(fig,'EncerrandoSimulador',true);
    try
        fig.CloseRequestFcn=[];
        fig.SizeChangedFcn=[];
        % Somente a classe publica Panel possui callbacks de tamanho usados
        % pelo projeto. Nao percorra AnnotationPane, eixos ou primitivas internas.
        paineis=findall(fig,'Type','uipanel');
        for k=1:numel(paineis)
            if JanelasRobotica.objeto_grafico_ativo(paineis(k)),paineis(k).SizeChangedFcn=[];end
        end
    catch ME
        if isgraphics(fig,'figure'),delete(fig);end
        rethrow(ME);
    end
    if isgraphics(fig,'figure'),delete(fig);end
    end

    %% objeto_grafico_ativo
    function ativo=objeto_grafico_ativo(objeto)
    % PAPEL DESTE ARQUIVO: Confere se um objeto grafico ainda pode ser usado.
    % SE O PROFESSOR PERGUNTAR: Previne callbacks em janelas fechadas; nao calcula cinematica.
    % OBJETO_GRAFICO_ATIVO Consulta defensiva para classes graficas heterogeneas.
    % Objetos internos podem ser graficos sem expor a propriedade BeingDeleted.
    ativo=isscalar(objeto) && isgraphics(objeto);
    if ativo && isprop(objeto,'BeingDeleted')
        ativo=strcmp(objeto.BeingDeleted,'off');
    end
    end

    %% posicao_janela_segura
    function posicao=posicao_janela_segura(tamanho,area)
    % PAPEL DESTE ARQUIVO: Le monitor e limita o tamanho da janela em pixels.
    % SE O PROFESSOR PERGUNTAR: Resolucao de tela e geometria do robo sao grandezas diferentes; esta
    % funcao afeta apenas a interface.
    % POSICAO_JANELA_SEGURA Limita e centraliza uma janela em pixels.
    % Area opcional [x y largura altura] permite testes sem criar janelas.
    % Preserva a origem do monitor, inclusive coordenadas negativas.
    % Usa pixels logicos reportados pelo MATLAB, nao polegadas.
    % Reserva margens para moldura/barras e nao maximiza automaticamente.
    if nargin<2
        raiz=groot;unidade=raiz.Units;
        restaurar=onCleanup(@()set(raiz,'Units',unidade));
        raiz.Units='pixels';
        monitores=raiz.MonitorPositions;ponteiro=raiz.PointerLocation;
        if isempty(monitores) || size(monitores,2)~=4 || any(~isfinite(monitores(:))) || any(any(monitores(:,3:4)<=0))
            monitores=raiz.ScreenSize;
        end
        idx=find(ponteiro(1)>=monitores(:,1) & ponteiro(1)<monitores(:,1)+monitores(:,3) & ...
            ponteiro(2)>=monitores(:,2) & ponteiro(2)<monitores(:,2)+monitores(:,4),1);
        if isempty(idx),idx=1;end
        area=monitores(idx,:);
        if JanelasRobotica.matlab_online()
            % No MATLAB Online as janelas ficam dentro do navegador, abaixo
            % da barra de ferramentas do MATLAB: reserva essa faixa.
            area(4)=max(320,area(4)-230);
        end
    end
    if ~isnumeric(tamanho) || ~isreal(tamanho) || numel(tamanho)~=2 || any(~isfinite(tamanho)) || any(tamanho<=0) || ...
            ~isnumeric(area) || ~isreal(area) || numel(area)~=4 || any(~isfinite(area)) || any(area(3:4)<=0)
        error('Informe tamanho positivo [largura altura] e area finita [x y largura altura].');
    end
    mx=min(20,max(0,(area(3)-1)/4));my=min(60,max(0,(area(4)-1)/4));
    % Abre menor que a area util: a janela nao cobre a tela inteira e os
    % controles continuam acessiveis pela rolagem quando faltar espaco.
    largura=min(tamanho(1),.85*(area(3)-2*mx));altura=min(tamanho(2),.82*(area(4)-2*my));
    posicao=[area(1)+(area(3)-largura)/2 area(2)+(area(4)-altura)/2 largura altura];
    end

    %% matlab_online
    function sim=matlab_online()
    % Indica se o programa roda no MATLAB Online (navegador). Funcao interna
    % do MATLAB consultada com protecao: versoes sem ela retornam falso.
    sim=false;
    try
        sim=logical(matlab.internal.environment.context.isMATLABOnline);
    catch
    end
    end

    %% registrar_erro_simulador
    function caminho=registrar_erro_simulador(erro,contexto)
    % PAPEL DESTE ARQUIVO: Registra falhas com contexto para diagnostico.
    % SE O PROFESSOR PERGUNTAR: Uma mensagem registrada nao e resultado aprovado; confira a causa
    % antes de apresentar.
    % REGISTRAR_ERRO_SIMULADOR Preserva erros mesmo se a interface nao abrir.
    if nargin<2,contexto='Simulador de robotica';end
    caminho=fullfile(fileparts(mfilename('fullpath')),'robotica_ultimo_erro.txt');
    relatorio=getReport(erro,'extended','hyperlinks','off');
    texto=sprintf('%s\nMATLAB: %s\nPasta: %s\nApp: %s\nLayout: %s\n\n%s\n',...
        char(contexto),version,pwd,which('app_cadeias_abertas_com_pulso'),which('JanelasRobotica'),relatorio);
    fprintf(2,'\n%s\n',texto);
    try
        fid=fopen(caminho,'w','n','UTF-8');
        if fid<0
            caminho=fullfile(tempdir,'robotica_ultimo_erro.txt');
            fid=fopen(caminho,'w','n','UTF-8');
        end
        if fid<0,caminho='';return,end
        limpar=onCleanup(@()fclose(fid));
        fprintf(fid,'%s',texto);
        fprintf(2,'Relatorio salvo em: %s\n',caminho);
    catch
        % Uma falha de gravacao nunca deve substituir a excecao original.
        caminho='';
    end
    end
end
end
function liberarAtualizacao(src)
% Funcao local sem workspace partilhado com o callback de redimensionar.
if JanelasRobotica.objeto_grafico_ativo(src)
    setappdata(src,'LayoutEmAtualizacao',false);
end
end

function aplicarTemaFilhos(pai)
objetos=pai.Children;
for k=1:numel(objetos)
    o=objetos(k);nome=class(o);
    if startsWith(nome,'matlab.ui.container.')
        if isprop(o,'BackgroundColor'),o.BackgroundColor=[.12 .13 .16];end
        aplicarTemaFilhos(o);
    elseif startsWith(nome,'matlab.ui.control.')
        % Titulos de bloco das abas de entrada mantem a cor de destaque.
        if isprop(o,'FontColor')
            if strcmp(o.Tag,'TituloBloco'),o.FontColor=[.45 .75 1];else,o.FontColor=[.90 .92 .95];end
        end
        if isprop(o,'BackgroundColor')
            if isa(o,'matlab.ui.control.Button')
                cor=o.BackgroundColor;
                if max(cor)-min(cor)<.02,o.BackgroundColor=[.20 .24 .30];end
            else
                o.BackgroundColor=[.16 .18 .22];
            end
        end
    end
end
end
