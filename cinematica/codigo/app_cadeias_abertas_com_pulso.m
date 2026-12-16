function f=app_cadeias_abertas_com_pulso(modoInicial,mostrarJanela)
% PAPEL DESTE ARQUIVO: Le entradas, escolhe o planejador e mostra animacao, erros e matrizes.
% SE O PROFESSOR PERGUNTAR: A interface nao resolve tudo aqui: procure
% planejar_cadeia_aberta_plano, planejar_antropomorfico_plano e planejar_manipuladores_6gl.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% APP_CADEIAS_ABERTAS_COM_PULSO - interface completa para 3, 4 e 6 GL.
% O RRR usa seu planejador especializado; PPP, RPP, RRP e SCARA usam o
% planejador comum, preservando plano {F}, celula {W} e os graficos.

% A central pode abrir diretamente a configuracao sem pulso ou com pulso.
% A chamada sem argumento preserva a configuracao didatica de 3 GL.
if verLessThan('matlab','9.7'),error('robotica:VersaoNaoSuportada','Requer MATLAB R2019b ou posterior; execute verificar_simulador_robotica(''ambiente'').');end
if nargin<1 || ~ismember(char(modoInicial),{'Sem pulso (3 GL)','Com pulso (4/6 GL)'})
    modoInicial='Sem pulso (3 GL)';
end

% Comeca em tamanho limitado e redimensionavel, sem maximizacao automatica.
% A rolagem preserva os controles em notebook, DPI alto e MATLAB Online.
if nargin<2,mostrarJanela=true;end
validateattributes(mostrarJanela,{'logical'},{'scalar'});
inicioPreparacao=tic;
f=[];
try
f=uifigure('Visible','off','Resize','on','Name','Simulador de cadeias abertas - 3, 4 e 6 GL','Position',JanelasRobotica.posicao_janela_segura([1180 780]),...
    'Color',[.10 .11 .13]);

% O grid e o SizeChangedFcn fazem o redimensionamento responsivo.
% AutoResizeChildren precisa ficar desligado para o callback poder executar.
try
    f.AutoResizeChildren='off';
catch
end
% Estado criado antes de qualquer componente. Assim, um erro visual nunca
% deixa os callbacks de parar/reiniciar sem as variaveis necessarias.
out=[];workspaceCfg=[];workspaceFig=[]; timerAnim=[]; estado=[]; parado=false; animacaoId=0;modoFoco=false;fechando=false;
inicializando=true;
setappdata(f,'CalculoEmAndamento',false);
f.CloseRequestFcn=@fechar;f.DeleteFcn=@quandoExcluir;
% A interface pode exibir graus ou radianos; os planejadores recebem
% sempre radianos depois da conversao centralizada em lerCfg.
unidadeAngular='rad';
% Cada janela encerra somente o seu timer em fechar().
% Minimo menor que um notebook comum (1366x768): as abas de entrada ja
% rolam por dentro, entao a janela so rola inteira em telas bem pequenas.
canvas=JanelasRobotica.area_rolavel_responsiva(f,[900 560]);
g=uigridlayout(canvas,[1 2]);g.ColumnWidth={360,'1x'};g.Padding=[6 6 6 6];
% Uma unica area lateral: em telas baixas, separar entradas e botoes em
% dois paineis empilhados deixava os ultimos campos (como Cotovelo) fora
% da tela. As acoes agora ficam em uma guia propria.
% Entradas rolaveis em cima e acoes fixas embaixo: os botoes principais
% permanecem sempre acessiveis, sem precisar abrir uma guia especifica.
% Reserva altura suficiente para que a mensagem abaixo de SIMULAR nunca
% seja recortada. As entradas continuam acessiveis por rolagem nas abas.
lado=uigridlayout(g,[2 1]);lado.RowHeight={'1x',368};lado.Padding=[0 0 0 0];lado.RowSpacing=6;
pIn=uipanel(lado,'Title','Entradas do manipulador','BackgroundColor',[.13 .14 .17],...
    'ForegroundColor',[.85 .90 .96]);
pIn.Layout.Row=1;
% O painel externo apenas contem as abas. A rolagem precisa ficar DENTRO
% de cada aba: caso contrario a area que ultrapassa a altura da aba fica
% recortada em monitores menores, mesmo quando o painel externo rola.
try
    % A rolagem pertence a cada aba. Em alguns releases, rolar este painel
    % externo junto com as abas internas fazia o ultimo controle parecer
    % recortado em telas pequenas/DPI alto.
    pIn.Scrollable='off';
catch
end
pg=uigridlayout(pIn,[2 1]);pg.RowHeight={30,'1x'};pg.Padding=[2 2 2 2];
cabTarefa=uigridlayout(pg,[1 2]);cabTarefa.Padding=[0 0 0 0];cabTarefa.ColumnWidth={90,'1x'};
uilabel(cabTarefa,'Text','Tipo de tarefa');
catalogo=Trajetorias.catalogo();
DominioTarefa=uidropdown(cabTarefa,'Items',[{'No plano'} catalogo.superficie.rotulos],'ItemsData',[{'plano'} catalogo.superficie.valores],...
    'Value','plano','Tag','TipoTarefa','ValueChangedFcn',proteger(@mudarDominioTarefa));
tabsIn=uitabgroup(pg);tg=uitab(tabsIn,'Title','Geometria e IK');tp=uitab(tabsIn,'Title','Plano e trajetoria');tw=uitab(tabsIn,'Title','Celula de producao {W}');taAtalhos=uitab(tabsIn,'Title','Atalhos');
tsSuperficie=uitab(tabsIn,'Title','Superficies');camposSuperficie=PaineisRobotica.painel_superficie(tsSuperficie,[.30;0;0],@ativarTarefaSuperficie,'X',@referencialTarefaENuvem);
taAssistencia=uitab(tabsIn,'Title','Assistencia');assistencia=PaineisRobotica.painel_assistencia(taAssistencia,@(s,e)executarBotao(@proporAlternativa,s,e),@(s,e)executarBotao(@restaurarTarefa,s,e));
% Cada guia possui seu proprio painel rolavel. Isso preserva, por exemplo,
% os campos Ombro e Cotovelo em telas baixas e com DPI alto.
% Cada guia recebe um painel interno mais alto que a area visivel. Assim,
% a rolagem e real mesmo quando o MATLAB recalcula o tamanho dos filhos de
% um GridLayout (a causa de Cotovelo e os ultimos campos ficarem cortados).
% 20 linhas de geometria, incluindo os valores do pulso. A altura fixa
% maior cria uma area realmente rolavel em telas baixas/DPI alto.
pgGeom=criarConteudoRolavel(tg,510);
pgPlano=criarConteudoRolavel(tp,720);
pgMundo=criarConteudoRolavel(tw,170);
pgAtalhos=criarConteudoRolavel(taAtalhos,390);
% Linhas compactas: em monitores de menor altura ou com escala de 125/150%
% todos os campos de Geometria/IK cabem; se ainda faltar altura, o painel
% da propria aba fornece rolagem. Isso evita esconder o seletor Cotovelo.
zg=uigridlayout(pgGeom,[21 2]);zg.RowHeight=repmat({22},1,21);zg.ColumnWidth={172,'1x'};zg.Padding=[6 3 6 3];zg.RowSpacing=1;
zp=uigridlayout(pgPlano,[27 2]);zp.RowHeight=repmat({22},1,27);zp.ColumnWidth={172,'1x'};zp.Padding=[6 3 6 3];zp.RowSpacing=1;
zw=uigridlayout(pgMundo,[4 2]);zw.RowHeight=repmat({22},1,4);zw.ColumnWidth={172,'1x'};zw.Padding=[6 3 6 3];zw.RowSpacing=1;

lblTipoRobo=uilabel(zg,'Text','Manipulador'); TipoRobo=uidropdown(zg,'Tag','TipoRobo','Items',{'Antropomorfico RRR','Cartesiano PPP','Cilindrico RPP','Esferico RRP','SCARA RRP'},'Value','Antropomorfico RRR','ValueChangedFcn',proteger(@mudarRobo));
lblModoGL=uilabel(zg,'Text','Com ou sem pulso'); ModoGL=uidropdown(zg,'Items',{'Sem pulso (3 GL)','Com pulso (4/6 GL)'},'Value',modoInicial,'ValueChangedFcn',proteger(@mudarModoGL));
lblQP0=uilabel(zg,'Text','Pulso: juntas iniciais [rad]'); QP0=uieditfield(zg,'text','Value','[0 0 0]');
lblQPmin=uilabel(zg,'Text','Pulso: limite mínimo [rad]'); QPmin=uieditfield(zg,'text','Value','[-3.1416 -3.1416 -3.1416]');
lblQPmax=uilabel(zg,'Text','Pulso: limite máximo [rad]'); QPmax=uieditfield(zg,'text','Value','[3.1416 3.1416 3.1416]');
lblComprimentos=uilabel(zg,'Text','Tamanho dos elos [m]'); L=uieditfield(zg,'text','Value','[0.30 0.45 0.35]');
lblMassas=uilabel(zg,'Text','Massas dos elos [kg]'); Massas=uieditfield(zg,'text','Value','[1 1 1]');
lblE1=uilabel(zg,'Text','Desvio no fim do elo 1 [m]'); E1=uieditfield(zg,'text','Value','[0 0 0]');
lblE2=uilabel(zg,'Text','Desvio no fim do elo 2 [m]'); E2=uieditfield(zg,'text','Value','[0 0 0]');
lblE3=uilabel(zg,'Text','Desvio no fim do elo 3 [m]'); E3=uieditfield(zg,'text','Value','[0 0 0]');
lblET=uilabel(zg,'Text','Desvio da ponta (TCP) [m]'); ET=uieditfield(zg,'text','Value','[0 0 0]');
% A semente coincide com PiF para o ramo padrao: ombro direito/cotovelo acima.
lblQ0=uilabel(zg,'Text','Juntas iniciais [rad]'); Q0=uieditfield(zg,'text','Value','[0 -1.012647 2.258702]');
lblQmin=uilabel(zg,'Text','Limite mínimo juntas [rad]'); Qmin=uieditfield(zg,'text','Value','[-3.1416 -3.1416 -3.1416]');
lblQmax=uilabel(zg,'Text','Limite máximo juntas [rad]'); Qmax=uieditfield(zg,'text','Value','[3.1416 3.1416 3.1416]');
lblOmbro=uilabel(zg,'Text','Solução: ombro'); Ombro=uidropdown(zg,'Items',{'automatico','direito','esquerdo'},'Value','automatico');
lblCotovelo=uilabel(zg,'Text','Solução: cotovelo'); Cotovelo=uidropdown(zg,'Items',{'automatico','acima','abaixo'},'Value','automatico');
lblLPulso=uilabel(zg,'Text','Comprimento do pulso l_p [m]'); LPulso=uieditfield(zg,'numeric','Value',0.08,'Limits',[0 inf]);
lblLEfetuador=uilabel(zg,'Text','Comprimento do efetuador l_e [m]'); LEfetuador=uieditfield(zg,'numeric','Value',0.12,'Limits',[0 inf]);
lblEixosPulso=uilabel(zg,'Text','Eixos do pulso'); EixosPulso=uidropdown(zg,'Items',{'X-Y-X (antropomorfico)'},'Value','X-Y-X (antropomorfico)');
lblPadraoPulso=uilabel(zg,'Text','Valores do pulso'); bPadraoPulso=uibutton(zg,'Text','Restaurar padrão deste robô','ButtonPushedFcn',proteger(@restaurarPadraoPulso));
lblUnidade=uilabel(zg,'Text','Unidade dos ângulos'); UnidadeAngular=uidropdown(zg,'Items',{'Radianos (rad)','Graus (°)'},'Value','Radianos (rad)','ValueChangedFcn',proteger(@mudarUnidadeAngular));
LPulso.Tooltip='l_p: distancia do centro do pulso ate a flange, no eixo x terminal.';
LEfetuador.Tooltip='l_e: distancia da flange ate a extremidade/garra, no eixo x terminal.';
EixosPulso.Tooltip='Sequencia fisica das articulacoes do pulso. Padrao X-Y-X nos pulsos de tres eixos (antropomorfico, cilindrico e esferico), como no relatorio.';
QP0.Tooltip='Postura inicial/neutra das juntas do pulso, na unidade angular selecionada.';
QPmin.Tooltip='Limites inferiores das juntas do pulso, na unidade angular selecionada.';
QPmax.Tooltip='Limites superiores das juntas do pulso, na unidade angular selecionada.';
bPadraoPulso.Tooltip='Restaura comprimentos, configuração inicial, limites e sequência recomendados para o manipulador selecionado.';
UnidadeAngular.Tooltip='Converte os campos angulares exibidos entre radianos e graus. Os calculos internos continuam em radianos.';
lblOF=uilabel(zp,'Text','POSIÇÃO/ALTURA do plano [m]'); OF=uieditfield(zp,'text','Value','[0 0 0.30]');
lblModoPlano=uilabel(zp,'Text','INCLINAÇÃO: definir por'); ModoPlano=uidropdown(zp,'Items',{'Vetores: normal + x_F (anterior)','Angulos: Euler ZYX (novo)','Tres pontos: P1, P2, P3'},'Tag','ModoOrientacaoPlano','Value','Vetores: normal + x_F (anterior)','ValueChangedFcn',proteger(@mudarModoPlano));
lblEulerPlano=uilabel(zp,'Text','Inclinação por ângulos [rad]'); EulerPlano=uieditfield(zp,'text','Value','[0 0 0]');
lblNormalPlano=uilabel(zp,'Text','INCLINAÇÃO: normal'); NF=uieditfield(zp,'text','Value','[0 1 0]');
lblXPlano=uilabel(zp,'Text','Giro do plano: eixo x_F'); XF=uieditfield(zp,'text','Value','[1 0 0]');
lblP1=uilabel(zp,'Text','Ponto 1 do plano [m]'); P1=uieditfield(zp,'text','Value','[0 0 0.30]');
lblP2=uilabel(zp,'Text','Ponto 2 do plano [m]'); P2=uieditfield(zp,'text','Value','[1 0 0.30]');
lblP3=uilabel(zp,'Text','Ponto 3 do plano [m]'); P3=uieditfield(zp,'text','Value','[0 0 -0.70]');
lblPi=uilabel(zp,'Text','INICIO do percurso Pi [m]'); Pi=uieditfield(zp,'text','Tag','InicioTrajetoriaCadeia','Value','[0.35 -0.05 0]');
lblPf=uilabel(zp,'Text','FIM do percurso Pf [m]'); Pf=uieditfield(zp,'text','Tag','FimTrajetoriaCadeia','Value','[0.15 0.20 0]');
lblOrientacaoFerramenta=uilabel(zp,'Text','Orientação da ferramenta'); OrientacaoFerramenta=uidropdown(zp,'Tag','OrientacaoFerramenta','Items',{'Manual: Euler inicial/final','Superficie: normal + tangente'},'ItemsData',{'manual','superficie'},'Value','superficie','ValueChangedFcn',proteger(@mudarOrientacaoFerramenta));
OrientacaoFerramenta.Tooltip='Superficie: x_TCP aponta contra a normal e z_TCP segue a tangente. Requer orientacao alcancavel pelos eixos do robo. Euler inicial/final sao usados apenas no modo Manual.';
lblEulerInicialPT=uilabel(zp,'Text','Ferramenta no início [rad]'); EulerInicialPT=uieditfield(zp,'text','Value','[0 0 0]');
lblEulerFinalPT=uilabel(zp,'Text','Ferramenta no fim [rad]'); EulerFinalPT=uieditfield(zp,'text','Value','[0 0 0]');
lblCF=uilabel(zp,'Text','Ponto C: centro/controle [m]'); CF=uieditfield(zp,'text','Value','[0.15 -0.05 0]');
lblCaminho=uilabel(zp,'Text','FORMA do percurso'); Caminho=uidropdown(zp,...
    'Items',catalogo.plano.rotulos,'ItemsData',catalogo.plano.valores,'Value','reta','Tag','CaminhoPlano');
lblPontosLista=uilabel(zp,'Text','Lista de pontos [m]'); PontosLista=uieditfield(zp,'text','Value','[0.35 -0.05 0; 0.30 0.05 0; 0.15 0.20 0]');
lblImportarPontos=uilabel(zp,'Text','Importar pontos'); bImportarPontos=uibutton(zp,'Text','Importar .xlsx/.csv','ButtonPushedFcn',proteger(@importarPontos));
lblClicarPlano=uilabel(zp,'Text','CLICAR no plano');zcl=uigridlayout(zp,[1 2]);zcl.Padding=[0 0 0 0];zcl.ColumnSpacing=4;
bClicarExtremos=uibutton(zcl,'Text','Início e fim','ButtonPushedFcn',proteger(@clicarExtremosNoPlano));
bMarcarPontos=uibutton(zcl,'Text','Vários pontos','ButtonPushedFcn',proteger(@marcarPontosNoPlano));
lblClicarPlano.Tooltip='Escolha o percurso clicando no desenho do plano, em vez de digitar coordenadas.';
bClicarExtremos.Tooltip='Abre o plano: 1o clique = INICIO Pi, 2o clique = FIM Pf. Verde = onde o robo alcanca (mostre o espaco de trabalho antes).';
bMarcarPontos.Tooltip='Abre o plano para clicar varios pontos em ordem (Enter conclui). Cria uma polilinha/curva por pontos.';
lblPerfil=uilabel(zp,'Text','Perfil de velocidade'); Perfil=uidropdown(zp,...
    'Items',{'Cubico (3a ordem)','Quintico (5a ordem)','Setimo grau (7a ordem)','LSPB: parabola-reta-parabola'},...
    'ItemsData',{'cubica','quinta','setima','reta_parabola_reta'},'Value','quinta');
lblTempo=uilabel(zp,'Text','Duração do movimento [s]'); Tempo=uieditfield(zp,'numeric','Value',10,'Limits',[.01 inf]);
lblIntervalos=uilabel(zp,'Text','Número de amostras'); Intervalos=uieditfield(zp,'numeric','Value',100,'Limits',[2 3200],'RoundFractionalValues','on');
Intervalos.Tooltip='2 a 3200 intervalos. Limite de recursos; mais amostras nao criam alcance nem eliminam singularidades.';
lblLimiar=uilabel(zp,'Text','Limite p/ singularidade'); Limiar=uieditfield(zp,'numeric','Value',1e-5,'Limits',[eps inf]);
lblVel=uilabel(zp,'Text','Velocidade da animação'); Vel=uidropdown(zp,'Items',{'0.25x','0.5x','1x','2x'},'Value','1x');
% A aba e dividida em quatro blocos, na ordem em que a tarefa e definida:
% 1) onde fica o plano, 2) por onde a ponta passa nele, 3) como a
% ferramenta fica orientada (so com pulso) e 4) em quanto tempo.
corTitulo=[.45 .75 1];
tituloPlano=uilabel(zp,'Text','1) PLANO: posição, altura e inclinação','FontWeight','bold','FontColor',corTitulo,'Tag','TituloBloco');
tituloPercurso=uilabel(zp,'Text','2) PERCURSO: caminho da ponta dentro do plano','FontWeight','bold','FontColor',corTitulo,'Tag','TituloBloco');
tituloOrientacao=uilabel(zp,'Text','3) ORIENTAÇÃO da ferramenta ao longo do percurso','FontWeight','bold','FontColor',corTitulo,'Tag','TituloBloco');
tituloTempo=uilabel(zp,'Text','4) TEMPO: lei de movimento e amostragem','FontWeight','bold','FontColor',corTitulo,'Tag','TituloBloco');
% Linha de cada campo na grade; mudarModoPlano e mudarModoGL usam os mesmos nomes.
linhaPlano=struct('OF',2,'Euler',4,'NF',5,'XF',6,'P1',7,'P2',8,'P3',9,'Orientacao',[18 19 20 21]);
posicoesPlano={{tituloPlano},1;{lblOF,OF},2;{lblModoPlano,ModoPlano},3;{lblEulerPlano,EulerPlano},4;...
    {lblNormalPlano,NF},5;{lblXPlano,XF},6;{lblP1,P1},7;{lblP2,P2},8;{lblP3,P3},9;...
    {tituloPercurso},10;{lblCaminho,Caminho},11;{lblPi,Pi},12;{lblPf,Pf},13;{lblCF,CF},14;...
    {lblPontosLista,PontosLista},15;{lblImportarPontos,bImportarPontos},16;{lblClicarPlano,zcl},17;...
    {tituloOrientacao},18;{lblOrientacaoFerramenta,OrientacaoFerramenta},19;{lblEulerInicialPT,EulerInicialPT},20;...
    {lblEulerFinalPT,EulerFinalPT},21;{tituloTempo},22;{lblPerfil,Perfil},23;{lblTempo,Tempo},24;...
    {lblIntervalos,Intervalos},25;{lblLimiar,Limiar},26;{lblVel,Vel},27};
for iLinha=1:size(posicoesPlano,1)
    itensLinha=posicoesPlano{iLinha,1};
    for jItem=1:numel(itensLinha)
        itensLinha{jItem}.Layout.Row=posicoesPlano{iLinha,2};
        if isscalar(itensLinha),itensLinha{jItem}.Layout.Column=[1 2];else,itensLinha{jItem}.Layout.Column=jItem;end
    end
end

% Atalhos reunidos em uma aba propria para nao esconder os campos tecnicos.
zaAt=uigridlayout(pgAtalhos,[12 1]);zaAt.RowHeight={32,18,26,26,26,26,18,26,26,32,32,32};zaAt.Padding=[8 8 8 8];zaAt.RowSpacing=3;
uilabel(zaAt,'Text','Atalhos de demonstracao: aplicam valores nos campos. Depois clique em SIMULAR.','WordWrap','on');
uilabel(zaAt,'Text','Configuracao e excentricidades','FontWeight','bold');
uibutton(zaAt,'Text','Usar pose de demonstracao','ButtonPushedFcn',proteger(@usarPoseDemonstracao));
uibutton(zaAt,'Text','Caso A: braco alinhado (dr = dv = 0)','ButtonPushedFcn',proteger(@(~,~)aplicarExcentricidade('A')));
uibutton(zaAt,'Text','Caso B: ombro deslocado (dr = 5 cm)','ButtonPushedFcn',proteger(@(~,~)aplicarExcentricidade('B')));
uibutton(zaAt,'Text','Caso C: dr = 5 cm e degrau dv = 3 cm','ButtonPushedFcn',proteger(@(~,~)aplicarExcentricidade('C')));
uilabel(zaAt,'Text','Plano','FontWeight','bold');
uibutton(zaAt,'Text','Aplicar plano inclinado de demonstracao','ButtonPushedFcn',proteger(@aplicarPlanoInclinado));
uibutton(zaAt,'Text','Restaurar plano vertical padrao','ButtonPushedFcn',proteger(@restaurarPlanoVertical));
uibutton(zaAt,'Text','Exemplo de caminho afastado da base','ButtonPushedFcn',proteger(@aplicarCaminhoAfastado));
uibutton(zaAt,'Text','RRR compacto: escala UR3e + exemplo','ButtonPushedFcn',proteger(@aplicarRRRCompacto));
lblOW0=uilabel(zw,'Text','Posição da base na sala [m]'); OW0=uieditfield(zw,'text','Value','[0 0 0]');
lblEW0=uilabel(zw,'Text','Giro da base na sala [rad]'); EW0=uieditfield(zw,'text','Value','[0 0 0]');
lblWmin=uilabel(zw,'Text','Sala: canto mínimo [m]'); Wmin=uieditfield(zw,'text','Value','[-1 -1 -0.60]');
lblWmax=uilabel(zw,'Text','Sala: canto máximo [m]'); Wmax=uieditfield(zw,'text','Value','[1 1 1.40]');

% Nomes um pouco menores para caber a descricao completa de cada campo.
set(findobj([zg zp zw],'Type','uilabel'),'FontSize',11);
% Ajuda de cada campo: aparece ao parar o mouse sobre o nome ou o campo.
% So muda textos de ajuda; nenhum valor ou calculo e alterado.
ajudaCampo('Escolha o robo: cartesiano, cilindrico, esferico, SCARA ou antropomorfico.',lblTipoRobo,TipoRobo);
ajudaCampo('Sem pulso: o robo controla so a posicao da ponta. Com pulso: juntas extras tambem giram a ferramenta.',lblModoGL,ModoGL);
ajudaCampo('Medidas dos elos do braco, em metros. Mudam o tamanho do robo e o alcance.',lblComprimentos,L);
ajudaCampo('Massa de cada elo. Usada so nos graficos de centro de massa; nao altera a cinematica.',lblMassas,Massas);
ajudaCampo('Deslocamento extra [x y z] no fim do elo, nos eixos locais do elo. [0 0 0] = elo reto. Casos do relatorio: e1=[dr 0 0] (ombro deslocado) e e2=[0 0 dv] (degrau do segundo elo); nesses casos a inversa e fechada.',lblE1,E1,lblE2,E2,lblE3,E3);
ajudaCampo('Deslocamento extra [x y z] da ponta (TCP) em relacao ao fim do braco. [0 0 0] = sem desvio.',lblET,ET);
ajudaCampo('Valores das juntas na pose de partida. Servem de chute inicial para a cinematica inversa.',lblQ0,Q0);
ajudaCampo('Menor valor que cada junta pode assumir. Se a trajetoria pedir menos, ela e reprovada.',lblQmin,Qmin);
ajudaCampo('Maior valor que cada junta pode assumir. Se a trajetoria pedir mais, ela e reprovada.',lblQmax,Qmax);
ajudaCampo('Escolhe qual das solucoes da inversa usar (so no antropomorfico). Automatico pega a mais proxima da amostra anterior.',lblOmbro,lblCotovelo);
ajudaCampo('Radianos ou graus para TODOS os campos de angulo. Os calculos internos continuam em radianos.',lblUnidade);
ajudaCampo(['ALTURA E POSICAO DO PLANO. Formato [x y z], medido a partir da base do robo. ' ...
    'O ultimo numero (z) e a ALTURA: [0 0 0.30] = plano a 30 cm. x e y deslocam o plano para frente/tras e para os lados.'],lblOF,OF);
ajudaCampo(['Como definir a INCLINACAO do plano. Vetores: pela normal (mais facil). ' ...
    'Angulos: por tres rotacoes. Tres pontos: por tres pontos do plano. Mostra so os campos do modo escolhido.'],lblModoPlano,ModoPlano);
ajudaCampo(['INCLINACAO DO PLANO (modo Vetores). Direcao perpendicular ao plano. ' ...
    '[0 1 0] = plano VERTICAL (em pe, de frente para o robo). [0 0 1] = plano HORIZONTAL (deitado, como uma mesa). ' ...
    '[1 0 0] = vertical, de lado. Misturar valores inclina o plano, ex.: [0 1 1] = 45 graus.'],lblNormalPlano,NF);
ajudaCampo(['GIRO DO PLANO em torno da normal (modo Vetores). Diz para onde aponta o eixo x do plano, ' ...
    'que e usado para medir Pi, Pf e C. Normalmente [1 0 0].'],lblXPlano,XF);
ajudaCampo(['INCLINACAO DO PLANO (modo Angulos), na unidade escolhida. [rotX rotY rotZ] aplicados ao plano vertical. ' ...
    '[0 0 0] = vertical. Primeiro valor = 90 graus (1.5708 rad) deixa o plano HORIZONTAL. ' ...
    'Em Radianos, digitar 45 significa 45 rad, nao 45 graus.'],lblEulerPlano,EulerPlano);
ajudaCampo('Modo Tres pontos: tres pontos [x y z] nao alinhados, medidos na base. O Ponto 1 vira a origem do plano (posicao/altura) e Ponto 1->Ponto 2 vira o eixo x do plano.',...
    lblP1,P1,lblP2,P2,lblP3,P3);
ajudaCampo(['ONDE O PERCURSO COMECA, medido DENTRO do plano a partir da origem do plano: [x y 0]. ' ...
    'O terceiro valor fica 0 para o ponto estar sobre o plano.'],lblPi,Pi);
ajudaCampo('ONDE O PERCURSO TERMINA, medido DENTRO do plano a partir da origem do plano: [x y 0].',lblPf,Pf);
ajudaCampo(['Ponto auxiliar dentro do plano [x y 0]. Parabola: ponto de controle da curva. ' ...
    'Arco, circulo, elipse e poligonos: centro. Nao e usado na reta.'],lblCF,CF);
ajudaCampo('FORMATO do caminho no plano: reta, parabola, varias retas, arco, circulo, elipse, poligonos...',lblCaminho,Caminho);
ajudaCampo('Pontos [x y 0] dentro do plano, separados por ponto e virgula. Usados nas opcoes de varias retas, curva variavel e polilinha com paradas.',lblPontosLista,PontosLista);
ajudaCampo('Como a ferramenta e orientada ao longo do caminho. Superficie: acompanha a normal e a tangente. Manual: usa os angulos de inicio e fim abaixo.',lblOrientacaoFerramenta);
ajudaCampo('So no modo Manual: angulos [rotX rotY rotZ] da ferramenta no INICIO do percurso.',lblEulerInicialPT,EulerInicialPT);
ajudaCampo('So no modo Manual: angulos [rotX rotY rotZ] da ferramenta no FIM do percurso.',lblEulerFinalPT,EulerFinalPT);
ajudaCampo('Como a velocidade varia no tempo. Quintico: comeca e termina parado e suave (recomendado). LSPB: acelera, velocidade constante e freia.',lblPerfil,Perfil);
ajudaCampo('Quanto tempo o robo leva para ir do inicio ao fim do percurso.',lblTempo,Tempo);
ajudaCampo('Em quantos pedacos o caminho e dividido para calcular a inversa. Mais amostras = curva mais fina, mas mais lento.',lblIntervalos,Intervalos);
ajudaCampo('Valor abaixo do qual o Jacobiano e considerado singular (robo perde um movimento). Normalmente nao precisa mudar.',lblLimiar,Limiar);
ajudaCampo('So muda a velocidade do desenho na tela. Nao altera o tempo nem os calculos.',lblVel,Vel);
ajudaCampo('Onde a base do robo fica dentro da sala, [x y z] em metros.',lblOW0,OW0);
ajudaCampo('Giro da base do robo na sala, [rotX rotY rotZ]. [0 0 0] = base reta, sem giro.',lblEW0);
ajudaCampo('Limites da sala (caixa cinza): canto mais baixo [x y z] e canto mais alto [x y z]. O robo e o percurso devem ficar dentro.',lblWmin,Wmin,lblWmax,Wmax);

% Acoes fixas no rodape lateral: Simular/Parar/Enquadrar ficam a um clique
% de distancia em qualquer aba de entrada.
acoes=uipanel(lado,'Title','Acoes e camera','BackgroundColor',[.13 .14 .17],...
    'ForegroundColor',[.85 .90 .96]);acoes.Layout.Row=2;
try
    acoes.Scrollable='off';
catch
end
za=uigridlayout(acoes,[9 2]);za.RowHeight={28,28,28,28,28,28,30,72,30};za.Padding=[5 5 5 5];za.RowSpacing=3;
bSim=uibutton(za,'Tag','SimularCadeia','Text','SIMULAR','ButtonPushedFcn',proteger(@simular));
bParar=uibutton(za,'Tag','PausarCadeia','Enable','off','Text','PAUSAR','ButtonPushedFcn',proteger(@parar));
bReiniciar=uibutton(za,'Tag','ReiniciarCadeia','Enable','off','Text','REINICIAR','ButtonPushedFcn',proteger(@reiniciar));
bEnquadrar=uibutton(za,'Text','Enquadrar / tela','ButtonPushedFcn',proteger(@enquadrar));
bEspaco=uibutton(za,'Tag','WorkspaceCadeia','Text','Espaco de trabalho','ButtonPushedFcn',proteger(@espaco));
bAnim2D=uibutton(za,'Text','Abrir animacao 2D','ButtonPushedFcn',proteger(@abrirAnimacao2D));
bZoomMais=uibutton(za,'Text','Zoom +','ButtonPushedFcn',proteger(@(~,~)zoomar(1/1.3)));
bZoomMenos=uibutton(za,'Text','Zoom -','ButtonPushedFcn',proteger(@(~,~)zoomar(1/.77)));
bSalvar=uibutton(za,'Text','Salvar .mat','ButtonPushedFcn',proteger(@salvar));
bCarregar=uibutton(za,'Text','Carregar .mat','ButtonPushedFcn',proteger(@carregar));
% Alterna a camera 3D entre o robo inteiro e o percurso. So muda os
% limites do grafico; nenhuma conta e refeita.
bZoomTraj=uibutton(za,'Tag','ZoomTrajetoriaCadeia','Text','Zoom na trajetoria','ButtonPushedFcn',proteger(@zoomTrajetoria));
bZoomTraj.Layout.Row=6;bZoomTraj.Layout.Column=[1 2];
bZoomTraj.Tooltip='Aproxima a camera 3D do percurso (com margem). Clique de novo para voltar a ver o robo inteiro.';
bSim.Tooltip='Calcula a trajetória e inicia a animação.';bParar.Tooltip='Interrompe somente a animação; preserva os gráficos calculados.';
bReiniciar.Tooltip='Volta a animação para a primeira amostra.';bEnquadrar.Tooltip='Restaura a câmera para incluir robô, plano e trajetória.';
bEspaco.Tooltip='Abre o volume de trabalho e suas projeções XY, XZ e YZ.';bAnim2D.Tooltip='Abre a projeção bidimensional da trajetória.';
bZoomMais.Tooltip='Aproxima a câmera 3D.';bZoomMenos.Tooltip='Afasta a câmera 3D.';
bSalvar.Tooltip='Salva campos e resultado atual em arquivo MAT.';bCarregar.Tooltip='Restaura campos compatíveis de um arquivo MAT.';
% Hierarquia visual: acoes de calculo, interrupcao e visualizacao usam
% cores discretas, enquanto os demais botoes permanecem neutros.
try
    bSim.BackgroundColor=[.08 .42 .72];bSim.FontColor=[1 1 1];
    bParar.BackgroundColor=[.52 .16 .16];bParar.FontColor=[1 1 1];
    bEspaco.BackgroundColor=[.08 .38 .43];bEspaco.FontColor=[1 1 1];
    bAnim2D.BackgroundColor=[.17 .30 .48];bAnim2D.FontColor=[1 1 1];
catch
end
lblIrAba=uilabel(za,'Text','Ir para aba');lblIrAba.Layout.Row=7;lblIrAba.Layout.Column=1;
% Seletor proprio: independe do menu de abas ocultas do MATLAB.
ddIrAba=uidropdown(za,'Tag','AbaResultadoCadeia','Items',{'Selecionar aba...','Animacao 3D','q - juntas','dq - juntas','ddq - juntas','Posicao ponto terminal','Vel. linear','Vel. angular','Acel. linear','Acel. angular','Euler','Comparacao','Pose','Singularidade','Animacao 2D','Perfil temporal / arranque','Pos. por junta/ponto terminal','Centros de massa','Vel. por junta/ponto terminal','Acel. por junta/ponto terminal','Vel. angular por elo','Acel. angular por elo','Matrizes','Jacobianos','Equacoes','Resumo da simulacao','Ajuda'},'Value','Selecionar aba...','ValueChangedFcn',proteger(@irParaAba));
ddIrAba.Layout.Row=7;ddIrAba.Layout.Column=2;
status=uitextarea(za,'Tag','StatusSimulacao','Value','Pronto. Intervalos 100 geram 101 pontos.',...
    'Editable','off','FontName','Arial','FontSize',11);
status.Layout.Row=8;status.Layout.Column=[1 2];
status.Tooltip='Role para ler o diagnostico completo; o texto pode ser selecionado e copiado.';
bCaminhoAfastado=uibutton(za,'Text','Exemplo afastado da base (RRR)','ButtonPushedFcn',proteger(@aplicarCaminhoAfastado));
bCaminhoAfastado.Layout.Row=9;bCaminhoAfastado.Layout.Column=[1 2];
bCaminhoAfastado.Tooltip='Substitui explicitamente o caminho; preserva comprimentos, orientacao e limites. Clique em SIMULAR para validar.';
try
    bSim.Interruptible='on';
    bSim.BusyAction='cancel';
    bParar.Interruptible='on';
    bParar.BusyAction='queue';
catch
end

% Barra principal compacta. Cada familia de grandezas tem subguias, o que
% preserva todos os graficos sem transformar a faixa superior em uma lista.
visual=uigridlayout(g,[4 1]);visual.RowHeight={34,86,0,'1x'};visual.Padding=[0 0 0 0];
barraVisual=uigridlayout(visual,[1 5]);barraVisual.Padding=[0 0 0 0];
barraVisual.ColumnWidth={190,'1x',0,0,0};
uidropdown(barraVisual,'Items',{'Configuracao e graficos','Foco nos graficos'},...
    'Value','Configuracao e graficos','Tag','ModoVisualizacao','ValueChangedFcn',proteger(@mudarVisualizacao));
opcoesRef={'Juntas do braco e TCP','Referencial: ferramenta TCP','Juntas: mostrar todos os eixos','Referencial: base {0}',...
    'Referencial: elo {1}','Referencial: elo {2}','Referencial: fim do braco {3}',...
    'Comparar TCP e desejado','Todos os referenciais dos elos','Ocultar referenciais'};
valoresRef={'apresentar','tcp','fisicas','base','junta1','junta2','junta3','comparar','todos','nenhum'};
selReferenciais=uidropdown(barraVisual,...
    'Items',opcoesRef,'ItemsData',valoresRef,'Value','apresentar','Tag','SeletorReferencial',...
    'Tooltip','Inspecione um referencial por vez. A selecao nao altera juntas nem calculos.',...
    'ValueChangedFcn',proteger(@mudarReferenciais));
faixaLegenda=uigridlayout(visual,[3 5]);faixaLegenda.Layout.Row=2;
faixaLegenda.Tag='LegendaReferenciais';
faixaLegenda.RowHeight={24,24,26};faixaLegenda.ColumnWidth={90,90,90,'1x','1x'};
faixaLegenda.Padding=[6 0 6 0];faixaLegenda.RowSpacing=2;
legEixos=gobjects(3,1);
legEixos(1)=uilabel(faixaLegenda,'Text','→ X vermelho','FontColor',[1 .30 .30],'FontWeight','bold');
legEixos(2)=uilabel(faixaLegenda,'Text','→ Y verde','FontColor',[.25 .90 .35],'FontWeight','bold');
legEixos(3)=uilabel(faixaLegenda,'Text','→ Z azul','FontColor',[.35 .55 1],'FontWeight','bold');
verJuntas=uicheckbox(faixaLegenda,'Text','Marcar juntas R/P','Tag','MostrarJuntas','Value',true,'ValueChangedFcn',proteger(@mudarReferenciais));
verPlano=uicheckbox(faixaLegenda,'Text','Plano / superficie','Tag','MostrarPlano','Value',true,'ValueChangedFcn',proteger(@mudarReferenciais),...
    'Tooltip','Suporte da tarefa e marcas de inicio (Pi) e fim (Pf) do percurso.');
% Desligados ao abrir: sao recursos de explicacao, ligados quando necessario.
verPercurso=uicheckbox(faixaLegenda,'Text','Referencial do percurso','Tag','MostrarReferencialPercurso','Value',false,'ValueChangedFcn',proteger(@mudarReferenciais),...
    'Tooltip','Setas em pontos do caminho: t tangente (ambar), n normal (ciano) e n x t (lilas).');
verPoses=uicheckbox(faixaLegenda,'Text','Poses inicial e final','Tag','MostrarPosesExtremas','Value',false,'ValueChangedFcn',proteger(@mudarReferenciais),...
    'Tooltip','Silhuetas translucidas do braco no inicio e no fim do percurso.');
lblExplicar=uilabel(faixaLegenda,'Text','Para explicar a trajetoria:','FontSize',11);
lblExplicar.Layout.Row=2;lblExplicar.Layout.Column=[1 3];
verPercurso.Layout.Row=2;verPercurso.Layout.Column=4;verPoses.Layout.Row=2;verPoses.Layout.Column=5;
lblReferencial=uilabel(faixaLegenda,'Text','TCP: eixos locais da ferramenta. R = rotacao (circulo); P = translacao (quadrado).',...
    'WordWrap','on','FontSize',11);lblReferencial.Layout.Row=3;lblReferencial.Layout.Column=[1 5];
bSimFoco=uibutton(barraVisual,'Text','SIMULAR','Visible','off','ButtonPushedFcn',proteger(@simular));
bPausaFoco=uibutton(barraVisual,'Text','PAUSAR','Enable','off','Visible','off','ButtonPushedFcn',proteger(@parar));
bReiniciarFoco=uibutton(barraVisual,'Text','REINICIAR','Enable','off','Visible','off','ButtonPushedFcn',proteger(@reiniciar));
tabs=uitabgroup(visual);tabs.Layout.Row=4;A=cell(1,14);
[tAnim,A{1}]=criarAbaEixo(tabs,'Animacao 3D');
tJuntas=uitab(tabs,'Title','Juntas');subJuntas=criarGrupoSubabas(tJuntas);
[tQ,A{2}]=criarAbaEixo(subJuntas,'Posicao q');
[tDQ,A{3}]=criarAbaEixo(subJuntas,'Velocidade dq');
[tDDQ,A{4}]=criarAbaEixo(subJuntas,'Aceleracao ddq');
tTCP=uitab(tabs,'Title','Ponto terminal');subTCP=criarGrupoSubabas(tTCP);
[tPTCP,A{5}]=criarAbaEixo(subTCP,'Posicao');
[tVLin,A{6}]=criarAbaEixo(subTCP,'Vel. linear');
[tVAng,A{7}]=criarAbaEixo(subTCP,'Vel. angular');
[tALin,A{8}]=criarAbaEixo(subTCP,'Acel. linear');
[tAAng,A{9}]=criarAbaEixo(subTCP,'Acel. angular');
[tEuler,A{10}]=criarAbaEixo(subTCP,'Euler');
tAnalise=uitab(tabs,'Title','Analise');subAnalise=criarGrupoSubabas(tAnalise);
[tComparacao,A{11}]=criarAbaEixo(subAnalise,'Comparacao');
tPose=uitab(subAnalise,'Title','Erro / pose');subErros=criarGrupoSubabas(tPose);
[~,A{12}]=criarAbaEixo(subErros,'Erro de posicao');
[~,axErroOrientacao]=criarAbaEixo(subErros,'Erro de orientacao');
[tSing,A{13}]=criarAbaEixo(subAnalise,'Singularidade');
[tAnim2D,A{14}]=criarAbaEixo(subAnalise,'Animacao 2D');
% Perfil que gera o arranque: cada grandeza tem sua propria escala/unidade.
tPerfil=uitab(subAnalise,'Title','Perfil / arranque');subPerfil=criarGrupoSubabas(tPerfil);
[~,axS]=criarAbaEixo(subPerfil,'Avanco s');
[~,axSD]=criarAbaEixo(subPerfil,'Velocidade');
[~,axSDD]=criarAbaEixo(subPerfil,'Aceleracao');
[~,axJerk]=criarAbaEixo(subPerfil,'Arranque / jerk');
% Cinematica individual: cada grafico mostra as componentes x_w, y_w e
% z_w do ponto/referencial selecionado, sem misturar curvas de todos os
% elos no mesmo eixo.
tDetalhes=uitab(tabs,'Title','Elos e pontos');subDetalhes=criarGrupoSubabas(tDetalhes);
tVP=uitab(subDetalhes,'Title','Vel. linear dos pontos');gVP=uigridlayout(tVP,[2 1]);gVP.RowHeight={34,'1x'};topVP=uigridlayout(gVP,[1 2]);topVP.Padding=[0 0 0 0];topVP.RowHeight={'1x'};topVP.ColumnWidth={180,'1x'};
uilabel(topVP,'Text','Ponto / referencial');selVP=uidropdown(topVP,'Items',{'Ponto {1} / fim elo 1','Ponto {2} / fim elo 2','Ponto {3} / fim elo 3','Ponto terminal (TCP)'},'ItemsData',[2 3 4 5],'Value',5,'ValueChangedFcn',proteger(@mostrarVelPonto));axVP=uiaxes(gVP);
tAP=uitab(subDetalhes,'Title','Acel. linear dos pontos');gAP=uigridlayout(tAP,[2 1]);gAP.RowHeight={34,'1x'};topAP=uigridlayout(gAP,[1 2]);topAP.Padding=[0 0 0 0];topAP.RowHeight={'1x'};topAP.ColumnWidth={180,'1x'};
uilabel(topAP,'Text','Ponto / referencial');selAP=uidropdown(topAP,'Items',{'Ponto {1} / fim elo 1','Ponto {2} / fim elo 2','Ponto {3} / fim elo 3','Ponto terminal (TCP)'},'ItemsData',[2 3 4 5],'Value',5,'ValueChangedFcn',proteger(@mostrarAcelPonto));axAP=uiaxes(gAP);
tVE=uitab(subDetalhes,'Title','Vel. angular dos elos');gVE=uigridlayout(tVE,[2 1]);gVE.RowHeight={34,'1x'};topVE=uigridlayout(gVE,[1 2]);topVE.Padding=[0 0 0 0];topVE.RowHeight={'1x'};topVE.ColumnWidth={180,'1x'};
uilabel(topVE,'Text','Elo / referencial');selVE=uidropdown(topVE,'Items',{'Elo 1 {1}','Elo 2 {2}','Elo 3 {3}','Ponto terminal (TCP)'},'ItemsData',[2 3 4 5],'Value',5,'ValueChangedFcn',proteger(@mostrarVelElo));axVE=uiaxes(gVE);
tAE=uitab(subDetalhes,'Title','Acel. angular dos elos');gAE=uigridlayout(tAE,[2 1]);gAE.RowHeight={34,'1x'};topAE=uigridlayout(gAE,[1 2]);topAE.Padding=[0 0 0 0];topAE.RowHeight={'1x'};topAE.ColumnWidth={180,'1x'};
uilabel(topAE,'Text','Elo / referencial');selAE=uidropdown(topAE,'Items',{'Elo 1 {1}','Elo 2 {2}','Elo 3 {3}','Ponto terminal (TCP)'},'ItemsData',[2 3 4 5],'Value',5,'ValueChangedFcn',proteger(@mostrarAcelElo));axAE=uiaxes(gAE);
tPP=uitab(subDetalhes,'Title','Posicao dos pontos');gPP=uigridlayout(tPP,[2 1]);gPP.RowHeight={34,'1x'};topPP=uigridlayout(gPP,[1 2]);topPP.Padding=[0 0 0 0];topPP.RowHeight={'1x'};topPP.ColumnWidth={180,'1x'};
uilabel(topPP,'Text','Ponto / referencial');selPP=uidropdown(topPP,'Items',{'Base {0}','Ponto {1} / fim elo 1','Ponto {2} / fim elo 2','Ponto {3} / fim elo 3','Ponto terminal (TCP)'},'ItemsData',1:5,'Value',5,'ValueChangedFcn',proteger(@mostrarPosicaoPonto));axPP=uiaxes(gPP);
tCM=uitab(subDetalhes,'Title','Centros de massa');gCM=uigridlayout(tCM,[2 1]);gCM.RowHeight={34,'1x'};topCM=uigridlayout(gCM,[1 2]);topCM.Padding=[0 0 0 0];topCM.RowHeight={'1x'};topCM.ColumnWidth={180,'1x'};
uilabel(topCM,'Text','Centro de massa');selCM=uidropdown(topCM,'Items',{'CM elo 1','CM elo 2','CM elo 3','CM total do manipulador'},'ItemsData',1:4,'Value',4,'ValueChangedFcn',proteger(@mostrarCentroMassa));axCM=uiaxes(gCM);
tInfo=uitab(tabs,'Title','Dados e ajuda');subInfo=criarGrupoSubabas(tInfo);
tm=uitab(subInfo,'Title','Matrizes');gm=uigridlayout(tm,[2 1]);gm.RowHeight={34,'1x'};top=uigridlayout(gm,[1 3]);top.Padding=[0 0 0 0];top.RowHeight={'1x'};top.ColumnWidth={70,100,'1x'};
uilabel(top,'Text','Amostra');idxM=uispinner(top,'Limits',[1 1],'Value',1,'Step',1);lblM=uilabel(top,'Text','Simule para consultar.');txtM=uitextarea(gm,'Editable','off','FontName','Consolas');idxM.ValueChangedFcn=proteger(@mostrarMatrizes);
tj=uitab(subInfo,'Title','Jacobianos');gj=uigridlayout(tj,[2 1]);gj.RowHeight={34,'1x'};topj=uigridlayout(gj,[1 3]);topj.Padding=[0 0 0 0];topj.RowHeight={'1x'};topj.ColumnWidth={70,100,'1x'};
uilabel(topj,'Text','Amostra');idxJ=uispinner(topj,'Limits',[1 1],'Value',1,'Step',1);lblJ=uilabel(topj,'Text','Simule para consultar.');txtJ=uitextarea(gj,'Editable','off','FontName','Consolas');idxJ.ValueChangedFcn=proteger(@mostrarJacobianos);
te=uitab(subInfo,'Title','Equacoes');txtE=PaineisRobotica.painel_documentacao(te,'Equacoes e modelo');
tResumo=uitab(subInfo,'Title','Resumo');txtResumo=PaineisRobotica.painel_documentacao(tResumo,'Resumo da simulacao');
tAjuda=uitab(subInfo,'Title','Ajuda');txtAjuda=PaineisRobotica.painel_documentacao(tAjuda,'Ajuda por assunto');PaineisRobotica.painel_documentacao(txtAjuda,{...
    'GUIA DOS CAMPOS EDITAVEIS - O QUE CADA ENTRADA FAZ',...
    'Todos os vetores devem ser digitados como [x y z] ou [q1 q2 q3]. Comprimentos usam m; os campos angulares podem ser exibidos em radianos ou graus pelo seletor Unidade angular. Internamente, o simulador converte tudo para radianos.',...
    'Ao trocar o tipo de manipulador, o app restaura valores-padrao diretamente simulaveis daquele modelo. Todos os campos continuam editaveis; use Restaurar padrao deste robo se quiser voltar ao ponto de partida.',...
    '',...
    'ASSISTENCIA DE PLANEJAMENTO',...
    'Na aba Assistencia, ajuste automatico dilata a duracao sem mover o percurso. Campos de limites usam rad/s ou m/s por junta, independentemente da unidade de exibicao. [] desabilita um limite.',...
    'Analisar e propor busca alternativas limitadas e pede sua escolha antes de aplicar. Original permanece restauravel e aparece somente na Comparacao. Nao ha prova continua de alcance/colisao.',...
    'PLANO E SUPERFICIE SAO TAREFAS DISTINTAS',...
    'Use Tipo de tarefa acima das abas: No plano habilita o percurso planar; escolher uma superficie abre os parametros UV. O referencial, o perfil temporal e a orientacao sao compartilhados.',...
    'Os seletores sao separados. Trocar de modo nao altera a geometria nem move automaticamente o caminho para torna-lo alcancavel.',...
    'GEOMETRIA E IK',...
    'Fluxo: primeiro defina geometria e limites. O primeiro SIMULAR exibe o workspace e para. Depois defina a trajetoria e clique novamente. Geometria/cursos alterados exigem novo workspace; falhas nao liberam a etapa 2.',...
    'Tipo de manipulador: seleciona PPP, RPP cilindrico, RRP esferico, SCARA RRP ou antropomorfico RRR. FK, IK, Jacobianos, animacao e espaco de trabalho passam a usar o modelo escolhido.',...
    'Versao cinematica: Sem pulso preserva o modelo original de 3 GL. Com pulso usa a mesma interface e acrescenta Rz ao PPP/SCARA (4 GL) ou tres rotacoes ao Cilindrico, Esferico e Antropomorfico (6 GL).',...
    'q_p padrao/inicial, minimo e maximo: valores editaveis das juntas adicionais. Para PPP e SCARA informe um valor; nos demais informe tres. A postura inicial neutra e zero; os limites-padrao do pulso sao +/-pi.',...
    'Eixos do pulso: define a ordem das rotacoes adicionais. No antropomorfico o campo fica travado em X-Y-X, conforme a convencao do curso. PPP e SCARA usam Z axial. Nos modelos Cilindrico e Esferico o padrao tambem e X-Y-X (primeiro eixo ao longo do braco, como no relatorio); Z-Y-X e Z-Y-Z ficam como alternativas.',...
    'Escala de bancada: PPP, cilindrico, esferico e SCARA usam dimensoes didaticas plausiveis, nao dados certificados de fabricantes. Cursos assinados sao deslocamentos em relacao ao zero, nao comprimentos negativos de elos.',...
    'Geometria fixa [m] (PPP): o campo e mantido somente por compatibilidade; o PPP nao usa comprimentos fixos.',...
    'Base [l1 0 0] m (RPP): l1 e a altura fixa da base. q1 gira em z, q2 translada em z e q3 e radial.',...
    'Base [l1 l2 0] m (RRP esferico): l1 e a altura fixa; l2 e o raio fixo inicial. q1 gira em z, q2 gira em y e q3 altera o raio.',...
    'Base [l0 l1 l2] m (SCARA): l0 e altura fixa; l1 e l2 sao os dois elos no plano XY. q3 translada em z.',...
    'Comprimentos [l1 l2 l3] m (RRR): l1 e o deslocamento vertical da base; l2 e l3 sao os elos do braco.',...
    'Massas dos elos [kg]: [m1 m2 m3]. Elas ponderam o CM total; o modelo considera cada elo uniforme, com CM geometrico no seu meio.',...
    'Desvio no fim do elo 1/2/3 (e1, e2, e3) [m]: deslocamentos locais apos os tres elos do RRR. So ficam ativos no RRR.',...
    'Excentricidades sao translacoes locais, nao angulos de desalinhamento dos eixos. Um eixo montado inclinado exige outro modelo de transformacao; nao e representado por alterar somente e1/e2/e3.',...
    'Com pulso: l_p e a distancia do centro do pulso ate a flange; l_e vai da flange ate a extremidade. Os comprimentos iniciais sao PPP=0.05/0.10 m, SCARA=0.02/0.02 m, Cilindrico=0.04/0.06 m, Esferico=0.04/0.06 m e RRR=0.06/0.08 m; eles sao referencias didaticas e podem ser alterados.',...
    'Valores do pulso: o botao Restaurar padrao deste robo repoe comprimentos, angulos iniciais, limites e sequencia do pulso sem modificar as medidas do braco, o plano ou a trajetoria.',...
    'Deslocamento do ponto terminal e [m]: excentricidade adicional local [x y z] apos l_p e l_e. Com e=[0 0 0], a ponta ainda considera l_p+l_e. A sigla tecnica TCP e mantida apenas entre parenteses.',...
    'Cartesiano e SCARA 4 GL: o pulso so gira em Z. SCARA (livro, Fig. 1.5 e Ex. 2.31): garra sempre vertical, para baixo; trabalha em plano horizontal. Cartesiano: o contato usa montagem constante em X da ferramenta, de 45 graus no plano e na helice ou 90 graus nos quatro arcos. Na aba Juntas, a helice mostra os quatro eixos em movimento.',...
    'q inicial: configuracao usada como semente e pose inicial visual. As unidades exibidas no rotulo mudam conforme as juntas do modelo.',...
    'Limite mínimo/máximo das juntas (q minimo e q maximo): limites fisicos de cada junta. Se a tarefa os ultrapassar, a trajetoria e marcada como reprovada e Comparacao mostra a diferenca.',...
    'Ombro e Cotovelo: disponiveis no RRR de 3 e 6 GL. Automatico prioriza continuidade; direito/esquerdo e acima/abaixo impoem o ramo. Se o ramo nao atende alcance, pulso ou limites, a amostra e reprovada. Com offsets, os nomes seguem a classificacao nominal.',...
    '',...
    'PLANO E TRAJETORIA',...
    'POSIÇÃO/ALTURA do plano (origem O_F) [m]: ponto [x y z] da origem do plano, medido na base do robo {0}. O ultimo valor (z) e a ALTURA do plano.',...
    'Modo de orientacao: escolha UMA forma. Vetores usa normal z_F e direcao x_F; Angulos usa somente Euler ZYX; Tres pontos usa P1, P2 e P3 em {0}. Neste ultimo modo, O_F=P1, x_F aponta de P1 para P2 e a normal e (P2-P1)x(P3-P1).',...
    'Angulos Euler ZYX: [roll pitch yaw]=[phi theta psi], na unidade angular selecionada; o app calcula R=Rz(yaw)*Ry(pitch)*Rx(roll). [0 0 0] cria o plano XZ vertical padrao.',...
    'INCLINAÇÃO: normal (z_F) — [0 1 0] plano vertical, [0 0 1] plano horizontal: vetor nao nulo perpendicular ao plano. Pode ter qualquer tamanho, pois o app o normaliza.',...
    'Giro do plano: eixo x_F: vetor nao nulo dentro do plano. Nao pode ser paralelo a normal; o app o projeta e normaliza.',...
    'P1, P2 e P3 do plano: tres pontos em {0} distintos e nao colineares. Eles definem o mesmo plano e orientacao que origem+normal+x_F, mas por uma forma alternativa de entrada.',...
    '## CAMINHOS E PONTOS',...
    'INICIO e FIM do percurso (Pi e Pf) [m]: inicio e fim do caminho no proprio plano. Devem ter terceiro valor igual a zero (z_F=0). Na circunferencia, Pi define o ponto inicial e o caminho fecha nele.',...
    'Ponto C em F [m]: arco usa Pi, C e Pf para definir o circulo; circunferencia usa C como centro e Pi como ponto inicial. A reta nao usa C.',...
    'Lista de pontos em F [m]: escreva uma linha por ponto, separando linhas por ponto e virgula. Exemplo: [0.35 -0.05 0; 0.30 0.05 0; 0.15 0.20 0]. O primeiro e o ultimo substituem Pi e Pf. Polilinha segue retas; curva interpolada usa spline cubica C2 por distancia acumulada, sem parada obrigatoria nos pontos. Pode ultrapassar os segmentos; todas as amostras sao verificadas. Nao garante jerk continuo nem velocidade constante ao longo do arco.',...
    'Importar pontos: escolha um arquivo .xlsx, .xls, .csv ou .txt com tres colunas numericas x_F, y_F e z_F. Linhas de cabecalho nao numericas sao ignoradas.',...
    'CLICAR no plano > Inicio e fim: abre o plano em {F}; o 1o clique vira Pi e o 2o vira Pf (z_F=0). Pontos verdes mostram onde o robo alcanca, se o espaco de trabalho ja foi exibido.',...
    'CLICAR no plano > Varios pontos: clique os pontos na ordem desejada e pressione Enter; cria polilinha ou curva interpolada.',...
    'Superficies > Clicar INICIO e FIM na superficie: abre a superficie em 3D; os dois cliques preenchem UV inicial e UV final. Setas do teclado giram a vista.',...
    'Caminho geometrico: reta, polilinha, curva interpolada C2, polilinha com paradas, arco, circunferencia, elipse e poligonos regulares. Sao as geometrias explicitamente anotadas para o plano; todas sao construidas em {F}, com z_F=0, e depois transformadas para {0} e {W}.',...
    'Elipse: C e o centro; Pi-C e Pf-C sao os dois semieixos perpendiculares (Pf nao e o destino). Exemplo C=[0.25 0.05 0], Pi=[0.35 0.05 0], Pf=[0.25 0.10 0]. Fecha em Pi. O fechamento e de posicao; com pulso, orientacoes inicial e final diferentes nao fecham a pose completa.',...
    'Triangulo, quadrado e hexagono: C e o centro, Pi e o primeiro vertice; Pf e ignorado. Percurso anti-horario em F, fechado, com parada em cada vertice.',...
    '## CONTINUIDADE ARTICULAR',...
    'Continuidade com pulso: saltos propostos maiores que 45 graus por amostra reprovam o ponto e mantem a pose anterior. Refine a discretizacao e confira alcance/limites; o limiar e um diagnostico, nao uma velocidade maxima fisica.',...
    '## ORIENTACAO DO PULSO',...
    'Orientacao com pulso: no modo Superficie, x_TCP=-normal e z_TCP=tangente. No modo Manual, Euler inicial/final definem as poses; a interpolacao usa a menor rotacao no espaco SO(3), sem voltas artificiais por +/-pi. Singularidades fisicas continuam sinalizadas.',...
    'Polilinha com paradas: usa a lista sem alterar os segmentos; velocidade e aceleracao cartesianas desejadas zeram em cada vertice por interpolacao quintica local. Nao garante jerk continuo. A discretizacao pode nao coincidir com todos os instantes de parada.',...
    '## TEMPO E QUALIDADE DO MOVIMENTO',...
    'Perfil de velocidade: cubico zera velocidade nas pontas; quintico tambem zera aceleracao; setimo tambem zera jerk; LSPB significa parabola-reta-parabola no TEMPO, com velocidade constante no trecho central e mudancas abruptas de aceleracao.',...
    'Duração do movimento [s]: duracao total; padrao de 10 s. Duplicar o tempo do mesmo percurso articular reduz velocidades pela metade e aceleracoes a um quarto. Isso nao afasta singularidades nem certifica limites fisicos de atuadores.',...
    'Número de amostras (intervalos): divisao do tempo. N intervalos geram N+1 amostras. Com pulso, excentricidades e regioes sensiveis podem exigir mais intervalos para respeitar o passo angular de diagnostico. Aumentar duracao sem refinar as amostras nao reduz o passo de q entre elas.',...
    'Limiar singular: alerta quando sigma_min fica abaixo do valor escolhido. Com pulso usa o Jacobiano completo; em 3 GL usa JL. Um alerta nao comprova que DLS foi aplicado. O condicionamento tambem pode piorar acima do limiar.',...
    'Velocidade anim.: 0.25x a 2x muda somente a rapidez de reproducao, nunca os resultados calculados.',...
    '',...
    'CELULA DE PRODUCAO {W}',...
    'Posição da base na sala (origem {0} em W) [m]: posicao [x y z] da base do robo dentro da celula.',...
    'Euler {0} em W ZYX: orientacao da base na celula, na unidade angular selecionada, usando [roll pitch yaw]=[phi theta psi] e Rz(yaw)*Ry(pitch)*Rx(roll).',...
    'Sala: canto mínimo e máximo (Celula min/max em W) [m]: cantos inferior e superior [x y z] da caixa permitida. Cada componente de min deve ser menor que a de max.',...
    '',...
    'ACOES, ATALHOS E LEITURA DOS RESULTADOS',...
    'Foco nos graficos: recolhe as entradas sem apagar configuracoes; SIMULAR e Pausar/continuar ficam no topo. Escolha Configuracao e graficos para restaurar a lateral.',...
    'GUIAS DE GRAFICOS: a barra principal foi reduzida para Animacao 3D, Juntas, Ponto terminal, Analise, Elos e pontos e Dados e ajuda. Dentro de Juntas estao q/dq/ddq; dentro de Ponto terminal estao posicao, velocidades, aceleracoes e Euler.',...
    'SIMULAR recalcula tudo com os campos atuais. Salvar .mat guarda configuracao e ultimo resultado; Carregar .mat restaura campos compativeis.',...
    'Referenciais: a vista inicial identifica J1, J2, J3 e TCP. Selecione uma junta para inspecionar o eixo ativo; Comparar usa desejado tracejado. Marcar juntas e Plano/superficie sao opcionais. X vermelho, Y verde, Z azul.',...
    'Enquadrar/tela restaura a camera calculada; Abrir animacao 2D mostra a projecao XW-ZW; Espaco de trabalho abre 3D e projecoes XY, XZ e YZ. Em 3 GL ele mostra uma aproximacao amostrada do espaco posicional dentro dos limites. Em 4/6 GL ele mostra um corte translacional com o pulso fixo em q_p, pois o espaco completo possui 4 ou 6 dimensoes. Azul indica margem segura de Jacobiano, laranja proximidade de singularidade e vermelho configuracao singular.',...
    'Atalhos existem apenas no RRR e aplicam os casos A, B e C de excentricidade do relatorio ou o plano inclinado; confirme os valores e depois clique em SIMULAR.',...
    'Comparacao: amarelo tracejado e trajetoria desejada; magenta e ponto terminal realizado. Se nao coincidirem, a tarefa encontrou limite, IK inviavel ou saiu da celula.',...
    'Situacao da trajetoria: APROVADA significa IK, limites e celula validos; APROVADA COM ALERTA significa amostras abaixo do limiar de singularidade; REPROVADA identifica IK/limite invalido ou ponto fora da celula W.',...
    'Perfil temporal/arranque mostra s, s_dot, s_ddot e jerk. Posicao, velocidades, aceleracoes, matrizes, Jacobianos, centros de massa, Equacoes e Resumo usam a ultima simulacao.',...
    'Equacoes inclui as tabelas D-H do relatorio em texto (casos A/B/C com dr e dv), adequadas para conferir e transcrever no relatorio. A aba Jacobianos mostra o Jacobiano geometrico exato avaliado nas juntas atuais, inclusive com offsets.',...
    'CORES DOS REFERENCIAIS: x vermelho, y verde, z azul. O seletor acima dos graficos alterna entre {0}/{1}/{2}/{3} e a vista essencial {0}/{3}, durante a animacao ou em pausa.',...
    '## REFERENCIA DIMENSIONAL',...
    'O padrao RRR usa 0.1625/0.425/0.3922 m, verificados na descricao oficial do UR5e. E apenas escala dimensional: nosso pulso XYX, offsets, massas e limites nao reproduzem esse robo. Veja a fonte no Resumo e em docs/GUIA_APRESENTACAO.md.',...
    'Os demais modelos mantem medidas didaticas ate a consulta dos respectivos datasheets; valores sem fonte nao sao apresentados como industriais.',...
    '## ESCOPO E LIMITES DO MODELO',...
    '3 GL controlam posicao. Nos modelos de 4 GL, a orientacao e limitada ao eixo axial disponivel; nao existe controle arbitrario de seis componentes de pose.',...
    'Massas e centros de massa nao constituem um modelo dinamico de torques, motores ou acionamento. Aprovacao cinematica nao verifica colisoes nem certifica limites de velocidade/aceleracao de um robo real.',...
    'Com pulso, velocidades e aceleracoes angulares por elo sao calculadas separadamente para o braco e o TCP; girar o pulso nao implica girar todos os elos do braco.'});

% Um evento pode estar na fila quando o usuario fecha a janela.
% A verificacao ocorre antes de executar o callback capturado pelo botao.
mudarModoPlano([],[]);mudarRobo([],[]);mudarDominioTarefa([],[]);
JanelasRobotica.aplicar_tema_escuro(f);
% A legenda tem cores semanticas; restaura-as depois do tema geral.
legEixos(1).FontColor=[1 .30 .30];legEixos(2).FontColor=[.25 .90 .35];legEixos(3).FontColor=[.35 .55 1];
f.SizeChangedFcn=@ajustarLayout;
ajustarLayout();
% Aguarda a primeira distribuicao dos grids antes de medir o conteudo.
drawnow;
ajustarLayout();
inicializando=false;cfgInicial=lerCfg();
atualizarEquacoes(cfgInicial);
atualizarResumo(cfgInicial,false);

if mostrarJanela
    % Prepara o estado final antes de expor a janela ao usuario.
    % Tamanho inicial limitado; maximizar e uma escolha manual do usuario.
    drawnow nocallbacks;
    ajustarLayout();
    drawnow nocallbacks;
    f.Visible='on';
end
setappdata(f,'TempoPreparacaoSegundos',toc(inicioPreparacao));
if mostrarJanela
    fprintf('[INFO] Interface preparada em %.2f s (tempo do codigo; renderizacao web adicional).\n',getappdata(f,'TempoPreparacaoSegundos'));
end
catch ME
    JanelasRobotica.registrar_erro_simulador(ME,'Inicializacao: app_cadeias_abertas_com_pulso.m');
    if isgraphics(f),JanelasRobotica.fechar_janela_segura(f);end
    rethrow(ME);
end

function simular(~,~)
    if ~janelaDisponivel(),return,end
    if isequal(getappdata(f,'CalculoEmAndamento'),true),return,end
    setappdata(f,'CalculoEmAndamento',true);bSim.Enable='off';bSimFoco.Enable='off';
    liberarCalculo=onCleanup(@()liberarCalculoInterface(f,bSim,bSimFoco));
    pararTimer();parado=false;set([bParar bPausaFoco bReiniciar bReiniciarFoco],'Enable','off');
    try
        % Reaplica o layout antes de desenhar, inclusive apos mudar de tela.
        ajustarLayout();drawnow;
        if ~janelaDisponivel(),return,end
        if ~workspaceAntesDaTrajetoria(),return,end
        cfg=lerCfg();atualizarEquacoes(cfg);
        if strcmp(cfg.modoGL,'Com pulso (4/6 GL)')
            if strcmp(cfg.tipo,'Antropomorfico RRR')
                base=planejar_rrr_robusto(cfg);cfg.intervalos=base.cfg.intervalos;Intervalos.Value=cfg.intervalos;
            else
                base=planejar_manipuladores_6gl(cfg);
            end
            out=adaptarSaidaPulso(base,cfg);
        elseif strcmp(cfg.tipo,'Antropomorfico RRR')
            out=planejar_antropomorfico_plano(cfg);
        else
            out=planejar_cadeia_aberta_plano(cfg);
        end
        [out,ajuste]=Trajetorias.retemporizar(out,cfg.assistencia);
        out.entradasSimuladas=cfg;
        cfg=out.cfg;out.validacao=resumo_validacao(out);
        assistencia.mensagem({sprintf('Duracao: %.3f -> %.3f s (fator %.3f).',ajuste.tempoOriginal,ajuste.tempoNovo,ajuste.fator);...
            'Percurso, orientacao e limites preservados. DLS/retiming nao eliminam singularidades.';...
            'Limites sao amostrados; colisao e restricoes passivas nao certificadas.'});
        if isappdata(f,'TarefaOriginal'),out.tarefaOriginal=getappdata(f,'TarefaOriginal');end
        if ~janelaDisponivel(),return,end
        atualizarRotulosDoModelo();
        desenharGraficos();idxM.Limits=[1 numel(out.t)];idxJ.Limits=[1 numel(out.t)];idxM.Value=1;idxJ.Value=1;
        mostrarMatrizes([],[]);mostrarJacobianos([],[]);
        atualizarResumo(cfg,true);
        iniciarAnimacao(~out.validacao.bloqueiaAnimacao);
        if ~janelaDisponivel(),return,end
        if ~ajuste.limitesAtendidos && isempty(out.indices_invalidos)
            status.Value='Limites de velocidade/aceleracao excedidos. Habilite ajuste na aba Assistencia.';
        elseif ~isempty(out.indices_invalidos)
            k=out.indices_invalidos(1);
            status.Value=sprintf('TRAJETORIA REPROVADA em t=%.3f s: %s. Animacao automatica suspensa; REINICIAR permite inspecionar. Veja Comparacao e Resumo.',out.t(k),char(out.status(k)));
        elseif isfield(out,'indices_fora_sala') && ~isempty(out.indices_fora_sala)
            status.Value=sprintf('TRAJETORIA REPROVADA PARA A CELULA: %d amostra(s) fora dos limites de W.',numel(out.indices_fora_sala));
        elseif isfield(out,'indices_cruzamento_eixo') && ~isempty(out.indices_cruzamento_eixo)
            status.Value='TRAJETORIA APROVADA COM ALERTA: cruza o eixo da base entre amostras; singularidade geometrica. Confira J, velocidades e postura.';
        elseif ~isempty(out.indices_singulares)
            status.Value=sprintf('TRAJETORIA APROVADA COM ALERTA: %d amostra(s) abaixo do limiar de singularidade.',numel(out.indices_singulares));
        elseif isfield(out,'indices_mal_condicionados') && ~isempty(out.indices_mal_condicionados)
            status.Value=sprintf('TRAJETORIA APROVADA COM ALERTA: %d amostra(s) com sigma normalizada < 0.01. Veja Planejamento no Resumo.',numel(out.indices_mal_condicionados));
        else
            if isfield(out,'modoPulso') && out.modoPulso
                status.Value=sprintf('TRAJETORIA DE POSICAO E ORIENTACAO APROVADA: %d amostras validas.',numel(out.t));
            else
                status.Value=sprintf('TRAJETORIA POSICIONAL APROVADA: %d amostras validas. A orientacao nao e controlada em 3 GL.',numel(out.t));
            end
        end
        manterAviso();
        if out.validacao.bloqueiaAnimacao && strcmp(f.Visible,'on')
            motivo=out.validacao.texto;
            falhas=out.indices_invalidos;
            contatoAxial=isfield(out,'modoPulso') && out.modoPulso && ...
                ismember(cfg.tipo,{'Cartesiano PPP','SCARA RRP'}) && strcmp(cfg.orientacaoFerramenta,'superficie');
            contatoIndexado=strcmp(cfg.orientacaoFerramenta,'contato_indexado') && ~isempty(falhas) && ...
                strcmp(out.status(falhas(1)),'orientacao fora dos limites');
            if contatoIndexado
                % Cartesiano: R_TCP=Rz(q4)*Rx(beta). Logo x_TCP (contra a
                % normal) fica sempre horizontal e z_TCP (tangente) faz
                % beta graus com +Z da base, subindo. Mensagem pela geometria.
                [~,beta]=Trajetorias.montagemTCP(cfg.caminho);b=rad2deg(beta);
                xPedido=out.R_desejada(:,1,falhas(1));zPedido=out.R_desejada(:,3,falhas(1));
                angTangente=acosd(max(-1,min(1,zPedido(3))));
                angNormal=asind(max(-1,min(1,abs(xPedido(3)))));
                motivo=sprintf('REPROVADA: %d de %d amostras. A ferramenta inclinada do cartesiano nao consegue seguir este percurso.',numel(falhas),numel(out.t));
                if b<60
                    dica=['No plano em pe (normal [0 1 0]), use uma reta subindo a 45 graus: diminua x e y do plano na mesma quantidade, ' ...
                        'por exemplo Pi [0.23 0.12 0] -> Pf [0.13 0.02 0].'];
                else
                    dica='Nas superficies, use um caminho com a tangente horizontal, como um arco em volta do eixo vertical (o "equador" da esfera).';
                end
                detalhe=sprintf(['Motivo: a geometria do manipulador. O cartesiano tem tres juntas prismaticas e um pulso de 1 GL que so gira em torno do eixo vertical. ' ...
                    'A ferramenta e presa ao pulso com inclinacao fixa de %.0f graus (montagem do exemplo), que nao muda durante o movimento. Por isso:' newline ...
                    '- a normal da superficie precisa ficar horizontal;' newline ...
                    '- a tangente do caminho precisa fazer %.0f graus com a vertical, subindo.' newline ...
                    'Na primeira amostra reprovada, a tangente esta a %.1f graus da vertical e a normal a %.1f graus da horizontal.' newline newline ...
                    '%s Para uma reta vertical, use "Superficie: normal + tangente"; para qualquer percurso sem controlar a orientacao, use o modo sem pulso.'],...
                    b,b,angTangente,angNormal,dica);
            end
            if (contatoAxial || contatoIndexado) && ~isempty(falhas) && strcmp(out.status(falhas(1)),'orientacao fora dos limites')
                % Na base destes dois robos, Rz(q)*[0;0;1] = [0;0;1].
                % Compara o eixo azul pedido com +Z da base na primeira falha.
                zPedido=out.R_desejada(:,3,falhas(1));
                angulo=atan2d(hypot(zPedido(1),zPedido(2)),zPedido(3));
                if contatoIndexado
                    % Motivo e detalhe ja montados acima.
                elseif strcmp(cfg.tipo,'SCARA RRP')
                    % Garra vertical: o eixo x (vermelho) fica sempre em -Z.
                    xPedido=out.R_desejada(:,1,falhas(1));
                    inclinacao=acosd(max(-1,min(1,-xPedido(3))));
                    % Mensagem curta: a causa e a geometria do SCARA, nao a
                    % representacao em angulos de Euler.
                    motivo=sprintf('REPROVADA: %d de %d amostras. A garra do SCARA nao consegue ficar perpendicular a esta superficie.',numel(falhas),numel(out.t));
                    detalhe=sprintf(['Motivo: a geometria do manipulador. No SCARA, as duas juntas rotativas e o pulso de 1 GL giram em torno do eixo vertical, ' ...
                        'e a junta prismatica sobe e desce. Nenhuma junta inclina a garra: ela fica sempre vertical, para baixo (livro, Fig. 1.5 e Ex. 2.31). ' ...
                        'Esta superficie pede a garra inclinada %.1f graus da vertical.' newline newline ...
                        'So uma superficie com normal vertical e compativel: plano horizontal, normal [0 0 1]. ' ...
                        'Para superficies curvas, use o modo 3 GL (so posicao) ou um braco com pulso de 3 GL.'],inclinacao);
                elseif deg2rad(angulo)>1e-5
                    detalhe=sprintf('A tangente pede %.2f graus em relacao a +Z da base. O pulso Z so gira em torno desse eixo e mantem o eixo azul do TCP apontado para +Z.',angulo);
                else
                    detalhe='O eixo azul esta alinhado com +Z. Confira os limites de giro do pulso para alinhar o eixo vermelho contra a normal.';
                end
                atalho=bCaminhoAfastado.Text;
                tituloAviso='Orientacao do pulso Z';
                if strcmp(cfg.tipo,'SCARA RRP'),tituloAviso='SCARA: limite da geometria do manipulador';end
                if contatoIndexado,tituloAviso='Cartesiano: limite da geometria do manipulador';end
                escolha=uiconfirm(f,[motivo newline newline detalhe newline newline ...
                    'Carregar o exemplo substitui o percurso atual. Depois clique em SIMULAR.'],...
                    tituloAviso,'Icon','warning','Options',{'Manter percurso',atalho},...
                    'DefaultOption',1,'CancelOption',1);
                if janelaDisponivel() && strcmp(escolha,atalho)
                    aplicarCaminhoAfastado([],[]);
                end
            else
                uialert(f,motivo,'Trajetoria reprovada','Icon','warning');
            end
        end
    catch ME
        if fechando || ~isgraphics(f),return,end
        % Preserva a causa original; o tratamento de erro nao deve falhar
        % tentando escrever em um componente que ja foi destruido.
        JanelasRobotica.registrar_erro_simulador(ME,'Simular cadeia aberta');
        if isgraphics(status),status.Value=['Simulacao interrompida: ' ME.message];end
        if isgraphics(f),uialert(f,ME.message,'Entrada ou trajetoria invalida');end
    end
end
function manterAviso()
    if ~janelaDisponivel() || isempty(out) || ~isfield(out,'validacao') || strcmp(out.validacao.nivel,'aprovada'),return,end
    atual=cellstr(string(status.Value));texto=out.validacao.texto;
    if ~any(contains(string(atual),texto)),status.Value=[{texto};atual(:)];end
end
function P=avaliarCaminhoOriginal(c)
    z=c.plano.normal(:);z=z/norm(z);x=c.plano.x(:)-z*(z.'*c.plano.x(:));x=x/norm(x);R=[x cross(z,x) z];
    e=c.mundo.eulerBaseZYX;Rx=[1 0 0;0 cos(e(1)) -sin(e(1));0 sin(e(1)) cos(e(1))];
    Ry=[cos(e(2)) 0 sin(e(2));0 1 0;-sin(e(2)) 0 cos(e(2))];Rz=[cos(e(3)) -sin(e(3)) 0;sin(e(3)) cos(e(3)) 0;0 0 1];
    P=zeros(3,101);u=linspace(0,1,101);
    for j=1:numel(u)
        p=caminho_plano(c.caminho,c.piF,c.pfF,c.cF,u(j),c.pontosF,c.superficie);
        P(:,j)=Rz*Ry*Rx*(R*p+c.plano.origem(:))+c.mundo.origemBase(:);
    end
end
function propostaOut=avaliarProposta(c)
    drawnow limitrate;
    if ~janelaDisponivel(),error('Janela encerrada; busca cancelada.');end
    if strcmp(c.modoGL,'Com pulso (4/6 GL)')
        if strcmp(c.tipo,'Antropomorfico RRR')
            propostaOut=planejar_rrr_robusto(c);
        else
            propostaOut=planejar_manipuladores_6gl(c);
        end
    elseif strcmp(c.tipo,'Antropomorfico RRR')
        propostaOut=planejar_antropomorfico_plano(c);
    else
        propostaOut=planejar_cadeia_aberta_plano(c);
    end
end
function proporAlternativa(~,~)
    if ~janelaDisponivel() || isequal(getappdata(f,'CalculoEmAndamento'),true),return,end
    pararTimer();setappdata(f,'CalculoEmAndamento',true);
    limpar=onCleanup(@()liberarCalculoInterface(f,bSim,bSimFoco));
    original=lerCfg();status.Value='Buscando alternativa limitada; nao modifica os campos durante a analise.';drawnow;
    p=Trajetorias.propor(original,@avaliarProposta,assistencia.modo(),@janelaDisponivel);
    if ~janelaDisponivel(),return,end
    if ~p.encontrada
        assistencia.mensagem({p.descricao;sprintf('%d tentativas. Nao prova inexistencia de outra solucao.',p.tentativas)});status.Value=p.descricao;return
    end
    escolha=uiconfirm(f,[p.descricao '. Validada nas amostras, sem prova de colisao/alcance continuo. Aplicar aos campos?'],...
        'Alternativa calculada','Options',{'Aplicar','Manter original'},'DefaultOption',2,'CancelOption',2);
    if ~janelaDisponivel() || ~strcmp(escolha,'Aplicar'),return,end
    if ~isappdata(f,'TarefaOriginal'),setappdata(f,'TarefaOriginal',original);end
    aplicarCfg(p.cfg);assistencia.mensagem({p.descricao;'Original preservado para restauracao e comparacao. Clique em SIMULAR.'});
    status.Value='Alternativa aplicada aos campos. Clique em SIMULAR para recalcular.';
end
function restaurarTarefa(~,~)
    if ~janelaDisponivel() || isequal(getappdata(f,'CalculoEmAndamento'),true),return,end
    pararTimer();parado=true;
    if ~isappdata(f,'TarefaOriginal'),status.Value='Nenhuma proposta aplicada nesta sessao.';return,end
    c=getappdata(f,'TarefaOriginal');aplicarCfg(c);rmappdata(f,'TarefaOriginal');
    status.Value='Tarefa original restaurada. Clique em SIMULAR.';
end
function protegido=proteger(callback)
    % Registra a protecao na criacao, sem consultar objetos internos dos eixos.
    protegido=@(src,evt)executarBotao(callback,src,evt);
end
function executarBotao(callback,src,evt)
    if ~janelaDisponivel() || ~isgraphics(src),return,end
    try
        callback(src,evt);
    catch ME
        if ~janelaDisponivel(),return,end
        JanelasRobotica.registrar_erro_simulador(ME,'Callback cadeia aberta');status.Value=ME.message;
    end
end
function sim=janelaDisponivel()
    sim=~fechando && JanelasRobotica.objeto_grafico_ativo(f) && JanelasRobotica.objeto_grafico_ativo(status);
end
function usarPoseDemonstracao(~,~)
    % Semente consistente com PiF na trajetoria padrao e com o ramo exibido.
    ref=referencias_bancada('Antropomorfico RRR');Q0.Value=textoQBase(ref.semente);Ombro.Value='direito';Cotovelo.Value='acima';
    status.Value=['Pose inicial padrao aplicada em ' nomeUnidadeAngular() '.'];
end
function aplicarExcentricidade(caso)
    % Casos A, B e C do relatorio (secao 3.7). dr: deslocamento horizontal
    % do eixo da base ao ombro (e1=[dr 0 0]); dv: degrau vertical do
    % segundo elo (e2=[0 0 dv]). Medidas reais podem ser digitadas nos campos.
    E1.Value='[0 0 0]';E2.Value='[0 0 0]';E3.Value='[0 0 0]';
    switch caso
        case 'B'
            E1.Value='[0.05 0 0]';descricao='caso B: dr = 0.05 m (e1 = [0.05 0 0])';
        case 'C'
            E1.Value='[0.05 0 0]';E2.Value='[0 0 0.03]';
            descricao='caso C: dr = 0.05 m e dv = 0.03 m (e1 = [0.05 0 0], e2 = [0 0 0.03])';
        otherwise
            descricao='caso A: braco alinhado (e1 = e2 = e3 = 0)';
    end
    status.Value=['Atalho aplicado: ' descricao '. Clique em SIMULAR.'];
end
function aplicarPlanoInclinado(~,~)
    % Plano valido e alcancavel com os dados de demonstracao do RRR.
    OF.Value='[0 0 0.30]';ModoPlano.Value='Vetores: normal + x_F (anterior)';EulerPlano.Value='[0 0 0]';NF.Value='[0.20 0.40 1.00]';XF.Value='[1 0 0]';mudarModoPlano([],[]);
    atualizarEquacoes(lerCfg());
    atualizarResumo(lerCfg(),false);
    status.Value='Plano inclinado aplicado (normal [0.20 0.40 1.00]). Clique em SIMULAR.';
end
function aplicarCaminhoAfastado(~,~)
    if strcmp(TipoRobo.Value,'Antropomorfico RRR'),aplicarExemploRRR(false);return,end
    if strcmp(TipoRobo.Value,'SCARA RRP') && strcmp(ModoGL.Value,'Com pulso (4/6 GL)')
        % SCARA do livro: trabalha em plano horizontal com a garra vertical.
        DominioTarefa.Value='plano';Caminho.Value='reta';
        OF.Value='[0 0 0.10]';NF.Value='[0 0 1]';XF.Value='[1 0 0]';
        ModoPlano.Value='Vetores: normal + x_F (anterior)';
        Pi.Value='[0.35 -0.05 0]';Pf.Value='[0.15 0.20 0]';
        OrientacaoFerramenta.Value='superficie';verPlano.Value=true;
        mudarModoPlano([],[]);mudarDominioTarefa(DominioTarefa,[]);mudarOrientacaoFerramenta([],[]);
        status.Value='SCARA: plano horizontal a 10 cm, garra vertical para baixo e q4 seguindo a tangente. Clique em SIMULAR.';
        return
    end
    % No plano vertical y_F aponta para -Z. Diminuir y_F faz z_TCP seguir
    % a reta em +Z, realizavel inclusive com apenas um giro de pulso.
    DominioTarefa.Value='plano';Caminho.Value='reta';
    OF.Value='[0 0 0.30]';NF.Value='[0 1 0]';XF.Value='[1 0 0]';
    ModoPlano.Value='Vetores: normal + x_F (anterior)';
    Pi.Value='[0.23 0.12 0]';Pf.Value='[0.23 0.02 0]';
    OrientacaoFerramenta.Value='superficie';
    if ismember('contato_indexado',OrientacaoFerramenta.ItemsData)
        OrientacaoFerramenta.Value='contato_indexado';Pf.Value='[0.13 0.02 0]';
    end
    verPlano.Value=true;
    mudarModoPlano([],[]);mudarDominioTarefa(DominioTarefa,[]);mudarOrientacaoFerramenta([],[]);
    if strcmp(OrientacaoFerramenta.Value,'contato_indexado')
        status.Value='Reta no plano: 10 cm em -X e 10 cm em +Z. TCP com montagem fixa de 45 graus. Clique em SIMULAR.';
    else
        status.Value='Reta vertical de 10 cm preparada. Clique em SIMULAR.';
    end
end
function aplicarRRRCompacto(~,~)
    aplicarExemploRRR(true);
end
function aplicarExemploRRR(compacto)
    if ~janelaDisponivel() || isequal(getappdata(f,'CalculoEmAndamento'),true),return,end
    if ~strcmp(TipoRobo.Value,'Antropomorfico RRR')
        status.Value='Selecione Antropomorfico RRR para usar este exemplo.';return
    end
    pararTimer();parado=true;setappdata(f,'CalculoEmAndamento',true);
    limpar=onCleanup(@()liberarCalculoInterface(f,bSim,bSimFoco));
    original=lerCfg();c=original;
    if compacto
        % Modulos da descricao oficial UR3e; nao replica sua cadeia DH.
        c.l=[.15185;.24355;.2132];
    end
    alcance=sum(c.l(2:3));
    extensao=norm([c.lPulso+c.lEfetuador;0;0]+c.eTCP(:));
    if ~strcmp(c.modoGL,'Com pulso (4/6 GL)'),extensao=norm(c.eTCP(:));end
    % Margem conservadora para qualquer orientacao terminal: o TCP fica
    % alem da extensao, afastando o centro do pulso do eixo da base.
    c.plano.origem=[0;0;c.l(1)+.10*alcance];
    c.plano.normal=[0;1;0];c.plano.x=[1;0;0];
    c.plano.modoOrientacao='Vetores: normal + x_F (anterior)';
    c.plano.eulerZYX=[0;0;0];c.plano.pontos=[];
    c.tipoTarefa='plano';c.caminho='reta';
    c.piF=[.60*alcance+extensao;-.10*alcance;0];
    c.pfF=[.55*alcance+extensao;.10*alcance;0];
    c.cF=(c.piF+c.pfF)/2;c.pontosF=[c.piF c.pfF];
    status.Value='Conferindo exemplo com geometria, pulso e orientacao atuais...';drawnow;
    teste=avaliarProposta(c);validacao=resumo_validacao(teste);
    if ~janelaDisponivel(),return,end
    if ~strcmp(validacao.nivel,'aprovada')
        status.Value=['Exemplo nao aplicado; campos preservados. ' validacao.texto];return
    end
    if ~isappdata(f,'TarefaOriginal'),setappdata(f,'TarefaOriginal',original);end
    aplicarCfg(c);
    status.Value='Exemplo conferido nas amostras e aplicado. Original preservado na Assistencia. Clique em SIMULAR; sem verificacao de colisao.';
end
function restaurarPlanoVertical(~,~)
    OF.Value='[0 0 0.30]';ModoPlano.Value='Vetores: normal + x_F (anterior)';EulerPlano.Value='[0 0 0]';NF.Value='[0 1 0]';XF.Value='[1 0 0]';mudarModoPlano([],[]);
    atualizarEquacoes(lerCfg());
    atualizarResumo(lerCfg(),false);
    status.Value='Plano vertical padrao restaurado. Clique em SIMULAR.';
end
function cfg=lerCfg()
    cfg=lerGeometriaWorkspace();
    origemPlano=v(OF.Value);normalPlano=v(NF.Value);xPlano=v(XF.Value);eulerPlano=angulosParaRad(v(EulerPlano.Value));pontosPlano=[];
    pontosF=[];piF=zeros(3,1);pfF=piF;cF=piF;
    if strcmp(DominioTarefa.Value,'plano')
        pontosF=listaPontosF(PontosLista.Value);piF=v(Pi.Value);pfF=v(Pf.Value);cF=v(CF.Value);
    end
    if strcmp(DominioTarefa.Value,'plano') && ismember(Caminho.Value,{'polilinha','curva_interpolada','polilinha_com_paradas'})
        if size(pontosF,2)<2,error('O caminho por pontos precisa de pelo menos dois pontos [x y z], separados por ponto e virgula.');end
        piF=pontosF(:,1);pfF=pontosF(:,end);
    end
    if strcmp(ModoPlano.Value,'Angulos: Euler ZYX (novo)')
        % Referencial vertical padrao: x_F paralelo a x_0 e z_F paralelo
        % a y_0. Os tres angulos ZYX rotacionam esse referencial inteiro.
        Rbase=[1 0 0;0 0 1;0 -1 0];Rorient=rotW(eulerPlano);
        xPlano=Rorient*Rbase(:,1);normalPlano=Rorient*Rbase(:,3);
    elseif strcmp(ModoPlano.Value,'Tres pontos: P1, P2, P3')
        p1=v(P1.Value);p2=v(P2.Value);p3=v(P3.Value);xPlano=p2-p1;normalPlano=cross(xPlano,p3-p1);
        if norm(xPlano)<1e-10 || norm(normalPlano)<1e-10
            error('P1, P2 e P3 devem ser tres pontos distintos e nao colineares.');
        end
        origemPlano=p1;pontosPlano=[p1 p2 p3];
    end
    cfg.m=v(Massas.Value);cfg.ombro=Ombro.Value;cfg.cotovelo=Cotovelo.Value;
    cfg.caminho=Caminho.Value;cfg.perfil=Perfil.Value;cfg.tempo=Tempo.Value;
    cfg.intervalos=Intervalos.Value;cfg.lambdaDLS=.02;
    cfg.piF=piF;cfg.pfF=pfF;cfg.cF=cF;cfg.pontosF=pontosF;
    cfg.plano=struct('origem',origemPlano,'normal',normalPlano,'x',xPlano,...
        'pontos',pontosPlano,'modoOrientacao',ModoPlano.Value,'eulerZYX',eulerPlano);
    cfg.orientacaoFerramenta=OrientacaoFerramenta.Value;
    cfg.eulerInicial=angulosParaRad(v(EulerInicialPT.Value));cfg.eulerFinal=angulosParaRad(v(EulerFinalPT.Value));
    cfg.assistencia=assistencia.ler();cfg.interpolacaoOrientacao=cfg.assistencia.interpolacaoOrientacao;
    cfg.tipoTarefa='plano';cfg.superficie=struct;
    if ~strcmp(DominioTarefa.Value,'plano')
        cfg.tipoTarefa='superficie';
        % Guarde o rascunho do plano sem interpretar campos inativos.
        cfg.entradaPlano=struct('caminho',Caminho.Value,'pi',Pi.Value,'pf',Pf.Value,...
            'centro',CF.Value,'pontos',PontosLista.Value);
        cfg.caminho=camposSuperficie.tipo();cfg.superficie=camposSuperficie.ler();
    end
end
function importarPontos(~,~)
    [nome,pasta]=uigetfile({'*.xlsx;*.xls;*.csv;*.txt','Planilhas e texto (*.xlsx, *.xls, *.csv, *.txt)'},'Importar pontos da polilinha');
    if isequal(nome,0),return,end
    try
        M=readmatrix(fullfile(pasta,nome));
        M=M(:,1:min(3,size(M,2)));M=M(all(isfinite(M),2),:);
        if size(M,2)~=3 || size(M,1)<2,error('O arquivo deve conter pelo menos duas linhas numericas e tres colunas: x_F, y_F, z_F.');end
        aplicarPontosDaPolilinha(M,['Pontos importados de ' nome '.']);
    catch ME
        uialert(f,['Nao foi possivel importar os pontos: ' ME.message],'Importacao de pontos');
    end
end
function marcarPontosNoPlano(~,~)
    try
        Pexistente=listaPontosF(PontosLista.Value).';
    catch
        Pexistente=[];
    end
    fMarca=figure('Name','Marcar pontos da polilinha em {F}','NumberTitle','off','Color',[.10 .11 .13],'Position',JanelasRobotica.posicao_janela_segura([800 600]));
    limparMarcacao=onCleanup(@()JanelasRobotica.fechar_janela_segura(fMarca));
    axMarca=axes(fMarca);hold(axMarca,'on');grid(axMarca,'on');axis(axMarca,'equal');
    if ~isempty(Pexistente),plot(axMarca,Pexistente(:,1),Pexistente(:,2),'o--','Color',[.45 .45 .45],'DisplayName','Lista atual');end
    xlabel(axMarca,'x_F [m]');ylabel(axMarca,'y_F [m]');
    title(axMarca,{'Clique os pontos na ordem desejada.','Pressione Enter para concluir; todos terao z_F = 0.'});
    estilizarEixoWorkspace(axMarca);
    try
        [x,y]=ginput;
    catch ME
        if ~isgraphics(fMarca) || ~janelaDisponivel(),return,end
        rethrow(ME);
    end
    if ~janelaDisponivel(),return,end
    if isgraphics(fMarca),close(fMarca),end
    if numel(x)<2
        uialert(f,'Marque pelo menos dois pontos para criar uma polilinha.','Marcacao cancelada');
        return
    end
    aplicarPontosDaPolilinha([x(:) y(:) zeros(numel(x),1)],'Pontos marcados no plano 2D.');
end
function [TWF,nuvemW]=referencialTarefaENuvem()
    % {F} do plano/superficie escrito em {W} (mesma conta da etapa 2) e
    % pontos do workspace ja exibido, para colorir a regiao alcancavel.
    c=lerCfg();n0=c.plano.normal(:);
    if norm(n0)<1e-12,error('A normal do plano nao pode ser nula.');end
    n0=n0/norm(n0);xF=c.plano.x(:)-n0*(n0.'*c.plano.x(:));
    if norm(xF)<1e-12,error('O eixo x_F nao pode ser paralelo a normal do plano.');end
    xF=xF/norm(xF);yF=cross(n0,xF);RW0=rotW(c.mundo.eulerBaseZYX);
    TWF=[RW0*[xF yF n0],c.mundo.origemBase(:)+RW0*c.plano.origem(:);0 0 0 1];
    nuvemW=[];
    if ~isempty(workspaceFig) && isgraphics(workspaceFig),nuvemW=getappdata(workspaceFig,'PontosAlcancaveisW');end
end
function clicarExtremosNoPlano(~,~)
    [TWF,nuvemW]=referencialTarefaENuvem();
    try,piAtual=v(Pi.Value);pfAtual=v(Pf.Value);catch,piAtual=zeros(3,1);pfAtual=zeros(3,1);end
    if numel(piAtual)~=3,piAtual=zeros(3,1);end
    if numel(pfAtual)~=3,pfAtual=zeros(3,1);end
    [pI,pF]=PaineisRobotica.escolher_extremos_plano(TWF,nuvemW,piAtual(:),pfAtual(:),'Clique o INICIO e o FIM do percurso no plano');
    if isempty(pI) || ~janelaDisponivel(),return,end
    DominioTarefa.Value='plano';mudarDominioTarefa([],[]);
    Pi.Value=mat2str(pI.',4);Pf.Value=mat2str(pF.',4);
    if ismember(Caminho.Value,{'polilinha','curva_interpolada','polilinha_com_paradas'}),Caminho.Value='reta';end
    atualizarEquacoes(lerCfg());atualizarResumo(lerCfg(),false);
    status.Value='Pi e Pf escolhidos com o mouse. Clique em SIMULAR.';
end
function aplicarPontosDaPolilinha(M,mensagem)
    DominioTarefa.Value='plano';mudarDominioTarefa([],[]);
    if size(M,2)~=3 || size(M,1)<2 || any(~isfinite(M(:))) || any(abs(M(:,3))>1e-10)
        error('A lista deve ter pelo menos dois pontos [x_F y_F z_F] finitos, com z_F=0.');
    end
    if any(sqrt(sum(diff(M,1,1).^2,2))<1e-10)
        error('A lista nao pode conter dois pontos consecutivos iguais.');
    end
    PontosLista.Value=mat2str(M,6);Pi.Value=mat2str(M(1,:),6);Pf.Value=mat2str(M(end,:),6);
    if ~ismember(Caminho.Value,{'curva_interpolada','polilinha_com_paradas'}),Caminho.Value='polilinha';end
    atualizarEquacoes(lerCfg());atualizarResumo(lerCfg(),false);status.Value=mensagem;
end
function ativarTarefaSuperficie()
    if ~janelaDisponivel() || isequal(getappdata(f,'CalculoEmAndamento'),true),return,end
    DominioTarefa.Value=camposSuperficie.tipo();mudarDominioTarefa(DominioTarefa,[]);
end
function mudarDominioTarefa(src,~)
    ativo=strcmp(DominioTarefa.Value,'plano');habilitar='off';if ativo,habilitar='on';end
    camposPlano={Pi,Pf,CF,Caminho,PontosLista,bImportarPontos,bMarcarPontos,bClicarExtremos};
    for iCampoPlano=1:numel(camposPlano)
        camposPlano{iCampoPlano}.Enable=habilitar;
    end
    if inicializando,return,end
    if ~isempty(src),verPlano.Value=true;end
    if ativo
        tabsIn.SelectedTab=tp;
    else
        camposSuperficie.selecionar(DominioTarefa.Value);tabsIn.SelectedTab=tsSuperficie;camposSuperficie.mostrar();
    end
    if strcmp(OrientacaoFerramenta.Value,'contato_indexado')
        [~,beta]=Trajetorias.montagemTCP(DominioTarefa.Value);
        status.Value=sprintf('Contato %s 4 GL. Montagem do TCP fixa em %.0f graus neste percurso. Clique em SIMULAR.',siglaPulsoZ(TipoRobo.Value),rad2deg(beta));return
    end
    status.Value='Tipo de tarefa selecionado. Referencial, perfil, tempo e orientacao continuam compartilhados; clique em SIMULAR.';
end

function mudarRobo(src,~)
    % Um unico app atende cinco cadeias abertas. Os parametros seguem a
    % convencao descrita na ajuda e mudam junto com o tipo selecionado.
    tipo=TipoRobo.Value;ehRRR=strcmp(tipo,'Antropomorfico RRR');
    if ehRRR
        estadoControle='on';
        visibilidade='on';
    else
        estadoControle='off';
        visibilidade='off';
    end
    bCaminhoAfastado.Enable='on';
    if ehRRR,bCaminhoAfastado.Text='Exemplo afastado da base (RRR)';
    else,bCaminhoAfastado.Text='Exemplo de reta vertical';end
    if ~ehRRR
        bCaminhoAfastado.Tooltip='Carrega o plano vertical, o percurso de 10 cm e a orientacao normal + tangente. Mantem os cursos do robo.';
    else
        bCaminhoAfastado.Tooltip='Busca uma trajetoria afastada da base com a geometria informada.';
    end
    E1.Enable=estadoControle;E2.Enable=estadoControle;E3.Enable=estadoControle;Ombro.Enable=estadoControle;Cotovelo.Enable=estadoControle;
    % e1/e2/e3 e os ramos ombro/cotovelo so existem no antropomorfico.
    % Nos demais modelos, esconde e recolhe as linhas para que nenhum
    % campo util fique cortado no final da barra lateral.
    controlesRRR={lblE1,E1,lblE2,E2,lblE3,E3,lblOmbro,Ombro,lblCotovelo,Cotovelo};
    for iRRR=1:numel(controlesRRR)
        controlesRRR{iRRR}.Visible=visibilidade;
    end
    if ehRRR
        zg.RowHeight{8}=26;zg.RowHeight{9}=26;zg.RowHeight{10}=26;
        zg.RowHeight{15}=26;zg.RowHeight{16}=26;
    else
        zg.RowHeight{8}=1;zg.RowHeight{9}=1;zg.RowHeight{10}=1;
        zg.RowHeight{15}=1;zg.RowHeight{16}=1;
    end
    % Os atalhos de ombro/cotovelo e e1/e2/e3 pertencem somente ao RRR.
    % Esconde-los nos demais evita aplicar uma convencao inexistente.
    try
        taAtalhos.Visible=visibilidade;
    catch
    end
    if ehRRR
        ref=referencias_bancada('Antropomorfico RRR');
        L.Value=mat2str(ref.comprimentos.');Massas.Value='[1 1 1]';Q0.Value=textoQBase(ref.semente);
        Ombro.Value='automatico';Cotovelo.Value='automatico';Qmin.Value=textoQBase(-pi*ones(3,1));Qmax.Value=textoQBase(pi*ones(3,1));
        E1.Value='[0 0 0]';E2.Value='[0 0 0]';E3.Value='[0 0 0]';ET.Value='[0 0 0]';
        EixosPulso.Items={'X-Y-X (antropomorfico)'};EixosPulso.Value='X-Y-X (antropomorfico)';pIn.Title='Entradas do antropomorfico RRR';
    else
        E1.Value='[0 0 0]';E2.Value='[0 0 0]';E3.Value='[0 0 0]';ET.Value='[0 0 0]';Ombro.Value='direito';Cotovelo.Value='acima';
        if any(strcmp(tipo,{'Cartesiano PPP','SCARA RRP'}))
            EixosPulso.Items={'Z (axial)'};EixosPulso.Value='Z (axial)';
        else
            EixosPulso.Items={'X-Y-X (padrao)','Z-Y-X','Z-Y-Z'};EixosPulso.Value='X-Y-X (padrao)';
        end
        ref=referencias_bancada(tipo);
        L.Value=mat2str(ref.l.');Q0.Value=textoQBase(ref.qInicial);
        Qmin.Value=textoQBase(ref.qmin);Qmax.Value=textoQBase(ref.qmax);
        Massas.Value='[1 1 1]';pIn.Title=['Entradas - ' tipo];
    end
    switch tipo
        case 'Cartesiano PPP',lblComprimentos.Text='Geometria fixa [m]';
        case 'Cilindrico RPP',lblComprimentos.Text='Base [l1 0 0] m';
        case 'Esferico RRP',lblComprimentos.Text='Base [l1 l2 0] m';
        case 'SCARA RRP',lblComprimentos.Text='Base [l0 l1 l2] m';
        otherwise,lblComprimentos.Text='Tamanho dos elos [m]';
    end
    aplicarPadraoPulso(tipo);
    mudarModoGL([],[]);
    atualizarRotulosAngulares();
    if ~isempty(src)
        atual=lerCfg();atualizarEquacoes(atual);atualizarResumo(atual,false);
    end
    if strcmp(OrientacaoFerramenta.Value,'contato_indexado')
        [~,beta]=Trajetorias.montagemTCP(DominioTarefa.Value);
        status.Value=sprintf('%s 4 GL. TCP com montagem fixa de %.0f graus. Para ver as quatro juntas em movimento, escolha Superficie livre e clique em SIMULAR.',tipo,rad2deg(beta));
    else
        status.Value=['Modelo selecionado: ' tipo '. Clique em SIMULAR.'];
    end
end
function restaurarPadraoPulso(~,~)
    aplicarPadraoPulso(TipoRobo.Value);
    atualizarEquacoes(lerCfg());atualizarResumo(lerCfg(),false);
    status.Value=['Pulso padrão restaurado para ' TipoRobo.Value '. Os campos continuam editáveis.'];
end
function mudarUnidadeAngular(src,~)
    nova='rad';if strcmp(src.Value,'Graus (°)'),nova='graus';end
    if strcmp(nova,unidadeAngular),return,end
    if strcmp(unidadeAngular,'rad'),fator=180/pi;else,fator=pi/180;end
    % Converte apenas componentes angulares; cursos prismáticos continuam
    % em metros nos vetores mistos de PPP/RPP/RRP/SCARA.
    escalarCampoAngular(Q0,nRevolutasBase(),fator);
    escalarCampoAngular(Qmin,nRevolutasBase(),fator);
    escalarCampoAngular(Qmax,nRevolutasBase(),fator);
    escalarCampoAngular(QP0,inf,fator);escalarCampoAngular(QPmin,inf,fator);escalarCampoAngular(QPmax,inf,fator);
    escalarCampoAngular(EulerPlano,3,fator);escalarCampoAngular(EulerInicialPT,3,fator);escalarCampoAngular(EulerFinalPT,3,fator);escalarCampoAngular(EW0,3,fator);
    unidadeAngular=nova;
    atualizarRotulosAngulares();
    atualizarEquacoes(lerCfg());atualizarResumo(lerCfg(),false);
    if ~isempty(out),desenharGraficos();end
    status.Value=['Unidade angular alterada para ' nomeUnidadeAngular() '. Os calculos internos usam radianos.'];
end
function escalarCampoAngular(campo,n,fator)
    try
        x=v(campo.Value);n=min(numel(x),n);
        if n>0,x(1:n)=fator*x(1:n);campo.Value=mat2str(x(:).',7);end
    catch
        % O validador de SIMULAR indicara qualquer texto incompleto.
    end
end
function texto=textoAngulos(x)
    x=x(:);if strcmp(unidadeAngular,'graus'),x=rad2deg(x);end
    texto=mat2str(x.',7);
end
function texto=textoQBase(x)
    x=x(:);n=nRevolutasBase();
    if n>0 && strcmp(unidadeAngular,'graus'),x(1:n)=rad2deg(x(1:n));end
    texto=mat2str(x.',7);
end
function x=angulosParaRad(x)
    x=x(:);if strcmp(unidadeAngular,'graus'),x=deg2rad(x);end
end
function x=qBaseParaRad(x)
    x=x(:);n=nRevolutasBase();
    if n>0 && strcmp(unidadeAngular,'graus'),x(1:n)=deg2rad(x(1:n));end
end
function n=nRevolutasBase()
    n=nRevolutasDoTipo(TipoRobo.Value);
end
function n=nRevolutasDoTipo(tipo)
    switch char(tipo)
        case 'Cartesiano PPP',n=0;
        case 'Cilindrico RPP',n=1;
        case {'Esferico RRP','SCARA RRP'},n=2;
        otherwise,n=3;
    end
end
function Y=dadosAngularesExibicao(Y)
    if strcmp(unidadeAngular,'graus'),Y=rad2deg(Y);end
end
function Y=dadosJuntasExibicao(Y)
    if ~strcmp(unidadeAngular,'graus'),return,end
    n=nRevolutasDoTipo(out.cfg.tipo);Y(1:n,:)=rad2deg(Y(1:n,:));
    if isfield(out,'modoPulso') && out.modoPulso && size(Y,1)>3
        Y(4:end,:)=rad2deg(Y(4:end,:));
    end
end
function nome=nomeUnidadeAngular()
    if strcmp(unidadeAngular,'graus'),nome='graus';else,nome='radianos';end
end
function atualizarRotulosAngulares()
    if strcmp(unidadeAngular,'graus'),u='graus (°)';else,u='rad';end
    lblQP0.Text=['Pulso: juntas iniciais [' u ']'];lblQPmin.Text=['Pulso: limite mínimo [' u ']'];lblQPmax.Text=['Pulso: limite máximo [' u ']'];
    lblEulerPlano.Text=['Inclinação por ângulos [' u ']'];
    lblEulerInicialPT.Text=['Ferramenta no início [' u ']'];
    lblEulerFinalPT.Text=['Ferramenta no fim [' u ']'];
    % Euler da base está na aba da célula e usa sempre três rotações.
    lblEW0.Text=['Giro da base na sala [' u ']'];
    try
        EW0.Tooltip=['Giro da base do robo na sala, [rotX rotY rotZ] em ' u '. [0 0 0] = base reta.'];
    catch
    end
    switch char(TipoRobo.Value)
        case 'Cartesiano PPP'
            lblQ0.Text='Juntas iniciais [m]';lblQmin.Text='Limite mínimo juntas [m]';lblQmax.Text='Limite máximo juntas [m]';
        case 'Cilindrico RPP'
            lblQ0.Text=['Juntas iniciais [' u ' m m]'];lblQmin.Text=['Limite mínimo [' u ' m m]'];lblQmax.Text=['Limite máximo [' u ' m m]'];
        case {'Esferico RRP','SCARA RRP'}
            lblQ0.Text=['Juntas iniciais [' u ' ' u ' m]'];lblQmin.Text=['Limite mínimo [' u ' ' u ' m]'];lblQmax.Text=['Limite máximo [' u ' ' u ' m]'];
        otherwise
            lblQ0.Text=['Juntas iniciais [' u ']'];lblQmin.Text=['Limite mínimo juntas [' u ']'];lblQmax.Text=['Limite máximo juntas [' u ']'];
    end
end
function aplicarPadraoPulso(tipo)
    % Valores neutros, diretamente simuláveis e fisicamente modestos.
    % Eles não representam um datasheet específico: servem como ponto de
    % partida didático até que a geometria real seja informada pelo usuário.
    % Pulso de 3 eixos: q6 (giro da ferramenta em torno do proprio eixo)
    % vai a +/-360 graus, como no SCARA; q6 e q6+360 sao a mesma pose.
    % q4 e q5 continuam em +/-180 graus.
    switch char(tipo)
        case 'Cartesiano PPP'
            QP0.Value=textoAngulos(0);QPmin.Value=textoAngulos(-pi);QPmax.Value=textoAngulos(pi);
            EixosPulso.Items={'Z (axial)'};EixosPulso.Value='Z (axial)';
            EulerInicialPT.Value=textoAngulos([0;0;0]);EulerFinalPT.Value=textoAngulos([0;0;.12]);
        case 'SCARA RRP'
            % Giro da garra de +/-360 graus: o professor nao fixou o curso e
            % SCARAs industriais costumam girar a garra mais de meia volta.
            % So muda quais trajetorias cabem; q4 e q4+360 sao a mesma pose.
            QP0.Value=textoAngulos(0);QPmin.Value=textoAngulos(-2*pi);QPmax.Value=textoAngulos(2*pi);
            % Pulso axial compacto: preserva uma trajetoria padrao que
            % ainda respeita o raio interno inacessivel do SCARA.
            EixosPulso.Items={'Z (axial)'};EixosPulso.Value='Z (axial)';
            EulerInicialPT.Value=textoAngulos([0;0;0]);EulerFinalPT.Value=textoAngulos([0;0;.12]);
        case 'Cilindrico RPP'
            QP0.Value=textoAngulos([0;0;0]);QPmin.Value=textoAngulos([-pi;-pi;-2*pi]);QPmax.Value=textoAngulos([pi;pi;2*pi]);
            EixosPulso.Items={'X-Y-X (padrao)','Z-Y-X','Z-Y-Z'};EixosPulso.Value='X-Y-X (padrao)';
            % Ferramenta para baixo: fica longe de q5=0, a singularidade do
            % pulso X-Y-X (ferramenta ao longo do braco).
            EulerInicialPT.Value=textoAngulos([0;pi/2;0]);EulerFinalPT.Value=textoAngulos([.05;pi/2-.04;.08]);
        case 'Esferico RRP'
            QP0.Value=textoAngulos([0;0;0]);QPmin.Value=textoAngulos([-pi;-pi;-2*pi]);QPmax.Value=textoAngulos([pi;pi;2*pi]);
            EixosPulso.Items={'X-Y-X (padrao)','Z-Y-X','Z-Y-Z'};EixosPulso.Value='X-Y-X (padrao)';
            % Ferramenta para baixo: fica longe de q5=0, a singularidade do
            % pulso X-Y-X (ferramenta ao longo do braco).
            EulerInicialPT.Value=textoAngulos([0;pi/2;0]);EulerFinalPT.Value=textoAngulos([.05;pi/2-.04;.08]);
        otherwise
            % Pulso esférico XYX do antropomórfico, com faixa completa
            % para que a trajetória padrão seja executável. A extensao de 14 cm
            % evita o vazio interno do braco no caminho padrao; 20 cm nao evitava.
            QP0.Value=textoAngulos([0;0;0]);QPmin.Value=textoAngulos([-pi;-pi;-2*pi]);QPmax.Value=textoAngulos([pi;pi;2*pi]);
            LPulso.Value=.06;LEfetuador.Value=.08;
            EixosPulso.Items={'X-Y-X (antropomorfico)'};EixosPulso.Value='X-Y-X (antropomorfico)';
            EulerInicialPT.Value=textoAngulos([0;0;0]);EulerFinalPT.Value=textoAngulos([.05;-.04;.08]);
    end
    if ~strcmp(char(tipo),'Antropomorfico RRR')
        ref=referencias_bancada(tipo);LPulso.Value=ref.lPulso;LEfetuador.Value=ref.lEfetuador;
    end
end
function mudarOrientacaoFerramenta(src,~)
    montagem='X';
    if strcmp(OrientacaoFerramenta.Value,'contato_indexado'),montagem='PPP';end
    camposSuperficie.usarExemplos(montagem);
    manual=strcmp(OrientacaoFerramenta.Value,'manual');
    EulerInicialPT.Enable=manual;EulerFinalPT.Enable=manual;
    if ~isempty(src),ajustarRetaPadrao();end
end
function mudarModoGL(src,~)
    comPulso=strcmp(ModoGL.Value,'Com pulso (4/6 GL)');
    % PPP e SCARA com pulso so giram a ferramenta em Z. So o PPP recebe a
    % montagem fixa inclinada Rx(beta); no SCARA, como no livro (Fig. 1.5 e
    % Ex. 2.31), a garra fica sempre vertical e so gira em torno de z.
    axialZ=comPulso && ismember(TipoRobo.Value,{'Cartesiano PPP','SCARA RRP'});
    indexavel=comPulso && strcmp(TipoRobo.Value,'Cartesiano PPP');
    rotuloContato=sprintf('Contato %s: montagem fixa do exemplo',siglaPulsoZ(TipoRobo.Value));
    tinhaMontagem=ismember('contato_indexado',OrientacaoFerramenta.ItemsData);
    if indexavel~=tinhaMontagem || (indexavel && ~strcmp(OrientacaoFerramenta.Items{end},rotuloContato))
        rotulos={'Manual: Euler inicial/final','Superficie: normal + tangente'};
        ids={'manual','superficie'};valor=OrientacaoFerramenta.Value;
        if indexavel
            rotulos{end+1}=rotuloContato;ids{end+1}='contato_indexado';
            if ~tinhaMontagem,valor='contato_indexado';end
        elseif strcmp(valor,'contato_indexado')
            valor='superficie';
        end
        OrientacaoFerramenta.ItemsData={};OrientacaoFerramenta.Items=rotulos;
        OrientacaoFerramenta.ItemsData=ids;OrientacaoFerramenta.Value=valor;
        mudarOrientacaoFerramenta([],[]);
    end
    if axialZ && strcmp(TipoRobo.Value,'SCARA RRP')
        bCaminhoAfastado.Text='Exemplo SCARA no plano horizontal';
        bCaminhoAfastado.Tooltip='Plano horizontal a 10 cm, garra vertical para baixo; q4 gira a garra em torno de z para seguir a tangente.';
    elseif axialZ
        bCaminhoAfastado.Text='Exemplo cartesiano no plano';
        bCaminhoAfastado.Tooltip='Carrega a diagonal no plano vertical com a ferramenta indexada a 45 graus.';
    elseif ismember(TipoRobo.Value,{'Cartesiano PPP','SCARA RRP'})
        bCaminhoAfastado.Text='Exemplo de reta vertical';
        bCaminhoAfastado.Tooltip='Carrega a reta vertical de 10 cm.';
    end
    ajustarRetaPadrao();
    controlesPulso={lblQP0,QP0,lblQPmin,QPmin,lblQPmax,QPmax};
    for iPulso=1:numel(controlesPulso),controlesPulso{iPulso}.Visible=comPulso;end
    if comPulso
        zg.RowHeight{3}=22;zg.RowHeight{4}=22;zg.RowHeight{5}=22;
    else
        zg.RowHeight{3}=1;zg.RowHeight{4}=1;zg.RowHeight{5}=1;
    end
    if comPulso
        pIn.Title=['Entradas - ' TipoRobo.Value ' com pulso'];
    else
        pIn.Title=['Entradas - ' TipoRobo.Value];
    end
    if strcmp(TipoRobo.Value,'Antropomorfico RRR')
        Ombro.Enable='on';Cotovelo.Enable='on';
    else
        Ombro.Enable='off';Cotovelo.Enable='off';
    end
    Ombro.Tooltip='Automatico preserva proximidade; direito/esquerdo impoe o ramo no RRR 3 ou 6 GL. Ramos inviaveis sao reprovados.';
    Cotovelo.Tooltip=Ombro.Tooltip;
    usarGeometriaPulso=comPulso;
    lblLPulso.Visible=usarGeometriaPulso;LPulso.Visible=usarGeometriaPulso;
    lblLEfetuador.Visible=usarGeometriaPulso;LEfetuador.Visible=usarGeometriaPulso;
    lblEixosPulso.Visible=usarGeometriaPulso;EixosPulso.Visible=usarGeometriaPulso;
    lblPadraoPulso.Visible=usarGeometriaPulso;bPadraoPulso.Visible=usarGeometriaPulso;
    % Sem pulso o braco controla so a posicao: o bloco 3 (orientacao) some.
    controlesOrientacaoPT={tituloOrientacao,lblOrientacaoFerramenta,OrientacaoFerramenta,lblEulerInicialPT,EulerInicialPT,lblEulerFinalPT,EulerFinalPT};
    for iOrientacao=1:numel(controlesOrientacaoPT),controlesOrientacaoPT{iOrientacao}.Visible=usarGeometriaPulso;end
    for iLinhaO=linhaPlano.Orientacao
        if usarGeometriaPulso,zp.RowHeight{iLinhaO}=22;else,zp.RowHeight{iLinhaO}=1;end
    end
    if usarGeometriaPulso
        zg.RowHeight{17}=22;zg.RowHeight{18}=22;zg.RowHeight{19}=22;zg.RowHeight{20}=22;
    else
        zg.RowHeight{17}=1;zg.RowHeight{18}=1;zg.RowHeight{19}=1;zg.RowHeight{20}=1;
    end
    if ~isempty(src)
        atual=lerCfg();atualizarEquacoes(atual);atualizarResumo(atual,false);
    end
end
function ajustarRetaPadrao()
    % So adapta os pares de demonstracao no suporte padrao. O plano pode
    % estar inativo e conter texto incompleto quando a superficie esta aberta.
    if ~strcmp(Caminho.Value,'reta') || ~startsWith(ModoPlano.Value,'Vetores') || ...
            ~isequal(v(NF.Value,false),[0;1;0]) || ~isequal(v(XF.Value,false),[1;0;0]) || ...
            ~isequal(v(OF.Value,false),[0;0;.30]),return,end
    inicio=v(Pi.Value,false);fim=v(Pf.Value,false);
    geral=isequal(inicio,[.35;-.05;0]) && isequal(fim,[.15;.20;0]);
    axial=isequal(inicio,[.23;.12;0]) && isequal(fim,[.23;.02;0]);
    indexada=isequal(inicio,[.23;.12;0]) && isequal(fim,[.13;.02;0]);
    comPulso=strcmp(ModoGL.Value,'Com pulso (4/6 GL)');
    if strcmp(OrientacaoFerramenta.Value,'contato_indexado') && (geral || axial)
        Pi.Value='[0.23 0.12 0]';Pf.Value='[0.13 0.02 0]';
    elseif comPulso && strcmp(OrientacaoFerramenta.Value,'superficie') && (geral || indexada) && ...
            ismember(TipoRobo.Value,{'Cartesiano PPP','Esferico RRP'})
        Pi.Value='[0.23 0.12 0]';Pf.Value='[0.23 0.02 0]';
    elseif indexada && ~(comPulso && strcmp(TipoRobo.Value,'Cartesiano PPP'))
        Pi.Value='[0.35 -0.05 0]';Pf.Value='[0.15 0.20 0]';
    end
end
function mudarModoPlano(~,~)
    % Os dois modos sao mutuamente exclusivos: somente os campos que
    % efetivamente entram no calculo ficam visiveis.
    usarEuler=strcmp(ModoPlano.Value,'Angulos: Euler ZYX (novo)');
    usarPontos=strcmp(ModoPlano.Value,'Tres pontos: P1, P2, P3');
    lblOF.Visible=~usarPontos;OF.Visible=~usarPontos;
    lblEulerPlano.Visible=usarEuler;EulerPlano.Visible=usarEuler;
    lblNormalPlano.Visible=~usarEuler && ~usarPontos;NF.Visible=~usarEuler && ~usarPontos;
    lblXPlano.Visible=~usarEuler && ~usarPontos;XF.Visible=~usarEuler && ~usarPontos;
    lblP1.Visible=usarPontos;P1.Visible=usarPontos;lblP2.Visible=usarPontos;P2.Visible=usarPontos;lblP3.Visible=usarPontos;P3.Visible=usarPontos;
    lnP=linhaPlano;
    if usarPontos
        zp.RowHeight{lnP.OF}=1;zp.RowHeight{lnP.P1}=26;zp.RowHeight{lnP.P2}=26;zp.RowHeight{lnP.P3}=26;
    else
        zp.RowHeight{lnP.OF}=26;zp.RowHeight{lnP.P1}=1;zp.RowHeight{lnP.P2}=1;zp.RowHeight{lnP.P3}=1;
    end
    if usarEuler
        zp.RowHeight{lnP.Euler}=26;zp.RowHeight{lnP.NF}=1;zp.RowHeight{lnP.XF}=1;
    elseif usarPontos
        zp.RowHeight{lnP.Euler}=1;zp.RowHeight{lnP.NF}=1;zp.RowHeight{lnP.XF}=1;
    else
        zp.RowHeight{lnP.Euler}=1;zp.RowHeight{lnP.NF}=26;zp.RowHeight{lnP.XF}=26;
    end
end
function atualizarEquacoes(cfgEq)
    if inicializando,return,end
    if startsWith(char(cfgEq.caminho),'superficie_')
        m=modelo_simbolico_cadeia_aberta(cfgEq.tipo);
        PaineisRobotica.painel_documentacao(txtE,[descricaoSuperficie(cfgEq);m.explicacaoDH]);return
    end
    % Mostra as equacoes COM OS VALORES ATUAIS, nao apenas a forma geral.
    % Todos os dados do plano sao informados em {0}; em seguida a reta e
    % convertida para a celula de producao {W}, exatamente como no planejamento.
    n0=cfgEq.plano.normal(:);n0=n0/norm(n0);
    xF=cfgEq.plano.x(:)-n0*(n0.'*cfgEq.plano.x(:));xF=xF/norm(xF);
    yF=cross(n0,xF);yF=yF/norm(yF);xF=cross(yF,n0);
    R0F=[xF yF n0];o0F=cfgEq.plano.origem(:);dPlano=n0.'*o0F;
    piF=cfgEq.piF(:);pfF=cfgEq.pfF(:);cF=cfgEq.cF(:);
    [pInicio,tF]=extremoCaminho(cfgEq,0);
    [pFim,tFimF]=extremoCaminho(cfgEq,1);

    pi0=o0F+R0F*pInicio;pf0=o0F+R0F*pFim;
    RW0=rotW(cfgEq.mundo.eulerBaseZYX);piW=cfgEq.mundo.origemBase(:)+RW0*pi0;pfW=cfgEq.mundo.origemBase(:)+RW0*pf0;
    tW=RW0*R0F*tF;tFimW=RW0*R0F*tFimF;
    fv=@(a)sprintf('[%s]^T',strtrim(sprintf('% .4f  ',a(:))));
    if isfield(cfgEq.plano,'pontos') && ~isempty(cfgEq.plano.pontos)
        pp=cfgEq.plano.pontos;
        definicaoPlano=sprintf('Tres pontos informados: P1=%s; P2=%s; P3=%s. O_0F=P1; n_0=(P2-P1)x(P3-P1).',fv(pp(:,1)),fv(pp(:,2)),fv(pp(:,3)));
    else
        definicaoPlano='O plano foi informado diretamente pela origem, normal e direcao x_F (ou calculado a partir de Euler).';
    end
    [descricaoJuntas,eqCadeia,unidadesQ]=dadosModeloCadeia(cfgEq.tipo);modeloSimbolico=modelo_simbolico_cadeia_aberta(cfgEq.tipo);
    if strcmp(cfgEq.modoGL,'Com pulso (4/6 GL)')
        eqPulso=sprintf('Pulso fisico: sequencia %s; d=[l_p+l_e  0  0]^T+e. T_PT=T01*T12*T23*R_%s(q_p)*T_x(l_p)*T_x(l_e)*T(e).',cfgEq.sequenciaPulso,cfgEq.sequenciaPulso);
        if strcmp(cfgEq.orientacaoFerramenta,'contato_indexado')
            [~,beta]=Trajetorias.montagemTCP(cfgEq.caminho);
            eqPulso=[eqPulso sprintf(' Indexacao final: multiplicar T_PT por Rx(%.0f graus).',rad2deg(beta))];
        end
    else
        eqPulso='Sem pulso: T_PT=T01*T12*T23*T(e).';
    end
    linhasEquacoes={...
        'PLANO {F} (valores atuais)',...
        'O plano e definido pela origem O_0F e pelo vetor normal n_0.',...
        sprintf('Modo de orientacao: %s; Euler ZYX informado=%s rad.',char(cfgEq.plano.modoOrientacao),fv(cfgEq.plano.eulerZYX(:))),...
        definicaoPlano,...
        sprintf('O_0F = %s m;  n_0 = %s.',fv(o0F),fv(n0)),...
        sprintf('Equacao cartesiana em {0}: % .4f*x_0 + % .4f*y_0 + % .4f*z_0 = % .4f.',n0(1),n0(2),n0(3),dPlano),...
        'Todo ponto p_0 que satisfaz essa equacao pertence ao plano.',...
        'Forma vetorial equivalente: n_0^T*(p_0 - O_0F) = 0.',...
        'Exemplo: se n_0=[0 1 0]^T, o plano e paralelo a XZ e sua equacao e y_0=O_0F(2).',...
        'Nesse caso, mudar O_0F em x ou z apenas move a origem {F} dentro do mesmo plano; mudar O_0F em y desloca o plano.',...
        '',...
        'CAMINHO PERTENCENTE AO PLANO',...
        sprintf('Caminho geometrico=%s; Pi_F=%s; Pf_F=%s; C_F=%s m.',nomeCaminho(cfgEq.caminho),fv(piF),fv(pfF),fv(cF)),...
        'O caminho e calculado em {F}, sempre com z_F=0, e depois transformado para {0} e {W}.',...
        sprintf('Tangente inicial: t_F=%s; t_W=%s.',fv(tF),fv(tW)),...
        sprintf('Tangente final: t_F=%s; t_W=%s.',fv(tFimF),fv(tFimW)),...
        'A tangente t indica a direcao seguida pelo ponto terminal; como z_F=0, ela e perpendicular a normal do plano.',...
        sprintf('Inicio em {0}=%s; fim em {0}=%s m.',fv(pi0),fv(pf0)),...
        sprintf('Inicio em W=%s; fim em W=%s m.',fv(piW),fv(pfW)),...
        '',...
        '## REFERENCIAIS E TRANSFORMACOES',...
        'Base: z_F=n/||n||; x_F=projecao de x no plano; y_F=z_F x x_F.',...
        'Robo: {W} -> {0} -> {1} -> {2} -> {3} -> TCP. Planejamento: {W} -> {0} -> {F}; o plano nao e um elo do robo.',...
        sprintf('Manipulador selecionado: %s (%s).',char(cfgEq.tipo),descricaoJuntas),...
        eqCadeia,...
        'MODELO SIMBOLICO NOMINAL (SEM EXCENTRICIDADES)',...
        modeloSimbolico.transformacoes,...
        modeloSimbolico.posicao,...
        modeloSimbolico.jacobiano,...
        modeloSimbolico.determinante,...
        modeloSimbolico.aviso,...
        sprintf('Unidades de q: %s.',unidadesQ),...
        '## PULSO E PONTO TERMINAL',...
        eqPulso,...
        'Para o RRR, e1/e2/e3 tambem entram nas transformacoes locais.',...
        '## VELOCIDADES E ACELERACOES',...
        'v=JL*dq; omega=JA*dq; a=JL*ddq+JdotL*dq.',...
        'Para cada junta/elo, o app monta o Jacobiano do referencial correspondente.',...
        'Assim, v_i=JL_i*dq; a_i=JL_i*ddq+JdotL_i*dq; omega_i=JA_i*dq.',...
        '## PERFIL TEMPORAL',...
        'Perfil temporal: s controla o avanco no caminho; s_dot, s_ddot e s_jerk mostram o arranque.'};
    if strcmp(cfgEq.tipo,'Antropomorfico RRR')
        ref=referencias_bancada('Antropomorfico RRR');tabela=cell(6,1);
        for j=1:6
            tabela{j}=sprintf('J%d: a=%+.4f m | d=%.4f m | alpha=%+.5f rad',j,ref.dhA(j),ref.dhD(j),ref.dhAlpha(j));
        end
        linhasEquacoes=[linhasEquacoes(:);{'## REFERENCIA INDUSTRIAL: UR5e (COMPARACAO)';...
            'Tabela DH oficial: links de consulta no guia de apresentacao. Nao e a cadeia usada pelo nosso RRR + pulso XYX.'};...
            tabela;{sprintf('Manual UR5e v5.8: alcance %.3f m; curso +/-%.0f graus; velocidade maxima %.0f graus/s.',...
            ref.alcanceUR5e,ref.cursoUR5e*180/pi,ref.velocidadeMaxUR5e*180/pi);...
            'Esses limites nao sao transplantados para outra geometria. Massas de 1 kg continuam didaticas.';...
            'O manual alerta para velocidades articulares elevadas perto do volume cilindrico acima/abaixo da base, mesmo com TCP lento.'}];
    end
    PaineisRobotica.painel_documentacao(txtE,[linhasEquacoes(:);modeloSimbolico.explicacaoDH]);
end
function linhas=resumoAssistencia()
    linhas={};if isempty(out) || ~isfield(out,'retemporizacao'),return,end
    r=out.retemporizacao;
    linhas={'ASSISTENCIA';sprintf('Tempo solicitado %.3f s; efetivo %.3f s; fator %.3f.',r.tempoOriginal,r.tempoNovo,r.fator);...
        sprintf('Limites amostrados de velocidade/aceleracao atendidos: %d. Valores nao certificados de fabricante.',r.limitesAtendidos);...
        'Retiming global preserva geometria e singularidades. Alternativas requerem escolha explicita.'};
    if isfield(out,'validacao'),linhas=[{'VALIDACAO GLOBAL';out.validacao.texto};linhas];end
end
function atualizarResumo(cfgR,temResultado)
    if inicializando,return,end
    if startsWith(char(cfgR.caminho),'superficie_')
        linhas=descricaoSuperficie(cfgR);
        if temResultado && ~isempty(out)

            linhas=[linhas;{'RESULTADO DA SIMULACAO';...
                sprintf('q inicial=%s; q final=%s.',mat2str(out.q(:,1).',5),mat2str(out.q(:,end).',5));...
                sprintf('Amostras reprovadas=%d; fora da celula=%d; proximas de singularidade=%d.',numel(out.indices_invalidos),numel(out.indices_fora_sala),numel(out.indices_singulares))}];
            if ~isempty(out.indices_invalidos)
                k=out.indices_invalidos(1);linhas=[linhas;{sprintf('Primeira falha em t=%.3f s: %s.',out.t(k),char(out.status(k)))}];
            end
        else
            linhas=[linhas;{'Ainda nao simulada: a superficie nao comprova alcance nem orientacao viavel.'}];
        end
        if temResultado,linhas=[linhas;resumoAssistencia()];end
    PaineisRobotica.painel_documentacao(txtResumo,linhas);return
    end
    % Uma ficha unica para conferencia em aula: valores de entrada,
    % geometria calculada e resultado da ultima simulacao.
    try
        validar_entradas_cinematicas(cfgR);
        n0=cfgR.plano.normal(:);n0=n0/norm(n0);
        xF=cfgR.plano.x(:)-n0*(n0.'*cfgR.plano.x(:));xF=xF/norm(xF);
        yF=cross(n0,xF);yF=yF/norm(yF);xF=cross(yF,n0);
        R0F=[xF yF n0];o0F=cfgR.plano.origem(:);dPlano=n0.'*o0F;
        piF=cfgR.piF(:);pfF=cfgR.pfF(:);cF=cfgR.cF(:);
        [pInicio,tF]=extremoCaminho(cfgR,0);
        [pFim,tFimF]=extremoCaminho(cfgR,1);
        pi0=o0F+R0F*pInicio;pf0=o0F+R0F*pFim;
        RW0=rotW(cfgR.mundo.eulerBaseZYX);oWF=cfgR.mundo.origemBase(:)+RW0*o0F;piW=cfgR.mundo.origemBase(:)+RW0*pi0;pfW=cfgR.mundo.origemBase(:)+RW0*pf0;
        dBasePlano=abs(n0.'*(zeros(3,1)-o0F));
        tW=RW0*R0F*tF;tFimW=RW0*R0F*tFimF;
        fv=@(a)sprintf('[%s]^T',strtrim(sprintf('% .4f  ',a(:))));
        [descricaoJuntas,eqCadeia,unidadesQ]=dadosModeloCadeia(cfgR.tipo);
        linhas={...
            'RESUMO DA SIMULACAO',...
            'Use esta guia como ficha de conferencia antes de apresentar.',...
            '',...
            sprintf('ROBO SELECIONADO: %s',char(cfgR.tipo)),...
            sprintf('Tipo de juntas: %s.',descricaoJuntas),...
            sprintf('Comprimentos: l = %s m.',fv(cfgR.l(:))),...
            descricaoFonteDimensional(cfgR),...
            sprintf('Massas dos elos: m = %s kg (centros geometricos assumidos no meio de cada elo).',fv(cfgR.m(:))),...
            sprintf('Excentricidades: e1=%s, e2=%s, e3=%s, ponto terminal e=%s m.',fv(cfgR.e1(:)),fv(cfgR.e2(:)),fv(cfgR.e3(:)),fv(cfgR.eTCP(:))),...
            sprintf('Geometria do pulso: eixos %s; l_p=%.4f m (centro ate flange); l_e=%.4f m (flange ate extremidade).',cfgR.sequenciaPulso,cfgR.lPulso,cfgR.lEfetuador),...
            sprintf('Configuracao inicial: q0 = %s (%s).',fv(cfgR.qInicial(:)),unidadesQ),...
            sprintf('Limites: qmin=%s; qmax=%s (%s).',fv(cfgR.qmin(:)),fv(cfgR.qmax(:)),unidadesQ),...
            descricaoRamoIK(cfgR),...
            '',...
            'CELULA DE PRODUCAO {W}',...
            sprintf('Origem da base {0} em W: %s m.',fv(cfgR.mundo.origemBase(:))),...
            sprintf('Orientacao da base ZYX: %s rad.',fv(cfgR.mundo.eulerBaseZYX(:))),...
            sprintf('Limites da celula: min=%s m; max=%s m.',fv(cfgR.mundo.min(:)),fv(cfgR.mundo.max(:))),...
            '',...
            'PLANO {F}',...
            sprintf('Origem O_0F=%s m; origem O_WF=%s m.',fv(o0F),fv(oWF)),...
            sprintf('Orientacao: %s; Euler ZYX informado=%s rad.',char(cfgR.plano.modoOrientacao),fv(cfgR.plano.eulerZYX(:))),...
            sprintf('Normal z_F=%s.',fv(n0)),...
            sprintf('Eixos do plano: x_F=%s; y_F=%s.',fv(xF),fv(yF)),...
            sprintf('Equacao em {0}: % .4f*x_0 + % .4f*y_0 + % .4f*z_0 = % .4f.',n0(1),n0(2),n0(3),dPlano),...
            'Equacao vetorial: n_0^T*(p_0 - O_0F) = 0.',...
            'Leitura: para n_0=[0 1 0]^T, o plano e paralelo a XZ e vale y_0=O_0F(2).',...
            'Alterar O_0F em x ou z move somente a origem {F} dentro do plano; alterar O_0F em y desloca o plano.',...
            sprintf('Distancia perpendicular da base {0} ao plano: %.4f m.',dBasePlano),...
            'Para qualquer ponto p do robo: d_plano(p)=|n_0^T*(p_0-O_0F)|.',...
            '',...
            'CAMINHO E TRAJETORIA',...
            sprintf('Caminho geometrico=%s; Pi_F=%s m; Pf_F=%s m; C_F=%s m.',nomeCaminho(cfgR.caminho),fv(piF),fv(pfF),fv(cF)),...
            'O caminho e gerado em {F}, com z_F=0, e entao transformado para a base e a celula.',...
            sprintf('Pontos na celula: Pi_W=%s m; Pf_W=%s m.',fv(piW),fv(pfW)),...
            sprintf('Tangente inicial: t_F=%s; t_W=%s.',fv(tF),fv(tW)),...
            sprintf('Tangente final: t_F=%s; t_W=%s.',fv(tFimF),fv(tFimW)),...
            'O ponto terminal segue a direcao t; como t^T*n=0, essa direcao e tangente ao plano.',...
            'Como todos os pontos do caminho possuem z_F=0, ele pertence ao plano {F}.',...
            sprintf('Perfil: %s; tempo=%.3f s; intervalos=%d (%d amostras).',char(cfgR.perfil),cfgR.tempo,round(cfgR.intervalos),round(cfgR.intervalos)+1),...
            's e o avanco normalizado; s_dot, s_ddot e jerk descrevem o arranque.',...
            sprintf('Singularidade: limiar sigma_min=%.2e. Lambda DLS=%.4f e parametro dos planejadores 3 GL, nao evidencia de aplicacao no pulso.',cfgR.limiarSingular,cfgR.lambdaDLS),...
            '',...
            'MODELO CINEMATICO',...
            sprintf('Cadeia selecionada: %s.',char(cfgR.tipo)),...
            eqCadeia,...
            'Robo: {W} -> {0} -> {1} -> {2} -> {3} -> TCP. Planejamento: {W} -> {0} -> {F}; o plano nao e um elo do robo.'};
        % A lista base foi escrita com virgulas por legibilidade; torna-a
        % uma coluna antes de acrescentar blocos de texto na validacao.
        linhas=linhas(:);
        if strcmp(cfgR.orientacaoFerramenta,'contato_indexado')
            [~,beta]=Trajetorias.montagemTCP(cfgR.caminho);
            giro='q4';if strcmp(cfgR.tipo,'SCARA RRP'),giro='q1+q2+q4';end
            linhas{end+1}=sprintf('Montagem fixa do ensaio: R_TCP=Rz(%s)*Rx(%.0f graus). X_TCP contra a normal, Z_TCP na tangente.',giro,rad2deg(beta));
        end
        if temResultado && ~isempty(out)
            if isfield(out,'indices_cruzamento_eixo') && ~isempty(out.indices_cruzamento_eixo)
                linhas=[linhas;{'ALERTA: a reta cruza o eixo da base entre amostras; existe singularidade no cruzamento mesmo que sigma_min nao zere em uma amostra.'}];
            end
            linhas=[linhas;{'';'VALIDACAO DA ULTIMA SIMULACAO'}];
            linhas=[linhas;{sprintf('q inicial calculado=%s; q final calculado=%s (%s).',fv(out.q(:,1)),fv(out.q(:,end)),unidadesQ)}];
            linhas=[linhas;{sprintf('Ponto terminal inicial em W=%s m; final em W=%s m.',fv(out.P_TCP_W(:,1)),fv(out.P_TCP_W(:,end)))}];
            if strcmp(cfgR.tipo,'Cartesiano PPP') && isfield(out,'modoPulso') && out.modoPulso
                linhas=[linhas;{'PPP com pulso: q1/q2/q3 posicionam o centro do pulso, nao o TCP. p_TCP=q(1:3)+Rz(q4)*([l_p+l_e;0;0]+eTCP), antes da transformacao para W.'}];
            end
            if isfield(out,'planejamento')
                p=out.planejamento;
                linhas=[linhas;{'PLANEJAMENTO ROBUSTO DO RRR';...
                    sprintf('Intervalos: pedidos=%d; usados=%d. Tentativas=%d. Ramo usado: %s / %s.',p.intervalosPedidos,p.intervalosUsados,numel(p.tentativas),p.ombroUsado,p.cotoveloUsado);...
                    p.situacao;...
                    sprintf('Menor sigma normalizada=%.4g; pico de velocidade=%.4g rad/s; aceleracao=%.4g rad/s^2.',min(out.sigmaMinNormalizada),p.velocidadeAngularMax,p.aceleracaoAngularMax);...
                    'A busca preserva caminho, orientacao, duracao e limites. Refinamento nao certifica limites fisicos de velocidade/aceleracao nem o movimento entre amostras.'}];
            end
            if isfield(out,'indices_recuperados')
                linhas=[linhas;{sprintf('Recuperacao conjunta braco/pulso: %d amostra(s). Respeita limites, ramo explicito e passo angular maximo.',numel(out.indices_recuperados));...
                    'Com offsets no RRR 6 GL, a IK numerica usa DLS adaptado a escala do Jacobiano e reduz o passo quando o erro nao diminui. Isso nao garante alcance nem evita toda singularidade fisica.'}];
            end
            if isfield(out,'diagnostico_alcance') && out.diagnostico_alcance.aplicavel
                alcance=out.diagnostico_alcance;
                linhas=[linhas;{sprintf('Casca nominal do braco: raio interno=%.5g m; externo=%.5g m. %d alvo(s) fora; menor margem=%.5g m.',...
                    alcance.raioInterno,alcance.raioExterno,numel(alcance.indices_fora),min(alcance.margem));...
                    'Em 6 GL o teste usa o centro do pulso, apos recuar a ferramenta orientada. Estar na casca nao garante limites articulares nem orientacao.';...
                    'Singularidade: DLS amortece a inversao, mas pode introduzir erro de seguimento. Aumentar o tempo reduz velocidades; nao remove a singularidade geometrica. Desviar exige replanejar o caminho ou a orientacao.'}];
            end
            if isfield(out,'P_frames_W')
                if isfield(out,'nomes_frames') && numel(out.nomes_frames)==5
                    nomesP=out.nomes_frames;
                else
                    nomesP={'Base {0}','Junta {1}','Junta {2}','Junta {3}','Ponto terminal (TCP)'};
                end
                linhasPosicao=cell(5,1);
                for rP=1:5
                    linhasPosicao{rP}=sprintf('%s: %s m.',nomesP{rP},fv(out.P_frames_W(:,rP,1)));
                end
                linhas=[linhas;{'Posicoes iniciais do robo em W (x, y, z):'};linhasPosicao;{'Distancia perpendicular ao plano durante a trajetoria (min -- max):'}];
                linhasDistancia=cell(5,1);
                for rP=1:5
                    dP=nan(1,size(out.P_frames_W,3));
                    for kP=1:numel(dP)
                        p0P=RW0.'*(out.P_frames_W(:,rP,kP)-cfgR.mundo.origemBase(:));
                        dP(kP)=abs(n0.'*(p0P-o0F));
                    end
                    dP=dP(isfinite(dP));
                    if isempty(dP)
                        linhasDistancia{rP}=sprintf('%s: sem valor valido.',nomesP{rP});
                    else
                        linhasDistancia{rP}=sprintf('%s: %.4f -- %.4f m.',nomesP{rP},min(dP),max(dP));
                    end
                end
                linhas=[linhas;linhasDistancia];
            end
            if isfield(out,'P_cm_W')
                linhasCM=cell(4,1);
                for rC=1:4
                    linhasCM{rC}=sprintf('%s: %s m.',out.nomes_cm{rC},fv(out.P_cm_W(:,rC,1)));
                end
                linhas=[linhas;{'Centros de massa iniciais em W (elos uniformes):'};linhasCM];
            end
            if isempty(out.indices_invalidos)
                if isfield(out,'indices_fora_sala') && ~isempty(out.indices_fora_sala)
                    linhas=[linhas;{'Trajetoria reprovada para a celula: a IK e os limites articulares foram validos, mas houve pontos fora de W.'}];
                else
                    linhas=[linhas;{'Trajetoria aprovada: IK, limites articulares e limites da celula validos em todas as amostras.'}];
                end
                if isempty(out.indices_singulares)
                    linhas=[linhas;{'Singularidade: nenhuma amostra atingiu o limiar configurado.'}];
                else
                    linhas=[linhas;{sprintf('Singularidade: %d amostra(s) abaixo do limiar; o alerta nao comprova uso de DLS.',numel(out.indices_singulares))}];
                end
                if isfield(out,'indices_fora_sala') && isempty(out.indices_fora_sala)
                    linhas=[linhas;{'Celula de producao: todos os pontos ficaram dentro dos limites.'}];
                elseif isfield(out,'indices_fora_sala')
                    linhas=[linhas;{sprintf('Celula de producao: %d amostra(s) fora dos limites.',numel(out.indices_fora_sala))}];
                end
            else
                k=out.indices_invalidos(1);
                linhas=[linhas;{sprintf('Trajetoria reprovada na amostra %d (t=%.3f s): %s.',k,out.t(k),char(out.status(k)))}];
            end
        else
            linhas=[linhas;{'';'VALIDACAO: ainda nao simulada. Clique em SIMULAR para validar IK, limites, singularidade e celula.'}];
        end
        if temResultado,linhas=[linhas;resumoAssistencia()];end
        PaineisRobotica.painel_documentacao(txtResumo,linhas);
    catch ME
        JanelasRobotica.registrar_erro_simulador(ME,'Montar Resumo');
        PaineisRobotica.painel_documentacao(txtResumo,{'RESUMO DA SIMULACAO';'';'Nao foi possivel montar o resumo com os campos atuais.';ME.message});
    end
end
function texto=descricaoFonteDimensional(cfg)
if strcmp(cfg.tipo,'Antropomorfico RRR')
    ref=referencias_bancada('Antropomorfico RRR');
    if norm(cfg.l(:)-ref.comprimentos)<1e-10
        texto=[ref.nome '. ' ref.aviso ' Fonte: ' ref.fonte];
        return
    end
end
if ~strcmp(cfg.tipo,'Antropomorfico RRR')
    ref=referencias_bancada(cfg.tipo);
    if norm(cfg.l(:)-ref.l)<1e-10 && norm(cfg.qmin(:)-ref.qmin)<1e-10 && norm(cfg.qmax(:)-ref.qmax)<1e-10
        texto=[ref.nomeFonte '. ' ref.aviso ' Fonte: ' ref.fonte];return
    end
end
texto='Dimensoes personalizadas/didaticas; ainda sem perfil de fabricante validado para esta configuracao.';
end
function descricao=descricaoRamoIK(cfg)
if ~strcmp(cfg.tipo,'Antropomorfico RRR')
    descricao='IK especifica da arquitetura selecionada; ombro/cotovelo nao se aplicam.';
elseif strcmp(cfg.modoGL,'Com pulso (4/6 GL)')
    descricao=sprintf('RRR 6 GL: ombro %s / cotovelo %s. Automatico segue a postura anterior; escolhas explicitas impoem o ramo, sem trocar silenciosamente.',cfg.ombro,cfg.cotovelo);
else
    descricao=sprintf('RRR 3 GL: ramo escolhido de ombro %s / cotovelo %s.',char(cfg.ombro),char(cfg.cotovelo));
end
end
function atualizarRotulosDoModelo()
    % Os mesmos graficos servem aos cinco robos, mas os pontos devem ser
    % nomeados conforme a cadeia selecionada, nao como se todos fossem RRR.
    if isempty(out) || ~isfield(out,'nomes_frames') || numel(out.nomes_frames)~=5
        return
    end
    nomesP=out.nomes_frames;
    nomesMoveis=nomesP(2:5);
    selVP.Items=nomesMoveis;selVP.ItemsData=2:5;selVP.Value=5;
    selAP.Items=nomesMoveis;selAP.ItemsData=2:5;selAP.Value=5;
    selVE.Items=nomesMoveis;selVE.ItemsData=2:5;selVE.Value=5;
    selAE.Items=nomesMoveis;selAE.ItemsData=2:5;selAE.Value=5;
    selPP.Items=nomesP;selPP.ItemsData=1:5;selPP.Value=5;
    if isfield(out,'nomes_cm') && numel(out.nomes_cm)==4
        selCM.Items=out.nomes_cm;selCM.ItemsData=1:4;selCM.Value=4;
    end
end
function [ta,ax]=criarAbaEixo(grupo,titulo)
    % Aba com eixo responsivo: o grid, e nao Position manual, acompanha
    % telas pequenas, DPI alto e MATLAB Online.
    ta=uitab(grupo,'Title',titulo);
    ga=uigridlayout(ta,[1 1]);
    % Margens iguais evitam grafico visualmente deslocado e deixam a area
    % de desenho maior do que a configuracao anterior.
    ga.Padding=[6 6 6 6];
    ax=uiaxes(ga);
    estilizarEixoDoApp(ax);
end
function estilizarEixoDoApp(ax)
    % Tema explicito para que os graficos mantenham contraste tanto no
    % MATLAB Desktop quanto no Online, independentemente do tema global.
    try
        ax.Color=[.055 .055 .065];ax.XColor=[.88 .88 .90];ax.YColor=[.88 .88 .90];ax.ZColor=[.88 .88 .90];
        ax.GridColor=[.60 .62 .66];ax.GridAlpha=.27;ax.MinorGridColor=[.35 .37 .40];
        ax.FontName='Arial';ax.Title.Color=[.93 .93 .95];
        ax.XLabel.Color=[.88 .88 .90];ax.YLabel.Color=[.88 .88 .90];ax.ZLabel.Color=[.88 .88 .90];
    catch
    end
end
function grupo=criarGrupoSubabas(pai)
    % Um uitabgroup criado diretamente numa uitab pode conservar uma
    % posicao pequena apos o redimensionamento. O grid o prende a toda a
    % area disponivel, evitando o grande espaco vazio acima do grafico.
    gSub=uigridlayout(pai,[1 1]);
    gSub.Padding=[0 0 0 0];
    grupo=uitabgroup(gSub);
end
function conteudo=criarConteudoRolavel(aba,altura)
    % O painel rolavel precisa conter um filho com altura fixa em pixels.
    % Apenas marcar Scrollable='on' em um painel que contem um grid faz o
    % grid ser redimensionado para caber, sem criar area para rolar.
    wrap=uigridlayout(aba,[1 1]);
    wrap.Padding=[0 0 0 0];
    rolagem=uipanel(wrap,'BorderType','none');
    try
        rolagem.Scrollable='on';
        rolagem.AutoResizeChildren='off';
    catch
    end
    conteudo=uipanel(rolagem,'BorderType','none','Units','pixels', ...
        'Position',[1 1 340 altura]);
end
function desenharGraficos()
    if strcmp(unidadeAngular,'graus')
        unAng='graus';unDQAng='graus/s';unDDQAng='graus/s^2';
    else
        unAng='rad';unDQAng='rad/s';unDDQAng='rad/s^2';
    end
    qEx=dadosJuntasExibicao(out.q);dqEx=dadosJuntasExibicao(out.dq);ddqEx=dadosJuntasExibicao(out.ddq);
    % Titulo em duas linhas: o que e o grafico e de onde vem a conta.
    % A legenda traz o tipo e a unidade de cada junta (R em angulo, P em m).
    tituloQ={['Posicao das juntas q(t) - ' out.cfg.tipo],'Cinematica inversa resolvida em cada amostra do percurso'};
    tituloDQ={'Velocidade das juntas dq/dt','Resolvida por J*dq = V desejada (DLS so perto de singularidade)'};
    tituloDDQ={'Aceleracao das juntas d2q/dt2','Resolvida por J*ddq = A desejada - dJ*dq'};
    plJuntas(A{2},out.t,qEx,tituloQ,'valor da junta (unidade na legenda)',legendaJuntas(0));
    plJuntas(A{3},out.t,dqEx,tituloDQ,'velocidade da junta (unidade na legenda)',legendaJuntas(1));
    plJuntas(A{4},out.t,ddqEx,tituloDDQ,'aceleracao da junta (unidade na legenda)',legendaJuntas(2));
    desenharPosicaoTCP();pl3(A{6},out.t,out.v_linear,{'Velocidade linear do ponto terminal (TCP)','v = J*dq, nos eixos da base do robo {0}'},'m/s',{'v_x','v_y','v_z'});pl3(A{7},out.t,dadosAngularesExibicao(out.omega),{'Velocidade angular do ponto terminal (TCP)','omega = J_omega*dq, nos eixos da base {0}. Nao e a derivada dos angulos de Euler'},unDQAng,{'\omega_x','\omega_y','\omega_z'});pl3(A{8},out.t,out.a_linear,{'Aceleracao linear do ponto terminal (TCP)','a = J*ddq + dJ*dq, nos eixos da base {0}'},'m/s^2',{'a_x','a_y','a_z'});pl3(A{9},out.t,dadosAngularesExibicao(out.alpha),{'Aceleracao angular do ponto terminal (TCP)','alpha = J_omega*ddq + dJ_omega*dq, nos eixos da base {0}'},unDDQAng,{'\alpha_x','\alpha_y','\alpha_z'});desenharEuler();
    desenharComparacaoTrajetoria();
    cla(A{12});plot(A{12},out.t,out.erro_posicao,'LineWidth',1.7);
    grid(A{12},'on');xlabel(A{12},'tempo [s]');ylabel(A{12},'erro de posicao [m]');
    title(A{12},{'Erro de posicao do TCP: |p realizada - p desejada|',sprintf('Maior erro = %.3g m (proximo de zero = trajetoria cumprida)',max(out.erro_posicao))},'Interpreter','none');
    cla(axErroOrientacao);
    plot(axErroOrientacao,out.t,dadosAngularesExibicao(out.erro_orientacao_rad),'LineWidth',1.7);
    grid(axErroOrientacao,'on');xlabel(axErroOrientacao,'tempo [s]');
    ylabel(axErroOrientacao,['diferenca angular [' unAng ']']);
    if isfield(out,'modoPulso') && out.modoPulso
        title(axErroOrientacao,{'Erro de orientacao do TCP','Angulo da rotacao que leva a orientacao realizada ate a desejada'},'Interpreter','none');
        nomeJacobiano='J completo';
    else
        title(axErroOrientacao,{'Diferenca de orientacao (so informativa)','Sem pulso (3 GL) o braco controla apenas a posicao do TCP'},'Interpreter','none');
        nomeJacobiano='JL';
    end
    condicao=out.condJ;sigma=out.sigmaMin;limiar=out.cfg.limiarSingular;indicesAlerta=out.indices_singulares;
    if isfield(out,'sigmaMinNormalizada')
        condicao=out.condJNormalizada;sigma=out.sigmaMinNormalizada;limiar=.01;
        indicesAlerta=out.indices_mal_condicionados;nomeJacobiano='J de pose com escala de comprimento';
    end
    cla(A{13});semilogy(A{13},out.t,max(condicao,1),'LineWidth',1.7);
    hold(A{13},'on');semilogy(A{13},out.t,max(sigma,eps),'LineWidth',1.7);
    yline(A{13},limiar,'r--','limiar diagnostico');
    legSing={['cond(' nomeJacobiano ')'],['sigma minimo (' nomeJacobiano ')'],'limiar diagnostico'};
    if ~isempty(indicesAlerta)
        semilogy(A{13},out.t(indicesAlerta),max(sigma(indicesAlerta),eps),'ro','MarkerFaceColor','r');
        legSing{end+1}='Amostras abaixo do limiar';
    end
    grid(A{13},'on');legend(A{13},legSing,'Location','best');
    title(A{13},{['Proximidade de singularidade - ' nomeJacobiano],'cond(J) alto ou sigma minimo baixo = perto de singularidade; pontos vermelhos abaixo do limiar'},'Interpreter','none');
    xlabel(A{13},'tempo [s]');ylabel(A{13},'cond(J) e sigma minimo (escala log)');
    desenharPerfilTemporal();mostrarPosicaoPonto([],[]);mostrarCentroMassa([],[]);mostrarVelPonto([],[]);mostrarAcelPonto([],[]);mostrarVelElo([],[]);mostrarAcelElo([],[]);
end
function nomes=legendaJuntas(ordem)
    % ordem 0: q, 1: dq, 2: ddq. Ex.: 'q1 rotativa em z [rad]', 'q3 prismatica em x [m]'.
    prefixos={'q','dq','ddq'};sufixos={'','/s','/s^2'};
    if strcmp(unidadeAngular,'graus'),unR='graus';else,unR='rad';end
    switch char(out.cfg.tipo)
        case 'Cartesiano PPP',tipos='PPP';eixos='xyz';
        case 'Cilindrico RPP',tipos='RPP';eixos='zzx';
        case 'Esferico RRP',tipos='RRP';eixos='zyx';
        case 'SCARA RRP',tipos='RRP';eixos='zzz';
        otherwise,tipos='RRR';eixos='zyy';
    end
    n=size(out.q,1);
    if n>3
        seq=repmat('Z',1,n-3);if n==6,seq='XYX';end
        if isfield(out.cfg,'sequenciaPulso'),seq=upper(regexprep(char(out.cfg.sequenciaPulso),'[^XYZ]',''));end
        if numel(seq)~=n-3,seq=repmat('?',1,n-3);end
        tipos=[tipos repmat('R',1,n-3)];eixos=[eixos lower(seq)];
    end
    nomes=cell(1,n);
    for i=1:n
        if tipos(i)=='R',nomeTipo='rotativa';un=unR;else,nomeTipo='prismatica';un='m';end
        parte='';if i>3,parte=' (pulso)';end
        nomes{i}=sprintf('%s%d%s %s em %s [%s%s]',prefixos{ordem+1},i,parte,nomeTipo,eixos(i),un,sufixos{ordem+1});
    end
end
function desenharPosicaoTCP()
    a=A{5};cla(a);hold(a,'on');cores=lines(3);
    for i=1:3
        plot(a,out.t,out.P_desejada(i,:),'--','Color',cores(i,:),'LineWidth',1.1);
        plot(a,out.t,out.P_TCP(i,:),'-','Color',cores(i,:),'LineWidth',1.8);
    end
    grid(a,'on');title(a,{'Posicao do ponto terminal (TCP): desejada (tracejada) x realizada (continua)','Coordenadas nos eixos da base do robo {0}; realizada = cinematica direta'},'Interpreter','none');xlabel(a,'tempo [s]');ylabel(a,'posicao [m]');
    legend(a,{'x desejado','x realizado','y desejado','y realizado','z desejado','z realizado'},'Location','best');
end
function desenharEuler()
    a=A{10};cla(a);hold(a,'on');cores=lines(3);
    for i=1:3
        % atan2 devolve angulos em (-pi,pi]; unwrap remove saltos de 2*pi
        % que sao so da representacao, nao do movimento.
        plot(a,out.t,dadosAngularesExibicao(desenrolarAngulo(out.euler_desejado_ZYX(i,:))),'--','Color',cores(i,:),'LineWidth',1.1);
        plot(a,out.t,dadosAngularesExibicao(desenrolarAngulo(out.euler_ZYX(i,:))),'-','Color',cores(i,:),'LineWidth',1.8);
    end
    grid(a,'on');
    if isfield(out,'modoPulso') && out.modoPulso
        title(a,{'Orientacao do TCP em angulos Z-Y-X: desejada (tracejada) x realizada (continua)','So para visualizar; o pulso pode usar outra sequencia de eixos (ex.: X-Y-X)'},'Interpreter','none');
        legendaEuler={'giro em x (roll) desejado','giro em x (roll) realizado','giro em y (pitch) desejado','giro em y (pitch) realizado','giro em z (yaw) desejado','giro em z (yaw) realizado'};
    else
        title(a,{'Orientacao do elo final em angulos Z-Y-X (so informativa)','Sem pulso (3 GL) a orientacao nao e controlada; tracejado = orientacao do plano'},'Interpreter','none');
        legendaEuler={'giro em x do plano','giro em x resultante','giro em y do plano','giro em y resultante','giro em z do plano','giro em z resultante'};
    end
    xlabel(a,'tempo [s]');ylabel(a,nomeUnidadeAngular());legend(a,legendaEuler,'Location','best');
end
function desenharComparacaoTrajetoria()
    % As duas trajetorias usam a mesma escala e incluem marcadores para
    % que uma coincidencia quase perfeita nao pareca uma curva ausente.
    a=A{11};cla(a);hold(a,'on');Pd=out.P_desejada_W;Pr=out.P_TCP_W;
    % Quando a IK reprova uma amostra, P_TCP_W ainda contem a pose fisica
    % limitada usada para calcular o erro. Ela nao deve ser ligada por uma
    % linha a uma pose valida: isso sugeriria uma trajetoria que o robo nao
    % executou. Na comparacao, NaN interrompe o trecho visual sem descartar
    % os dados numericos de erro e de validacao.
    PrVisual=Pr;
    if isfield(out,'indices_invalidos') && ~isempty(out.indices_invalidos)
        PrVisual(:,out.indices_invalidos)=nan;
    end
    % Amarelo foi escolhido para a referencia desejada: preto desaparece
    % no tema escuro usado pela interface e pela maioria das figuras.
    hDesejada=plot3(a,Pd(1,:),Pd(2,:),Pd(3,:),'--','Color',[1 .82 .08],'LineWidth',2.2);
    hReal=plot3(a,PrVisual(1,:),PrVisual(2,:),PrVisual(3,:),'m-','LineWidth',1.4);
    hPi=plot3(a,Pd(1,1),Pd(2,1),Pd(3,1),'s','Color',[1 .82 .08],'MarkerFaceColor',[1 .82 .08],'MarkerSize',7);
    hPf=plot3(a,Pd(1,end),Pd(2,end),Pd(3,end),'d','Color',[1 .82 .08],'MarkerFaceColor',[1 .82 .08],'MarkerSize',7);
    hRi=plot3(a,Pr(1,1),Pr(2,1),Pr(3,1),'mo','MarkerFaceColor','m','MarkerSize',6);
    hRf=plot3(a,Pr(1,end),Pr(2,end),Pr(3,end),'mo','MarkerFaceColor','m','MarkerSize',6);
    [erroMax,kErro]=max(out.erro_posicao);
    if erroMax>1e-9
        hDesvio=plot3(a,[Pd(1,kErro) Pr(1,kErro)],[Pd(2,kErro) Pr(2,kErro)],[Pd(3,kErro) Pr(3,kErro)],'r-','LineWidth',2);
        leg=[hDesejada hReal hPi hPf hRi hRf hDesvio];nomesLeg={'Ideal/desejada','Real (ponto terminal)','Pi desejado','Pf desejado','Inicio real','Fim real','Maior desvio'};
    else
        leg=[hDesejada hReal hPi hPf hRi hRf];nomesLeg={'Ideal/desejada','Real (ponto terminal)','Pi desejado','Pf desejado','Inicio real','Fim real'};
    end
    grid(a,'on');PaineisRobotica.enquadrar_comparacao(a,Pd,Pr);
    if isfield(out,'tarefaOriginal')
        original=avaliarCaminhoOriginal(out.tarefaOriginal);
        hOriginal=plot3(a,original(1,:),original(2,:),original(3,:),':','Color',[.65 .65 .65],'LineWidth',1.3);
        leg=[leg hOriginal];nomesLeg{end+1}='Pedido antes da proposta';
        PaineisRobotica.enquadrar_comparacao(a,[Pd original],Pr);
    end
    legend(a,leg,nomesLeg,'Location','best');xlabel(a,'x_W [m]');ylabel(a,'y_W [m]');zlabel(a,'z_W [m]');
    if erroMax<=1e-9
        if isfield(out,'modoPulso') && out.modoPulso
            title(a,'Comparacao de posicao: desvio < 1 nm; orientacao na aba Erro / pose');
        else
            title(a,'Comparacao POSICIONAL: trajetorias coincidem (orientacao nao e controlada em 3 GL)');
        end
    else
        title(a,sprintf('Comparacao: maior desvio = %.3g m (linha vermelha)',erroMax));
    end
end
function desenharPerfilTemporal()
    nomePerfil=char(out.cfg.perfil);
    pl1(axS,out.t,out.s,{['Progresso no caminho s(t) - perfil ' nomePerfil],'Fracao do percurso ja feita: 0 = inicio Pi, 1 = fim Pf'},'s [-]');
    pl1(axSD,out.t,out.sd,{['Rapidez no caminho ds/dt - perfil ' nomePerfil],'Multiplica a tangente do caminho: v = p''(s)*ds/dt'},'1/s');
    pl1(axSDD,out.t,out.sdd,{['Aceleracao no caminho d2s/dt2 - perfil ' nomePerfil],'Comeca e termina em zero nos perfis de 5a e 7a ordem'},'1/s^2');
    tituloJ={['Arranque (jerk) d3s/dt3 - perfil ' nomePerfil],'Variacao da aceleracao; picos indicam trancos'};
    if strcmpi(char(out.cfg.perfil),'reta_parabola_reta')
        tituloJ={'Arranque (jerk) do LSPB','Impulsos nas transicoes entre parabola e reta (linhas vermelhas)'};
    end
    pl1(axJerk,out.t,out.jerk,tituloJ,'1/s^3');
    if strcmpi(nomePerfil,'reta_parabola_reta')
        tb=out.cfg.tempo/4;
        for ax=[axS axSD axSDD axJerk]
            xline(ax,tb,'r--','transicao');
            xline(ax,out.cfg.tempo-tb,'r--','transicao');
        end
    end
end
function mostrarVelPonto(~,~)
    if isempty(out),return,end
    r=selVP.Value;pl3(axVP,out.t,squeeze(out.v_frames_W(:,r,:)),...
        {['Velocidade linear - ' selVP.Items{selVP.ItemsData==r}],'v = J_ponto*dq, nos eixos da sala {W}'},'m/s',{'v_x','v_y','v_z'});
end
function mostrarPosicaoPonto(~,~)
    if isempty(out),return,end
    r=selPP.Value;pl3(axPP,out.t,squeeze(out.P_frames_W(:,r,:)),...
        {['Posicao - ' selPP.Items{selPP.ItemsData==r}],'Cinematica direta, nos eixos da sala {W}'},'m',{'x_W','y_W','z_W'});
end
function mostrarCentroMassa(~,~)
    if isempty(out),return,end
    r=selCM.Value;pl3(axCM,out.t,squeeze(out.P_cm_W(:,r,:)),...
        {['Posicao - ' selCM.Items{selCM.ItemsData==r}],'Centro de massa no meio de cada elo; o total e a media ponderada pelas massas (eixos da sala {W})'},'m',{'x_W','y_W','z_W'});
end
function mostrarAcelPonto(~,~)
    if isempty(out),return,end
    r=selAP.Value;pl3(axAP,out.t,squeeze(out.a_frames_W(:,r,:)),...
        {['Aceleracao linear - ' selAP.Items{selAP.ItemsData==r}],'a = J_ponto*ddq + dJ_ponto*dq, nos eixos da sala {W}'},'m/s^2',{'a_x','a_y','a_z'});
end
function mostrarVelElo(~,~)
    if isempty(out),return,end
    r=selVE.Value;pl3(axVE,out.t,dadosAngularesExibicao(squeeze(out.omega_frames_W(:,r,:))),...
        {['Velocidade angular - ' selVE.Items{selVE.ItemsData==r}],'Soma dos eixos das juntas rotativas anteriores vezes dq (eixos da sala {W})'},[nomeUnidadeAngular() '/s'],{'\omega_x','\omega_y','\omega_z'});
end
function mostrarAcelElo(~,~)
    if isempty(out),return,end
    r=selAE.Value;pl3(axAE,out.t,dadosAngularesExibicao(squeeze(out.alpha_frames_W(:,r,:))),...
        {['Aceleracao angular - ' selAE.Items{selAE.ItemsData==r}],'Derivada da velocidade angular do elo (eixos da sala {W})'},[nomeUnidadeAngular() '/s^2'],{'\alpha_x','\alpha_y','\alpha_z'});
end
function iniciarAnimacao(iniciarTimer)
    if ~janelaDisponivel(),return,end
    if nargin<1,iniciarTimer=true;end
    animacaoId=animacaoId+1;token=animacaoId;
    estado=[];
    % cla nao remove objetos com HandleVisibility='off'. Como as triades
    % usam essa propriedade para nao poluir a legenda, apagamos primeiro
    % todos os filhos (inclusive ocultos) antes de uma nova simulacao.
    a=A{1};limparEixoAnimacao(a);hold(a,'on');grid(a,'on');axis(a,'equal');view(a,[-42 25]);xlabel(a,'x_w [m]');ylabel(a,'y_w [m]');zlabel(a,'z_w [m]');
    if strcmp(out.cfg.tipo,'SCARA RRP'),view(a,[-42 52]);end
    desenharCaixaSala(a,out.cfg.mundo.min,out.cfg.mundo.max);
    if startsWith(char(out.cfg.caminho),'superficie_')
        [~,~,~,~,malha]=caminho_superficie(out.cfg.caminho,out.cfg.superficie,0);
        planoW=out.TWF(1:3,1:3)*[malha.X(:).';malha.Y(:).';malha.Z(:).']+out.TWF(1:3,4);
        tam=size(malha.X);
        hPlano=surf(a,reshape(planoW(1,:),tam),reshape(planoW(2,:),tam),reshape(planoW(3,:),tam),...
            'FaceColor',[.15 .55 .85],'FaceAlpha',.22,'EdgeColor',[.45 .70 .90],'EdgeAlpha',.08,...
            'FaceLighting','gouraud','AmbientStrength',.55,'DisplayName','Superficie de tarefa');
        hPlano.Tag='SuperficieTarefa3D';
    else
        [planoW,hPlano]=desenharPlano(a,out.TWF,out.pF,out.cfg.mundo.min,out.cfg.mundo.max);
    end
    % As linhas ficam 3 mm acima da superficie (so no desenho) para nao
    % sumirem dentro da malha semitransparente; os calculos nao mudam.
    PdVisual=afastarDaSuperficie(out,out.P_desejada_W);
    hIdeal=plot3(a,PdVisual(1,:),PdVisual(2,:),PdVisual(3,:),'--','Color',[1 .82 .08],'LineWidth',2.8,'DisplayName','Caminho desejado em {W}');
    hReal=plot3(a,nan,nan,nan,'m','LineWidth',3.2,'DisplayName','Ponto terminal real');
    % Inicio e fim do percurso pedido: o sentido do movimento fica legivel
    % mesmo com a animacao pausada ou depois de terminada.
    hExtremos=desenharExtremosPercurso(a,PdVisual);
    % Uma unica linha por elo evita o contorno duplicado que parecia
    % serrilhado em telas de DPI alto e no MATLAB Online.
    hGuias=eloSolido(a,[.60 .67 .74],'Guias prismaticas');
    % No cartesiano os trilhos do portico sao grandes perto do percurso:
    % ficam semitransparentes para nao competir com braco, ferramenta e
    % trajetoria. So aparencia; a geometria e as contas nao mudam.
    if strcmp(out.cfg.tipo,'Cartesiano PPP'),hGuias.FaceAlpha=.35;end
    a.SortMethod='depth';
    hSuporte=eloSolido(a,[.44 .49 .57],'Coluna');
    hDistal=eloSolido(a,[.16 .70 .82],'Elo distal');
    hMancais=eloSolido(a,[.90 .52 .18],'Articulacoes R');
    hBlocos=eloSolido(a,[.50 .71 .76],'Cursores P');
    hRob=eloSolido(a,[.12 .44 .84],'Braco');
    light('Parent',a,'Position',[.5 -1 1],'Style','infinite');
    hBase=plot3(a,nan,nan,nan,'s','Color',[.68 .75 .88],'MarkerFaceColor',[.16 .22 .34],...
        'MarkerSize',10,'LineStyle','none','DisplayName','Base');
    tiposJuntas=tiposJuntasDoModelo(out.cfg.tipo);
    hRot=plot3(a,nan,nan,nan,'o','Color',[1 .56 .08],'MarkerFaceColor',[1 .56 .08],...
        'MarkerSize',6,'LineStyle','none','DisplayName','Junta rotativa (R)');
    hPris=plot3(a,nan,nan,nan,'s','Color',[.12 .82 .90],'MarkerFaceColor',[.12 .82 .90],...
        'MarkerSize',6,'LineStyle','none','DisplayName','Junta prismatica (P)');
    hTcp=plot3(a,nan,nan,nan,'ro','Tag','TcpAnimado','MarkerFaceColor','r','DisplayName','Ponto terminal (TCP)');
    temGeometriaPulso=isfield(out,'modoPulso') && out.modoPulso;
    if temGeometriaPulso
        hPulso=plot3(a,nan,nan,nan,'-','Color',[.98 .55 .08],'LineWidth',3.0,'MarkerFaceColor',[1 .72 .20],'DisplayName','Pulso e extensao final');
        hFlange=plot3(a,nan,nan,nan,'d','Color',[1 .80 .15],'MarkerFaceColor',[1 .80 .15],...
            'MarkerSize',5,'LineStyle','none','DisplayName','Flange do pulso');
    else
        hPulso=gobjects(0);hFlange=gobjects(0);
    end
    % Mundo/base e plano ficam compactos: as cores da legenda identificam
    % x/y/z, sem despejar muitos textos no centro da animacao.
    % O referencial inercial mostrado e apenas {0}; W e o sistema da sala
    % usado nos calculos e nos rotulos dos eixos, sem uma triade duplicada.

    % A visibilidade dos referenciais e escolhida no seletor acima dos graficos.
    numJuntas=size(out.q,1);
    nomesJuntas=rotulosJuntas(out.cfg.tipo);
    if temGeometriaPulso
        seq=regexprep(out.cfg.sequenciaPulso,'[^XYZ]','');
        for j=4:numJuntas,nomesJuntas{j}=sprintf('q%d R_%s (pulso)',j,seq(j-3));end
    end
    nomesJuntas=strrep(nomesJuntas,'P_r','P_x (radial)');
    itens=cellfun(@(n)['Junta: ' n],nomesJuntas,'UniformOutput',false);
    ids=arrayfun(@(j)sprintf('fisica%d',j),1:numJuntas,'UniformOutput',false);
    valor=selReferenciais.Value;
    selReferenciais.ItemsData={};selReferenciais.Items=[opcoesRef itens];
    selReferenciais.ItemsData=[valoresRef ids];
    if ismember(valor,selReferenciais.ItemsData),selReferenciais.Value=valor;else,selReferenciais.Value='tcp';end
    refsJuntas=criarReferenciaisJuntas3D(a,numJuntas+3);
    visibilidadeReferenciais(refsJuntas,selReferenciais.Value,isfield(out,'R_desejada'));
    % Proxies da legenda preservam a explicacao tambem ao exportar o eixo.
    lx=plot3(a,nan,nan,nan,'->','Color',[1 .30 .30],'LineWidth',1.4);
    ly=plot3(a,nan,nan,nan,'->','Color',[.25 .90 .35],'LineWidth',1.4);
    lz=plot3(a,nan,nan,nan,'->','Color',[.35 .55 1],'LineWidth',1.4);
    legCena=legend(a,[hIdeal hReal hRob hTcp lx ly lz],...
        {'Pedido','Realizado','Braco','TCP','→ X local','→ Y local','→ Z local'},...
        'Location','southoutside','NumColumns',4);legCena.AutoUpdate='off';legCena.FontSize=10;
    % A camera considera TCP, reta E TODAS as juntas em cada amostra. Isso
    % impede que um elo saia da tela mesmo quando a ponta estiver no plano.
    curso=[min([out.q(1:3,:) zeros(3,1)],[],2)-.02,max([out.q(1:3,:) zeros(3,1)],[],2)+.02];
    if strcmp(out.cfg.tipo,'Cartesiano PPP')
        % O trilho se estende pelo curso de montagem inclusive quando q=0.
        curso=[out.cfg.qmin(1:3) out.cfg.qmax(1:3)];
    end
    extremos=zeros(3,2*numel(out.t));
    for kk=1:numel(out.t)
        T1k=out.TW0*out.T01(:,:,kk);T2k=T1k*out.T12(:,:,kk);T3k=out.TW0*out.T03(:,:,kk);
        c=PaineisRobotica.geometria_braco(out.cfg.tipo,out.cfg.l,out.TW0,T1k,T2k,T3k,curso);
        pontos=[c.braco c.distal c.suporte c.guias c.juntas T2k(1:3,4)];
        pontos=pontos(:,all(isfinite(pontos),1));
        extremos(:,2*kk-1:2*kk)=[min(pontos,[],2) max(pontos,[],2)];
    end
    vis=[out.P_desejada_W,out.P_TCP_W,out.TW0(1:3,4),extremos];
    if isfield(out,'P_flange_W'),vis=[vis out.P_flange_W];end
    lo=min(vis,[],2);hi=max(vis,[],2);d=max(hi-lo);if d<.25,d=.25;end;centro=(lo+hi)/2;lim=[centro-.65*d,centro+.65*d];
    xlim(a,lim(1,:));ylim(a,lim(2,:));zlim(a,lim(3,:));a.UserData=lim;
    bZoomTraj.Text='Zoom na trajetoria';
    raioElo=min(.018,max(.004,.018*d));
    % O cartesiano se apoia nos trilhos do portico; o disco so vale para
    % os bracos montados sobre uma coluna.
    hPedestal=gobjects(0);
    if ~strcmp(out.cfg.tipo,'Cartesiano PPP'),hPedestal=desenharPedestal(a,out.TW0,raioElo);end
    hPoses=desenharPosesExtremas(a,out,curso,raioElo);
    escalaPercurso=.8*min(.07,max(.02,.12*max(lim(:,2)-lim(:,1))));
    hPercurso=desenharReferencialPercurso(a,out,escalaPercurso);
    b=A{14};limparEixoAnimacao(b);hold(b,'on');grid(b,'on');axis(b,'equal');xlabel(b,'x_w [m]');ylabel(b,'z_w [m]');title(b,'Animacao 2D: projecao x_w-z_w');xlim(b,lim(1,:));ylim(b,lim(3,:));
    desenharSala2D(b,out.cfg.mundo.min,out.cfg.mundo.max);
    hPlano2=gobjects(0);
    if startsWith(char(out.cfg.caminho),'superficie_')
        % Linhas de parametro projetadas em XZ, mesmo quando o contorno dobra.
        X=reshape(planoW(1,:),tam);Z=reshape(planoW(3,:),tam);
        hPlano2=plot(b,X(:,1:5:end),Z(:,1:5:end),'Color',[.26 .48 .62],'HandleVisibility','off');
    else
        hPlano2=desenharPlano2D(b,planoW);
    end
    plot(b,out.P_desejada_W(1,:),out.P_desejada_W(3,:),'--','Color',[1 .82 .08],'LineWidth',1.4,'DisplayName','Caminho desejado');
    hExtremos2=desenharExtremosPercurso(b,out.P_desejada_W([1 3],:));
    hReal2=plot(b,nan,nan,'m','LineWidth',1.8,'DisplayName','Ponto terminal real');hRob2=plot(b,nan,nan,'-','Color',[.05 .35 .85],'LineWidth',3,'MarkerFaceColor',[.05 .35 .85],'DisplayName',out.cfg.tipo);hTcp2=plot(b,nan,nan,'ro','MarkerFaceColor','r','DisplayName','Ponto terminal (TCP)');

    % {F} tambem e omitido na projecao 2D para nao sobrepor {1}.
    hGuias2=plot(b,nan,nan,'-','Color',hGuias.FaceColor,'LineWidth',2,'HandleVisibility','off');
    hSuporte2=plot(b,nan,nan,'-','Color',hSuporte.FaceColor,'LineWidth',5,'HandleVisibility','off');
    hDistal2=plot(b,nan,nan,'-','Color',hDistal.FaceColor,'LineWidth',3.6,'HandleVisibility','off');
    hFinal2=plot(b,nan,nan,'-','Color',[.98 .55 .08],'LineWidth',3,'HandleVisibility','off');
    refsJuntas2D=criarReferenciaisJuntas2D(b,numJuntas+3);
    visibilidadeReferenciais(refsJuntas2D,selReferenciais.Value,isfield(out,'R_desejada'));
    % Itens somente para a legenda: na projecao xW-zW, y e perpendicular
    % a tela, mas sua cor continua identificada para manter a convencao.
    plot(b,nan,nan,'-','Color',[1 .30 .30],'LineWidth',1.5,'DisplayName','Eixo x (vermelho)');
    plot(b,nan,nan,'-','Color',[.25 .90 .35],'LineWidth',1.5,'DisplayName','Eixo y (verde)');
    plot(b,nan,nan,'-','Color',[.35 .55 1],'LineWidth',1.5,'DisplayName','Eixo z (azul)');
    legend(b,'Location','southoutside','NumColumns',3);
    % Todos os objetos que se movem existem uma unica vez e sao atualizados
    % no TimerFcn. Isto evita rastros apos PARAR ou REINICIAR.
    estado=struct('k',1,'hReal',hReal,'hRob',hRob,'hSuporte',hSuporte,'hDistal',hDistal,'hGuias',hGuias,'hBase',hBase,...
        'hRot',hRot,'hPris',hPris,'tiposJuntas',{tiposJuntas},'hTcp',hTcp,'hPulso',hPulso,...
        'hFlange',hFlange,'temGeometriaPulso',temGeometriaPulso,...
        'hReal2',hReal2,'hRob2',hRob2,'hTcp2',hTcp2,'refsJuntas',refsJuntas,...
        'hPlano',hPlano,'hPlano2',hPlano2,'refsJuntas2D',refsJuntas2D,'tr',nan(3,numel(out.t)),'lim',lim);
    % Desenha a primeira pose antes de iniciar o timer: a tela nunca fica vazia,
    % mesmo se o computador estiver lento para disparar o primeiro callback.
    % Trilha completa calculada uma vez; NaN impede ligar trechos reprovados.
    estado.hSuporte2=hSuporte2;estado.hDistal2=hDistal2;estado.hGuias2=hGuias2;estado.hFinal2=hFinal2;
    if ~temGeometriaPulso
        estado.hExtensao=plot3(a,nan,nan,nan,'-','Color',hFinal2.Color,'LineWidth',3,'HandleVisibility','off');
    end
    estado.nomesJuntas=nomesJuntas;estado.quadro=1;
    % Margem apenas grafica em metros para identificar trilhos em repouso.
    estado.hMancais=hMancais;estado.hBlocos=hBlocos;
    estado.curso=curso;estado.raioElo=raioElo;
    estado.hExtremos=[hExtremos(:);hExtremos2(:)];estado.hPercurso=hPercurso;estado.hPoses=hPoses;estado.hPedestal=hPedestal;
    estado.tr=afastarDaSuperficie(out,out.P_TCP_W);estado.tr(:,out.indices_invalidos)=nan;
    estado.ultimoTexto=-inf;
    mudarReferenciais([],[]);
    atualizarQuadro(1,token);
    if ~janelaDisponivel(),return,end
    estado.k=2;set([bReiniciar bReiniciarFoco],'Enable','on');
    set([bParar bPausaFoco],'Text','PAUSAR');
    if iniciarTimer
        set([bParar bPausaFoco],'Enable','on');
        iniciarTimerRestante(token);
    end
end
function iniciarTimerRestante(token)
    if ~janelaDisponivel(),return,end
    % Continua a partir de estado.k sem redesenhar a cena; e isso que faz
    % PAUSAR/CONTINUAR preservar exatamente a pose exibida.
    if isempty(out) || isempty(estado) || estado.k>numel(out.t),return,end
    sp=str2double(extractBefore(Vel.Value,'x'));
    % O relogio escolhe a pose; uma fila lenta nao precisa reproduzir
    % milhares de callbacks atrasados. Nenhuma amostra numerica e removida.
    per=max(.05,ceil((out.cfg.tempo/(numel(out.t)-1)/sp)*1000)/1000);
    estado.relogio=tic;estado.tempoRetomada=out.t(max(1,estado.k-1));estado.velocidade=sp;
    timerAnim=timer('Tag','app_cadeias_abertas_com_pulso_timer','UserData',f,'ExecutionMode','fixedRate','Period',per,'BusyMode','drop',...
        'TimerFcn',@(src,evt)tick(src,evt,token),'ErrorFcn',@erroTimer);
    start(timerAnim);
end
function tick(src,~,token)
    if ~janelaDisponivel(),return,end
    % Nunca apaga um timer dentro do proprio TimerFcn: isso provoca o erro
    % "Invalid or deleted object" em algumas versoes do MATLAB.
    if token~=animacaoId || ~isvalid(src) || isempty(timerAnim) || ~isvalid(timerAnim) || ~isequal(src,timerAnim)
        return
    end
    if parado||isempty(out)||isempty(estado)||estado.k>numel(out.t)
        stop(src);set([bParar bPausaFoco],'Enable','off');
        if isvalid(status)
            if isfield(out,'validacao') && out.validacao.bloqueiaAnimacao
                status.Value=['Inspecao concluida — ' out.validacao.texto];
            elseif isfield(out,'validacao') && strcmp(out.validacao.nivel,'alerta')
                status.Value=['Animacao concluida — ' out.validacao.texto];
            elseif isempty(out.indices_invalidos) && isfield(out,'indices_fora_sala') && ~isempty(out.indices_fora_sala)
                status.Value='Animacao concluida — TRAJETORIA REPROVADA PARA A CELULA.';
            elseif isempty(out.indices_invalidos) && isfield(out,'indices_cruzamento_eixo') && ~isempty(out.indices_cruzamento_eixo)
                status.Value='Animacao concluida com ALERTA: a reta cruza o eixo da base entre amostras (singularidade).';
            elseif isempty(out.indices_invalidos) && ~isempty(out.indices_singulares)
                status.Value='Animacao concluida — TRAJETORIA APROVADA COM ALERTA DE SINGULARIDADE.';
            elseif isempty(out.indices_invalidos)
                status.Value='Animacao concluida — TRAJETORIA APROVADA.';
            else
                primeira=out.indices_invalidos(1);
                status.Value=sprintf('Animacao concluida — TRAJETORIA REPROVADA. Primeira falha em t=%.3f s: %s. Veja Comparacao e Resumo.',out.t(primeira),char(out.status(primeira)));
            end
            manterAviso();
        end
        return
    end
    tempoAlvo=estado.tempoRetomada+toc(estado.relogio)*estado.velocidade;
    k=find(out.t<=min(tempoAlvo,out.t(end)),1,'last');
    if isempty(k) || k<estado.k,return,end
    % Mostra a primeira falha mesmo se o cliente estiver atrasado.
    if ~isempty(out.indices_invalidos)
        primeiraFalha=out.indices_invalidos(1);
        if primeiraFalha>=estado.k && primeiraFalha<=k,k=primeiraFalha;end
    end
    atualizarQuadro(k,token);estado.k=k+1;
end
function atualizarQuadro(k,token)
    if ~janelaDisponivel(),return,end
    if token~=animacaoId,return,end
    T02=out.T01(:,:,k)*out.T12(:,:,k);TW02=out.TW0*T02;TW01=out.TW0*out.T01(:,:,k);TW03=out.TW0*out.T03(:,:,k);TWtcp=out.TW0*out.TTCP(:,:,k);
    Rd=TWtcp(1:3,1:3);
    if isfield(out,'R_desejada'),Rd=out.TW0(1:3,1:3)*out.R_desejada(:,:,k);end
    TWd=[Rd out.P_desejada_W(:,k);0 0 0 1];
    escalaRef=min(.07,max(.02,.12*max(estado.lim(:,2)-estado.lim(:,1))));
    atualizarReferencialJunta3D(estado.refsJuntas(6),out.TW0,escalaRef,'Base {0}');
    atualizarReferencialJunta2D(estado.refsJuntas2D(6),out.TW0,.75*escalaRef,'Base {0}');
    atualizarReferencialJunta3D(estado.refsJuntas(4),TWtcp,escalaRef,'TCP');
    atualizarReferencialJunta3D(estado.refsJuntas(5),TWd,1.2*escalaRef,'Desejado');
    if ~isfield(out,'R_desejada'),set([estado.refsJuntas(5).hx estado.refsJuntas(5).hy estado.refsJuntas(5).hz estado.refsJuntas(5).rotulo],'Visible','off');end
    atualizarReferencialJunta2D(estado.refsJuntas2D(4),TWtcp,.75*escalaRef,'TCP');
    atualizarReferencialJunta2D(estado.refsJuntas2D(5),TWd,.9*escalaRef,'Desejado');
    if ~isfield(out,'R_desejada'),set([estado.refsJuntas2D(5).hx estado.refsJuntas2D(5).hy estado.refsJuntas2D(5).hz estado.refsJuntas2D(5).rotulo],'Visible','off');end
    % O ultimo ponto do braco e o centro do pulso. Flange e TCP sao
    % apresentados separadamente em laranja para nao parecerem elos R/P.
    cena=PaineisRobotica.geometria_braco(out.cfg.tipo,out.cfg.l,out.TW0,TW01,TW02,TW03,estado.curso);
    desenharElo(estado.hRob,estado.hRob2,cena.braco,estado.raioElo);
    desenharElo(estado.hSuporte,estado.hSuporte2,cena.suporte,1.3*estado.raioElo);
    desenharElo(estado.hDistal,estado.hDistal2,cena.distal,.78*estado.raioElo);
    fatorGuias=.65;if strcmp(out.cfg.tipo,'Cartesiano PPP'),fatorGuias=.40;end
    desenharElo(estado.hGuias,estado.hGuias2,cena.guias,fatorGuias*estado.raioElo);
    base=out.TW0(1:3,4);
    set(estado.hBase,'XData',base(1),'YData',base(2),'ZData',base(3));
    pJuntas=cena.juntas;ehR=strcmp(estado.tiposJuntas,'R');ehP=strcmp(estado.tiposJuntas,'P');
    % Pequenos mancais e cursores centrados nas juntas. A direcao vem da
    % mesma sequencia de rotacoes/translacoes da cinematica direta.
    switch char(out.cfg.tipo)
        case 'Cartesiano PPP',eixos=out.TW0(1:3,1:3);
        case 'Cilindrico RPP',eixos=[TW01(1:3,3) TW02(1:3,3) TW03(1:3,1)];
        case 'Esferico RRP',eixos=[TW01(1:3,3) TW02(1:3,2) TW03(1:3,1)];
        case 'SCARA RRP',eixos=[TW01(1:3,3) TW02(1:3,3) TW03(1:3,3)];
        otherwise,eixos=[TW01(1:3,3) TW02(1:3,2) TW03(1:3,2)];
    end
    desenharArticulacoes(estado.hMancais,pJuntas(:,ehR),eixos(:,ehR),estado.raioElo,12);
    desenharArticulacoes(estado.hBlocos,pJuntas(:,ehP),eixos(:,ehP),estado.raioElo,4);
    set(estado.hRot,'XData',pJuntas(1,ehR),'YData',pJuntas(2,ehR),'ZData',pJuntas(3,ehR));
    set(estado.hPris,'XData',pJuntas(1,ehP),'YData',pJuntas(2,ehP),'ZData',pJuntas(3,ehP));
    set(estado.hTcp,'XData',TWtcp(1,4),'YData',TWtcp(2,4),'ZData',TWtcp(3,4));
    set(estado.hReal,'XData',estado.tr(1,1:k),'YData',estado.tr(2,1:k),'ZData',estado.tr(3,1:k));
    if estado.temGeometriaPulso
        pPulso=[TW03(1:3,4),out.P_flange_W(:,k),TWtcp(1:3,4)];
        desenharSegmento(estado.hPulso,estado.hFinal2,pPulso);
        set(estado.hFlange,'XData',pPulso(1,2),'YData',pPulso(2,2),'ZData',pPulso(3,2));
    end
    if ~estado.temGeometriaPulso
        final=[TW03(1:3,4) TWtcp(1:3,4)];
        desenharSegmento(estado.hExtensao,estado.hFinal2,final);
    end
    estado.quadro=k;estado.hTcp.UserData=k;
    matrizes=cat(3,TW01,TW02,TW03);
    apresentar=strcmp(selReferenciais.Value,'apresentar');
    fisicas=apresentar || startsWith(selReferenciais.Value,'fisica');
    % Quando uma junta fica praticamente no mesmo ponto do TCP (ex.: SCARA,
    % com a ponta logo abaixo de J3), as duas triades se sobrepoem. Com o
    % TCP visivel, a triade dessa junta e recolhida e so o rotulo permanece.
    tcpVisivel=strcmp(estado.refsJuntas(4).hx.Visible,'on');
    for j=1:3
        T=matrizes(:,:,j);nome=sprintf('{%d}',j);
        if fisicas,T(1:3,4)=pJuntas(:,j);nome=estado.nomesJuntas{j};end
        if apresentar,nome=sprintf('J%d',j);end
        if strcmp(estado.refsJuntas(j).hx.Visible,'on')
            fator=1;if tcpVisivel && norm(T(1:3,4)-TWtcp(1:3,4))<1.2*escalaRef,fator=0;end
            atualizarReferencialJunta3D(estado.refsJuntas(j),T,fator*.70*escalaRef,nome);
            atualizarReferencialJunta2D(estado.refsJuntas2D(j),T,fator*.75*escalaRef,nome);
        end
    end
    if fisicas && ~apresentar && estado.temGeometriaPulso
        % Os eixos do pulso concorrem em {3}. Aplicar as rotacoes em
        % sequencia conserva a origem e orienta o triedro de cada junta.
        T=TW03;seq=regexprep(out.cfg.sequenciaPulso,'[^XYZ]','');
        for j=4:size(out.q,1)
            T(1:3,1:3)=T(1:3,1:3)*rotacaoPulsoEspaco(out.q(j,k),seq(j-3));
            pos=j+3;
            if strcmp(estado.refsJuntas(pos).hx.Visible,'on')
                atualizarReferencialJunta3D(estado.refsJuntas(pos),T,escalaRef,estado.nomesJuntas{j});
                atualizarReferencialJunta2D(estado.refsJuntas2D(pos),T,.75*escalaRef,estado.nomesJuntas{j});
            end
        end
    end
    atualizarTexto=(k==1 || k==numel(out.t) || any(out.indices_invalidos==k) || out.t(k)-estado.ultimoTexto>=.2);
    if atualizarTexto
        if isfield(out,'modoPulso') && out.modoPulso
            textoConfig=sprintf('%s com pulso %s',char(out.cfg.tipo),out.cfg.sequenciaPulso);
        elseif strcmp(out.cfg.tipo,'Antropomorfico RRR')
            textoConfig=sprintf('%s / %s',char(out.cfg.ombro),char(out.cfg.cotovelo));
        else
            textoConfig=out.cfg.tipo;
        end
        textoQ=['q = ' mat2str(out.q(:,k).',3)];
        A{1}.Title.String=sprintf('%s | t = %.2f s',textoConfig,out.t(k));
        if isvalid(status)
            if isfield(out,'indices_invalidos') && any(out.indices_invalidos==k)
                if isfield(out,'indices_descontinuos') && any(out.indices_descontinuos==k)
                    primeira=out.indices_descontinuos(1);
                    status.Value=sprintf('PRIMEIRO PASSO EXCESSIVO em t=%.3f s: %.2f graus. Refine Intervalos e confira limites/ramos. Pose mantida; refinamento so ajuda se houver continuacao valida. Avisos posteriores podem acumular o desvio.',...
                        out.t(primeira),out.passo_angular_proposto(primeira)*180/pi);
                else
                    status.Value=sprintf('AMOSTRA REPROVADA em t=%.3f s: %s. Trilha real interrompida.',out.t(k),char(out.status(k)));
                end
            elseif isfield(out,'modoPulso') && out.modoPulso
                if out.erro_posicao(k)<=1e-9
                    status.Value=sprintf('%s | TCP coincide com o desejado (dif. numerica %.3g m).',textoConfig,out.erro_posicao(k));
                else
                    status.Value=sprintf('%s | Desvio de posicao do TCP: %.3g m.',textoConfig,out.erro_posicao(k));
                end
            else
                status.Value=[textoConfig ' | ' textoQ];
            end
        end
        manterAviso();
        estado.ultimoTexto=out.t(k);
    end
    set(estado.hTcp2,'XData',TWtcp(1,4),'YData',TWtcp(3,4));
    set(estado.hReal2,'XData',estado.tr(1,1:k),'YData',estado.tr(3,1:k));
    if atualizarTexto,title(A{14},sprintf('Animacao 2D x_w-z_w - t = %.2f s',out.t(k)));end
    drawnow limitrate nocallbacks;
end
function parar(~,~)
    if isempty(out),return,end
    if parado
        if isempty(estado) || estado.k>numel(out.t)
            status.Value='A trajetória já terminou. Use REINICIAR para executá-la novamente.';
            return
        end
        parado=false;set([bParar bPausaFoco],'Text','PAUSAR');
        status.Value='Animação retomada da pose atual.';
        iniciarTimerRestante(animacaoId);
    else
        parado=true;pararTimer();set([bParar bPausaFoco],'Text','CONTINUAR');
        status.Value='Animação pausada na pose atual. Clique em CONTINUAR para retomar.';
    end
    manterAviso();
end
function reiniciar(~,~)
    pararTimer();
    if ~isempty(out)
        if isempty(estado),return,end
        parado=false;estado.k=2;estado.ultimoTexto=-inf;
        atualizarQuadro(1,animacaoId);
        set([bParar bPausaFoco],'Text','PAUSAR','Enable','on');iniciarTimerRestante(animacaoId);
        status.Value='Reiniciado: animação executando desde o início.';manterAviso();
    end
end
function pararTimer()
    % Esta funcao e chamada por botoes, nunca pelo TimerFcn.
    animacaoId=animacaoId+1;
    antigo=timerAnim;timerAnim=[];
    if isa(antigo,'timer') && isvalid(antigo)
        set(antigo,'TimerFcn',[],'ErrorFcn',[],'StopFcn',[]);
        stop(antigo);delete(antigo);
    end
end
function erroTimer(src,evt)
    if ~isequal(src,timerAnim),return,end
    if isstruct(evt) && isfield(evt,'Data') && isa(evt.Data,'MException'),JanelasRobotica.registrar_erro_simulador(evt.Data,'Animacao de cadeia aberta');end
    try
        if isvalid(src),stop(src);end
    catch
    end
    if isvalid(f) && isvalid(status),status.Value='Erro durante a reproducao. Use REINICIAR ou consulte o relatorio do MATLAB.';set([bParar bPausaFoco],'Enable','off');end
end
function limparEixoAnimacao(ax)
    % allchild, diferente de children, tambem retorna objetos ocultos.
    filhos=allchild(ax);
    if ~isempty(filhos)
        delete(filhos(isgraphics(filhos)));
    end
    cla(ax);
end
function zoomar(fator),a=A{1};x=xlim(a);y=ylim(a);z=zlim(a);xlim(a,mean(x)+(x-mean(x))*fator);ylim(a,mean(y)+(y-mean(y))*fator);zlim(a,mean(z)+(z-mean(z))*fator);end
function zoomTrajetoria(~,~)
    % Alterna entre o enquadramento do robo inteiro (A{1}.UserData) e um
    % cubo em volta do percurso pedido e realizado. Mantem a vista atual.
    if ~janelaDisponivel(),return,end
    if isempty(out) || isempty(A{1}.UserData)
        status.Value='Simule primeiro para poder aproximar a trajetoria.';return
    end
    a=A{1};
    if strcmp(bZoomTraj.Text,'Ver robo inteiro')
        lim=a.UserData;xlim(a,lim(1,:));ylim(a,lim(2,:));zlim(a,lim(3,:));
        bZoomTraj.Text='Zoom na trajetoria';
        status.Value='Camera 3D: robo inteiro.';
        return
    end
    pontosPercurso=[out.P_desejada_W out.P_TCP_W];pontosPercurso=pontosPercurso(:,all(isfinite(pontosPercurso),1));
    if isempty(pontosPercurso),status.Value='Nao ha pontos validos do percurso para aproximar.';return,end
    lo=min(pontosPercurso,[],2);hi=max(pontosPercurso,[],2);centro=(lo+hi)/2;
    % Cubo com 60% de folga em volta do percurso e lado minimo de 10 cm,
    % para a ferramenta e o inicio/fim continuarem visiveis.
    ladoCubo=max(.10,1.6*max(hi-lo));
    axis(a,'equal');
    xlim(a,centro(1)+[-.5 .5]*ladoCubo);ylim(a,centro(2)+[-.5 .5]*ladoCubo);zlim(a,centro(3)+[-.5 .5]*ladoCubo);
    bZoomTraj.Text='Ver robo inteiro';
    status.Value=sprintf('Camera 3D aproximada do percurso (cubo de %.0f cm). Clique em "Ver robo inteiro" para voltar.',100*ladoCubo);
end
function enquadrar(~,~)
    % Restaura o enquadramento calculado com TODAS as juntas e a trajetoria.
    % Alem dos limites, repoe a vista: so mexer em xlim/ylim/zlim quase nao
    % era perceptivel quando a camera tinha sido rotacionada manualmente.
    if ~janelaDisponivel(),return,end
    ajustarLayout();drawnow;
    if ~janelaDisponivel(),return,end
    if isempty(out) || isempty(A{1}.UserData)
        status.Value='Simule primeiro para calcular o enquadramento.';
        return
    end
    lim=A{1}.UserData;
    a=A{1};
    view(a,[-42 25]);
    % Mesma vista alta da abertura: os dois elos horizontais do SCARA nao
    % parecem inclinados quando apontam para a camera.
    if strcmp(out.cfg.tipo,'SCARA RRP'),view(a,[-42 52]);end
    try
        camproj(a,'perspective');
    catch
    end
    axis(a,'equal');
    xlim(a,lim(1,:));ylim(a,lim(2,:));zlim(a,lim(3,:));
    % A aba 2D usa os mesmos limites x-z, mesmo se estiver oculta.
    b=A{14};axis(b,'equal');xlim(b,lim(1,:));ylim(b,lim(3,:));
    bZoomTraj.Text='Zoom na trajetoria';
    status.Value='Enquadramento restaurado: camera, trajetoria e todas as juntas.';
    drawnow
end
function abrirAnimacao2D(~,~)
    tabs.SelectedTab=tAnalise;
    subAnalise.SelectedTab=tAnim2D;
end
function irParaAba(src,~)
    nome=src.Value;
    if strcmp(nome,'Selecionar aba...'),return,end
    switch nome
        case 'Animacao 3D',tabs.SelectedTab=tAnim;
        case 'q - juntas',tabs.SelectedTab=tJuntas;subJuntas.SelectedTab=tQ;
        case 'dq - juntas',tabs.SelectedTab=tJuntas;subJuntas.SelectedTab=tDQ;
        case 'ddq - juntas',tabs.SelectedTab=tJuntas;subJuntas.SelectedTab=tDDQ;
        case 'Posicao ponto terminal',tabs.SelectedTab=tTCP;subTCP.SelectedTab=tPTCP;
        case 'Vel. linear',tabs.SelectedTab=tTCP;subTCP.SelectedTab=tVLin;
        case 'Vel. angular',tabs.SelectedTab=tTCP;subTCP.SelectedTab=tVAng;
        case 'Acel. linear',tabs.SelectedTab=tTCP;subTCP.SelectedTab=tALin;
        case 'Acel. angular',tabs.SelectedTab=tTCP;subTCP.SelectedTab=tAAng;
        case 'Euler',tabs.SelectedTab=tTCP;subTCP.SelectedTab=tEuler;
        case 'Comparacao',tabs.SelectedTab=tAnalise;subAnalise.SelectedTab=tComparacao;
        case 'Pose',tabs.SelectedTab=tAnalise;subAnalise.SelectedTab=tPose;
        case 'Singularidade',tabs.SelectedTab=tAnalise;subAnalise.SelectedTab=tSing;
        case 'Animacao 2D',tabs.SelectedTab=tAnalise;subAnalise.SelectedTab=tAnim2D;
        case 'Perfil temporal / arranque',tabs.SelectedTab=tAnalise;subAnalise.SelectedTab=tPerfil;
        case 'Vel. por junta/ponto terminal',tabs.SelectedTab=tDetalhes;subDetalhes.SelectedTab=tVP;
        case 'Pos. por junta/ponto terminal',tabs.SelectedTab=tDetalhes;subDetalhes.SelectedTab=tPP;
        case 'Centros de massa',tabs.SelectedTab=tDetalhes;subDetalhes.SelectedTab=tCM;
        case 'Acel. por junta/ponto terminal',tabs.SelectedTab=tDetalhes;subDetalhes.SelectedTab=tAP;
        case 'Vel. angular por elo',tabs.SelectedTab=tDetalhes;subDetalhes.SelectedTab=tVE;
        case 'Acel. angular por elo',tabs.SelectedTab=tDetalhes;subDetalhes.SelectedTab=tAE;
        case 'Matrizes',tabs.SelectedTab=tInfo;subInfo.SelectedTab=tm;
        case 'Jacobianos',tabs.SelectedTab=tInfo;subInfo.SelectedTab=tj;
        case 'Equacoes',tabs.SelectedTab=tInfo;subInfo.SelectedTab=te;
        case 'Resumo da simulacao',tabs.SelectedTab=tInfo;subInfo.SelectedTab=tResumo;
        case 'Ajuda',tabs.SelectedTab=tInfo;subInfo.SelectedTab=tAjuda;
    end
    % Permite escolher a mesma aba novamente mais tarde.
    src.Value='Selecionar aba...';
end
function ajustarLayout(~,~)
    % Layout responsivo baseado no tamanho REAL da janela, em pontos MATLAB
    % (nao em pixels Windows). Assim, DPI, monitor externo e MATLAB Online
    % nao alteram a posicao dos graficos.
    if fechando || ~isgraphics(f)
        return
    end
    pJanela=f.Position;
    if numel(pJanela)~=4 || pJanela(3)<1 || pJanela(4)<1
        return
    end
    w=max(900,pJanela(3)-20);
    % Mantem a barra utilizavel, sem roubar area demais da cena 3D em
    % monitores estreitos. O conteudo vertical fica acessivel por rolagem.
    % Campos compactos permitem uma lateral um pouco menor, devolvendo
    % area util aos graficos sem tornar as entradas dificeis de usar.
    largura=max(250,min(330,round(.22*w)));
    if modoFoco,largura=0;end
    colunas={largura,'1x'};
    if ~isequal(g.ColumnWidth,colunas),g.ColumnWidth=colunas;end
end
function mudarReferenciais(src,~)
    descricoes=struct('apresentar','J1, J2 e J3 nas juntas. TCP na ponta. X vermelho, Y verde, Z azul.',...
        'tcp','TCP: origem na ponta e eixos locais da ferramenta.',...
        'base','Base {0}: referencial fixo do robo; W identifica os eixos da sala.',...
        'junta1','{1}: referencial ao fim do elo 1.',...
        'junta2','{2}: referencial ao fim do elo 2.',...
        'junta3','{3}: fim do braco / centro do pulso.',...
        'comparar','TCP continuo; desejado tracejado. Coincidencia indica poses alinhadas.',...
        'fisicas','Eixos nas juntas. Selecione uma junta para identificar o eixo ativo, inclusive no pulso.',...
        'todos','Base, elos e TCP. Para ler um frame, selecione-o individualmente.',...
        'nenhum','Referenciais ocultos. Selecione um frame para inspecionar seus eixos.');
    modo=selReferenciais.Value;
    individual=startsWith(modo,'fisica') && ~strcmp(modo,'fisicas');
    if individual
        if isempty(estado),return,end
        j=sscanf(modo,'fisica%d');
        lblReferencial.Text=[estado.nomesJuntas{j} ' | R gira, P desliza. A letra X/Y/Z indica o eixo local ativo.'];
    else
        lblReferencial.Text=[descricoes.(modo) '  R: circulo; P: quadrado.'];
    end
    if isempty(estado),return,end
    temDesejada=isfield(out,'R_desejada');
    visibilidadeReferenciais(estado.refsJuntas,selReferenciais.Value,temDesejada);
    visibilidadeReferenciais(estado.refsJuntas2D,selReferenciais.Value,temDesejada);
    if individual
        eixo=lower(regexp(estado.nomesJuntas{j},'(?<=_)[xXyYzZ]','match','once'));
        pos=j;if j>3,pos=j+3;end
        set([estado.refsJuntas(pos).(['h' eixo]) estado.refsJuntas2D(pos).(['h' eixo])],'LineWidth',2.8);
    end
    if strcmp(selReferenciais.Value,'comparar') && ~temDesejada
        lblReferencial.Text='Este modelo controla posicao; nao ha orientacao desejada independente. Mostrando TCP real.';
    end
    vis='off';if verJuntas.Value,vis='on';end
    hs=[estado.hRot estado.hPris estado.hFlange];hs=hs(isgraphics(hs));set(hs,'Visible',vis);
    vis='off';if verPlano.Value,vis='on';end
    hs=[estado.hPlano(:);estado.hPlano2(:)];
    if isfield(estado,'hExtremos'),hs=[hs;estado.hExtremos(:)];end
    hs=hs(isgraphics(hs));set(hs,'Visible',vis);
    if isfield(estado,'hPercurso')
        vis='off';if verPercurso.Value,vis='on';end
        hs=estado.hPercurso(isgraphics(estado.hPercurso));set(hs,'Visible',vis);
    end
    if isfield(estado,'hPoses')
        vis='off';if verPoses.Value,vis='on';end
        hs=estado.hPoses(isgraphics(estado.hPoses));set(hs,'Visible',vis);
    end
    if isequal(src,selReferenciais),atualizarQuadro(estado.quadro,animacaoId);end
end
function mudarVisualizacao(src,~)
    modoFoco=strcmp(src.Value,'Foco nos graficos');
    if modoFoco
        pIn.Visible='off';acoes.Visible='off';
        barraVisual.ColumnWidth={190,'1x',80,100,100};
        bSimFoco.Visible='on';bPausaFoco.Visible='on';bReiniciarFoco.Visible='on';
        status.Parent=visual;status.Layout.Row=3;status.Layout.Column=1;
        visual.RowHeight={34,86,48,'1x'};
    else
        pIn.Visible='on';acoes.Visible='on';
        bSimFoco.Visible='off';bPausaFoco.Visible='off';bReiniciarFoco.Visible='off';
        status.Parent=za;status.Layout.Row=8;status.Layout.Column=[1 2];
        visual.RowHeight={34,86,0,'1x'};
        barraVisual.ColumnWidth={190,'1x',0,0,0};
    end
    ajustarLayout();
end
function salvar(~,~)
    cfg=lerCfg();dados=struct('cfg',cfg,'resultado',[]);
    if isfield(out,'entradasSimuladas')
        entrada=out.entradasSimuladas;
        % Alterar somente o rascunho inativo nao altera o resultado.
        if isfield(entrada,'entradaPlano') && isfield(cfg,'entradaPlano'),entrada.entradaPlano=cfg.entradaPlano;end
        if isequaln(entrada,cfg),dados.resultado=out;end
    end
    [nome,pasta]=uiputfile('*.mat','Salvar simulacao');
    if isequal(nome,0),return,end
    save(fullfile(pasta,nome),'dados');
    if isempty(dados.resultado)
        status.Value='Configuracao salva. Clique em SIMULAR e salve novamente para incluir o resultado destas entradas.';
    else
        status.Value='Configuracao e resultado correspondente salvos.';
    end
end
function carregar(~,~)
    [n,p]=uigetfile('*.mat','Carregar configuracao ou .mat do professor');if isequal(n,0),return,end
    arq=fullfile(p,n);S=load(arq);
    if isfield(S,'dados')&&isfield(S.dados,'cfg')
        aplicarCfg(S.dados.cfg);status.Value='Configuracao do app carregada. Clique em SIMULAR.';return
    end
    % Leitura tolerante do arquivo externo: somente campos cuja unidade e
    % significado sejam inequívocos sao copiados automaticamente. Pi/Pf em
    % coordenadas da base nao sao confundidos com pontos em {F}.
    entrada=ler_mat_professor(arq);mudou=false;
    if numel(entrada.parametros)>=3,L.Value=mat2str(entrada.parametros(1:3));mudou=true;end
    if numel(entrada.qmin)==3,Qmin.Value=textoQBase(entrada.qmin);mudou=true;end
    if numel(entrada.qmax)==3,Qmax.Value=textoQBase(entrada.qmax);mudou=true;end
    if ~isempty(entrada.T),Tempo.Value=entrada.T(1);mudou=true;end
    if ~isempty(entrada.N),Intervalos.Value=max(2,round(entrada.N(1))-1);mudou=true;end
    if mudou
        status.Value='Dados compatíveis carregados. Confira plano {F}, PiF e PfF antes de simular.';
    else
        uialert(f,'Nao encontrei campos geometricos compativeis. Abra o .mat e confira nomes/unidades.','MAT nao reconhecido');
    end
end
function aplicarCfg(c)
    if isfield(c,'assistencia'),assistencia.aplicar(c.assistencia);end
    if isfield(c,'interpolacaoOrientacao'),assistencia.aplicar(struct('interpolacaoOrientacao',c.interpolacaoOrientacao));end
    if isfield(c,'modoGL') && any(strcmp(ModoGL.Items,char(c.modoGL)))
        ModoGL.Value=char(c.modoGL);
    end
    if isfield(c,'tipo') && any(strcmp(TipoRobo.Items,char(c.tipo)))
        TipoRobo.Value=char(c.tipo);
    end
    mudarRobo([],[]);
    L.Value=mat2str(c.l(:).');if isfield(c,'m'),Massas.Value=mat2str(c.m(:).');end;E1.Value=mat2str(c.e1(:).');E2.Value=mat2str(c.e2(:).');E3.Value=mat2str(c.e3(:).');ET.Value=mat2str(c.eTCP(:).');
    Q0.Value=textoQBase(c.qInicial);Qmin.Value=textoQBase(c.qmin);Qmax.Value=textoQBase(c.qmax);Ombro.Value=char(c.ombro);Cotovelo.Value=char(c.cotovelo);
    if isfield(c,'qPulso0'),QP0.Value=textoAngulos(c.qPulso0);end
    if isfield(c,'qPulsoMin'),QPmin.Value=textoAngulos(c.qPulsoMin);end
    if isfield(c,'qPulsoMax'),QPmax.Value=textoAngulos(c.qPulsoMax);end
    if isfield(c,'lPulso'),LPulso.Value=c.lPulso;end
    if isfield(c,'lEfetuador'),LEfetuador.Value=c.lEfetuador;end
    if isfield(c,'sequenciaPulso')
        seqCarregada=regexprep(char(c.sequenciaPulso),'[^XYZ]','');
        itensEixos=string(EixosPulso.Items);
        for iEixo=1:numel(itensEixos)
            partes=split(itensEixos(iEixo));seqItem=regexprep(char(partes(1)),'[^XYZ]','');
            if strcmpi(seqItem,seqCarregada),EixosPulso.Value=char(itensEixos(iEixo));break,end
        end
    end
    OF.Value=mat2str(c.plano.origem(:).');NF.Value=mat2str(c.plano.normal(:).');XF.Value=mat2str(c.plano.x(:).');
    if isfield(c.plano,'pontos') && isequal(size(c.plano.pontos),[3 3])
        P1.Value=mat2str(c.plano.pontos(:,1).');P2.Value=mat2str(c.plano.pontos(:,2).');P3.Value=mat2str(c.plano.pontos(:,3).');
    end
    if isfield(c.plano,'modoOrientacao')
        modoCarregado=char(c.plano.modoOrientacao);
        if strcmp(modoCarregado,'Vetores (normal/x_F)'),modoCarregado='Vetores: normal + x_F (anterior)';end
        if strcmp(modoCarregado,'Euler ZYX (rad)'),modoCarregado='Angulos: Euler ZYX (novo)';end
        if any(strcmp(ModoPlano.Items,modoCarregado)),ModoPlano.Value=modoCarregado;end
    end
    if isfield(c.plano,'eulerZYX'),EulerPlano.Value=textoAngulos(c.plano.eulerZYX);end
    mudarModoPlano([],[]);
    if isfield(c,'orientacaoFerramenta'),OrientacaoFerramenta.Value=c.orientacaoFerramenta;else,OrientacaoFerramenta.Value='manual';end
    mudarOrientacaoFerramenta([],[]);
    if isfield(c,'eulerInicial'),EulerInicialPT.Value=textoAngulos(c.eulerInicial);end
    if isfield(c,'eulerFinal'),EulerFinalPT.Value=textoAngulos(c.eulerFinal);end
    if isfield(c,'caminho')
        [~,carregado]=Trajetorias.catalogo(c.caminho);
        if startsWith(carregado,'superficie_')
            % Arquivos anteriores nao guardavam o plano inativo. Seus
            % vetores nulos eram marcadores internos da tarefa em superficie.
            if isfield(c,'entradaPlano')
                entrada=c.entradaPlano;Caminho.Value=entrada.caminho;
                Pi.Value=entrada.pi;Pf.Value=entrada.pf;CF.Value=entrada.centro;PontosLista.Value=entrada.pontos;
            else
                ajustarRetaPadrao();
            end
            DominioTarefa.Value=carregado;camposSuperficie.selecionar(carregado);
            if isfield(c,'superficie'),camposSuperficie.aplicar(c.superficie);end
        else
            DominioTarefa.Value='plano';Caminho.Value=carregado;
            Pi.Value=mat2str(c.piF(:).');Pf.Value=mat2str(c.pfF(:).');
            if isfield(c,'cF'),CF.Value=mat2str(c.cF(:).');end
            if isfield(c,'pontosF') && ~isempty(c.pontosF),PontosLista.Value=mat2str(c.pontosF.');end
        end
        mudarDominioTarefa([],[]);
    end
    Perfil.Value=char(c.perfil);Tempo.Value=c.tempo;if isfield(c,'tempoSolicitado'),Tempo.Value=c.tempoSolicitado;end;Intervalos.Value=c.intervalos;Limiar.Value=c.limiarSingular;
    if isfield(c,'mundo')
        if isfield(c.mundo,'origemBase'),OW0.Value=mat2str(c.mundo.origemBase(:).');end
        if isfield(c.mundo,'eulerBaseZYX'),EW0.Value=textoAngulos(c.mundo.eulerBaseZYX);end
        if isfield(c.mundo,'min'),Wmin.Value=mat2str(c.mundo.min(:).');end
        if isfield(c.mundo,'max'),Wmax.Value=mat2str(c.mundo.max(:).');end
    end
    atual=lerCfg();atualizarEquacoes(atual);atualizarResumo(atual,false);
end
function cfg=lerGeometriaWorkspace()
    % CAP. 2: o dominio posicional depende da cadeia e dos cursos.
    % Nao le Pi/Pf, plano de tarefa, superficie, perfil nem tempo.
    partes=split(string(EixosPulso.Value));seq=char(partes(1));
    cfg=struct('tipo',TipoRobo.Value,'modoGL',ModoGL.Value,'l',v(L.Value),...
        'e1',v(E1.Value),'e2',v(E2.Value),'e3',v(E3.Value),'eTCP',v(ET.Value),...
        'qInicial',qBaseParaRad(v(Q0.Value)),'qmin',qBaseParaRad(v(Qmin.Value)),...
        'qmax',qBaseParaRad(v(Qmax.Value)),'limiarSingular',Limiar.Value,...
        'mundo',struct('origemBase',v(OW0.Value),'eulerBaseZYX',angulosParaRad(v(EW0.Value)),...
            'min',v(Wmin.Value),'max',v(Wmax.Value)),...
        'qPulso0',angulosParaRad(v(QP0.Value)),'qPulsoMin',angulosParaRad(v(QPmin.Value)),...
        'qPulsoMax',angulosParaRad(v(QPmax.Value)),'lPulso',LPulso.Value,...
        'lEfetuador',LEfetuador.Value,'sequenciaPulso',seq);
    for nome={'l','e1','e2','e3','eTCP','qInicial','qmin','qmax'}
        validateattributes(cfg.(nome{1}),{'numeric'},{'real','finite','numel',3});
    end
    if any(cfg.l<0)||any(cfg.qmin>=cfg.qmax),error('Geometria/cursos invalidos: comprimentos nao negativos e qmin<qmax.');end
    for nome={'origemBase','eulerBaseZYX','min','max'}
        validateattributes(cfg.mundo.(nome{1}),{'numeric'},{'real','finite','numel',3});
    end
    if any(cfg.mundo.min>=cfg.mundo.max),error('A celula exige min<max.');end
    validateattributes(cfg.limiarSingular,{'numeric'},{'real','finite','scalar','positive'});
end
function pronto=workspaceAntesDaTrajetoria()
    atual=lerGeometriaWorkspace();pronto=isequaln(workspaceCfg,atual);
    if pronto,return,end
    % Uma exibicao bem-sucedida encerra a etapa 1; a trajetoria so sera
    % lida/planejada no proximo clique, depois que o usuario examinar a casca.
    if espaco()
        status.Value='ETAPA 1 CONCLUIDA: examine o workspace. Agora defina a trajetoria e clique em SIMULAR para a etapa 2.';
    end
end
function pronto=espaco(varargin)
    pronto=false;workspaceCfg=[];setappdata(f,'WorkspaceConfiguracao',[]);
    pararTimer();parado=true;
    if ~isempty(workspaceFig)&&isgraphics(workspaceFig),JanelasRobotica.fechar_janela_segura(workspaceFig);end
    workspaceFig=[];setappdata(f,'WorkspaceFigura',[]);
    try
        if strcmp(f.Visible,'on')
            progresso=uiprogressdlg(f,'Title','Espaco de trabalho',...
                'Message','Etapa 1: calculando a geometria e preparando o grafico...','Indeterminate','on');
            limparProgresso=onCleanup(@()delete(progresso));
            drawnow nocallbacks;
        end
        cfgEspaco=lerGeometriaWorkspace();qVisual=cfgEspaco.qInicial;
        if strcmp(cfgEspaco.modoGL,'Com pulso (4/6 GL)')
            qVisual=[cfgEspaco.qInicial(:);cfgEspaco.qPulso0(:)];
        end
        if ~janelaDisponivel(),return,end
        status.Value='ETAPA 1: calculando workspace pela geometria e cursos...';drawnow;
        if ~janelaDisponivel(),return,end
        nova=mostrarWorkspaceUnificado(cfgEspaco,qVisual);drawnow;
        if ~isgraphics(nova)||~strcmp(nova.Visible,'on'),error('Workspace nao foi exibido.');end
        if ~isempty(workspaceFig)&&isgraphics(workspaceFig),JanelasRobotica.fechar_janela_segura(workspaceFig);end
        if exist('limparProgresso','var'),clear limparProgresso,end
        figure(nova);
        drawnow nocallbacks;
        workspaceFig=nova;workspaceCfg=cfgEspaco;pronto=true;
        setappdata(f,'WorkspaceFigura',nova);setappdata(f,'WorkspaceConfiguracao',workspaceCfg);
        status.Value='ETAPA 1 CONCLUIDA: workspace exibido. Defina a trajetoria e clique em SIMULAR.';
    catch ME
        if ~janelaDisponivel(),return,end
        JanelasRobotica.registrar_erro_simulador(ME,'Espaco de trabalho cadeia aberta');
        status.Value=['WORKSPACE NAO CONCLUIDO: ' ME.message];
        if exist('limparProgresso','var'),clear limparProgresso,end
        if strcmp(f.Visible,'on'),uialert(f,ME.message,'Falha ao exibir o espaco de trabalho');end
    end
end
function mostrarMatrizes(~,~)
if isempty(out),txtM.Value={'Simule para consultar.'};return,end
k=max(1,min(numel(out.t),round(idxM.Value)));idxM.Value=k;
lblM.Text=sprintf('t=%.4f s | q=%s',out.t(k),mat2str(out.q(:,k).',4));
TWtcp=out.TW0*out.TTCP(:,:,k);
txtM.Value=[{'T_W0 ='};fm(out.TW0);{''};{'T01 ='};fm(out.T01(:,:,k));{''};...
    {'T12 ='};fm(out.T12(:,:,k));{''};{'T23 ='};fm(out.T23(:,:,k));{''};...
    {'T03 ='};fm(out.T03(:,:,k));{''};{'T_PT (ponto terminal, em {0}) ='};...
    fm(out.TTCP(:,:,k));{''};{'T_W_PT = T_W0*T_PT ='};fm(TWtcp)];
end
function mostrarJacobianos(~,~)
if isempty(out),txtJ.Value={'Simule para consultar.'};return,end
k=max(1,min(numel(out.t),round(idxJ.Value)));idxJ.Value=k;
lblJ.Text=sprintf('t=%.4f s | cond(J)=%.4g | sigma=%.4g',out.t(k),out.condJ(k),out.sigmaMin(k));
linhas=[{'J_L ='};fm3(out.JL(:,:,k));{''};{'J_A ='};fm3(out.JA(:,:,k));{''};{'Jdot_L ='};fm3(out.JdotL(:,:,k));{''}];
if isfield(out,'J') && ~isempty(out.J)
    Jk=out.J(:,:,k);linhas=[linhas;{'J geometrico completo ='};fm3(Jk);{sprintf('rank(J) = %d; tamanho = %d x %d.',rank(Jk),size(Jk,1),size(Jk,2))}];
end
linhas=[linhas;{sprintf('dq = %s',mat2str(out.dq(:,k).',5))};{sprintf('ddq = %s',mat2str(out.ddq(:,k).',5))}];
txtJ.Value=linhas;
end
function quandoExcluir(~,~)
    % Executa tambem em delete/fechamento forcado, sem atualizar controles.
    fechando=true;parado=true;pararTimer();
end
function fechar(~,~)
    if fechando,return,end
    fechando=true;parado=true;pararTimer();
    JanelasRobotica.fechar_janela_segura(f);
end
end

function h=desenharExtremosPercurso(a,P)
% Marca o inicio (Pi, verde) e o fim (Pf, vermelho) do percurso pedido.
% P tem 3 linhas na vista 3D ou 2 linhas (x_W e z_W) na projecao 2D.
% Pi fica rotulado a esquerda e Pf a direita: em caminhos que dao uma volta
% (toroide, esfera) os dois pontos ficam proximos e os textos se sobrepunham.
h=gobjects(0);
ok=find(all(isfinite(P),1));if isempty(ok),return,end
pontos={P(:,ok(1)),P(:,ok(end))};nomes={'Pi  ','  Pf'};lados={'right','left'};
cores={[.20 .90 .45],[1 .38 .38]};marcas={'o','s'};
for i=1:2
    p=pontos{i};
    if size(P,1)==3
        h(end+1)=plot3(a,p(1),p(2),p(3),marcas{i},'MarkerSize',8,'LineWidth',1.6,...
            'Color',cores{i},'MarkerFaceColor',.55*cores{i},'HandleVisibility','off'); %#ok<AGROW>
        h(end+1)=text(a,p(1),p(2),p(3),nomes{i},'Color',cores{i},'FontWeight','bold',...
            'FontSize',10,'Interpreter','none','HorizontalAlignment',lados{i},'HandleVisibility','off'); %#ok<AGROW>
    else
        h(end+1)=plot(a,p(1),p(2),marcas{i},'MarkerSize',7,'LineWidth',1.5,...
            'Color',cores{i},'MarkerFaceColor',.55*cores{i},'HandleVisibility','off'); %#ok<AGROW>
        h(end+1)=text(a,p(1),p(2),nomes{i},'Color',cores{i},'FontWeight','bold',...
            'FontSize',9,'Interpreter','none','HorizontalAlignment',lados{i},'HandleVisibility','off'); %#ok<AGROW>
    end
end
% Setas amarelas a 1/3 e 2/3 do caminho indicam o sentido do movimento.
Q=P(:,ok);L=[0 cumsum(vecnorm(diff(Q,1,2)))];
if numel(ok)<3 || L(end)<1e-9,return,end
for f=[1/3 2/3]
    k=find(L>=f*L(end),1);k=min(max(k,2),numel(ok)-1);
    d=Q(:,k+1)-Q(:,k-1);if norm(d)<1e-12,continue,end
    d=d/norm(d)*.06*L(end);d=d/max(1,norm(d)/.03);o=Q(:,k)-d/2;
    if size(P,1)==3
        h(end+1)=quiver3(a,o(1),o(2),o(3),d(1),d(2),d(3),0,'Color',[1 .82 .08],...
            'LineWidth',2,'MaxHeadSize',3,'HandleVisibility','off','Tag','SentidoPercurso'); %#ok<AGROW>
    else
        h(end+1)=quiver(a,o(1),o(2),d(1),d(2),0,'Color',[1 .82 .08],...
            'LineWidth',2,'MaxHeadSize',3,'HandleVisibility','off','Tag','SentidoPercurso'); %#ok<AGROW>
    end
end
end

function P=afastarDaSuperficie(out,P)
% Apenas desenho: desloca 3 mm ao longo da normal da superficie/plano para a
% linha nao ficar escondida dentro da malha. Erros e graficos usam out.
if isfield(out,'normal_superficie_W') && size(out.normal_superficie_W,2)==size(P,2)
    N=out.normal_superficie_W;
elseif isfield(out,'TWF')
    N=repmat(out.TWF(1:3,3),1,size(P,2));
else
    return
end
N=N./max(vecnorm(N),1e-12);
P=P+.003*N;
end

function h=desenharReferencialPercurso(a,out,escala)
% Triade do percurso em alguns pontos do caminho pedido: t tangente,
% n normal do plano/superficie e n x t. E o referencial que a ferramenta
% deve acompanhar para nao atacar a peca de lado (plano V2, item 4).
h=gobjects(0);
P=out.P_desejada_W;
if isfield(out,'normal_superficie_W') && size(out.normal_superficie_W,2)==size(P,2)
    normais=out.normal_superficie_W;
else
    normais=out.TWF(1:3,3);
end
g=PaineisRobotica.referencial_percurso(P,normais,7);
% Pi e Pf ja tem marcadores e, ali, a triade da ferramenta coincide com a do
% percurso; desenhar so os pontos internos evita setas sobrepostas.
if numel(g.indices)>2
    manter=2:numel(g.indices)-1;
    g.indices=g.indices(manter);g.p=g.p(:,manter);g.t=g.t(:,manter);g.n=g.n(:,manter);g.b=g.b(:,manter);
end
if isempty(g.indices),return,end
p=g.p;m=ceil(numel(g.indices)/2);
dados={'t',g.t,[1 .82 .08];'n',g.n,[.30 .88 1];'n×t',g.b,[.80 .64 1]};
for i=1:3
    V=escala*dados{i,2};
    h(end+1)=quiver3(a,p(1,:),p(2,:),p(3,:),V(1,:),V(2,:),V(3,:),'AutoScale','off',...
        'Color',dados{i,3},'LineWidth',1.1,'MaxHeadSize',.45,'HandleVisibility','off'); %#ok<AGROW>
    ponta=p(:,m)+1.18*V(:,m);
    h(end+1)=text(a,ponta(1),ponta(2),ponta(3),dados{i,1},'Color',dados{i,3},...
        'FontSize',9,'FontWeight','bold','Interpreter','none','HandleVisibility','off'); %#ok<AGROW>
end
set(h(1),'Tag','ReferencialPercurso');
end

function h=desenharPosesExtremas(a,out,curso,raio)
% Silhuetas translucidas do braco na primeira e na ultima amostra. Usam
% as mesmas matrizes da animacao; servem para ler o deslocamento total
% das juntas numa unica imagem (util tambem nas figuras do relatorio).
h=gobjects(0);N=numel(out.t);segmentos=zeros(3,0);
for k=unique([1 N])
    TW01=out.TW0*out.T01(:,:,k);TW02=TW01*out.T12(:,:,k);
    TW03=out.TW0*out.T03(:,:,k);TWtcp=out.TW0*out.TTCP(:,:,k);
    c=PaineisRobotica.geometria_braco(out.cfg.tipo,out.cfg.l,out.TW0,TW01,TW02,TW03,curso);
    final=[TW03(1:3,4) TWtcp(1:3,4)];
    if isfield(out,'P_flange_W'),final=[TW03(1:3,4) out.P_flange_W(:,k) TWtcp(1:3,4)];end
    segmentos=[segmentos c.suporte nan(3,1) c.braco nan(3,1) c.distal nan(3,1) final nan(3,1)]; %#ok<AGROW>
end
[V,F]=PaineisRobotica.malha_elos(segmentos,.55*raio,12);
if isempty(F),return,end
h=patch(a,'Vertices',V,'Faces',F,'FaceColor',[.80 .86 .94],'FaceAlpha',.08,...
    'EdgeColor','none','FaceLighting','none','HandleVisibility','off','Tag','PosesExtremas');
end

function h=desenharPedestal(a,TW0,raio)
% Disco abaixo da base {0}, alinhado ao seu eixo z. Apenas ilustrativo:
% deixa claro onde o robo esta fixado na celula.
o=TW0(1:3,4);z=TW0(1:3,3);
[V,F]=PaineisRobotica.malha_elos([o-1.2*raio*z o],3.2*raio,32);
h=patch(a,'Vertices',V,'Faces',F,'FaceColor',[.30 .33 .38],'EdgeColor','none',...
    'FaceLighting','flat','AmbientStrength',.6,'HandleVisibility','off','Tag','PedestalBase');
end

function sigla=siglaPulsoZ(tipo)
% Nome curto usado nos rotulos do contato com pulso axial Z.
sigla='PPP';if strcmp(char(tipo),'SCARA RRP'),sigla='SCARA';end
end

function valores=v(s,validar)
if nargin<2,validar=true;end
% Nao aceita leitura parcial: sscanf parava silenciosamente no primeiro texto.
s=strtrim(regexprep(char(s),'[\[\],;]',' '));
if isempty(s),valores=zeros(0,1);return,end
partes=regexp(s,'\s+','split');valores=str2double(partes).';
if validar && (any(~isfinite(valores)) || ~isreal(valores))
    error('robotica:VetorInvalido',...
        'Campo numerico invalido: %s. Use valores separados por espacos e ponto decimal.',char(s));
end
end
function P=listaPontosF(txt)
linhas=regexp(char(txt),';','split');P=zeros(3,numel(linhas));
for i=1:numel(linhas)
    linha=regexprep(linhas{i},'[\[\],]',' ');p=sscanf(linha,'%f');
    if numel(p)~=3,error('Cada ponto da polilinha deve ter tres valores [x y z].');end
    P(:,i)=p;
end
if any(abs(P(3,:))>1e-10),error('Todos os pontos da polilinha devem ter z_F=0.');end
end
function pl3(a,t,Y,titulo,yl,leg),cla(a);hold(a,'on');for i=1:3,plot(a,t,Y(i,:),'LineWidth',1.6);end;grid(a,'on');title(a,titulo,'Interpreter','none');xlabel(a,'tempo [s]');ylabel(a,yl);legend(a,leg,'Location','best');end
function pl1(a,t,Y,titulo,yl),cla(a);plot(a,t,Y,'LineWidth',1.8,'Color',[.10 .55 .95]);grid(a,'on');title(a,titulo,'Interpreter','none');xlabel(a,'tempo [s]');ylabel(a,yl);end
function c=fm(M),c=cell(4,1);for i=1:4,c{i}=sprintf('% .6f  % .6f  % .6f  % .6f',M(i,:));end,end
function c=fm3(M)
% Formata matrizes 3xn sem supor tres colunas: no modo 4/6 GL, JL e JA
% possuem uma coluna por junta adicional.
c=cell(size(M,1),1);
for i=1:size(M,1),c{i}=strtrim(sprintf('% .6f  ',M(i,:)));end
end
function [p,tangente]=extremoCaminho(cfg,s)
% Direcao geometrica unilateral, inclusive quando o percurso para no
% extremo e sua derivada e nula. Nao normaliza um vetor nulo.
[p,d]=caminho_plano(cfg.caminho,cfg.piF,cfg.pfF,cfg.cF,s,cfg.pontosF,cfg.superficie);
if norm(d)<1e-10
    h=1e-3;
    if s==0
        vizinho=caminho_plano(cfg.caminho,cfg.piF,cfg.pfF,cfg.cF,h,cfg.pontosF,cfg.superficie);
        d=vizinho-p;
    else
        vizinho=caminho_plano(cfg.caminho,cfg.piF,cfg.pfF,cfg.cF,1-h,cfg.pontosF,cfg.superficie);
        d=p-vizinho;
    end
end
if norm(d)>1e-12,tangente=d/norm(d);else,tangente=zeros(3,1);end
end
function linhas=descricaoSuperficie(cfg)
[p0,d0,~,n0]=caminho_superficie(cfg.caminho,cfg.superficie,0);
[p1,d1,~,n1]=caminho_superficie(cfg.caminho,cfg.superficie,1);
modelo=modelo_simbolico_cadeia_aberta(cfg.tipo);
linhas={'TAREFA SOBRE SUPERFICIE';...
    sprintf('Modelo: %s. Curva: %s.',char(cfg.tipo),char(cfg.caminho));...
    'p_F(s)=S(u(s),v(s)); [u;v]=UV_inicial+s*(UV_final-UV_inicial).';...
    'Os parametros pertencem a aba Superficies. Pi/Pf/C dos caminhos planares nao sao usados.';...
    sprintf('Centro=%s m; raios=%s m; UV=%s -> %s.',mat2str(cfg.superficie.centro.'),mat2str(cfg.superficie.raios.'),mat2str(cfg.superficie.uvInicial.'),mat2str(cfg.superficie.uvFinal.'));...
    sprintf('Abertura da calota=%.6g rad; dominio livre UV=%s.',cfg.superficie.abertura,mat2str(cfg.superficie.dominio));...
    sprintf('Expressoes livres relativas ao centro: x=%s; y=%s; z=%s.',char(cfg.superficie.expressoes{1}),char(cfg.superficie.expressoes{2}),char(cfg.superficie.expressoes{3}));...
    sprintf('Extremo inicial em F=%s m; extremo final=%s m.',mat2str(p0.',5),mat2str(p1.',5));...
    sprintf('Normal inicial=%s; normal final=%s.',mat2str(n0.',5),mat2str(n1.',5));...
    sprintf('Tangente dp/ds inicial=%s; final=%s.',mat2str(d0.',5),mat2str(d1.',5));...
    'A normal varia sobre a superficie e nao e o eixo z_F constante. N^T*(dp/ds)=0 em pontos regulares.';...
    'p_0=O_0F+R_0F*p_F; p_W=O_W0+R_W0*p_0. {F} e o referencial de suporte, sem impor z_F=0.';...
    'v_0=R_0F*(dp/ds)*s_dot; a_0=R_0F*((d2p/ds2)*s_dot^2+(dp/ds)*s_ddot).';...
    'A superficie e amostrada para visualizacao. A curva UV nao cobre automaticamente toda a area.';...
    'Orientacao: Manual usa Euler; Superficie alinha ferramenta pela normal/tangente nos modelos com pulso, sujeito a alcance e limites.';...
    'IK, limites, singularidades, excentricidades e celula continuam sendo verificados em cada amostra.';...
    'MODELO CINEMATICO';modelo.transformacoes;modelo.posicao;modelo.jacobiano;modelo.aviso};
if strcmp(cfg.orientacaoFerramenta,'contato_indexado')
    [~,beta]=Trajetorias.montagemTCP(cfg.caminho);
    linhas{end+1}=sprintf('Contato %s: R_TCP=Rz(.)*Rx(%.0f graus), com um unico giro de pulso q4 em Z. A montagem fica fixa durante toda a curva UV.',siglaPulsoZ(cfg.tipo),rad2deg(beta));
end
end

function nome=nomeCaminho(tipo)
switch lower(char(tipo))
    case 'reta', nome='reta';
    case 'parabola', nome='parabola (Bezier)';
    case {'reta_parabola_reta','rpr'}, nome='trechos reta-parabola-reta';
    case 'curva_interpolada', nome='curva interpolada (spline cubica C2)';
    case 'polilinha_com_paradas', nome='polilinha com paradas nos vertices';
    case 'elipse', nome='elipse (fechada)';
    case {'triangulo','quadrado','hexagono'}, nome=[char(tipo) ' regular com paradas'];
    case 'arco', nome='arco';
    case {'circunferencia','circulo'}, nome='circunferencia';
    otherwise, nome=char(tipo);
end
end
function estilizarEixoWorkspace(a)
% Tema explicito para leitura consistente em Desktop e MATLAB Online.
a.Color=[.055 .065 .085];
a.XColor=[.88 .90 .94];a.YColor=[.88 .90 .94];a.ZColor=[.88 .90 .94];
a.GridColor=[.55 .58 .64];a.GridAlpha=.30;
a.Title.Color=[.92 .94 .97];a.XLabel.Color=[.88 .90 .94];
a.YLabel.Color=[.88 .90 .94];a.ZLabel.Color=[.88 .90 .94];
end

function R=rotW(e)
% Euler ZYX recebido como [phi theta psi] = [roll pitch yaw].
e=e(:);phi=e(1);theta=e(2);psi=e(3);
Rz=[cos(psi) -sin(psi) 0;sin(psi) cos(psi) 0;0 0 1];Ry=[cos(theta) 0 sin(theta);0 1 0;-sin(theta) 0 cos(theta)];Rx=[1 0 0;0 cos(phi) -sin(phi);0 sin(phi) cos(phi)];R=Rz*Ry*Rx;
end

function tipos=tiposJuntasDoModelo(tipo)
% Convenção das três juntas que definem a arquitetura principal. O pulso,
% quando habilitado, é mostrado separadamente em laranja após {3}.
switch char(tipo)
    case 'Cartesiano PPP'
        tipos={'P','P','P'};
    case 'Cilindrico RPP'
        tipos={'R','P','P'};
    case {'Esferico RRP','SCARA RRP'}
        tipos={'R','R','P'};
    otherwise % Antropomorfico RRR
        tipos={'R','R','R'};
end
end

function desenharCaixaSala(a,mn,mx)
% Arestas da sala, sem entrar na legenda.
mn=mn(:);mx=mx(:);V=[mn(1) mn(2) mn(3);mx(1) mn(2) mn(3);mx(1) mx(2) mn(3);mn(1) mx(2) mn(3);mn(1) mn(2) mx(3);mx(1) mn(2) mx(3);mx(1) mx(2) mx(3);mn(1) mx(2) mx(3)];E=[1 2;2 3;3 4;4 1;5 6;6 7;7 8;8 5;1 5;2 6;3 7;4 8];
for ii=1:size(E,1),p=V(E(ii,:),:);plot3(a,p(:,1),p(:,2),p(:,3),'Color',[.45 .45 .45],'LineStyle',':','HandleVisibility','off');end
end

function h=eloSolido(a,cor,nome)
h=patch(a,'Vertices',zeros(0,3),'Faces',zeros(0,3),'FaceColor',cor,...
    'EdgeColor','none','FaceLighting','flat','AmbientStrength',.65,'DisplayName',nome);
end

function desenharArticulacoes(h,p,eixos,r,n)
if isempty(p),return,end
segmentos=nan(3,3*size(p,2));
segmentos(:,1:3:end)=p-1.6*r*eixos;segmentos(:,2:3:end)=p+1.6*r*eixos;
[V,F]=PaineisRobotica.malha_elos(segmentos,2.2*r,n);
h.Vertices=V;
if isempty(h.Faces),h.Faces=F;end
end

function desenharElo(h3,h2,P,raio)
[V,F]=PaineisRobotica.malha_elos(P,raio,16);
% A topologia so muda quando uma junta prismatica passa pelo zero.
if size(F,1)~=size(h3.Faces,1)
    set(h3,'Faces',zeros(0,3),'Vertices',V);h3.Faces=F;
else
    h3.Vertices=V;
end
set(h2,'XData',P(1,:),'YData',P(3,:));
end

function desenharSegmento(h3,h2,p)
set(h3,'XData',p(1,:),'YData',p(2,:),'ZData',p(3,:));
set(h2,'XData',p(1,:),'YData',p(3,:));
end

function refs=criarReferenciaisJuntas3D(a,n)
% Cria uma unica triade para cada junta. Os handles sao reaproveitados em
% todos os quadros, em vez de gerar/deletar objetos no TimerFcn.
modelo=struct('hx',gobjects(1),'hy',gobjects(1),'hz',gobjects(1),'rotulo',gobjects(1));
refs=repmat(modelo,1,n);
for i=1:n
    refs(i).hx=quiver3(a,0,0,0,0,0,0,'Color',[1 .30 .30],'LineWidth',1.2,'MaxHeadSize',.55,'AutoScale','off','HandleVisibility','off');
    refs(i).hy=quiver3(a,0,0,0,0,0,0,'Color',[.25 .90 .35],'LineWidth',1.2,'MaxHeadSize',.55,'AutoScale','off','HandleVisibility','off');
    refs(i).hz=quiver3(a,0,0,0,0,0,0,'Color',[.35 .55 1],'LineWidth',1.2,'MaxHeadSize',.55,'AutoScale','off','HandleVisibility','off');
    refs(i).rotulo=text(a,0,0,0,'','FontWeight','bold','FontSize',10,'Color',[1 1 1],...
        'BackgroundColor','none','EdgeColor','none','Margin',1,...
        'Interpreter','none','HandleVisibility','off');
end
end

function atualizarReferencialJunta3D(ref,T,escala,nome)
% Atualiza posicao e orientacao sem criar novos objetos graficos.
o=T(1:3,4);R=T(1:3,1:3);
set(ref.hx,'XData',o(1),'YData',o(2),'ZData',o(3),'UData',escala*R(1,1),'VData',escala*R(2,1),'WData',escala*R(3,1));
set(ref.hy,'XData',o(1),'YData',o(2),'ZData',o(3),'UData',escala*R(1,2),'VData',escala*R(2,2),'WData',escala*R(3,2));
set(ref.hz,'XData',o(1),'YData',o(2),'ZData',o(3),'UData',escala*R(1,3),'VData',escala*R(2,3),'WData',escala*R(3,3));
d=1.2*escala*R(:,3);set(ref.rotulo,'Position',(o+d).','String',nome);
end

function visibilidadeReferenciais(refs,modo,temDesejada)
% A selecao muda apenas artistas graficos; matrizes da FK permanecem intactas.
ativos=false(1,numel(refs));
switch modo
    case 'apresentar',ativos(1:4)=true;
    case 'tcp',ativos(4)=true;
    case 'base',ativos(6)=true;
    case 'junta1',ativos(1)=true;
    case 'junta2',ativos(2)=true;
    case 'junta3',ativos(3)=true;
    case 'comparar',ativos(4)=true;ativos(5)=temDesejada;
    case 'todos',ativos([1 2 3 4 6])=true;
    case 'fisicas',ativos([1:3 7:numel(refs)])=true;
    otherwise
        if startsWith(modo,'fisica')
            j=sscanf(modo,'fisica%d');if j>3,j=j+3;end
            ativos(j)=true;
        end
end
for j=1:numel(refs)
    vis='off';if ativos(j),vis='on';end
    nomes=fieldnames(refs(j));
    for k=1:numel(nomes)
        h=refs(j).(nomes{k});
        if isgraphics(h),set(h,'Visible',vis);end
    end
    if ismember(modo,{'todos','fisicas'}),set(refs(j).rotulo,'Visible','off');end
    estilo='-';if j==5,estilo='--';end
    hs=[refs(j).hx refs(j).hz];if isfield(refs(j),'hy'),hs=[hs refs(j).hy];end
    set(hs,'LineStyle',estilo,'LineWidth',1.2);
end
end

function desenharSala2D(a,mn,mx)
% Contorno da sala na projecao x_W-z_W.
mn=mn(:);mx=mx(:);plot(a,[mn(1) mx(1) mx(1) mn(1) mn(1)],[mn(3) mn(3) mx(3) mx(3) mn(3)],':','Color',[.45 .45 .45],'HandleVisibility','off');
end

function h=desenharPlano2D(a,PW)
h=gobjects(0);if size(PW,2)<3,return,end
h(1)=patch(a,PW(1,:),PW(3,:),[.25 .65 .95],'FaceAlpha',.19,'EdgeColor','none','HandleVisibility','off','Tag','PlanoTarefa3D');
P=[PW PW(:,1)];h(2)=plot(a,P(1,:),P(3,:),'--','Color',[.2 .55 .9],'LineWidth',1.2,'DisplayName','Plano {F} na celula');
end

function refs=criarReferenciaisJuntas2D(a,n)
% Versao x_W-z_W dos referenciais das juntas, tambem atualizada por handle.
modelo=struct('hx',gobjects(1),'hy',gobjects(1),'hz',gobjects(1),'rotulo',gobjects(1));refs=repmat(modelo,1,n);
for i=1:n
    refs(i).hx=quiver(a,0,0,0,0,0,'Color',[1 .30 .30],'LineWidth',1.2,'MaxHeadSize',.5,'HandleVisibility','off');
    refs(i).hy=quiver(a,0,0,0,0,0,'Color',[.25 .90 .35],'LineWidth',1.2,'MaxHeadSize',.5,'HandleVisibility','off');
    refs(i).hz=quiver(a,0,0,0,0,0,'Color',[.35 .55 1],'LineWidth',1.2,'MaxHeadSize',.5,'HandleVisibility','off');
    refs(i).rotulo=text(a,0,0,'','FontWeight','bold','Color',[.98 .98 .98],'Interpreter','none','HandleVisibility','off');
end
end

function atualizarReferencialJunta2D(ref,T,escala,nome)
o=T(1:3,4);R=T(1:3,1:3);
set(ref.hx,'XData',o(1),'YData',o(3),'UData',escala*R(1,1),'VData',escala*R(3,1));
set(ref.hy,'XData',o(1),'YData',o(3),'UData',escala*R(1,2),'VData',escala*R(3,2));
set(ref.hz,'XData',o(1),'YData',o(3),'UData',escala*R(1,3),'VData',escala*R(3,3));
d=.32*escala*(R(:,1)+R(:,3));set(ref.rotulo,'Position',[o(1)+d(1),o(3)+d(3),0],'String',nome);
end


function [PW,TW01,TW02,TW03]=pontosRRR(q,cfg)
% FK da pose q, em {W}, para mostrar o manipulador dentro do workspace.
q=q(:);Rz=@(a)[cos(a) -sin(a) 0 0;sin(a) cos(a) 0 0;0 0 1 0;0 0 0 1];Ry=@(a)[cos(a) 0 sin(a) 0;0 1 0 0;-sin(a) 0 cos(a) 0;0 0 0 1];Tr=@(x)[eye(3) x(:);0 0 0 1];
T01=Rz(q(1))*Tr([0;0;cfg.l(1)])*Tr(cfg.e1);T12=Ry(q(2))*Tr([cfg.l(2);0;0])*Tr(cfg.e2);T23=Ry(q(3))*Tr([cfg.l(3);0;0])*Tr(cfg.e3);T02=T01*T12;T03=T02*T23;TTCP=T03*Tr(cfg.eTCP);
RW0=rotW(cfg.mundo.eulerBaseZYX);TW0=[RW0 cfg.mundo.origemBase(:);0 0 0 1];TW01=TW0*T01;TW02=TW0*T02;TW03=TW0*T03;TWTCP=TW0*TTCP;PW=[TW0(1:3,4),TW01(1:3,4),TW02(1:3,4),TW03(1:3,4),TWTCP(1:3,4)];
end

function p=pontoTerminalRRR0(q,cfg)
q=q(:);Rz=@(a)[cos(a) -sin(a) 0 0;sin(a) cos(a) 0 0;0 0 1 0;0 0 0 1];Ry=@(a)[cos(a) 0 sin(a) 0;0 1 0 0;-sin(a) 0 cos(a) 0;0 0 0 1];Tr=@(x)[eye(3) x(:);0 0 0 1];
T=Rz(q(1))*Tr([0;0;cfg.l(1)])*Tr(cfg.e1)*Ry(q(2))*Tr([cfg.l(2);0;0])*Tr(cfg.e2)*Ry(q(3))*Tr([cfg.l(3);0;0])*Tr(cfg.e3)*Tr(cfg.eTCP);
p=T(1:3,4);
end

function J=jacobianoWorkspaceRRR(q,cfg)
h=1e-6;J=zeros(3,3);
for j=1:3
    qp=q;qm=q;qp(j)=qp(j)+h;qm(j)=qm(j)-h;
    J(:,j)=(pontoTerminalRRR0(qp,cfg)-pontoTerminalRRR0(qm,cfg))/(2*h);
end
end

function [PW,h]=desenharPlano(a,TWF,pontosF,minimo,maximo)
h=gobjects(0);
PW=GeometriaWorkspace.poligono_plano_celula(TWF,pontosF,minimo,maximo);
if size(PW,2)<3,return,end
h(1)=patch(a,PW(1,:),PW(2,:),PW(3,:),[.25 .65 .95],'FaceAlpha',.19,'EdgeColor','none','HandleVisibility','off','Tag','PlanoTarefa3D');
P=[PW PW(:,1)];h(2)=plot3(a,P(1,:),P(2,:),P(3,:),'--','Color',[.2 .55 .9],'LineWidth',1.2,'DisplayName','Plano {F} na celula');
end

function janela=mostrarWorkspaceUnificado(cfg,qVisual)
comPulso=strcmp(cfg.modoGL,'Com pulso (4/6 GL)');
Q=GeometriaWorkspace.amostrar_juntas_workspace(cfg.qmin,cfg.qmax,4096);
P0=zeros(3,size(Q,2));sigma=zeros(1,size(Q,2));qVisual=qVisual(:);
if comPulso
    qp=cfg.qPulso0(:);
    nEsperado=3;if ismember(cfg.tipo,{'Cartesiano PPP','SCARA RRP'}),nEsperado=1;end
    if numel(qp)~=nEsperado || numel(qp)~=numel(cfg.qPulsoMin) || numel(qp)~=numel(cfg.qPulsoMax) || ...
            any(~isfinite([qp;cfg.qPulsoMin(:);cfg.qPulsoMax(:)])) || ...
            any(qp<cfg.qPulsoMin(:)) || any(qp>cfg.qPulsoMax(:))
        error('Confira a postura fixa e os limites do pulso.');
    end
    Rpulso=rotacaoPulsoEspaco(qp,cfg.sequenciaPulso);
    if strcmp(cfg.tipo,'SCARA RRP'),Rpulso=Rpulso*Trajetorias.garraSCARA();end
else
    qp=[];Rpulso=eye(3);
end

for k=1:size(Q,2)
    q=Q(:,k);
    if comPulso
        P0(:,k)=pontoTerminalComPulso0(cfg,[q;qp]);J=jacobianoSecaoPulso(cfg,[q;qp]);
    elseif strcmp(cfg.tipo,'Antropomorfico RRR')
        P0(:,k)=pontoTerminalRRR0(q,cfg);J=jacobianoWorkspaceRRR(q,cfg);
    else
        P0(:,k)=fk_cadeia_aberta(cfg.tipo,q,cfg.l,cfg.eTCP);J=jacobianoWorkspaceGenerico(cfg.tipo,q,cfg.l,cfg.eTCP);
    end
    sigma(k)=min(svd(J));
end
RW0=rotW(cfg.mundo.eulerBaseZYX);qBase=min(max(qVisual(1:3),cfg.qmin(:)),cfg.qmax(:));
if comPulso
    R0=pontosComPulso0(cfg,[qBase;qp]);
elseif strcmp(cfg.tipo,'Antropomorfico RRR')
    [R0,~,~,~]=pontosRRR(qBase,cfg); % esta funcao ja retorna em W
else
    [~,R0]=fk_cadeia_aberta(cfg.tipo,qBase,cfg.l,cfg.eTCP);
end
if ~comPulso && strcmp(cfg.tipo,'Antropomorfico RRR')
    R=R0;
else
    R=RW0*R0+cfg.mundo.origemBase(:);
end
d.P=RW0*P0+cfg.mundo.origemBase(:);d.classes=ones(1,size(Q,2));
d.classes(sigma<10*cfg.limiarSingular)=2;d.classes(sigma<cfg.limiarSingular)=3;
d.malha=GeometriaWorkspace.superficies_workspace(cfg,Rpulso,comPulso);
d.titulo=['Espaco de trabalho — ' cfg.tipo];
d.subtitulo='Posicoes do TCP dentro dos cursos articulares; casca propria da arquitetura.';
if comPulso,d.subtitulo=sprintf('Pulso %s fixo em %s rad; variam as tres juntas do braco.',cfg.sequenciaPulso,mat2str(qp.',3));end
d.legendas={'Boa margem posicional','Margem posicional baixa','Abaixo do limiar'};
d.nota='Cores do Jacobiano posicional; nao certificam a pose completa, colisoes ou celula W.';
d.marcadores=true;
% A pose de referencia do workspace usa o mesmo desenho da animacao.
[~,~,A1,A2,~,A3]=fk_cadeia_aberta(cfg.tipo,qBase,cfg.l,zeros(3,1),cfg);
T0=[RW0 cfg.mundo.origemBase(:);0 0 0 1];curso=[min(qBase,0)-.02 max(qBase,0)+.02];
c=PaineisRobotica.geometria_braco(cfg.tipo,cfg.l,T0,T0*A1,T0*A1*A2,T0*A3,curso);
d.linhas=struct('P',{c.suporte,c.guias,c.braco,c.distal,R(:,4:end)},...
    'cor',{[.42 .49 .60],[.58 .64 .72],[.08 .42 .92],[.16 .70 .82],[.98 .55 .08]});
if ~d.malha.valida,d.malha.centro=(min(d.P,[],2)+max(d.P,[],2))/2;end
janela=visualizar_workspace(d);
% Guardado para colorir a regiao alcancavel ao clicar Pi/Pf no plano ou na superficie.
setappdata(janela,'PontosAlcancaveisW',d.P(:,d.classes<3));
end

function P=pontosComPulso0(cfg,q)
% Pontos do braco, centro do pulso, flange e extremidade em {0}.
q=q(:);nP=numel(cfg.qPulso0);qBase=q(1:3);qPulso=q(4:3+nP);
[T01,T12,T23]=transformacoesBaseComPulso(cfg.tipo,qBase,cfg.l,cfg);T02=T01*T12;T03=T02*T23;
Rw=rotacaoPulsoEspaco(qPulso,cfg.sequenciaPulso);
if strcmp(cfg.tipo,'SCARA RRP'),Rw=Rw*Trajetorias.garraSCARA();end
Tw=[Rw zeros(3,1);0 0 0 1];
Tflange=T03*Tw*tr6([cfg.lPulso;0;0]);
Tterminal=T03*Tw*tr6([cfg.lPulso+cfg.lEfetuador;0;0]+cfg.eTCP(:));
P=[[0;0;0],T01(1:3,4),T02(1:3,4),T03(1:3,4),Tflange(1:3,4),Tterminal(1:3,4)];
end

function p=pontoTerminalComPulso0(cfg,q)
P=pontosComPulso0(cfg,q);p=P(:,end);
end

function J=jacobianoSecaoPulso(cfg,q)
% Jacobiano da secao visual: somente as tres juntas do braco variam;
% q_p permanece no valor escrito pelo usuario para este corte 3D.
h=1e-6;J=zeros(3,3);
for j=1:3
    qp=q;qm=q;qp(j)=qp(j)+h;qm(j)=qm(j)-h;
    J(:,j)=(pontoTerminalComPulso0(cfg,qp)-pontoTerminalComPulso0(cfg,qm))/(2*h);
end
end

function R=rotacaoPulsoEspaco(q,sequencia)
q=q(:);sequencia=upper(regexprep(char(sequencia),'[^XYZ]',''));R=eye(3);
Rx=@(a)[1 0 0;0 cos(a) -sin(a);0 sin(a) cos(a)];Ry=@(a)[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];Rz=@(a)[cos(a) -sin(a) 0;sin(a) cos(a) 0;0 0 1];
for i=1:numel(q)
    if sequencia(i)=='X',Ri=Rx(q(i));elseif sequencia(i)=='Y',Ri=Ry(q(i));else,Ri=Rz(q(i));end
    R=R*Ri;
end
end

function J=jacobianoWorkspaceGenerico(tipo,q,l,eTCP)
% Jacobiano translacional por diferenca central, usado apenas para colorir
% a nuvem do espaco de trabalho. O planejador mantem seu proprio Jacobiano
% para os calculos de velocidade/aceleracao.
h=1e-6;J=zeros(3,3);
for j=1:3
    qp=q;qm=q;qp(j)=qp(j)+h;qm(j)=qm(j)-h;
    J(:,j)=(fk_cadeia_aberta(tipo,qp,l,eTCP)-fk_cadeia_aberta(tipo,qm,l,eTCP))/(2*h);
end
end

function [juntas,equacao,unidades]=dadosModeloCadeia(tipo)
% Texto tecnico usado de forma consistente nas abas Equacoes e Resumo.
switch char(tipo)
    case 'Cartesiano PPP'
        juntas='P(x) - P(y) - P(z)';
        equacao='T01=Tx(q1); T12=Ty(q2); T23=Tz(q3).';
        unidades='q=[m  m  m]';
    case 'Cilindrico RPP'
        juntas='R(z) - P(z) - P(radial)';
        equacao='T01=Rz(q1)*Tz(l1); T12=Tz(q2); T23=Tx(q3).';
        unidades='q=[rad  m  m]';
    case 'Esferico RRP'
        juntas='R(z) - R(y) - P(radial)';
        equacao='T01=Rz(q1)*Tz(l1); T12=Ry(q2)*Tx(l2); T23=Tx(q3).';
        unidades='q=[rad  rad  m]';
    case 'SCARA RRP'
        juntas='R(z) - R(z) - P(z)';
        equacao='T01=Rz(q1)*Tz(l0)*Tx(l1); T12=Rz(q2)*Tx(l2); T23=Tz(q3).';
        unidades='q=[rad  rad  m]';
    otherwise
        juntas='R(z) - R(y) - R(y)';
        equacao='T01=Rz(q1)*Tz(l1)*T(e1); T12=Ry(q2)*Tx(l2)*T(e2); T23=Ry(q3)*Tx(l3)*T(e3).';
        unidades='q=[rad  rad  rad]';
end
end

function [q,dq,ddq]=rotulosJuntas(tipo)
switch char(tipo)
    case 'Cartesiano PPP',q={'q1 P_x','q2 P_y','q3 P_z'};
    case 'Cilindrico RPP',q={'q1 R_z','q2 P_z','q3 P_r'};
    case 'Esferico RRP',q={'q1 R_z','q2 R_y','q3 P_r'};
    case 'SCARA RRP',q={'q1 R_z','q2 R_z','q3 P_z'};
    otherwise,q={'q1 R_z','q2 R_y','q3 R_y'};
end
dq=cellfun(@(s)['d' s],q,'UniformOutput',false);
ddq=cellfun(@(s)['dd' s],q,'UniformOutput',false);
end

function saida=adaptarSaidaPulso(base,cfgTela)
% ADAPTARSAIDAPULSO torna a saida 4/6 GL compativel com todas as abas
% maduras da interface 3 GL. Assim, a interface, resumo, comparacao e
% animacoes continuam sendo os mesmos; apenas q passa a ter 4 ou 6 linhas.
N=numel(base.t);RW0=base.TW0(1:3,1:3);oW=base.TW0(1:3,4);
Pframes=zeros(3,5,N);T01=zeros(4,4,N);T12=T01;T23=T01;T03=T01;TTCP=T01;
for k=1:N
    p=base.Pontos(:,:,k);
    % Pontos 1..4 sao base e juntas do braco; 5 e o centro do pulso,
    % 6 e a flange apos l_p e 7 e a ponta apos l_e/eTCP.
    p0=p(:,1);p1=p(:,2);p2=p(:,3);p3=p(:,4);pt=base.P_TCP(:,k);
    Pframes(:,:,k)=RW0*[p0 p1 p2 p3 pt]+oW;
    % As matrizes precisam preservar as ROTACOES e translacoes de cada
    % junta. Reconstrui-las apenas pela diferenca entre pontos mostrava
    % deslocamentos corretos, mas orientacoes erradas nas abas Matrizes.
    [T01(:,:,k),T12(:,:,k),T23(:,:,k)]=transformacoesBaseComPulso(base.cfg.tipo,base.q(1:3,k),base.cfg.l,cfgTela);
    T03(:,:,k)=T01(:,:,k)*T12(:,:,k)*T23(:,:,k);
    TTCP(:,:,k)=base.T_TCP(:,:,k);
end
% Velocidade e aceleracao de cada ponto pelo Jacobiano geometrico do
% ponto (secao 2.1): v=J*dq e a=J*ddq+dJ*dq. Os pontos 1 a 4 dependem so
% das juntas do braco; o ponto terminal usa o J completo do planejador.
JLp=zeros(3,3,5,N);
for k=1:N
    JLp(:,:,:,k)=jacobiano_pontos_cadeia(base.cfg.tipo,base.q(1:3,k),base.cfg.l,zeros(3,1),base.cfg);
end
JLpDot=reshape(der6(reshape(JLp,9,5,N),base.t),3,3,5,N);
Vframes=zeros(3,5,N);Aframes=Vframes;
for k=1:N
    for r=1:4
        Vframes(:,r,k)=RW0*JLp(:,:,r,k)*base.dq(1:3,k);
        Aframes(:,r,k)=RW0*(JLp(:,:,r,k)*base.ddq(1:3,k)+JLpDot(:,:,r,k)*base.dq(1:3,k));
    end
    Vframes(:,5,k)=RW0*base.v_linear(:,k);Aframes(:,5,k)=RW0*base.a_linear(:,k);
end
Wframes=zeros(3,5,N);AlphaFrames=Wframes;
for k=1:N
    Wframes(:,1:4,k)=RW0*base.omega_braco(:,:,k);
    AlphaFrames(:,1:4,k)=RW0*base.alpha_braco(:,:,k);
    Wframes(:,5,k)=RW0*base.omega(:,k);
    AlphaFrames(:,5,k)=RW0*base.alpha(:,k);
end
m=cfgTela.m(:);if numel(m)~=3,m=ones(3,1);end
Pcm=zeros(3,4,N);
for k=1:N
    pf=Pframes(:,:,k);Pcm(:,1,k)=(pf(:,1)+pf(:,2))/2;Pcm(:,2,k)=(pf(:,2)+pf(:,3))/2;Pcm(:,3,k)=(pf(:,3)+pf(:,4))/2;
    Pcm(:,4,k)=Pcm(:,1:3,k)*m/sum(m);
end
ACm=der6(der6(Pcm,base.t),base.t);
EulerD=zeros(3,N);EulerR=zeros(3,N);
for k=1:N
    EulerD(:,k)=eulerZYX6(base.R_desejada(:,:,k));
    EulerR(:,k)=eulerZYX6(base.R_TCP(:,:,k));
end
cfg=cfgTela;cfg.intervalos=base.cfg.intervalos;cfg.qPulso0=base.cfg.qPulso0;cfg.qPulsoMin=base.cfg.qPulsoMin;cfg.qPulsoMax=base.cfg.qPulsoMax;
cfg.maxPassoAngular=base.cfg.maxPassoAngular;
cfg.interpolacaoOrientacao=base.cfg.interpolacaoOrientacao;
cfg.nGL=size(base.q,1);
TWF=[RW0*base.R0F,RW0*base.cfg.plano.origem(:)+oW;0 0 0 1];
JL=base.J(1:3,:,:);JA=base.J(4:6,:,:);Jdot=der6(JL,base.t);
saida=base;saida.cfg=cfg;saida.modoPulso=true;saida.TW0=base.TW0;saida.TWF=TWF;
saida.T01=T01;saida.T12=T12;saida.T23=T23;saida.T03=T03;saida.TTCP=TTCP;
saida.P_frames_W=Pframes;saida.v_frames_W=Vframes;saida.a_frames_W=Aframes;
saida.P_pulso_W=RW0*squeeze(base.Pontos(:,5,:))+oW;
saida.P_flange_W=RW0*squeeze(base.Pontos(:,6,:))+oW;
saida.omega_frames_W=Wframes;saida.alpha_frames_W=AlphaFrames;
saida.normal_superficie_F=base.normal_superficie_F;saida.normal_superficie_0=base.normal_superficie_0;
saida.normal_superficie_W=base.normal_superficie_W;
saida.P_cm_W=Pcm;saida.a_cm_W=ACm;saida.nomes_frames={'Base {0}','Ponto {1}','Ponto {2}','Centro do pulso {3}','Ponto terminal'};
saida.nomes_cm={'CM elo 1','CM elo 2','CM elo 3','CM total'};
saida.euler_desejado_ZYX=EulerD;saida.euler_ZYX=EulerR;
saida.JL=JL;saida.JA=JA;saida.JdotL=Jdot;saida.detJ=nan(1,N);
saida.indices_fora_sala=find(~base.dentro_sala);
end

function [T01,T12,T23]=transformacoesBaseComPulso(tipo,q,l,cfg)
% A cena, o workspace e o planejador usam a mesma direta da cadeia.
[~,~,T01,T12,T23]=fk_cadeia_aberta(tipo,q,l,zeros(3,1),cfg);
end

function T=tr6(p),T=[eye(3) p(:);0 0 0 1];end

function D=der6(Y,t)
D=zeros(size(Y));N=numel(t);
if N<2,return,end
D(:,:,1)=(Y(:,:,2)-Y(:,:,1))/(t(2)-t(1));
D(:,:,N)=(Y(:,:,N)-Y(:,:,N-1))/(t(N)-t(N-1));
for k=2:N-1,D(:,:,k)=(Y(:,:,k+1)-Y(:,:,k-1))/(t(k+1)-t(k-1));end
end

function y=desenrolarAngulo(y)
% Remove saltos de 2*pi so nas amostras validas; NaN marca amostra reprovada.
ok=isfinite(y);if nnz(ok)>1,y(ok)=unwrap(y(ok));end
end

function e=eulerZYX6(R)
e=[atan2(R(3,2),R(3,3));atan2(-R(3,1),hypot(R(1,1),R(2,1)));atan2(R(2,1),R(1,1))];
end

function plJuntas(a,t,Y,titulo,unidade,nomes)
% nomes: um rotulo por junta, com tipo e unidade (ver legendaJuntas).
cla(a);hold(a,'on');n=size(Y,1);cores=lines(n);
for i=1:n,plot(a,t,Y(i,:),'LineWidth',1.5,'Color',cores(i,:));end
grid(a,'on');title(a,titulo,'Interpreter','none');xlabel(a,'tempo [s]');ylabel(a,unidade);
legend(a,nomes(1:n),'Location','best','Interpreter','none');
end

function liberarCalculoInterface(fig,bSim,bSimFoco)
% Funcao local: onCleanup captura handles por valor, sem estado partilhado.
if ~JanelasRobotica.objeto_grafico_ativo(fig) || ...
        isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
setappdata(fig,'CalculoEmAndamento',false);
botoes={bSim,bSimFoco};
for k=1:numel(botoes)
    botao=botoes{k};
    if JanelasRobotica.objeto_grafico_ativo(botao),botao.Enable='on';end
end
end

%% Importacao de parametros da aula
function entrada=ler_mat_professor(arquivo)
% PAPEL DESTE ARQUIVO: Adapta campos usuais de um arquivo MAT recebido.
% SE O PROFESSOR PERGUNTAR: E leitura de dados, nao uma prova de que o arquivo tem todos os
% parametros fisicos; confira os campos retornados antes de usar.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% LER_MAT_PROFESSOR - prepara a leitura do .mat que sera fornecido.
% Aceita campos usuais; os nomes reais poderao ser ajustados no dia.
S=load(arquivo);
if isfield(S,'dados')
    S=S.dados;
end
entrada.robo=campo(S,{'robo','nome','manipulador'});
entrada.parametros=campo(S,{'parametros','l','comprimentos'});
entrada.Pi=campo(S,{'Pi','p_inicial','p0'});
entrada.Pf=campo(S,{'Pf','p_final','pf'});
entrada.T=campo(S,{'T','tempo','tempo_total'});
entrada.N=campo(S,{'N','amostras','numero_amostras'});
entrada.qmin=campo(S,{'qmin','q_min','limite_inferior'});
entrada.qmax=campo(S,{'qmax','q_max','limite_superior'});
end
function v=campo(S,nomes)
v=[];
for k=1:numel(nomes)
    if isfield(S,nomes{k})
        v=S.(nomes{k});
        return
    end
end
end

function ajudaCampo(texto,varargin)
% Mesmo texto de ajuda para o nome do campo e para o proprio campo.
for i=1:numel(varargin)
    if isgraphics(varargin{i}),varargin{i}.Tooltip=texto;end
end
end
