function fig=app_stewart(mostrarJanela)
% PAPEL DESTE ARQUIVO: Coordena geometria, planejamento, direta/inversa e desenho da Stewart.
% SE O PROFESSOR PERGUNTAR: As pernas fecham s_i=p+R*P_i-B_i. A inversa fornece comprimentos; a
% direta recupera a pose. Funcoes de calculo reutilizaveis estao em funcoes_stewart e
% resolver_direta_stewart.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% APP_STEWART  Simulador independente para uma plataforma de Stewart 6-UPS.
%
% A pose informada e X_TCP=[x y z phi theta psi] (m, rad).  A plataforma
% possui seis atuadores prismáticos e uma cadeia cinemática fechada.
% Os campos geométricos são editáveis para receber os dados do professor.

if verLessThan('matlab','9.7'),error('robotica:VersaoNaoSuportada','Requer MATLAB R2019b ou posterior; execute verificar_simulador_robotica(''ambiente'').');end
if nargin<1,mostrarJanela=true;end
validateattributes(mostrarJanela,{'logical'},{'scalar'});
inicioPreparacao=tic;
fig=[];
try
fig=uifigure('Visible','off','Resize','on','Name','Simulador - Plataforma de Stewart 6-UPS', ...
    'Position',JanelasRobotica.posicao_janela_segura([1000 700]),'Color',[.12 .12 .12]);
% Comeca em tamanho limitado: evita janelas excessivas e eixos minimos
% ou janelas invalidas no MATLAB Online, DPI alto e monitores pequenos.

try
    % Configuracao publica de layout; preserva o fallback se indisponivel.
    fig.AutoResizeChildren='off';
catch
end
fechando=false;setappdata(fig,'CalculoEmAndamento',false);
canvas=JanelasRobotica.area_rolavel_responsiva(fig,[900 600]);
if mostrarJanela
    canvas.Visible='off';
    avisoInicial=uilabel(fig,'Text','Abrindo a plataforma de Stewart...', ...
        'Position',[20 20 320 32],'FontColor',[.92 .92 .92]);
    fig.Visible='on';
    drawnow nocallbacks;
end
modoFoco=false;
root=uigridlayout(canvas,[1 2]); root.ColumnWidth={350,'1x'}; root.Padding=[6 6 6 6];

% Abas de configuracao no alto e acoes fixas no rodape lateral: evita
% esconder SIMULAR, PARAR e ENQUADRAR ao navegar entre as configuracoes.
left=uigridlayout(root,[2 1]); left.RowHeight={'1x',317};left.Padding=[0 0 0 0];left.RowSpacing=6;
entradas=uigridlayout(left,[2 1]);entradas.Layout.Row=1;entradas.RowHeight={66,'1x'};entradas.Padding=[0 0 0 0];
cabTarefa=uigridlayout(entradas,[2 2]);cabTarefa.RowHeight={30,30};cabTarefa.RowSpacing=4;cabTarefa.ColumnWidth={90,'1x'};cabTarefa.Padding=[0 0 0 0];
uilabel(cabTarefa,'Text','Tipo de tarefa');
catalogo=Trajetorias.catalogo();
DominioTarefa=uidropdown(cabTarefa,'Items',[{'No plano'} catalogo.superficie.rotulos],'ItemsData',[{'plano'} catalogo.superficie.valores],...
    'Value','plano','Tag','TipoTarefa','ValueChangedFcn',proteger(@mudarDominioTarefa));
tgIn=uitabgroup(entradas);tgIn.Layout.Row=2;
tabG=uitab(tgIn,'Title','Geometria'); tabP=uitab(tgIn,'Title','Plano e trajetoria');
tabW=uitab(tgIn,'Title','Celula de producao {W}');tabL=uitab(tgIn,'Title','Limites e seguranca');

tabSup=uitab(tgIn,'Title','Superficies');camposSuperficie=PaineisRobotica.painel_superficie(tabSup,[0;0;0],@ativarTarefaSuperficie,'Z',@referencialTarefaENuvem);
tabAssistencia=uitab(tgIn,'Title','Assistencia');assistencia=PaineisRobotica.painel_assistencia(tabAssistencia,@(s,e)executarBotao(@proporAlternativa,s,e),@(s,e)executarBotao(@restaurarTarefa,s,e));
abasEntrada=[tabG tabP tabW tabL tabSup tabAssistencia];
uilabel(cabTarefa,'Text','Configuracao');
atalhoAba=uidropdown(cabTarefa,'Items',[{'Ir para uma aba...'} {abasEntrada.Title}],...
    'ItemsData',0:numel(abasEntrada),'Value',0,'Tag','IrParaAbaStewart','ValueChangedFcn',proteger(@irParaAba));
ui=struct; ui.fig=fig;
ui=criarAbaGeometria(tabG,ui);
ui=criarAbaPlanejamento(tabP,ui);
ui=criarAbaCelula(tabW,ui);
ui=criarAbaLimites(tabL,ui);
% Nomes um pouco menores para caber a descricao completa de cada campo.
set(findobj([tabG tabP tabW tabL],'Type','uilabel'),'FontSize',11);
% Ajuda de cada campo: aparece ao parar o mouse sobre o nome ou o campo.
ui.of.Tooltip='ALTURA E POSICAO DO PLANO. Formato [x y z], medido a partir do centro da base fixa. O ultimo numero (z) e a ALTURA: [0 0 0.416] = plano a 41,6 cm. x e y deslocam o plano na horizontal.';
ui.modoPlano.Tooltip='Como definir a INCLINACAO do plano. Vetores: pela normal (mais facil). Euler: por tres rotacoes. Tres pontos: por tres pontos do plano. So os campos do modo escolhido ficam editaveis.';
ui.eulerPlano.Tooltip='INCLINACAO DO PLANO (modo Euler), em radianos: [rotX rotY rotZ]. [0 0 0] = plano HORIZONTAL. Primeiro valor = 1.5708 (90 graus) deixa o plano vertical.';
ui.nf.Tooltip='INCLINACAO DO PLANO (modo Vetores). Direcao perpendicular ao plano. [0 0 1] = plano HORIZONTAL (padrao). [0 1 0] ou [1 0 0] = plano vertical. Misturar valores inclina o plano, ex.: [0 0.2 1].';
ui.xfPlano.Tooltip='GIRO DO PLANO em torno da normal (modo Vetores). Diz para onde aponta o eixo x do plano, usado para medir Pi, Pf e C. Normalmente [1 0 0].';
ui.p1.Tooltip='Modo Tres pontos: P1 vira a origem do plano (posicao/altura). Tres pontos [x y z] nao alinhados definem a inclinacao.';
ui.p2.Tooltip='Modo Tres pontos: P1->P2 vira o eixo x do plano.';
ui.p3.Tooltip='Modo Tres pontos: terceiro ponto, fora da linha P1-P2, que fecha o plano.';
ui.pif.Tooltip='ONDE O PERCURSO COMECA, medido DENTRO do plano a partir da origem do plano: [x y 0]. O terceiro valor fica 0.';
ui.pff.Tooltip='ONDE O PERCURSO TERMINA, medido DENTRO do plano a partir da origem do plano: [x y 0].';
ui.eulerI.Tooltip='Angulos [rotX rotY rotZ] da plataforma no INICIO (modo Manual). Tambem e a orientacao usada no corte do espaco de trabalho.';
ui.eulerF.Tooltip='Angulos [rotX rotY rotZ] da plataforma no FIM do percurso (modo Manual).';
ui.caminho.Tooltip='FORMATO do caminho no plano: reta, parabola, varias retas, arco, circulo, elipse, poligonos...';
ui.perfil.Tooltip='Como a velocidade varia no tempo. Quintico: comeca e termina parado e suave (recomendado).';
ui.tempo.Tooltip='Quanto tempo a plataforma leva para ir do inicio ao fim do percurso.';
ui.amostras.Tooltip='Em quantos pontos o caminho e dividido para calcular as pernas. Mais amostras = curva mais fina, mas mais lento.';
ui.vel.Tooltip='So muda a velocidade do desenho na tela. Nao altera o tempo nem os calculos.';
ui.ctrl.Tooltip='Ponto auxiliar dentro do plano [x y 0]. Parabola: ponto de controle. Arco, circulo, elipse e poligonos: centro. Nao e usado na reta.';
ui.listaPontos.Tooltip='Pontos [x y 0] dentro do plano, separados por ponto e virgula. Usados nas opcoes de varias retas e curvas por pontos.';
ui.rb.Tooltip='Distancia do centro da base ate as juntas de baixo das pernas.';
ui.rp.Tooltip='Distancia do centro da plataforma ate as juntas de cima das pernas.';
ui.ab.Tooltip='Angulo entre as duas pernas de cada par, na base. Em graus.';
ui.ap.Tooltip='Angulo entre as duas pernas de cada par, na plataforma. Em graus.';
ui.l0.Tooltip='Comprimento fixo descontado de cada perna [L01 ... L06]. Com 0, q e o comprimento total da perna.';
ui.ecc.Tooltip='Vetor [x y z] do centro da plataforma ate a ponta da ferramenta, nos eixos da plataforma.';
ui.mBase.Tooltip='Usada so no centro de massa. Nao altera a cinematica.';
ui.mPlataforma.Tooltip='Usada so no centro de massa. Nao altera a cinematica.';
ui.ow0.Tooltip='Onde a base da plataforma fica dentro da sala, [x y z] em metros.';
ui.ew0.Tooltip='Giro da base na sala, [rotX rotY rotZ] em radianos. [0 0 0] = base reta.';
ui.wmin.Tooltip='Canto mais baixo [x y z] da sala (caixa cinza). A plataforma e o percurso devem ficar dentro.';
ui.wmax.Tooltip='Canto mais alto [x y z] da sala (caixa cinza).';
ui.qmin.Tooltip='Menor comprimento de cada uma das 6 pernas. Se o percurso pedir menos, e reprovado.';
ui.qmax.Tooltip='Maior comprimento de cada uma das 6 pernas. Se o percurso pedir mais, e reprovado.';
ui.condmax.Tooltip='Acima deste valor de cond(J) a pose e considerada perto de singularidade e reprovada.';
ui.tol.Tooltip='Erro aceito pela cinematica direta iterativa (Newton-Raphson com passo DLS) ao parar.';
ui.rbRotulo.Tooltip='Distancia do centro da base ate as juntas de baixo das pernas.';
ui.rpRotulo.Tooltip='Distancia do centro da plataforma ate as juntas de cima das pernas.';
ui.abRotulo.Tooltip='Angulo entre as duas pernas de cada par, na base. Em graus.';
ui.apRotulo.Tooltip='Angulo entre as duas pernas de cada par, na plataforma. Em graus.';
ui.l0Rotulo.Tooltip='Comprimento fixo descontado de cada perna [L01 ... L06]. Com 0, q e o comprimento total da perna.';
ui.eccRotulo.Tooltip='Vetor [x y z] do centro da plataforma ate a ponta da ferramenta, nos eixos da plataforma.';
ui.mBaseRotulo.Tooltip='Usada so no centro de massa. Nao altera a cinematica.';
ui.mPlataformaRotulo.Tooltip='Usada so no centro de massa. Nao altera a cinematica.';

actions=uipanel(left,'Title','Acoes e camera','ForegroundColor',[.9 .9 .9],...
    'BackgroundColor',[.13 .14 .17]);actions.Layout.Row=2;
try
    actions.Scrollable='on';
catch
end
% Cinco linhas compactas deixam o botao de espaco de trabalho visivel
% mesmo quando a janela tem pouca altura ou DPI alto.
ga=uigridlayout(actions,[7 2]); ga.RowHeight={32,32,32,32,32,32,'1x'};ga.RowSpacing=4;ga.Padding=[6 6 6 6]; ga.ColumnWidth={'1x','1x'};
ui.btSim=uibutton(ga,'Tag','SimularStewart','Text','SIMULAR','ButtonPushedFcn',proteger(@simular)); ui.btSim.Layout.Row=1; ui.btSim.Layout.Column=1;
b=uibutton(ga,'Text','Usar geometria padrão','ButtonPushedFcn',proteger(@valoresPadrao)); b.Layout.Row=1; b.Layout.Column=2;
ui.btParar=uibutton(ga,'Tag','PausarStewart','Text','PARAR','ButtonPushedFcn',proteger(@pararAnimacao)); ui.btParar.Layout.Row=2; ui.btParar.Layout.Column=1;
bReiniciar=uibutton(ga,'Text','REINICIAR','Tag','ReiniciarStewart','ButtonPushedFcn',proteger(@reiniciar)); bReiniciar.Layout.Row=2; bReiniciar.Layout.Column=2;
b=uibutton(ga,'Text','Zoom +','ButtonPushedFcn',proteger(@(~,~)zoomCamera(0.8))); b.Layout.Row=3; b.Layout.Column=1;
b=uibutton(ga,'Text','Zoom -','ButtonPushedFcn',proteger(@(~,~)zoomCamera(1.25))); b.Layout.Row=3; b.Layout.Column=2;
b=uibutton(ga,'Text','Enquadrar','ButtonPushedFcn',proteger(@(~,~)desenharAtual(true))); b.Layout.Row=4; b.Layout.Column=1;
b=uibutton(ga,'Text','Exportar .mat','ButtonPushedFcn',proteger(@exportarMAT)); b.Layout.Row=4; b.Layout.Column=2;
ui.btEspaco=uibutton(ga,'Tag','WorkspaceStewart','Text','Espaco de trabalho','ButtonPushedFcn',proteger(@mostrarEspacoTrabalho));ui.btEspaco.Layout.Row=5;ui.btEspaco.Layout.Column=[1 2];
ui.status=uitextarea(ga,'Value','Configure os dados e clique em SIMULAR.','Editable','off','FontName','Arial','FontSize',11);
ui.status.Layout.Row=7; ui.status.Layout.Column=[1 2];
% Cores funcionais moderadas: calculo, interrupcao e exploracao visual
% ficam identificaveis sem transformar a lateral em uma paleta chamativa.
try
    ui.btSim.BackgroundColor=[.08 .42 .72];ui.btSim.FontColor=[1 1 1];
    ui.btParar.BackgroundColor=[.52 .16 .16];ui.btParar.FontColor=[1 1 1];
    ui.btEspaco.BackgroundColor=[.08 .38 .43];ui.btEspaco.FontColor=[1 1 1];
catch
end

% Abas por familia, como no simulador de cadeia aberta. Isso reduz a
% faixa superior e deixa os graficos de mesma natureza juntos.
visual=uigridlayout(root,[3 1]);visual.Layout.Column=2;
visual.RowHeight={34,0,'1x'};visual.Padding=[0 0 0 0];
barraVisual=uigridlayout(visual,[1 5]);barraVisual.Padding=[0 0 0 0];
barraVisual.ColumnWidth={190,'1x',0,0,0};
uidropdown(barraVisual,'Items',{'Configuracao e graficos','Foco nos graficos'},...
    'Value','Configuracao e graficos','ValueChangedFcn',proteger(@mudarVisualizacao));
uilabel(barraVisual,'Text','Graficos por assunto nas abas abaixo','FontSize',11);
bSimFoco=uibutton(barraVisual,'Text','SIMULAR','Visible','off','ButtonPushedFcn',proteger(@simular));
bPausaFoco=uibutton(barraVisual,'Text','Pausar / continuar','Visible','off','ButtonPushedFcn',proteger(@pararAnimacao));
bReiniciarFoco=uibutton(barraVisual,'Text','REINICIAR','Visible','off','ButtonPushedFcn',proteger(@reiniciar));
tg=uitabgroup(visual);tg.Layout.Row=3;
tab3=uitab(tg,'Title','Animacao 3D');
tabAtuadores=uitab(tg,'Title','Atuadores'); subAtuadores=criarGrupoSubabas(tabAtuadores);
tabQ=uitab(subAtuadores,'Title','Comprimentos q');
tabDQ=uitab(subAtuadores,'Title','Velocidade');
tabDDQ=uitab(subAtuadores,'Title','Aceleracao');
tabPonto=uitab(tg,'Title','Ponto terminal'); subPonto=criarGrupoSubabas(tabPonto);
tabV=uitab(subPonto,'Title','Velocidade');
tabA=uitab(subPonto,'Title','Aceleracao');
tabPose=uitab(subPonto,'Title','Pose / Euler');
tabEstrutura=uitab(tg,'Title','Pontos e massas'); subEstrutura=criarGrupoSubabas(tabEstrutura);
tabPontos=uitab(subEstrutura,'Title','Pontos B/P');
tabCM=uitab(subEstrutura,'Title','Centro de massa');
tabAnalise=uitab(tg,'Title','Analise'); subAnalise=criarGrupoSubabas(tabAnalise);
tabS=uitab(subAnalise,'Title','Singularidade');
tabC=uitab(subAnalise,'Title','Comparacao');
tab2=uitab(subAnalise,'Title','Animacao 2D (F)');
tabPerfil=uitab(subAnalise,'Title','Perfil / arranque');
tabDados=uitab(tg,'Title','Dados e ajuda'); subDados=criarGrupoSubabas(tabDados);
tabM=uitab(subDados,'Title','Matrizes');
tabJ=uitab(subDados,'Title','Jacobianos');
tabE=uitab(subDados,'Title','Equacoes');
tabR=uitab(subDados,'Title','Resumo');
tabH=uitab(subDados,'Title','Ajuda');
ax3=criarEixo(tab3);estilizarEixoDoApp(ax3);ax3.Tag='EixoStewart3D'; ui.ax3=ax3;
gPontos=uigridlayout(tabPontos,[2 1]);gPontos.RowHeight={34,'1x'};gPontos.Padding=[8 8 8 8];
topPontos=uigridlayout(gPontos,[1 2]);topPontos.Padding=[0 0 0 0];topPontos.RowHeight={'1x'};topPontos.ColumnWidth={150,'1x'};
uilabel(topPontos,'Text','Ponto para exibir');
ui.selPonto=uidropdown(topPontos,'Items',{'Base B1','Base B2','Base B3','Base B4','Base B5','Base B6','Plataforma P1','Plataforma P2','Plataforma P3','Plataforma P4','Plataforma P5','Plataforma P6','Centro da plataforma','Ponto terminal'},'ItemsData',1:14,'Value',13,'ValueChangedFcn',proteger(@desenharPontoEstrutura));

gCM=uigridlayout(tabCM,[2 1]);gCM.RowHeight={34,'1x'};gCM.Padding=[8 8 8 8];
topCM=uigridlayout(gCM,[1 2]);topCM.Padding=[0 0 0 0];topCM.RowHeight={'1x'};topCM.ColumnWidth={150,'1x'};
uilabel(topCM,'Text','Centro para exibir');
ui.selCM=uidropdown(topCM,'Items',{'CM base fixa','CM plataforma movel','CM total base + plataforma'},'ItemsData',1:3,'Value',3,'ValueChangedFcn',proteger(@desenharCentroMassa));

subPerfil=criarGrupoSubabas(tabPerfil);
tabPerfilS=uitab(subPerfil,'Title','Avanco s');
tabPerfilSD=uitab(subPerfil,'Title','Velocidade');
tabPerfilSDD=uitab(subPerfil,'Title','Aceleracao');
tabPerfilJ=uitab(subPerfil,'Title','Arranque / jerk');
% Cada grupo informa a folha selecionada. Eixos secundarios so sao
% materializados ao consultar resultados, inclusive na primeira simulacao.
tg.SelectionChangedFcn=proteger(@desenharGraficos);
for grupo=[subAtuadores subPonto subEstrutura subAnalise subPerfil]
    grupo.SelectionChangedFcn=proteger(@desenharGraficos);
end
versaoResultados=0;
gm=uigridlayout(tabM,[2 1]); gm.RowHeight={38,'1x'};
top=uigridlayout(gm,[1 3]);top.Padding=[0 0 0 0];top.RowHeight={'1x'}; top.ColumnWidth={85,105,'1x'};
uilabel(top,'Text','Amostra'); ui.indice=uispinner(top,'Tag','AmostraStewart','Limits',[1 Inf],'Value',1,'Enable','off','Step',1,'ValueChangedFcn',proteger(@mostrarMatrizes));
ui.infoMat=uilabel(top,'Text','Simule para calcular as matrizes.');
ui.textoMat=uitextarea(gm,'Editable','off','FontName','Consolas','FontSize',12);
gj=uigridlayout(tabJ,[2 1]);gj.RowHeight={38,'1x'};topJ=uigridlayout(gj,[1 3]);topJ.Padding=[0 0 0 0];topJ.RowHeight={'1x'};topJ.ColumnWidth={85,105,'1x'};
uilabel(topJ,'Text','Amostra');ui.indiceJ=uispinner(topJ,'Limits',[1 Inf],'Value',1,'Enable','off','Step',1,'ValueChangedFcn',proteger(@mostrarJacobiano));
ui.infoJ=uilabel(topJ,'Text','Simule para calcular o Jacobiano.');ui.textoJ=uitextarea(gj,'Editable','off','FontName','Consolas','FontSize',12);
ui.textoE=PaineisRobotica.painel_documentacao(tabE,'Equacoes da Stewart');
ui.textoR=PaineisRobotica.painel_documentacao(tabR,'Resumo da simulacao');
ui.textoH=PaineisRobotica.painel_documentacao(tabH,'Ajuda por assunto');

dados=[];workspaceFig=[];workspaceCfg=[]; timerAnim=[]; indiceAnim=1; estado='inativo';estadoReproducao(estado);
cena=[];cena2=[];relogioAnim=[];tempoRetomada=0;velocidadeAnim=1;ultimoTexto=-inf;
valoresPadrao();mudarDominioTarefa([],[]);
fig.CloseRequestFcn=@fechar;fig.DeleteFcn=@quandoExcluir;
JanelasRobotica.aplicar_tema_escuro(fig);
fig.SizeChangedFcn=@ajustarLayout;
ajustarLayout();
if mostrarJanela
    delete(avisoInicial);
    canvas.Visible='on';
    drawnow nocallbacks;
end
setappdata(fig,'TempoPreparacaoSegundos',toc(inicioPreparacao));
if mostrarJanela
    fprintf('[INFO] Interface preparada em %.2f s (tempo do codigo; renderizacao web adicional).\n',getappdata(fig,'TempoPreparacaoSegundos'));
end
catch ME
    JanelasRobotica.registrar_erro_simulador(ME,'Inicializacao: app_stewart.m');
    if isgraphics(fig),JanelasRobotica.fechar_janela_segura(fig);end
    rethrow(ME);
end

    function irParaAba(~,~)
        i=atalhoAba.Value;if i==0,return,end
        tgIn.SelectedTab=abasEntrada(i);
        if i==5,camposSuperficie.mostrar();elseif i==6,assistencia.mostrar();end
        atalhoAba.Value=0;
    end

    function ui=criarAbaGeometria(parent,ui)
        p=criarConteudoRolavel(parent,285);
        % Linhas compactas mais rolagem na propria guia: mantem todos os
        % campos acessiveis tambem com DPI alto e monitor de pouca altura.
        g=uigridlayout(p,[10 2]); g.RowHeight=repmat({24},1,10); g.ColumnWidth={185,'1x'}; g.Padding=[10 8 10 6];g.RowSpacing=2;
        campo('Tipo','Stewart 6-UPS (6P)',false);
        campo('Raio da base fixa [m]','0.40',true,'rb');
        campo('Raio da plataforma móvel [m]','0.32',true,'rp');
        campo('Abertura dos pares na base [°]','20',true,'ab');
        campo('Abertura pares na plataforma [°]','15',true,'ap');
        campo('Parte fixa das pernas L0 [m]','[0 0 0 0 0 0]',true,'l0');
        campo('Desvio da ponta (TCP) [m]','[0 0 0]',true,'ecc');
        campo('Massa da base [kg]','8',true,'mBase');
        campo('Massa da plataforma [kg]','4',true,'mPlataforma');
        uilabel(g,'Text','Convenção: ZYX','FontColor',[.75 .75 .75]);
        uilabel(g,'Text','X=[x y z phi theta psi]','FontColor',[.75 .75 .75]);
        function campo(nome,valor,editavel,chave)
            hRotulo=uilabel(g,'Text',nome);
            if editavel
                ui.(chave)=uieditfield(g,'text','Value',valor);
                ui.([chave 'Rotulo'])=hRotulo;
            else
                uieditfield(g,'text','Value',valor,'Editable','off');
            end
        end
    end

    function ui=criarAbaPlanejamento(parent,ui)
        p=criarConteudoRolavel(parent,640);
        % Campos compactos: todos os dados do planejamento cabem na guia
        % antes do painel de acoes, mesmo com escala/DPI alto.
        % Quatro blocos na ordem em que a tarefa e definida: plano, percurso,
        % orientacao da ferramenta e tempo. Os campos sao habilitados por modo,
        % sem esconder linhas, entao a ordem das linhas pode mudar livremente.
        g=uigridlayout(p,[27 2]); g.RowHeight=repmat({22},1,27); g.ColumnWidth={180,'1x'}; g.Padding=[8 4 8 4];g.RowSpacing=1;
        corTitulo=[.45 .75 1];
        tituloBloco=uilabel(g,'Text','1) PLANO: posição, altura e inclinação','FontWeight','bold','FontColor',corTitulo,'Tag','TituloBloco');tituloBloco.Layout.Column=[1 2];
        uilabel(g,'Text','POSIÇÃO/ALTURA do plano [m]','Tooltip','ALTURA E POSICAO DO PLANO. Formato [x y z], medido a partir do centro da base fixa. O ultimo numero (z) e a ALTURA: [0 0 0.416] = plano a 41,6 cm. x e y deslocam o plano na horizontal.');ui.of=uieditfield(g,'text','Value','[0 0 0]');
        uilabel(g,'Text','INCLINAÇÃO: definir por','Tooltip','Como definir a INCLINACAO do plano. Vetores: pela normal (mais facil). Euler: por tres rotacoes. Tres pontos: por tres pontos do plano. So os campos do modo escolhido ficam editaveis.');ui.modoPlano=uidropdown(g,'Items',{'Vetores (normal e x_F)','Euler ZYX','Tres pontos: P1, P2, P3'},'Value','Vetores (normal e x_F)','ValueChangedFcn',proteger(@atualizarModoPlano));
        uilabel(g,'Text','Inclinação por ângulos [rad]','Tooltip','INCLINACAO DO PLANO (modo Euler), em radianos: [rotX rotY rotZ]. [0 0 0] = plano HORIZONTAL. Primeiro valor = 1.5708 (90 graus) deixa o plano vertical.');ui.eulerPlano=uieditfield(g,'text','Value','[0 0 0]');
        uilabel(g,'Text','INCLINAÇÃO: normal','Tooltip','INCLINACAO DO PLANO (modo Vetores). Direcao perpendicular ao plano. [0 0 1] = plano HORIZONTAL (padrao). [0 1 0] ou [1 0 0] = plano vertical. Misturar valores inclina o plano, ex.: [0 0.2 1].');ui.nf=uieditfield(g,'text','Value','[0 0 1]');
        uilabel(g,'Text','Giro do plano: eixo x_F','Tooltip','GIRO DO PLANO em torno da normal (modo Vetores). Diz para onde aponta o eixo x do plano, usado para medir Pi, Pf e C. Normalmente [1 0 0].');ui.xfPlano=uieditfield(g,'text','Value','[1 0 0]');
        uilabel(g,'Text','Ponto 1 do plano [m]','Tooltip','Modo Tres pontos: P1 vira a origem do plano (posicao/altura). Tres pontos [x y z] nao alinhados definem a inclinacao.');ui.p1=uieditfield(g,'text','Value','[0 0 0]');
        uilabel(g,'Text','Ponto 2 do plano [m]','Tooltip','Modo Tres pontos: P1->P2 vira o eixo x do plano.');ui.p2=uieditfield(g,'text','Value','[1 0 0]');
        uilabel(g,'Text','Ponto 3 do plano [m]','Tooltip','Modo Tres pontos: terceiro ponto, fora da linha P1-P2, que fecha o plano.');ui.p3=uieditfield(g,'text','Value','[0 1 0]');
        tituloBloco=uilabel(g,'Text','2) PERCURSO: caminho do TCP dentro do plano','FontWeight','bold','FontColor',corTitulo,'Tag','TituloBloco');tituloBloco.Layout.Column=[1 2];
        uilabel(g,'Text','FORMA do percurso','Tooltip','FORMATO do caminho no plano: reta, parabola, varias retas, arco, circulo, elipse, poligonos...');ui.caminho=uidropdown(g,...
            'Items',catalogo.plano.rotulos,'ItemsData',catalogo.plano.valores,'Value','reta','Tag','CaminhoPlano');
        uilabel(g,'Text','INICIO do percurso Pi [m]','Tooltip','ONDE O PERCURSO COMECA, medido DENTRO do plano a partir da origem do plano: [x y 0]. O terceiro valor fica 0.');ui.pif=uieditfield(g,'text','Value','[-0.04 -0.032 0]');
        uilabel(g,'Text','FIM do percurso Pf [m]','Tooltip','ONDE O PERCURSO TERMINA, medido DENTRO do plano a partir da origem do plano: [x y 0].');ui.pff=uieditfield(g,'text','Value','[0.048 0.04 0]');
        uilabel(g,'Text','Ponto C: centro/controle [m]','Tooltip','Ponto auxiliar dentro do plano [x y 0]. Parabola: ponto de controle. Arco, circulo, elipse e poligonos: centro. Nao e usado na reta.'); ui.ctrl=uieditfield(g,'text','Value','[0 0.072 0]');
        uilabel(g,'Text','Lista de pontos [m]','Tooltip','Pontos [x y 0] dentro do plano, separados por ponto e virgula. Usados nas opcoes de varias retas e curvas por pontos.');ui.listaPontos=uieditfield(g,'text','Value','[-0.04 -0.032 0;0 0 0;0.048 0.04 0]');
        uilabel(g,'Text','Importar pontos');ui.importarPontos=uibutton(g,'Text','Importar tabela/CSV','ButtonPushedFcn',proteger(@importarPontosPlano));
        uilabel(g,'Text','CLICAR no plano','Tooltip','Escolha o percurso clicando no desenho do plano, em vez de digitar coordenadas.');
        gcl=uigridlayout(g,[1 2]);gcl.Padding=[0 0 0 0];gcl.ColumnSpacing=4;
        ui.clicarExtremos=uibutton(gcl,'Text','Início e fim','ButtonPushedFcn',proteger(@clicarExtremosPlano),...
            'Tooltip','Abre o plano: 1o clique = INICIO Pi, 2o clique = FIM Pf. Verde = onde a plataforma alcanca (mostre o espaco de trabalho antes).');
        ui.marcarPontos=uibutton(gcl,'Text','Vários pontos','ButtonPushedFcn',proteger(@marcarPontosPlano),...
            'Tooltip','Abre o plano para clicar varios pontos em ordem (Enter conclui). Cria uma polilinha/curva por pontos.');
        uilabel(g,'Text','Observacao'); uilabel(g,'Text','Pi, Pf e C tem z_F=0','FontColor',[.75 .75 .75]);
        tituloBloco=uilabel(g,'Text','3) ORIENTAÇÃO da ferramenta ao longo do percurso','FontWeight','bold','FontColor',corTitulo,'Tag','TituloBloco');tituloBloco.Layout.Column=[1 2];
        uilabel(g,'Text','Orientação da ferramenta','Tooltip','Superficie: o eixo z da ferramenta segue a normal e o x a tangente do caminho. Manual: usa os angulos Euler de inicio e fim abaixo.');ui.orientacao=uidropdown(g,'Items',{'Manual: Euler','Superficie: normal e tangente'},'ItemsData',{'manual','superficie'},'Value','superficie');
        ui.orientacao.Tooltip='Na Stewart, z_TCP segue a normal e x_TCP a tangente. Euler inicial define tambem a orientacao fixa do corte de workspace.';
        uilabel(g,'Text','Plataforma no início [rad]','Tooltip','Angulos [rotX rotY rotZ] da plataforma no INICIO (modo Manual). Tambem e a orientacao usada no corte do espaco de trabalho.');ui.eulerI=uieditfield(g,'text','Value','[0 0 0]');
        uilabel(g,'Text','Plataforma no fim [rad]','Tooltip','Angulos [rotX rotY rotZ] da plataforma no FIM do percurso (modo Manual).');ui.eulerF=uieditfield(g,'text','Value','[0.04 -0.03 0.05]');
        tituloBloco=uilabel(g,'Text','4) TEMPO: lei de movimento e amostragem','FontWeight','bold','FontColor',corTitulo,'Tag','TituloBloco');tituloBloco.Layout.Column=[1 2];
        uilabel(g,'Text','Perfil de velocidade','Tooltip','Como a velocidade varia no tempo. Quintico: comeca e termina parado e suave (recomendado).'); ui.perfil=uidropdown(g,...
            'Items',{'Cubico (3a ordem)','Quintico (5a ordem)','Setimo grau (7a ordem)','LSPB: parabola-reta-parabola'},...
            'ItemsData',{'cubica','quinta','setima','reta_parabola_reta'},'Value','quinta');
        uilabel(g,'Text','Duração do movimento [s]','Tooltip','Quanto tempo a plataforma leva para ir do inicio ao fim do percurso.'); ui.tempo=uieditfield(g,'numeric','Value',5,'Limits',[0.1 inf]);
        uilabel(g,'Text','Número de amostras','Tooltip','Em quantos pontos o caminho e dividido para calcular as pernas. Mais amostras = curva mais fina, mas mais lento.'); ui.amostras=uieditfield(g,'numeric','Value',151,'Limits',[20 2000],'RoundFractionalValues','on');
        uilabel(g,'Text','Velocidade da animação','Tooltip','So muda a velocidade do desenho na tela. Nao altera o tempo nem os calculos.'); ui.vel=uidropdown(g,'Items',{'0.25x','0.5x','1x','2x','4x'},'Value','1x');
    end

    function ui=criarAbaCelula(parent,ui)
        p=criarConteudoRolavel(parent,125);
        g=uigridlayout(p,[4 2]);g.RowHeight=repmat({24},1,4);g.ColumnWidth={175,'1x'};g.Padding=[10 8 10 6];g.RowSpacing=2;
        uilabel(g,'Text','Posição da base na sala [m]','Tooltip','Onde a base da plataforma fica dentro da sala, [x y z] em metros.');ui.ow0=uieditfield(g,'text','Value','[0 0 0]');
        uilabel(g,'Text','Giro da base na sala [rad]','Tooltip','Giro da base na sala, [rotX rotY rotZ] em radianos. [0 0 0] = base reta.');ui.ew0=uieditfield(g,'text','Value','[0 0 0]');
        uilabel(g,'Text','Sala: canto mínimo [m]','Tooltip','Canto mais baixo [x y z] da sala (caixa cinza). A plataforma e o percurso devem ficar dentro.');ui.wmin=uieditfield(g,'text','Value','[-1 -1 0]');
        uilabel(g,'Text','Sala: canto máximo [m]','Tooltip','Canto mais alto [x y z] da sala (caixa cinza).');ui.wmax=uieditfield(g,'text','Value','[1 1 1.12]');
    end

    function ui=criarAbaLimites(parent,ui)
        p=criarConteudoRolavel(parent,230);
        g=uigridlayout(p,[7 2]); g.RowHeight={24,24,24,24,24,24,48}; g.ColumnWidth={185,'1x'}; g.Padding=[10 8 10 6];g.RowSpacing=2;
        uilabel(g,'Text','Perna mais curta permitida [m]','Tooltip','Menor comprimento de cada uma das 6 pernas. Se o percurso pedir menos, e reprovado.'); ui.qmin=uieditfield(g,'text','Tag','CursoMinStewart','Value','[0.28 0.28 0.28 0.28 0.28 0.28]');
        uilabel(g,'Text','Perna mais longa permitida [m]','Tooltip','Maior comprimento de cada uma das 6 pernas. Se o percurso pedir mais, e reprovado.'); ui.qmax=uieditfield(g,'text','Tag','CursoMaxStewart','Value','[0.72 0.72 0.72 0.72 0.72 0.72]');
        uilabel(g,'Text','Método singular'); ui.metodo=uidropdown(g,'Items',{'DLS'},'Value','DLS');
        uilabel(g,'Text','Lambda DLS'); ui.lambda=uieditfield(g,'numeric','Value',0.01,'Limits',[1e-6 inf]);
        uilabel(g,'Text','Limite de condicionamento','Tooltip','Acima deste valor de cond(J) a pose e considerada perto de singularidade e reprovada.'); ui.condmax=uieditfield(g,'numeric','Value',1e4,'Limits',[10 inf]);
        uilabel(g,'Text','Tolerância da direta','Tooltip','Erro aceito pela cinematica direta iterativa (Newton-Raphson com passo DLS) ao parar.'); ui.tol=uieditfield(g,'numeric','Value',1e-8,'Limits',[1e-12 inf]);
        uilabel(g,'Text','Nota'); ui.notaSeguranca=uilabel(g,'Text','cond(J) alta indica sensibilidade a erros nos comprimentos. Confira a pose e os cursos.','FontColor',[.75 .75 .75],'WordWrap','on');
    end

    function conteudo=criarConteudoRolavel(parent,altura)
        conteudo=JanelasRobotica.area_rolavel_responsiva(parent,[365 altura]);
    end

    function valoresPadrao(varargin)
        ui.orientacao.Value='superficie';
        ui.rb.Value='0.40'; ui.rp.Value='0.32'; ui.ab.Value='20'; ui.ap.Value='15'; ui.l0.Value='[0 0 0 0 0 0]'; ui.ecc.Value='[0 0 0]';ui.mBase.Value='8';ui.mPlataforma.Value='4';
        ui.of.Value='[0 0 0.416]';ui.modoPlano.Value='Vetores (normal e x_F)';ui.eulerPlano.Value='[0 0 0]';ui.nf.Value='[0 0 1]';ui.xfPlano.Value='[1 0 0]';ui.p1.Value='[0 0 0.416]';ui.p2.Value='[1 0 0.416]';ui.p3.Value='[0 1 0.416]';ui.pif.Value='[-0.04 -0.032 0]';ui.pff.Value='[0.048 0.04 0]';ui.eulerI.Value='[0 0 0]';ui.eulerF.Value='[0.04 -0.03 0.05]';ui.ctrl.Value='[0 0.072 0]';
        ui.ow0.Value='[0 0 0]';ui.ew0.Value='[0 0 0]';ui.wmin.Value='[-1 -1 0]';ui.wmax.Value='[1 1 1.12]';
        ui.qmin.Value='[0.28 0.28 0.28 0.28 0.28 0.28]'; ui.qmax.Value='[0.72 0.72 0.72 0.72 0.72 0.72]';
        ui.status.Value='Escala didatica de bancada carregada (80% da geometria anterior). Confira a viabilidade ao editar TCP, orientacao ou cursos.';
        atualizarModoPlano();
        PaineisRobotica.painel_documentacao(ui.textoH,{...
            'Fluxo: primeiro geometria/cursos e workspace. O primeiro SIMULAR mostra a casca e encerra a etapa 1; so o proximo clique planeja a trajetoria. Alterar a geometria ou orientacao do corte exige novo workspace.',...
            'AJUDA DOS CAMPOS EDITAVEIS - PLATAFORMA DE STEWART 6-UPS',...
            '## GEOMETRIA E MASSAS',...
            'Dimensoes didaticas de bancada, sem modelo comercial associado. Base, plataforma, alturas, caminho e cursos foram reduzidos juntos para preservar as proporcoes; limites de juntas passivas e colisoes nao sao certificados.',...
            'Raio da base fixa [m]: distancia do centro {0} aos seis pontos B_i da base fixa.',...
            'Raio da plataforma móvel [m]: distancia do centro da plataforma aos seis pontos P_i locais.',...
            'Abertura dos pares na base / na plataforma [graus]: abertura angular de cada par de juntas. Estes dois campos sao em graus; os Euler sao em radianos.',...
            'Parte fixa das pernas L0 [m]: [L01 ... L06], comprimento fixo subtraido de cada perna. Com L0=0, q_i e o comprimento total da perna.',...
            'Desvio da ponta (TCP) [m]: vetor local da plataforma ate a ponta TCP. A pose da plataforma e a pose do TCP menos R*e.',...
            'Massa da base / Massa da plataforma [kg]: usadas somente para o centro de massa simplificado. A base e concentrada no centro da base; a plataforma, no seu centro geometrico. As massas das seis pernas ainda nao entram neste calculo.',...
            '## PLANO E REFERENCIAIS',...
            'Orientacao do plano: escolha Vetores para usar normal z_F e direcao x_F; Euler ZYX para usar somente Euler; ou Tres pontos para informar P1, P2 e P3 em {0}. Neste ultimo modo, O_F=P1, x_F aponta P1->P2 e normal=(P2-P1)x(P3-P1). Use apenas o metodo selecionado.',...
            'Em Vetores, z_F e perpendicular ao plano e x_F fica dentro dele, portanto x_F nao pode ser paralelo a normal. Em Euler, [phi theta psi] gira o referencial {F} por Rz(psi)*Ry(theta)*Rx(phi).',...
            'P1, P2 e P3: tres pontos distintos e nao colineares em {0}; eles definem o plano por uma forma alternativa aos vetores/Euler.',...
            '## CAMINHO E ORIENTACAO',...
            'Pi e Pf em F [m]: pontos inicial/final da trajetoria; o terceiro valor deve ser zero para a reta permanecer no plano.',...
            'Euler inicial/final da plataforma [rad]: [phi theta psi]=[roll pitch yaw] da parte movel. Eles nao inclinam o plano; orientam a plataforma ao longo da trajetoria.',...
            'Controle C em F [m]: ponto de controle usado somente na parabola e nos trechos reta-parabola-reta; use z_F=0.',...
            'Triades 3D: X vermelho, Y verde, Z azul. A triade curta acompanha a direta; a longa mostra a orientacao pedida.',...
            'Tipo de tarefa: No plano usa o seletor Percurso no plano; Escolha a superficie pelo nome para editar seus parametros UV. O referencial {F}, perfil e tempo sao compartilhados.',...
            'Percursos planares incluem reta, parabola, varias retas, spline C2, arco, circulo, elipse e figuras regulares. Lista de pontos pode ser digitada, importada ou marcada por mouse.',...
            'C: controle da parabola/RPR, ponto intermediario do arco, centro do circulo/elipse/poligono. Elipse usa Pi-C e Pf-C como semieixos perpendiculares.',...
            'Orientacao da ferramenta: Manual usa Euler; Superficie alinha z_TCP com a normal e x_TCP com a tangente. O corte de workspace usa sempre o campo Euler inicial / corte.',...
            'Tangente: o app informa nos Dados e ajuda a tangente no inicio e no fim. Como Pi, Pf e C tem z_F=0, toda tangente e perpendicular a normal do plano; em reta ela e constante, em curva ela varia.',...
            'Aba Pontos e massas: mostra cada ponto B_i da base, A_i da plataforma, o centro da plataforma e o ponto terminal em W. O centro de massa e um modelo concentrado: base em O_W0 e plataforma no centro movel; as pernas nao entram no calculo.',...
            '## ORIENTACAO',...
            'Na aba Assistencia: Menor rotacao SO3 evita a volta longa entre +179 e -179 graus. Euler ZYX (voltas explicitas) preserva diferencas como 0 a 720 graus, sujeitas a alcance e limites.',...
            'Derivadas angulares sao calculadas da rotacao; salto de representacao Euler nao significa salto fisico. Avisos persistem na barra de status e nos dados exportados.',...
            '## TEMPO E AMOSTRAGEM',...
            'Perfil de velocidade: cubico zera velocidade nas pontas; quintico tambem zera aceleracao; setimo tambem zera jerk; LSPB significa parabola-reta-parabola no TEMPO e tem velocidade constante no meio.',...
            'Tempo e Amostras: definem duracao e resolucao. Mais amostras deixam graficos/animacao mais suaves, mas nao mudam a trajetoria teorica.',...
            '## ASSISTENCIA',...
            'Aba Assistencia: ajuste de duracao preserva geometria; limites de velocidade/aceleracao usam m/s e m/s^2 por perna. [] desabilita. O fator temporal nao remove singularidades.',...
            'Analisar e propor testa alternativas limitadas e pede sua escolha. Pedido original pode ser restaurado e aparece na Comparacao. Nao certifica colisoes ou juntas passivas.',...
            '## LIMITES E SOLUCAO NUMERICA',...
            'Perna mais curta / mais longa permitida (q minimo/maximo) [m]: limites dos seis atuadores. Uma pose fora deles e recusada por seguranca.',...
            'Metodo singular: DLS (secao 6.2) usa lambda como amortecimento maximo perto da singularidade na cinematica direta iterativa; longe dela o passo e o de Newton-Raphson. Limite cond(J) e referencia para interpretar a proximidade de singularidade.',...
            'Tolerancia direta [m]: maior residuo permitido entre os comprimentos recuperados e os seis atuadores; passo pequeno nao certifica convergencia.',...
            'Celula W: Origem {0} em W e Euler da base posicionam todo o robô na celula. Min/max sao a caixa permitida usada para sinalizar a trajetoria.',...
            '## LEITURA DOS GRAFICOS',...
            'Aba Comparacao: amarelo tracejado e TCP desejado; magenta e TCP recuperado pelas pernas. A semente usa a solucao anterior; convergencia e verificada em todas as amostras. O erro e posicional; Euler fica na aba do ponto terminal.',...
            'Aba Animacao 2D (F): projeta o TCP desejado, recuperado e atual no proprio plano de planejamento; x_F/y_F permanecem claros mesmo quando o plano esta inclinado.',...
            'Aba Perfil/arranque: s, s ponto, s dois pontos e jerk. Em LSPB o jerk impulsivo das transicoes nao e desenhado como infinito.',...
            '## ESPACO DE TRABALHO',...
            'Espaco de trabalho: mostra um corte 3D translacional superior calculado pela geometria e cursos, sem depender da trajetoria, com a orientacao inicial fixa, mais as projecoes XY, XZ e YZ. A envoltoria azul translúcida e uma aproximacao por amostragem; os pontos indicam as poses efetivamente testadas. Nos pontos amostrados, verde-azulado indica cond(J)<=limite/10, laranja indica a faixa ate o limite e vermelho indica valor acima dele. O indice usa metros e radianos e depende da escala adotada. O espaco completo de uma Stewart e 6D (posicao + orientacao) e nao cabe em uma unica figura 3D.',...
            'Depois de alterar qualquer dado, clique em SIMULAR. Cores: x vermelho, y verde, z azul.'});
    end

    function atualizarModoPlano(varargin)
        % Os dois métodos são equivalentes; este controle deixa claro qual
        % conjunto de campos está sendo usado para construir R_0F.
        usarEuler=strcmp(ui.modoPlano.Value,'Euler ZYX');
        usarPontos=strcmp(ui.modoPlano.Value,'Tres pontos: P1, P2, P3');
        if usarPontos
            ui.of.Enable='off';ui.eulerPlano.Enable='off';ui.nf.Enable='off';ui.xfPlano.Enable='off';
            ui.p1.Enable='on';ui.p2.Enable='on';ui.p3.Enable='on';
        elseif usarEuler
            ui.of.Enable='on';ui.eulerPlano.Enable='on';ui.nf.Enable='off';ui.xfPlano.Enable='off';
            ui.p1.Enable='off';ui.p2.Enable='off';ui.p3.Enable='off';
        else
            ui.of.Enable='on';ui.eulerPlano.Enable='off';ui.nf.Enable='on';ui.xfPlano.Enable='on';
            ui.p1.Enable='off';ui.p2.Enable='off';ui.p3.Enable='off';
        end
    end

    function simular(~,~)
        if ~janelaDisponivel() || isequal(getappdata(fig,'CalculoEmAndamento'),true),return,end
        setappdata(fig,'CalculoEmAndamento',true);ui.btSim.Enable='off';bSimFoco.Enable='off';
        liberar=onCleanup(@()liberarCalculoStewart(fig,ui.btSim,bSimFoco));
        try
            encerrarAnimacao();estadoReproducao('inativo');
            if ~workspaceAntesDaTrajetoria(),return,end
            d=lerEntradas();
            ui.status.Value='Calculando cinemática, Jacobianos e trajetória...'; drawnow;
            if ~janelaDisponivel(),return,end
            dados=calcularTudo(d);
            [dados,ajuste]=Trajetorias.retemporizar(dados,assistencia.ler());d=dados.d;dados.validacao=resumo_validacao(dados);
            assistencia.mensagem({sprintf('Duracao %.3f -> %.3f s; fator %.3f.',ajuste.tempoOriginal,ajuste.tempoNovo,ajuste.fator);'Geometria preservada. Limites amostrados; singularidade nao eliminada.'});
            if isappdata(fig,'TarefaOriginal'),dados.tarefaOriginal=getappdata(fig,'TarefaOriginal');end
            if ~janelaDisponivel(),return,end
            indiceAnim=1;
            versaoResultados=versaoResultados+1;
            desenharAtual(true); desenharGraficos(); mostrarMatrizes();
            ui.indice.Limits=[1 numel(dados.t)]; ui.indice.Value=1;ui.indice.Enable='on';
            ui.indiceJ.Limits=[1 numel(dados.t)]; ui.indiceJ.Value=1;ui.indiceJ.Enable='on'; mostrarJacobiano(); atualizarTextos();
            avisos={};
            if ~isempty(dados.indices_singulares)
                avisos{end+1}=sprintf('%d amostra(s) proxima(s) de singularidade',numel(dados.indices_singulares));
            end
            if ~isempty(dados.indices_fora_celula)
                avisos{end+1}=sprintf('%d amostra(s) fora da celula W',numel(dados.indices_fora_celula));
            end
            if ~isempty(dados.indices_pernas_inclinadas)
                avisos{end+1}=sprintf(['%d amostra(s) com perna inclinada acima de %g graus (maximo %.0f graus): pose possivel nas contas, ' ...
                    'mas exagerada para juntas reais. Costuma vir de giro grande da plataforma; experimente orientacao Manual'],...
                    numel(dados.indices_pernas_inclinadas),dados.limite_inclinacao_graus,max(dados.inclinacao_pernas_graus));
            end
            if isempty(avisos)
                ui.status.Value=sprintf('TRAJETORIA APROVADA: %d amostras na celula, atuadores nos limites e cond(J) maximo %.2g.',numel(dados.t),max(dados.condJ));
            elseif ~isempty(dados.indices_fora_celula)
                ui.status.Value=['TRAJETORIA REPROVADA PARA A CELULA: ' strjoin(avisos,'; ') '. A cinematica foi calculada para analise.'];
            else
                ui.status.Value=['TRAJETORIA APROVADA COM ALERTA: ' strjoin(avisos,'; ') '.'];
            end
            if ajuste.limitesAtendidos && isempty(dados.indices_fora_celula)
                iniciarAnimacao(d.vel);
            elseif ~ajuste.limitesAtendidos
                ui.status.Value='Limites de velocidade/aceleracao excedidos. Habilite ajuste na aba Assistencia.';
            end
            manterAviso();
        catch ME
            encerrarAnimacao();
            if ~janelaDisponivel(),return,end
            estadoReproducao('inativo');
            JanelasRobotica.registrar_erro_simulador(ME,'Simular Stewart');
            ui.status.Value=['Erro: ' ME.message];
            if strcmp(fig.Visible,'on'),uialert(fig,ME.message,'Simulacao da Stewart interrompida');end
        end
    end

    function manterAviso()
        if ~janelaDisponivel() || isempty(dados) || ~isfield(dados,'validacao') || strcmp(dados.validacao.nivel,'aprovada'),return,end
        atual=cellstr(string(ui.status.Value));texto=dados.validacao.texto;
        if ~any(contains(string(atual),texto)),ui.status.Value=[{texto};atual(:)];end
    end
    function out=avaliarPropostaStewart(c)
        drawnow limitrate;
        if ~janelaDisponivel(),error('Janela encerrada; busca cancelada.');end
        [p0,~,~]=caminho_plano(c.caminho,c.PiF,c.PfF,c.CF,0,c.pontosF,c.superficie);
        [p1,~,~]=caminho_plano(c.caminho,c.PiF,c.PfF,c.CF,1,c.pontosF,c.superficie);
        c.Xi(1:3)=c.OF+c.R0F*p0;c.Xf(1:3)=c.OF+c.R0F*p1;
        out=calcularTudo(c);
    end
    function aplicarProposta(c)
        if isfield(c,'orientacaoFerramenta'),ui.orientacao.Value=c.orientacaoFerramenta;end
        if isfield(c,'interpolacaoOrientacao'),assistencia.aplicar(struct('interpolacaoOrientacao',c.interpolacaoOrientacao));end
        ui.pif.Value=mat2str(c.PiF.');ui.pff.Value=mat2str(c.PfF.');ui.ctrl.Value=mat2str(c.CF.');
        ui.eulerI.Value=mat2str(c.eulerI.');ui.eulerF.Value=mat2str(c.eulerF.');
        if ~isempty(c.pontosF),ui.listaPontos.Value=mat2str(c.pontosF.');end
        if startsWith(c.caminho,'superficie_')
            DominioTarefa.Value=c.caminho;camposSuperficie.selecionar(c.caminho);camposSuperficie.aplicar(c.superficie);
        else
            DominioTarefa.Value='plano';ui.caminho.Value=c.caminho;
        end
        mudarDominioTarefa([],[]);
    end
    function proporAlternativa(~,~)
        if ~janelaDisponivel() || isequal(getappdata(fig,'CalculoEmAndamento'),true),return,end
        encerrarAnimacao();setappdata(fig,'CalculoEmAndamento',true);
        limpar=onCleanup(@()liberarCalculoStewart(fig,ui.btSim,bSimFoco));
        original=lerEntradas();ui.status.Value='Buscando alternativa; campos originais preservados.';drawnow;
        p=Trajetorias.propor(original,@avaliarPropostaStewart,assistencia.modo(),@janelaDisponivel);
        if ~janelaDisponivel(),return,end
        if ~p.encontrada,assistencia.mensagem({p.descricao;'Busca limitada: nao prova inviabilidade global.'});ui.status.Value=p.descricao;return,end
        escolha=uiconfirm(fig,[p.descricao '. Sem prova de colisao/alcance continuo. Aplicar?'],'Alternativa',...
            'Options',{'Aplicar','Manter original'},'DefaultOption',2,'CancelOption',2);
        if ~janelaDisponivel() || ~strcmp(escolha,'Aplicar'),return,end
        if ~isappdata(fig,'TarefaOriginal'),setappdata(fig,'TarefaOriginal',original);end
        aplicarProposta(p.cfg);assistencia.mensagem({p.descricao;'Original preservado; clique em SIMULAR.'});
        ui.status.Value='Alternativa aplicada. Clique em SIMULAR para recalcular.';
    end
    function restaurarTarefa(~,~)
        if ~janelaDisponivel() || isequal(getappdata(fig,'CalculoEmAndamento'),true),return,end
        encerrarAnimacao();
        if ~isappdata(fig,'TarefaOriginal'),ui.status.Value='Nenhuma proposta aplicada nesta sessao.';return,end
        aplicarProposta(getappdata(fig,'TarefaOriginal'));rmappdata(fig,'TarefaOriginal');
        ui.status.Value='Percurso e orientacao originais restaurados. Clique em SIMULAR.';
    end
    function ativarTarefaSuperficie()
        if ~janelaDisponivel() || isequal(getappdata(fig,'CalculoEmAndamento'),true),return,end
        DominioTarefa.Value=camposSuperficie.tipo();mudarDominioTarefa(DominioTarefa,[]);
    end
    function mudarDominioTarefa(src,~)
        habilitar='off';plano=strcmp(DominioTarefa.Value,'plano');if plano,habilitar='on';end
        camposPlano={ui.pif,ui.pff,ui.ctrl,ui.caminho,ui.listaPontos,ui.importarPontos,ui.marcarPontos,ui.clicarExtremos};
        for iCampoPlano=1:numel(camposPlano)
            camposPlano{iCampoPlano}.Enable=habilitar;
        end
        if ~isempty(src)
            if plano
                tgIn.SelectedTab=tabP;
            else
                camposSuperficie.selecionar(DominioTarefa.Value);
                tgIn.SelectedTab=tabSup;camposSuperficie.mostrar();
            end
            if janelaDisponivel(),ui.status.Value='Tipo de tarefa selecionado; referencial, perfil e tempo sao compartilhados. Clique em SIMULAR.';end
        end
    end

    function importarPontosPlano(~,~)
        [nome,pasta]=uigetfile({'*.xlsx;*.xls;*.csv;*.txt','Tabela de pontos (x_F,y_F,z_F)'},'Importar percurso no plano');
        if isequal(nome,0) || ~janelaDisponivel(),return,end
        M=readmatrix(fullfile(pasta,nome));M=M(:,1:min(3,size(M,2)));M=M(all(isfinite(M),2),:);
        aplicarPontosPlano(M);
    end

    function [TWF,nuvemW]=referencialTarefaENuvem()
        % {F} escrito em {W} (mesma conta da simulacao) e pontos aceitos do
        % workspace ja exibido, para colorir a regiao alcancavel.
        d=lerEntradas();TWF=[d.RW0*d.R0F d.RW0*d.OF+d.OW0;0 0 0 1];nuvemW=[];
        if ~isempty(workspaceFig) && isgraphics(workspaceFig),nuvemW=getappdata(workspaceFig,'PontosAlcancaveisW');end
    end

    function clicarExtremosPlano(~,~)
        if ~janelaDisponivel(),return,end
        [TWF,nuvemW]=referencialTarefaENuvem();
        try,piAtual=vetor(ui.pif.Value,3,'Pi');pfAtual=vetor(ui.pff.Value,3,'Pf');catch,piAtual=zeros(3,1);pfAtual=zeros(3,1);end
        [pI,pF]=PaineisRobotica.escolher_extremos_plano(TWF,nuvemW,piAtual(:),pfAtual(:),'Clique o INICIO e o FIM do percurso no plano');
        if isempty(pI) || ~janelaDisponivel(),return,end
        ui.pif.Value=mat2str(pI.',4);ui.pff.Value=mat2str(pF.',4);
        if ismember(ui.caminho.Value,{'polilinha','curva_interpolada','polilinha_com_paradas'}),ui.caminho.Value='reta';end
        DominioTarefa.Value='plano';mudarDominioTarefa([],[]);
        ui.status.Value='Pi e Pf escolhidos com o mouse. Clique em SIMULAR.';
    end

    function marcarPontosPlano(~,~)
        if ~janelaDisponivel(),return,end
        janela=figure('Name','Pontos do percurso no plano {F}','NumberTitle','off','Color',[.10 .11 .13],...
            'Position',JanelasRobotica.posicao_janela_segura([800 600]));
        limpar=onCleanup(@()JanelasRobotica.fechar_janela_segura(janela));
        a=axes(janela);hold(a,'on');grid(a,'on');axis(a,'equal');xlabel(a,'x_F [m]');ylabel(a,'y_F [m]');
        title(a,{'Clique os pontos em ordem; Enter conclui.','A lista tem z_F=0. Fechar a janela cancela.'});
        try
            [x,y]=ginput;
        catch ME
            if ~isgraphics(janela) || ~janelaDisponivel(),return,end
            rethrow(ME);
        end
        if ~janelaDisponivel() || numel(x)<2,return,end
        aplicarPontosPlano([x(:) y(:) zeros(numel(x),1)]);
    end

    function aplicarPontosPlano(M)
        if size(M,2)~=3 || size(M,1)<2 || ~isreal(M) || any(~isfinite(M(:))) || any(abs(M(:,3))>1e-10)
            error('A tabela deve ter pelo menos dois pontos [x_F y_F z_F], finitos, com z_F=0.');
        end
        if any(vecnorm(diff(M,1,1),2,2)<1e-10),error('Pontos consecutivos nao podem ser iguais.');end
        ui.listaPontos.Value=mat2str(M,8);ui.pif.Value=mat2str(M(1,:),8);ui.pff.Value=mat2str(M(end,:),8);
        if ~ismember(ui.caminho.Value,{'curva_interpolada','polilinha_com_paradas'}),ui.caminho.Value='polilinha';end
        DominioTarefa.Value='plano';mudarDominioTarefa([],[]);
        ui.status.Value='Pontos do percurso planar atualizados. Clique em SIMULAR.';
    end

    function P=lerListaPlano(texto)
        linhas=regexp(char(texto),';','split');P=zeros(3,numel(linhas));
        for j=1:numel(linhas)
            s=strtrim(regexprep(linhas{j},'[\[\],]',' '));partes=regexp(s,'\s+','split');a=str2double(partes);
            if numel(a)~=3 || any(~isfinite(a)) || ~isreal(a),error('Cada ponto deve conter tres numeros reais [x_F y_F z_F].');end
            P(:,j)=a(:);
        end
        if size(P,2)<2 || any(abs(P(3,:))>1e-10),error('Informe pelo menos dois pontos com z_F=0.');end
        if any(vecnorm(diff(P,1,2))<1e-10),error('Pontos consecutivos nao podem ser iguais.');end
    end

    function d=lerEntradas()
        d.rb=num(ui.rb.Value,'raio da base'); d.rp=num(ui.rp.Value,'raio móvel'); d.ab=deg2rad(num(ui.ab.Value,'ângulo da base')); d.ap=deg2rad(num(ui.ap.Value,'ângulo móvel'));
        if d.rb<=0 || d.rp<=0,error('Raios da base e plataforma devem ser positivos.');end
        d.L0=vetor(ui.l0.Value,6,'L0'); d.e=vetor(ui.ecc.Value,3,'excentricidade');
        d.mBase=num(ui.mBase.Value,'massa da base');d.mPlataforma=num(ui.mPlataforma.Value,'massa da plataforma');
        if d.mBase<=0 || d.mPlataforma<=0,error('As massas da base e da plataforma devem ser positivas.');end
        d.OF=vetor(ui.of.Value,3,'origem O_F');d.modoPlano=ui.modoPlano.Value;d.pontosPlano=[];
        if strcmp(d.modoPlano,'Euler ZYX')
            d.eulerPlano=vetor(ui.eulerPlano.Value,3,'Euler do plano');
            d.R0F=rotZYX(d.eulerPlano(1),d.eulerPlano(2),d.eulerPlano(3));
            d.nF=d.R0F(:,3);d.xF=d.R0F(:,1);
        elseif strcmp(d.modoPlano,'Tres pontos: P1, P2, P3')
            p1=vetor(ui.p1.Value,3,'P1 do plano');p2=vetor(ui.p2.Value,3,'P2 do plano');p3=vetor(ui.p3.Value,3,'P3 do plano');
            d.xF=p2-p1;d.nF=cross(d.xF,p3-p1);
            if norm(d.xF)<1e-10 || norm(d.nF)<1e-10,error('P1, P2 e P3 devem ser tres pontos distintos e nao colineares.');end
            d.OF=p1;d.eulerPlano=[];d.R0F=referencialPlano(d.nF,d.xF);d.pontosPlano=[p1 p2 p3];
        else
            d.eulerPlano=[];d.nF=vetor(ui.nf.Value,3,'normal do plano');d.xF=vetor(ui.xfPlano.Value,3,'direcao x_F');
            d.R0F=referencialPlano(d.nF,d.xF);
        end
        if strcmp(DominioTarefa.Value,'plano')
            d.PiF=vetor(ui.pif.Value,3,'Pi em F');d.PfF=vetor(ui.pff.Value,3,'Pf em F');d.CF=vetor(ui.ctrl.Value,3,'controle C em F');
            if any(abs([d.PiF(3) d.PfF(3) d.CF(3)])>1e-10),error('Pi, Pf e C devem ter z_F=0 para permanecer no plano.');end
        else
            d.PiF=zeros(3,1);d.PfF=d.PiF;d.CF=d.PiF;
        end

        d.orientacaoFerramenta=ui.orientacao.Value;
        d.eulerI=vetor(ui.eulerI.Value,3,'Euler inicial da plataforma');d.eulerF=vetor(ui.eulerF.Value,3,'Euler final da plataforma');
        d.Xi=[d.OF+d.R0F*d.PiF;d.eulerI];d.Xf=[d.OF+d.R0F*d.PfF;d.eulerF];d.C=d.OF+d.R0F*d.CF;
        d.OW0=vetor(ui.ow0.Value,3,'origem da base em W');d.eulerW=vetor(ui.ew0.Value,3,'Euler da base em W');d.RW0=rotZYX(d.eulerW(1),d.eulerW(2),d.eulerW(3));d.Wmin=vetor(ui.wmin.Value,3,'celula min');d.Wmax=vetor(ui.wmax.Value,3,'celula max');
        if any(d.Wmin>=d.Wmax),error('Cada componente de Celula min deve ser menor que Celula max.');end
        d.qmin=vetor(ui.qmin.Value,6,'q mínimo'); d.qmax=vetor(ui.qmax.Value,6,'q máximo');
        if any(d.qmin>=d.qmax), error('Cada q mínimo deve ser menor que o q máximo.'); end
        if any(d.L0<0) || any(d.L0+d.qmin<=0),error('L0 deve ser nao negativo; L0+q minimo deve definir comprimento de perna positivo.');end
        d.T=ui.tempo.Value; d.N=ui.amostras.Value; d.caminho=ui.caminho.Value; d.perfil=ui.perfil.Value;
        d.assistencia=assistencia.ler();d.interpolacaoOrientacao=d.assistencia.interpolacaoOrientacao;d.tipoTarefa='plano';d.superficie=struct;d.pontosF=[];
        if strcmp(DominioTarefa.Value,'plano') && ismember(d.caminho,{'reta','parabola','reta_parabola_reta'}) && norm(d.PfF-d.PiF)<1e-12
            error('Pi e Pf devem ser diferentes neste percurso.');
        end
        if ~strcmp(DominioTarefa.Value,'plano')
            d.tipoTarefa='superficie';d.caminho=camposSuperficie.tipo();d.superficie=camposSuperficie.ler();
        elseif ismember(d.caminho,{'polilinha','curva_interpolada','polilinha_com_paradas'})
            d.pontosF=lerListaPlano(ui.listaPontos.Value);d.PiF=d.pontosF(:,1);d.PfF=d.pontosF(:,end);
        end
        pInicio=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,0,d.pontosF,d.superficie);
        pFim=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,1,d.pontosF,d.superficie);
        d.Xi(1:3)=d.OF+d.R0F*pInicio;d.Xf(1:3)=d.OF+d.R0F*pFim;
        if ismember(d.caminho,{'parabola','reta_parabola_reta'}) && (norm(d.CF-d.PiF)<1e-12 || norm(d.PfF-d.CF)<1e-12)
            error('Para parabola ou reta-parabola-reta, C deve ser diferente de Pi e de Pf.');
        end
        d.metodo=ui.metodo.Value; d.lambda=ui.lambda.Value; d.condmax=ui.condmax.Value; d.tol=ui.tol.Value; d.vel=velAnima(ui.vel.Value);
        validateattributes(d.T,{'numeric'},{'real','finite','scalar','positive'});
        validateattributes(d.N,{'numeric'},{'real','finite','scalar','integer','>=',3,'<=',2000});
        validateattributes(d.lambda,{'numeric'},{'real','finite','scalar','nonnegative'});
        validateattributes(d.condmax,{'numeric'},{'real','finite','scalar','positive'});
        validateattributes(d.tol,{'numeric'},{'real','finite','scalar','positive'});
        [d.B,d.P]=geometria(d.rb,d.rp,d.ab,d.ap);
    end

    function out=calcularTudo(d)
        t=linspace(0,d.T,d.N); Xtcp=zeros(6,d.N); Xplat=zeros(6,d.N); Q=zeros(6,d.N); J=zeros(6,6,d.N);
        S=zeros(1,d.N);SD=S;SDD=S;Jerk=S;NormaisF=zeros(3,d.N);twist=zeros(6,d.N);ddTwist=twist;
        Tbp=zeros(4,4,d.N); Tbtcp=zeros(4,4,d.N); condJ=zeros(1,d.N); smin=zeros(1,d.N);
        A0hist=zeros(3,6,d.N);AW=zeros(3,6,d.N);B0=d.B;BW=bsxfun(@plus,d.RW0*B0,d.OW0);
        PcentroW=zeros(3,d.N);PcmW=zeros(3,3,d.N);
        for k=1:d.N
            [S(k),SD(k),SDD(k),Jerk(k)]=Trajetorias.perfil(d.perfil,t(k),d.T); [Xtcp(:,k),NormaisF(:,k),vS,aS,wS,wSS]=poseCaminho(S(k),d);
            twist(:,k)=[vS*SD(k);wS*SD(k)];ddTwist(:,k)=[aS*SD(k)^2+vS*SDD(k);wSS*SD(k)^2+wS*SDD(k)];
            [Xplat(:,k),Tbp(:,:,k),Tbtcp(:,:,k)]=funcoes_stewart('pose_plataforma',Xtcp(:,k),d.e);
            R=Tbp(1:3,1:3,k);
            if k>1
                D=Tbp(1:3,1:3,k-1).'*R;
                passo=atan2(norm([D(3,2)-D(2,3);D(1,3)-D(3,1);D(2,1)-D(1,2)])/2,(trace(D)-1)/2);
                if passo>pi/4
                    error('Salto de orientacao em t=%.3f s. Refine amostras ou suavize o caminho; cantos podem exigir transicao de orientacao.',t(k));
                end
            end
            A0hist(:,:,k)=bsxfun(@plus,Xplat(1:3,k),R*d.P);
            if any(A0hist(3,:,k)<=0)
                error('Montagem superior invalida em t=%.3f s: ancoragem movel abaixo da base.',t(k));
            end
            AW(:,:,k)=bsxfun(@plus,d.RW0*A0hist(:,:,k),d.OW0);
            PcentroW(:,k)=d.RW0*Xplat(1:3,k)+d.OW0;
            PcmW(:,1,k)=d.OW0;
            PcmW(:,2,k)=PcentroW(:,k);
            PcmW(:,3,k)=(d.mBase*PcmW(:,1,k)+d.mPlataforma*PcmW(:,2,k))/(d.mBase+d.mPlataforma);
            [Q(:,k),J(:,:,k)]=funcoes_stewart('inversa',Xplat(:,k),d);
            perna=find(Q(:,k)<d.qmin-1e-9 | Q(:,k)>d.qmax+1e-9,1);
            if ~isempty(perna)
                error('Stewart:CursoExcedido','Perna %d em t=%.3f s: pedido %.4f m, curso [%.4f, %.4f] m. Revise o trecho ou a orientacao.',...
                    perna,t(k),Q(perna,k),d.qmin(perna),d.qmax(perna));
            end
            sv=svd(J(:,:,k)); condJ(k)=sv(1)/max(sv(end),eps); smin(k)=sv(end);
        end
        % Inclinacao de cada perna em relacao ao eixo z da base {0}. So
        % ALERTA (nao reprova): acima de ~45 graus a pose e possivel nas
        % contas, mas exagerada para juntas universais reais. Aparece, por
        % exemplo, quando a plataforma gira muito em torno da vertical.
        inclinacaoPernas=zeros(1,d.N);limiteInclinacao=45;
        for k=1:d.N
            vetPernas=A0hist(:,:,k)-B0;
            inclinacaoPernas(k)=max(acosd(min(1,max(-1,vetPernas(3,:)./sqrt(sum(vetPernas.^2,1))))));
        end
        % Secao 5.3 do relatorio: dl=Gs*dx e ddl pela formula escalar de cada
        % perna, a partir do twist e da aceleracao da ferramenta.
        dQ=zeros(6,d.N);ddQ=zeros(6,d.N);
        for k=1:d.N
            [dQ(:,k),ddQ(:,k)]=funcoes_stewart('velocidades_pernas',Xtcp(:,k),twist(:,k),ddTwist(:,k),d,d.e);
        end
        % Roteiro (PDF 7.5): acompanhar os residuos de velocidade e aceleracao.
        % Compara a formula 5.3 com a derivada numerica (diferenca central) dos
        % comprimentos amostrados; o residuo cai com o quadrado do passo.
        residuoVel=zeros(1,d.N);residuoAcel=residuoVel;
        if d.N>=3
            dQnum=zeros(6,d.N);ddQnum=dQnum;
            for i=1:6,dQnum(i,:)=gradient(Q(i,:),t);ddQnum(i,:)=gradient(dQ(i,:),t);end
            residuoVel=max(abs(dQ-dQnum),[],1);residuoAcel=max(abs(ddQ-ddQnum),[],1);
        end
        Xdir=zeros(6,d.N);residuoDireta=zeros(1,d.N);erroP=residuoDireta;erroR=residuoDireta;
        % O primeiro palpite apenas escolhe a vizinhanca de montagem.
        % Todas as poses, inclusive a primeira, sao recuperadas pelas pernas.
        palpite=Xplat(:,1)+[.003;-.002;.004;.005;-.004;.003];
        for k=1:d.N
            [Xdir(:,k),infoDireta]=funcoes_stewart('resolver_pose',Q(:,k),palpite,d,d.tol,d.lambda);
            residuoDireta(k)=infoDireta.residuo;
            if ~infoDireta.convergiu
                error('Direta Stewart nao convergiu em t=%.3f s: residuo das pernas = %.3g m. Comparacao nao aprovada.',t(k),infoDireta.residuo);
            end
            Rd=rotZYX(Xdir(4,k),Xdir(5,k),Xdir(6,k));
            Rpedida=Tbp(1:3,1:3,k);D=Rd.'*Rpedida;
            erroR(k)=atan2(norm([D(3,2)-D(2,3);D(1,3)-D(3,1);D(2,1)-D(1,2)])/2,(trace(D)-1)/2);
            erroP(k)=norm(Xdir(1:3,k)+Rd*d.e-Xtcp(1:3,k));
            if erroP(k)>max(1e-5,10*d.tol) || erroR(k)>1e-4
                error('Direta recuperou outra pose em t=%.3f s: erro TCP %.3g m, rotacao %.3g rad.',t(k),erroP(k),erroR(k));
            end
            palpite=Xdir(:,k);
        end
        XtcpW=Xtcp;XtcpW(1:3,:)=bsxfun(@plus,d.RW0*Xtcp(1:3,:),d.OW0);
        XdirW=Xdir;XdirW(1:3,:)=bsxfun(@plus,d.RW0*Xdir(1:3,:),d.OW0);
        for k=1:d.N
            XtcpW(4:6,k)=eulerZYX(d.RW0*rotZYX(Xtcp(4,k),Xtcp(5,k),Xtcp(6,k)));
            XdirW(4:6,k)=eulerZYX(d.RW0*rotZYX(Xdir(4,k),Xdir(5,k),Xdir(6,k)));
        end
        twistW=twist;twistW(1:3,:)=d.RW0*twist(1:3,:);twistW(4:6,:)=d.RW0*twist(4:6,:);
        ddTwistW=ddTwist;ddTwistW(1:3,:)=d.RW0*ddTwist(1:3,:);ddTwistW(4:6,:)=d.RW0*ddTwist(4:6,:);
        dentroW=all(XtcpW(1:3,:)>=d.Wmin & XtcpW(1:3,:)<=d.Wmax,1);
        out=struct('d',d,'t',t,'Xtcp',Xtcp,'Xplat',Xplat,'Q',Q,'dQ',dQ,'ddQ',ddQ, ...
            'twist',twist,'ddTwist',ddTwist,'twist_W',twistW,'ddTwist_W',ddTwistW,'J',J,'condJ',condJ,'smin',smin,'Tbp',Tbp,'Tbtcp',Tbtcp,'Xdir',Xdir,...
            'erro_posicao',erroP,'erro_orientacao_rad',erroR,'residuo_direta',residuoDireta,'residuo_velocidade',residuoVel,'residuo_aceleracao',residuoAcel,'Xtcp_W',XtcpW,'Xdir_W',XdirW,'B_0',B0,'B_W',BW,'A_0',A0hist,'A_W',AW,'P_centro_W',PcentroW,'P_cm_W',PcmW,'nomes_cm',{{'CM base fixa','CM plataforma movel','CM total base + plataforma'}},'dentro_celula',dentroW,'indices_fora_celula',find(~dentroW),...
            's',S,'sd',SD,'sdd',SDD,'jerk',Jerk,'indices_singulares',find(condJ>=d.condmax),...
            'inclinacao_pernas_graus',inclinacaoPernas,'limite_inclinacao_graus',limiteInclinacao,'indices_pernas_inclinadas',find(inclinacaoPernas>limiteInclinacao));
        out.normal_superficie_F=NormaisF;out.normal_superficie_0=d.R0F*NormaisF;
        out.normal_superficie_W=d.RW0*out.normal_superficie_0;
    end

    function [X,normal,vS,aS,wS,wSS]=poseCaminho(u,d)
        [X,normal,vS,aS,wS,wSS]=funcoes_stewart('pose_caminho',u,d);
    end

    function [descricao,tInicioF,tFinalF]=dadosTangentePlano(d)
        % Vetores tangentes: plano para os caminhos antigos, normal local nas superficies.
        if startsWith(char(d.caminho),'superficie_')
            [~,v0]=caminho_superficie(d.caminho,d.superficie,0);[~,vf]=caminho_superficie(d.caminho,d.superficie,1);
            tInicioF=zeros(3,1);tFinalF=tInicioF;
            if norm(v0)>0,tInicioF=v0/norm(v0);end
            if norm(vf)>0,tFinalF=vf/norm(vf);end
            descricao='Curva UV sobre superficie 3D: Pi/Pf/C nao usados; {F} e suporte sem impor z_F=0. Orientacao do TCP independente.';return
        end
        [p0,v0]=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,0,d.pontosF,d.superficie);
        [p1,v1]=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,1,d.pontosF,d.superficie);
        if norm(v0)<1e-12,v0=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,1e-3,d.pontosF,d.superficie)-p0;end
        if norm(v1)<1e-12,v1=p1-caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,1-1e-3,d.pontosF,d.superficie);end
        tInicioF=zeros(3,1);tFinalF=tInicioF;
        if norm(v0)>0,tInicioF=v0/norm(v0);end
        if norm(v1)>0,tFinalF=v1/norm(v1);end
        descricao=['Percurso planar: ' char(d.caminho) '. Tangentes geometricas unilaterais; paradas podem ter velocidade nula.'];
    end

    function iniciarAnimacao(fator)
        if isempty(dados) || indiceAnim>=numel(dados.t), return; end
        tempoRetomada=dados.t(indiceAnim);velocidadeAnim=fator;relogioAnim=tic;
        periodo=max(.05,dados.d.T/(numel(dados.t)-1)/fator); periodo=ceil(periodo*1000)/1000;
        timerAnim=timer('ExecutionMode','fixedRate','Period',periodo, ...
            'BusyMode','drop', ...
            'TimerFcn',@passoAnimacao,'StopFcn',@fimAnimacao,'ErrorFcn',@erroAnimacao);
        estadoReproducao('rodando');start(timerAnim);
    end

    function passoAnimacao(src,~)
        if ~janelaDisponivel(),return,end
        if ~isequal(src,timerAnim) || ~strcmp(estado,'rodando') || isempty(dados),return,end
        tempoAlvo=tempoRetomada+toc(relogioAnim)*velocidadeAnim;
        k=find(dados.t<=min(tempoAlvo,dados.t(end)),1,'last');
        if isempty(k) || k<=indiceAnim,return,end
        indiceAnim=k;
        desenharAtual(false);ui.indice.Value=indiceAnim;
        if dados.t(k)-ultimoTexto>=.2 || k==numel(dados.t)
            mostrarMatrizes();manterAviso();ultimoTexto=dados.t(k);
        end
        drawnow limitrate nocallbacks;
        if janelaDisponivel() && indiceAnim>=numel(dados.t) && isequal(src,timerAnim)
            stop(src);
        end
    end

    function fimAnimacao(src,~)
        if ~isgraphics(fig) || ~isequal(timerAnim,src),return,end
        estadoReproducao('concluido');
        if ~isempty(dados) && indiceAnim>=numel(dados.t)
            if isfield(dados,'validacao') && dados.validacao.bloqueiaAnimacao
                ui.status.Value=['Inspecao concluida — ' dados.validacao.texto];
            elseif ~isempty(dados.indices_fora_celula)
                ui.status.Value='Animacao concluida — TRAJETORIA REPROVADA PARA A CELULA.';
            elseif ~isempty(dados.indices_singulares)
                ui.status.Value='Animacao concluida — TRAJETORIA APROVADA COM ALERTA DE SINGULARIDADE.';
            elseif isfield(dados,'indices_pernas_inclinadas') && ~isempty(dados.indices_pernas_inclinadas)
                ui.status.Value=sprintf('Animacao concluida — TRAJETORIA APROVADA COM ALERTA: perna inclinada ate %.0f graus (acima de %g).',max(dados.inclinacao_pernas_graus),dados.limite_inclinacao_graus);
            else
                ui.status.Value='Animacao concluida — TRAJETORIA APROVADA.';
            end
        end
        manterAviso();
        if ~isempty(timerAnim) && isequal(timerAnim,src)
            timerAnim=[];
        end
        if isvalid(src), delete(src); end
    end

    function erroAnimacao(src,~)
        if ~isequal(timerAnim,src),return,end
        encerrarAnimacao();
        if janelaDisponivel(),estadoReproducao('concluido');ui.status.Value='Animacao interrompida. Use REINICIAR para repetir.';end
    end

    function encerrarAnimacao()
        % Desvincular antes de tocar no timer: um StopFcn atrasado nunca
        % pode apagar o timer de outra reproducao ou transformar [] em struct.
        antigo=timerAnim;timerAnim=[];
        if ~isa(antigo,'timer') || ~isvalid(antigo),return,end
        set(antigo,'StopFcn',[],'ErrorFcn',[],'TimerFcn',[]);
        if strcmp(antigo.Running,'on'),stop(antigo);end
        if isvalid(antigo),delete(antigo);end
    end

    function estadoReproducao(novo)
        estado=novo;texto='PAUSAR';habilitar='off';repetir='on';
        if strcmp(novo,'pausado'),texto='CONTINUAR';end
        if ismember(novo,{'rodando','pausado'}),habilitar='on';end
        if strcmp(novo,'inativo'),repetir='off';end
        set([ui.btParar bPausaFoco],'Text',texto,'Enable',habilitar);
        set([bReiniciar bReiniciarFoco],'Enable',repetir);
    end

    function pararAnimacao(varargin)
        if strcmp(estado,'rodando')
            encerrarAnimacao();estadoReproducao('pausado');
            ui.status.Value=sprintf('Pausada em t=%.3f s. Clique em CONTINUAR.',dados.t(indiceAnim));
        elseif strcmp(estado,'pausado')
            iniciarAnimacao(dados.d.vel);
            ui.status.Value='Animacao retomada da amostra atual.';
        end
        manterAviso();
    end

    function reiniciar(~,~)
        if strcmp(estado,'inativo') || isempty(dados),return,end
        encerrarAnimacao();indiceAnim=1;ultimoTexto=-inf;
        desenharAtual(false);ui.indice.Value=1;mostrarMatrizes();
        ui.status.Value='Reiniciado a partir de t=0.';manterAviso();
        iniciarAnimacao(dados.d.vel);
    end

    function desenharAtual(enquadrar)
        if isempty(dados), return; end
        k=max(1,min(indiceAnim,numel(dados.t))); ax=ui.ax3;
        if ~enquadrar && ~isempty(cena) && isgraphics(cena.movel)
            d=dados.d;R=rotZYX(dados.Xdir(4,k),dados.Xdir(5,k),dados.Xdir(6,k));
            geo=funcoes_stewart('cena',dados.Xdir(:,k),d);
            A=geo.A;movel=geo.disco;centro=geo.centro;tcp=geo.tcp;
            atualizarTriade(cena.real,tcp,d.RW0*R,.07);
            Rpedido=rotZYX(dados.Xtcp(4,k),dados.Xtcp(5,k),dados.Xtcp(6,k));
            atualizarTriade(cena.pedida,dados.Xtcp_W(1:3,k),d.RW0*Rpedido,.09);
            set(cena.movel,'Vertices',verticesDisco(movel,d.RW0*R(:,3),.055*d.rp));
            set(cena.corpo,'Vertices',verticesTubos(geo.B,geo.transicao,.055*d.rp));
            set(cena.haste,'Vertices',verticesTubos(geo.transicao,A,.04*d.rp));
            set(cena.centro,'XData',centro(1),'YData',centro(2),'ZData',centro(3));
            set(cena.tcp,'XData',tcp(1),'YData',tcp(2),'ZData',tcp(3));
            set(cena.offset,'XData',[centro(1) tcp(1)],'YData',[centro(2) tcp(2)],'ZData',[centro(3) tcp(3)]);
            set(cena.junta,'XData',A(1,:),'YData',A(2,:),'ZData',A(3,:));
            if dados.t(k)-ultimoTexto>=.2 || k==numel(dados.t)
                ax.Title.String=sprintf('Plataforma de Stewart 6-UPS na celula W — t = %.2f s',dados.t(k));
            end
            desenhar2D(k);return
        end
        cena=[];cena2=[];ultimoTexto=-inf;

        if enquadrar
            vista=[32 20];
        else
            [azimute,elevacaoCamera]=view(ax);
            vista=[azimute elevacaoCamera];
            limites={xlim(ax),ylim(ax),zlim(ax)};
        end
        % Remove tambem patches/quivers com handles ocultos, evitando fantasmas.
        delete(allchild(ax)); hold(ax,'on');
        d=dados.d; R=rotZYX(dados.Xdir(4,k),dados.Xdir(5,k),dados.Xdir(6,k));
        geo=funcoes_stewart('cena',dados.Xdir(:,k),d);B=geo.B;A=geo.A;
        % Plano de planejamento {F}, transformado para a célula {W}.
        % Ele torna visível onde Pi, Pf e a trajetória foram definidos.
        escalaPlano=abs(d.PfF-d.PiF)+.12;
        escalaPlano=max(escalaPlano,.30*ones(3,1));
        cF=[-escalaPlano(1) escalaPlano(1) escalaPlano(1) -escalaPlano(1); ...
            -escalaPlano(2) -escalaPlano(2) escalaPlano(2) escalaPlano(2); zeros(1,4)];
        if startsWith(char(d.caminho),'superficie_')
            [~,~,~,~,malha]=caminho_superficie(d.caminho,d.superficie,0);
            planoW=d.RW0*(d.R0F*[malha.X(:).';malha.Y(:).';malha.Z(:).']+d.OF)+d.OW0;
            tam=size(malha.X);surf(ax,reshape(planoW(1,:),tam),reshape(planoW(2,:),tam),reshape(planoW(3,:),tam),...
                'FaceColor',[.12 .55 .90],'FaceAlpha',.23,'EdgeAlpha',.16,'Tag','SuperficieTarefa3D','DisplayName','Superficie de tarefa');
        else
        TWF=[d.RW0*d.R0F d.RW0*d.OF+d.OW0;0 0 0 1];
        planoW=GeometriaWorkspace.poligono_plano_celula(TWF,cF,d.Wmin,d.Wmax);
        if size(planoW,2)>=3
        patch(ax,planoW(1,:),planoW(2,:),planoW(3,:),[.12 .55 .90], ...
            'FaceAlpha',.10,'EdgeColor','none','LineWidth',1.2, ...
            'DisplayName','Plano de trajetoria {F}');
        borda=[planoW planoW(:,1)];plot3(ax,borda(1,:),borda(2,:),borda(3,:),'--','Color',[.15 .65 1],'HandleVisibility','off');
        end
        end
        ang=linspace(0,2*pi,73);
        base=bsxfun(@plus,d.RW0*[d.rb*cos(ang);d.rb*sin(ang);zeros(size(ang))],d.OW0);
        movel=geo.disco;
        % Discos no plano fisico das ancoragens. O topo recebe a mesma
        % rotacao/translacao que A_i=p+R*P_i; nao e centrado no TCP.
        % Cada prato tem uma unica malha fechada. Sua face superior fica
        % na cota das ancoragens; a espessura ilustrativa cresce para baixo.
        facesDisco=facesTubos(size(base,2)-1,1);
        desenharSolido(ax,verticesDisco(base,d.RW0(:,3),.06*d.rb),facesDisco,[.40 .46 .53],'DiscoFixoStewart');
        hMovel=desenharSolido(ax,verticesDisco(movel,d.RW0*R(:,3),.055*d.rp),facesDisco,[.12 .43 .61],'DiscoMovelStewart');
        % Prato movel semitransparente: a trajetoria e a superficie ficam
        % sob ele (o TCP esta no centro da face superior) e sumiam.
        set(hMovel,'FaceAlpha',.45);
        centroMovelW=geo.centro;
        hCentro=plot3(ax,centroMovelW(1),centroMovelW(2),centroMovelW(3),'.','Color',[.85 .91 .94]);
        % Um conjunto de seis cilindros por malha. A camisa vai de B ate
        % a transicao; a haste termina exatamente na ancoragem movel A.
        facesPernas=facesTubos(12,6);
        hCorpo=desenharSolido(ax,verticesTubos(B,geo.transicao,.055*d.rp),facesPernas,[.32 .42 .53],'CamisasStewart');
        hHaste=desenharSolido(ax,verticesTubos(geo.transicao,A,.04*d.rp),facesPernas,[.70 .83 .87],'HastesStewart');
        plot3(ax,B(1,:),B(2,:),B(3,:),'o','MarkerSize',6,'MarkerEdgeColor',[.12 .16 .20],...
            'MarkerFaceColor',[.38 .69 .76],'LineStyle','none');
        hJunta=plot3(ax,A(1,:),A(2,:),A(3,:),'o','MarkerSize',6,'MarkerEdgeColor',[.15 .17 .19],...
            'MarkerFaceColor',[.96 .59 .21],'LineStyle','none');
        % A trajetória é desenhada na coordenada física exata do TCP.
        % Com excentricidade eTCP=[0 0 0], ela coincide com o centro da
        % plataforma móvel; com eTCP diferente de zero, o deslocamento é
        % físico e vem de p_TCP=p_plataforma+R*eTCP.
        % So no desenho: 3 mm ao longo da normal da tarefa, para a linha nao
        % ficar dentro da superficie nem coincidir com a face do prato.
        trajVis=dados.Xtcp_W(1:3,:);afastamento=zeros(size(trajVis));
        if isfield(dados,'normal_superficie_0') && size(dados.normal_superficie_0,2)==size(trajVis,2)
            nW=d.RW0*dados.normal_superficie_0;afastamento=.003*nW./max(vecnorm(nW),1e-12);
        end
        trajVis=trajVis+afastamento;
        hTraj=plot3(ax,trajVis(1,:),trajVis(2,:),trajVis(3,:),'--','Color',[1 .78 .05], ...
            'LineWidth',2.8,'DisplayName','Trajetória TCP desejada');
        plot3(ax,trajVis(1,1),trajVis(2,1),trajVis(3,1),'o','Color',[1 .78 .05], ...
            'MarkerFaceColor',[1 .78 .05],'MarkerSize',7,'DisplayName','Início');
        plot3(ax,trajVis(1,end),trajVis(2,end),trajVis(3,end),'s','Color',[1 .78 .05], ...
            'MarkerFaceColor',[1 .78 .05],'MarkerSize',7,'DisplayName','Fim');
        tcpDireta=zeros(3,numel(dados.t));
        for j=1:numel(dados.t)
            Rj=rotZYX(dados.Xdir(4,j),dados.Xdir(5,j),dados.Xdir(6,j));
            tcpDireta(:,j)=d.RW0*(dados.Xdir(1:3,j)+Rj*d.e)+d.OW0;
        end
        tcpDireta=tcpDireta+afastamento;
        hDireta=plot3(ax,tcpDireta(1,:),tcpDireta(2,:),tcpDireta(3,:),'m-','LineWidth',1.5,'DisplayName','TCP (direta)');
        tcpReal=centroMovelW+d.RW0*R*d.e;
        hTcp=plot3(ax,tcpReal(1),tcpReal(2),tcpReal(3),'ro','MarkerFaceColor','r','DisplayName','TCP');
        hReal=criarTriade(ax,'-');hPedida=criarTriade(ax,'--');
        atualizarTriade(hReal,tcpReal,d.RW0*R,.07);
        Rpedido=rotZYX(dados.Xtcp(4,k),dados.Xtcp(5,k),dados.Xtcp(6,k));
        atualizarTriade(hPedida,dados.Xtcp_W(1:3,k),d.RW0*Rpedido,.09);
        % Offset fisico entre centro movel e ponto terminal, se houver.
        hOffset=plot3(ax,[centroMovelW(1) tcpReal(1)],[centroMovelW(2) tcpReal(2)], ...
            [centroMovelW(3) tcpReal(3)],'Color',[1 .30 .30],'LineStyle',':','LineWidth',1.5,'HandleVisibility','off');
        grid(ax,'on'); axis(ax,'equal'); xlabel(ax,'x_W [m]'); ylabel(ax,'y_W [m]'); zlabel(ax,'z_W [m]'); title(ax,sprintf('Plataforma de Stewart 6-UPS na celula W — t = %.2f s',dados.t(k))); view(ax,vista);camlight(ax,'headlight');
        % Legenda sempre recriada: um redesenho sem ela deixava a legenda
        % antiga apontando para objetos apagados, e ela sumia.
        % Linhas vazias so para a legenda explicar as cores das triades.
        legX=plot3(ax,nan,nan,nan,'-','Color',[1 0 0],'LineWidth',1.6);
        legY=plot3(ax,nan,nan,nan,'-','Color',[0 1 0],'LineWidth',1.6);
        legZ=plot3(ax,nan,nan,nan,'-','Color',[0 0 1],'LineWidth',1.6);
        legPedido=plot3(ax,nan,nan,nan,'--','Color',[.80 .80 .80],'LineWidth',1.6);
        leg=legend(ax,[hTraj hDireta hTcp legX legY legZ legPedido],{'Pedido (amarelo)','Direta (magenta)','TCP (vermelho)',...
            'x da ferramenta','y da ferramenta','z da ferramenta (normal)','Triade pedida (tracejada)'}, ...
            'Location','southoutside','Orientation','horizontal','NumColumns',4);leg.FontSize=9;
        leg.AutoUpdate='off';
        try
            leg.Color=[.08 .08 .08];leg.TextColor=[.94 .94 .94];leg.EdgeColor=[.65 .65 .65];
            leg.Visible='on';
        catch
        end
        if isprop(leg,'PickableParts'), leg.PickableParts='none'; end
        if isprop(leg,'HitTest'), leg.HitTest='off'; end
        if enquadrar
            P=[B A base movel dados.Xtcp_W(1:3,:)]; lo=min(P,[],2)-.12; hi=max(P,[],2)+.12;
            xlim(ax,[lo(1) hi(1)]); ylim(ax,[lo(2) hi(2)]); zlim(ax,[min(0,lo(3)) hi(3)]);
        else
            xlim(ax,limites{1}); ylim(ax,limites{2}); zlim(ax,limites{3});
        end
        cena=struct('real',hReal,'pedida',hPedida,'movel',hMovel,'centro',hCentro,'tcp',hTcp,'offset',hOffset,...
            'corpo',hCorpo,'haste',hHaste,'junta',hJunta);
        desenhar2D(k);
    end

    function desenhar2D(k)
        % Vista didatica no proprio plano {F}: independe de como o plano
        % foi inclinado ou de como toda a Stewart foi montada na celula W.
        if tg.SelectedTab~=tabAnalise || subAnalise.SelectedTab~=tab2,return,end
        ax=eixosResultado(tab2);d=dados.d;
        if ~isempty(cena2) && isgraphics(cena2.tcp)
            p=cena2.pF(:,k);set(cena2.tcp,'XData',p(1),'YData',p(2));
            if dados.t(k)-ultimoTexto>=.2 || k==numel(dados.t)
                ax.Title.String=sprintf('Projecao XY em {F} — t = %.2f s',dados.t(k));
            end
            return
        end
        cla(ax);hold(ax,'on');
        pF=d.R0F.'*(dados.Xtcp(1:3,:)-d.OF);
        tcpDir0=zeros(3,numel(dados.t));
        for ii=1:numel(dados.t)
            Ri=rotZYX(dados.Xdir(4,ii),dados.Xdir(5,ii),dados.Xdir(6,ii));
            tcpDir0(:,ii)=dados.Xdir(1:3,ii)+Ri*d.e;
        end
        pDirF=d.R0F.'*(tcpDir0-d.OF);
        plot(ax,pF(1,:),pF(2,:),'--','Color',[1 .75 .05],'LineWidth',2,'DisplayName','TCP desejado');
        plot(ax,pDirF(1,:),pDirF(2,:),'-','Color',[.95 .15 .85],'LineWidth',1.5,'DisplayName','TCP pela direta');
        hAtual2=plot(ax,pDirF(1,k),pDirF(2,k),'ro','MarkerFaceColor','r','DisplayName','TCP atual');
        plot(ax,d.PiF(1),d.PiF(2),'o','Color',[.10 .70 .40],'MarkerFaceColor',[.10 .70 .40],'DisplayName','Pi');
        plot(ax,d.PfF(1),d.PfF(2),'s','Color',[.10 .55 .95],'MarkerFaceColor',[.10 .55 .95],'DisplayName','Pf');
        grid(ax,'on');axis(ax,'equal');xlabel(ax,'x_F [m]');ylabel(ax,'y_F [m]');title(ax,sprintf('Projecao XY em {F} — t = %.2f s',dados.t(k)));legend(ax,'Location','best');
        cena2=struct('tcp',hAtual2,'pF',pDirF);
    end

    function eixos=eixosResultado(aba)
        eixos=getappdata(aba,'EixosResultado');
        if ~isempty(eixos),return,end
        if aba==tabPose || aba==tabC
            grade=uigridlayout(aba,[2 1]);grade.Padding=[8 8 8 8];
            if aba==tabC,grade.RowHeight={'2x','1x'};else,grade.RowHeight={'1x','1x'};end
            eixos=[uiaxes(grade);uiaxes(grade)];
        elseif aba==tabPontos
            eixos=uiaxes(gPontos);
        elseif aba==tabCM
            eixos=uiaxes(gCM);
        else
            eixos=criarEixo(aba);
        end
        for i=1:numel(eixos),estilizarEixoDoApp(eixos(i));end
        setappdata(aba,'EixosResultado',eixos);
    end

    function desenharGraficos(varargin)
        if isempty(dados),return,end
        switch tg.SelectedTab
            case tabAtuadores,aba=subAtuadores.SelectedTab;
            case tabPonto,aba=subPonto.SelectedTab;
            case tabEstrutura,aba=subEstrutura.SelectedTab;
            case tabAnalise
                aba=subAnalise.SelectedTab;
                if aba==tabPerfil,aba=subPerfil.SelectedTab;end
            otherwise,return
        end
        if aba==tab2,desenhar2D(indiceAnim);return,end
        if isequal(getappdata(aba,'VersaoResultado'),versaoResultados),return,end
        eixos=eixosResultado(aba);t=dados.t;
        switch aba
            case tabQ
                axQ=eixos;
                cla(axQ); plot(axQ,t,dados.Q,'LineWidth',1.2); grid(axQ,'on'); title(axQ,{'Comprimento dos seis atuadores q_i = L_i - L0_i','Cinematica inversa: L_i = |p + R*P_i - B_i| em cada amostra'},'Interpreter','none'); xlabel(axQ,'tempo [s]'); ylabel(axQ,'q_i [m]'); legend(axQ,nomes6('q'),'Location','best');
            case tabDQ
                axDQ=eixos;
                cla(axDQ); plot(axDQ,t,dados.dQ,'LineWidth',1.2); grid(axDQ,'on'); title(axDQ,{'Velocidade dos seis atuadores dq_i/dt','Formula da secao 5.3: dq_i = u_i . (v + omega x r_i)'},'Interpreter','none'); xlabel(axDQ,'tempo [s]'); ylabel(axDQ,'dq_i [m/s]'); legend(axDQ,nomes6('dq'),'Location','best');
            case tabDDQ
                axDDQ=eixos;
                cla(axDDQ); plot(axDDQ,t,dados.ddQ,'LineWidth',1.2); grid(axDDQ,'on'); title(axDDQ,{'Aceleracao dos seis atuadores d2q_i/dt2','Formula da secao 5.3, com o termo de giro da propria perna'},'Interpreter','none'); xlabel(axDDQ,'tempo [s]'); ylabel(axDDQ,'ddq_i [m/s^2]'); legend(axDDQ,nomes6('ddq'),'Location','best');
            case tabV
                axV=eixos;
                cla(axV); yyaxis(axV,'left'); plot(axV,t,dados.twist_W(1:3,:).','LineWidth',1.2); ylabel(axV,'v_W [m/s]'); yyaxis(axV,'right'); plot(axV,t,dados.twist_W(4:6,:).','--','LineWidth',1.2); ylabel(axV,'\omega_W [rad/s]'); grid(axV,'on'); title(axV,{'Velocidade do TCP: linear (continua, eixo esquerdo) e angular (tracejada, eixo direito)','Eixos da sala {W}; omega obtida de dR/dt * R^T'},'Interpreter','none'); xlabel(axV,'tempo [s]'); legend(axV,{'v_x','v_y','v_z','\omega_x','\omega_y','\omega_z'},'Location','best');
            case tabA
                axA=eixos;
                cla(axA); yyaxis(axA,'left'); plot(axA,t,dados.ddTwist_W(1:3,:).','LineWidth',1.2); ylabel(axA,'a_W [m/s^2]'); yyaxis(axA,'right'); plot(axA,t,dados.ddTwist_W(4:6,:).','--','LineWidth',1.2); ylabel(axA,'\alpha_W [rad/s^2]'); grid(axA,'on'); title(axA,{'Aceleracao do TCP: linear (continua, eixo esquerdo) e angular (tracejada, eixo direito)','Eixos da sala {W}'},'Interpreter','none'); xlabel(axA,'tempo [s]'); legend(axA,{'a_x','a_y','a_z','\alpha_x','\alpha_y','\alpha_z'},'Location','best');
            case tabPose
                axPose=eixos(1);axEuler=eixos(2);
                cla(axPose);plot(axPose,t,dados.Xtcp_W(1:3,:).','LineWidth',1.2);grid(axPose,'on');title(axPose,{'Posicao do ponto terminal (TCP)','Eixos da sala {W}'},'Interpreter','none');xlabel(axPose,'tempo [s]');ylabel(axPose,'posicao [m]');legend(axPose,{'x_W','y_W','z_W'},'Location','best');
                cla(axEuler);hold(axEuler,'on');
                % unwrap remove saltos de 2*pi que sao so da representacao atan2.
                hDesejada=plot(axEuler,t,rad2deg(unwrap(dados.Xtcp(4:6,:),[],2)).','--','LineWidth',1.2);
                hDireta=plot(axEuler,t,rad2deg(unwrap(dados.Xdir(4:6,:),[],2)).','LineWidth',1.0);
                grid(axEuler,'on');title(axEuler,{'Orientacao em angulos Z-Y-X: desejada (tracejada) x recuperada pela direta (continua)','Direta: Newton-Raphson com passo DLS a partir dos seis comprimentos'},'Interpreter','none');xlabel(axEuler,'tempo [s]');ylabel(axEuler,'angulo [graus]');
                legend(axEuler,[hDesejada(1) hDesejada(2) hDesejada(3) hDireta(1) hDireta(2) hDireta(3)],{'giro em x (phi) desejado','giro em y (theta) desejado','giro em z (psi) desejado','giro em x pela direta','giro em y pela direta','giro em z pela direta'},'Location','best');
            case tabS
                axS=eixos;
                cla(axS); yyaxis(axS,'left'); semilogy(axS,t,dados.condJ,'LineWidth',1.5); ylabel(axS,'cond(J)'); yyaxis(axS,'right'); plot(axS,t,dados.smin,'LineWidth',1.5); ylabel(axS,'sigma mínimo'); grid(axS,'on'); title(axS,{'Proximidade de singularidade da plataforma','cond(J) alto ou sigma minimo baixo = perto de singularidade'},'Interpreter','none'); xlabel(axS,'tempo [s]'); legend(axS,{'cond(J)','sigma mínimo'},'Location','best');
            case tabC
                axC=eixos(1);axErro=eixos(2);
                tcpDir=tcpDaDireta();
                erroTCP=vecnorm(tcpDir-dados.Xtcp_W(1:3,:));
                cla(axC);hold(axC,'on');
                plot3(axC,dados.Xtcp_W(1,:),dados.Xtcp_W(2,:),dados.Xtcp_W(3,:),'--','Color',[1 .75 .05],'LineWidth',3,'DisplayName','TCP desejado');
                plot3(axC,tcpDir(1,:),tcpDir(2,:),tcpDir(3,:),'-','Color',[.95 .15 .85],'LineWidth',1.2,'DisplayName','TCP pela direta');
                plot3(axC,dados.Xtcp_W(1,[1 end]),dados.Xtcp_W(2,[1 end]),dados.Xtcp_W(3,[1 end]),'ys','MarkerSize',7,'DisplayName','Extremos desejados');
                plot3(axC,tcpDir(1,[1 end]),tcpDir(2,[1 end]),tcpDir(3,[1 end]),'mo','MarkerSize',5,'DisplayName','Extremos recuperados');
                if isfield(dados,'tarefaOriginal')
                    c=dados.tarefaOriginal;P=zeros(3,101);u=linspace(0,1,101);
                    for j=1:101,X=poseCaminho(u(j),c);P(:,j)=c.RW0*X(1:3)+c.OW0;end
                    plot3(axC,P(1,:),P(2,:),P(3,:),':','Color',[.65 .65 .65],'DisplayName','Pedido antes da proposta');
                end
                grid(axC,'on');contexto=dados.Xtcp_W(1:3,:);if isfield(dados,'tarefaOriginal'),contexto=[contexto P];end
                PaineisRobotica.enquadrar_comparacao(axC,contexto,tcpDir);xlabel(axC,'x_W [m]');ylabel(axC,'y_W [m]');zlabel(axC,'z_W [m]');title(axC,{'Comparacao do TCP nos eixos da sala {W}';'Desejado (tracejado) x recuperado pela direta a partir das pernas'},'Interpreter','none');legend(axC,'Location','best');
                cla(axErro);plot(axErro,t,1000*erroTCP,'Color',[.10 .75 .95],'LineWidth',2);grid(axErro,'on');xlabel(axErro,'tempo [s]');ylabel(axErro,'erro TCP [mm]');title(axErro,{'Erro de posicao do TCP: |direta - desejado|',sprintf('Maior erro = %.3g mm',1000*max(erroTCP))},'Interpreter','none');
            case tabPerfilS
                axPerfilS=eixos;
                cla(axPerfilS);plot(axPerfilS,t,dados.s,'Color',[.10 .55 .95],'LineWidth',1.8);grid(axPerfilS,'on');title(axPerfilS,{'Progresso no caminho s(t)','Fracao do percurso ja feita: 0 = inicio Pi, 1 = fim Pf'},'Interpreter','none');xlabel(axPerfilS,'tempo [s]');ylabel(axPerfilS,'adimensional');
            case tabPerfilSD
                axPerfilSD=eixos;
                cla(axPerfilSD);plot(axPerfilSD,t,dados.sd,'Color',[.10 .70 .40],'LineWidth',1.8);grid(axPerfilSD,'on');title(axPerfilSD,{'Rapidez no caminho ds/dt','Multiplica a tangente do caminho: v = p''(s)*ds/dt'},'Interpreter','none');xlabel(axPerfilSD,'tempo [s]');ylabel(axPerfilSD,'1/s');
            case tabPerfilSDD
                axPerfilSDD=eixos;
                cla(axPerfilSDD);plot(axPerfilSDD,t,dados.sdd,'Color',[1 .45 .10],'LineWidth',1.8);grid(axPerfilSDD,'on');title(axPerfilSDD,{'Aceleracao no caminho d2s/dt2','Comeca e termina em zero nos perfis de 5a e 7a ordem'},'Interpreter','none');xlabel(axPerfilSDD,'tempo [s]');ylabel(axPerfilSDD,'1/s^2');
            case tabPerfilJ
                axPerfilJ=eixos;
                cla(axPerfilJ);plot(axPerfilJ,t,dados.jerk,'Color',[.85 .15 .75],'LineWidth',1.8);grid(axPerfilJ,'on');title(axPerfilJ,{'Arranque (jerk) d3s/dt3','Variacao da aceleracao; picos indicam trancos'},'Interpreter','none');xlabel(axPerfilJ,'tempo [s]');ylabel(axPerfilJ,'1/s^3');
            case tabPontos,desenharPontoEstrutura();
            case tabCM,desenharCentroMassa();
        end
        setappdata(aba,'VersaoResultado',versaoResultados);
    end

    function desenharPontoEstrutura(varargin)
        if isempty(dados),return,end
        axPontos=eixosResultado(tabPontos);indice=ui.selPonto.Value;
        if indice<=6
            serie=repmat(dados.B_W(:,indice),1,numel(dados.t));nome=sprintf('Ponto da base B_%d',indice);
        elseif indice<=12
            serie=squeeze(dados.A_W(:,indice-6,:));nome=sprintf('Ponto da plataforma P_%d (relatorio: p+R*P_i)',indice-6);
        elseif indice==13
            serie=dados.P_centro_W;nome='Centro da plataforma movel';
        else
            serie=dados.Xtcp_W(1:3,:);nome='Ponto terminal';
        end
        cla(axPontos);plot(axPontos,dados.t,serie.','LineWidth',1.3);grid(axPontos,'on');
        title(axPontos,{['Posicao - ' nome],'Eixos da sala {W}; base fixa B_i e plataforma p + R*P_i'},'Interpreter','none');xlabel(axPontos,'tempo [s]');ylabel(axPontos,'posicao [m]');legend(axPontos,{'x_W','y_W','z_W'},'Location','best');
    end

    function desenharCentroMassa(varargin)
        if isempty(dados),return,end
        axCM=eixosResultado(tabCM);indice=ui.selCM.Value;serie=squeeze(dados.P_cm_W(:,indice,:));
        cla(axCM);plot(axCM,dados.t,serie.','LineWidth',1.3);grid(axCM,'on');
        title(axCM,{['Posicao - ' dados.nomes_cm{indice}],'Eixos da sala {W}'},'Interpreter','none');xlabel(axCM,'tempo [s]');ylabel(axCM,'posicao [m]');legend(axCM,{'x_W','y_W','z_W'},'Location','best');
    end

    function tcp=tcpDaDireta()
        tcp=zeros(3,numel(dados.t));
        for ii=1:numel(dados.t)
            Ri=rotZYX(dados.Xdir(4,ii),dados.Xdir(5,ii),dados.Xdir(6,ii));
            tcp(:,ii)=dados.d.RW0*(dados.Xdir(1:3,ii)+Ri*dados.d.e)+dados.d.OW0;
        end
    end

    function mostrarMatrizes(varargin)
        if isempty(dados), return; end
        k=round(ui.indice.Value); k=max(1,min(k,numel(dados.t))); ui.infoMat.Text=sprintf('t = %.3f s | q = %s',dados.t(k),mat2str(dados.Q(:,k).',5));
        txt=[{'T_base_plataforma ='}; fmt(dados.Tbp(:,:,k)); {''}; {'T_base_TCP ='}; fmt(dados.Tbtcp(:,:,k)); {''}; {'Jacobiano Jq (dq = Jq*[v;omega]) ='}; fmt(dados.J(:,:,k)); {''}; {'q dos seis atuadores [m] ='}; {mat2str(dados.Q(:,k).',7)}];
        ui.textoMat.Value=txt;
    end

    function exportarMAT(~,~)
        if isempty(dados), uialert(fig,'Simule antes de exportar.','Sem dados'); return; end
        [f,p]=uiputfile('stewart_resultado.mat'); if isequal(f,0), return; end
        resultado=dados; save(fullfile(p,f),'resultado');
        writematrix([dados.t.' dados.Q.' dados.dQ.' dados.ddQ.'],fullfile(p,'stewart_atuadores.csv'));
        if exist('exportgraphics','file')~=0 || exist('exportgraphics','builtin')~=0
            exportgraphics(ui.ax3,fullfile(p,'stewart_animacao.png'),'Resolution',200);
            ui.status.Value='Arquivos .mat, .csv e .png exportados.';
        else
            % exportgraphics foi introduzido depois do requisito minimo
            % do app. O resultado numerico ainda e salvo normalmente.
            ui.status.Value='Arquivos .mat e .csv exportados. PNG exige MATLAB R2020a ou mais novo.';
        end
    end

    function d=lerGeometriaWorkspace()
        % O workspace pode ser aberto mesmo sem uma trajetoria definida.
        d.rb=num(ui.rb.Value,'raio base');d.rp=num(ui.rp.Value,'raio movel');
        [d.B,d.P]=funcoes_stewart('geometria',d.rb,d.rp,...
            deg2rad(num(ui.ab.Value,'angulo base')),deg2rad(num(ui.ap.Value,'angulo movel')));
        d.L0=vetor(ui.l0.Value,6,'L0');d.e=vetor(ui.ecc.Value,3,'offset TCP');
        d.qmin=vetor(ui.qmin.Value,6,'q minimo');d.qmax=vetor(ui.qmax.Value,6,'q maximo');
        if any(d.qmin>=d.qmax)||any(d.L0<0)||any(d.L0+d.qmin<=0)
            error('Cursos invalidos: exija qmin<qmax e comprimentos positivos.');
        end
        d.condmax=ui.condmax.Value;
        d.orientacaoCorte=vetor(ui.eulerI.Value,3,'orientacao fixa do corte');
        d.OW0=vetor(ui.ow0.Value,3,'origem base');e=vetor(ui.ew0.Value,3,'Euler base');
        d.RW0=rotZYX(e(1),e(2),e(3));
    end

    function pronto=workspaceAntesDaTrajetoria()
        atual=lerGeometriaWorkspace();pronto=isequaln(workspaceCfg,atual);
        if pronto,return,end
        if mostrarEspacoTrabalho()
            ui.status.Value='ETAPA 1 CONCLUIDA: examine o workspace. Depois defina a trajetoria e clique em SIMULAR para a etapa 2.';
        end
    end

    function pronto=mostrarEspacoTrabalho(varargin)
        pronto=false;
        if strcmp(estado,'rodando'),pararAnimacao();end
        try
            d=lerGeometriaWorkspace();
            if isequaln(workspaceCfg,d) && isscalar(workspaceFig) && isgraphics(workspaceFig,'figure')
                figure(workspaceFig);pronto=true;return
            end
            workspaceCfg=[];setappdata(fig,'WorkspaceConfiguracao',[]);
            if ~isempty(workspaceFig) && isgraphics(workspaceFig)
                JanelasRobotica.fechar_janela_segura(workspaceFig);
            end
            workspaceFig=[];setappdata(fig,'WorkspaceFigura',[]);
            ui.status.Value='Etapa 1: verificando cursos e condicionamento das seis pernas...';
            drawnow nocallbacks;
            orient=d.orientacaoCorte;
            Rfixo=rotZYX(orient(1),orient(2),orient(3));
            [mn,mx]=funcoes_stewart('dominio_workspace',d,Rfixo);
            Q=GeometriaWorkspace.amostrar_juntas_workspace(mn,mx,8192);
            classe=funcoes_stewart('classificar_workspace',Q,Rfixo,d);
            pontosSeguros=Q(:,classe==1);pontosAlerta=Q(:,classe==2);
            pontosRejeitados=Q(:,classe==3);
            nSeguro=size(pontosSeguros,2);nAlerta=size(pontosAlerta,2);nRejeitado=size(pontosRejeitados,2);
            if isempty(pontosSeguros) && isempty(pontosAlerta)
                error('Nenhuma pose com condicao aceitavel na malha. Amplie limites dos atuadores ou ajuste a geometria.');
            end
            pontosSeguroW=bsxfun(@plus,d.RW0*pontosSeguros,d.OW0);
            pontosAlertaW=bsxfun(@plus,d.RW0*pontosAlerta,d.OW0);
            pontosRejeitadosW=bsxfun(@plus,d.RW0*pontosRejeitados,d.OW0);
            aceitos=[pontosSeguros pontosAlerta];
            w.cascaP=[pontosSeguroW pontosAlertaW];
            % O nivel central e o meio dos limites em W. A pose ilustrada
            % deve ser viavel, mesmo se o centro estiver num vazio interno.
            centroW=(min(w.cascaP,[],2)+max(w.cascaP,[],2))/2;
            [~,iPose]=min(sum((w.cascaP-centroW).^2,1));
            p0=aceitos(:,iPose);p0W=w.cascaP(:,iPose);
            w.P=[pontosSeguroW pontosAlertaW pontosRejeitadosW];
            w.classes=[ones(1,nSeguro),2*ones(1,nAlerta),3*ones(1,nRejeitado)];
            w.malha=struct('valida',false,'V',zeros(0,3),'F',zeros(0,3),...
                'centro',centroW,'descricao','Corte superior por geometria e cursos; envoltoria aproximada, nao fronteira exata');
            w.titulo='Espaco de trabalho — Stewart 6-UPS';
            w.subtitulo=sprintf('TCP com orientacao fixa %s rad | dominio calculado por geometria e cursos',mat2str(orient.',3));
            w.legendas={'Condicionamento favoravel','Alerta de condicionamento','Condicao acima do limite'};
            w.nota='Casca com orientacao inicial fixa; a trajetoria pode variar orientacao. Cores de cond(J), nao de todo o espaco 6D.';
            ang=linspace(0,2*pi,73);centroPlat=p0-Rfixo*d.e;
            B=d.RW0*d.B+d.OW0;A=d.RW0*(centroPlat+Rfixo*d.P)+d.OW0;
            base=d.RW0*[d.rb*cos(ang);d.rb*sin(ang);zeros(size(ang))]+d.OW0;
            topo=d.RW0*(centroPlat+Rfixo*[d.rp*cos(ang);d.rp*sin(ang);zeros(size(ang))])+d.OW0;
            pernas=nan(3,18);
            for j=1:6,pernas(:,3*j-2:3*j)=[B(:,j) A(:,j) nan(3,1)];end
            w.linhas=struct('P',base,'cor',[.75 .80 .88]);
            w.linhas(2)=struct('P',topo,'cor',[.10 .55 .95]);
            w.linhas(3)=struct('P',pernas,'cor',[.20 .75 .95]);
            w.linhas(4)=struct('P',[d.RW0*centroPlat+d.OW0,p0W],'cor',[.98 .55 .08]);
            ui.status.Value='Etapa 1: preparando a casca e o corte do workspace...';
            drawnow nocallbacks;
            nova=visualizar_workspace(w);
            % Guardado para colorir a regiao alcancavel ao clicar Pi/Pf.
            setappdata(nova,'PontosAlcancaveisW',w.cascaP);
            if ~isgraphics(nova)||~strcmp(nova.Visible,'on'),error('Workspace nao foi exibido.');end
            figure(nova);
            workspaceFig=nova;workspaceCfg=d;pronto=true;
            setappdata(fig,'WorkspaceFigura',nova);setappdata(fig,'WorkspaceConfiguracao',workspaceCfg);
            ui.status.Value=sprintf('ETAPA 1 CONCLUIDA: %d poses no workspace. Defina a trajetoria e clique em SIMULAR.',size(w.P,2));
        catch ME
            if ~janelaDisponivel(),return,end
            JanelasRobotica.registrar_erro_simulador(ME,'Espaco de trabalho Stewart');
            ui.status.Value=['WORKSPACE NAO CONCLUIDO: ' ME.message];
            workspaceCfg=[];setappdata(fig,'WorkspaceConfiguracao',[]);
            if strcmp(fig.Visible,'on'),uialert(fig,ME.message,'Falha ao exibir o espaco de trabalho');end
        end
    end

    function zoomCamera(fator)
        if isempty(dados), return; end
        ax=ui.ax3; xl=xlim(ax); yl=ylim(ax); zl=zlim(ax); c=[mean(xl) mean(yl) mean(zl)];
        xlim(ax,c(1)+(xl-c(1))*fator); ylim(ax,c(2)+(yl-c(2))*fator); zlim(ax,c(3)+(zl-c(3))*fator);
    end

    function mostrarJacobiano(varargin)
        if isempty(dados),return,end
        k=max(1,min(numel(dados.t),round(ui.indiceJ.Value)));ui.indiceJ.Value=k;
        ui.infoJ.Text=sprintf('t=%.3f s | cond(J)=%.4g | sigma minimo=%.4g',dados.t(k),dados.condJ(k),dados.smin(k));
        ui.textoJ.Value=[{'Jq (dq = Jq*[v; omega]) ='};fmt(dados.J(:,:,k));{''};{'Jq^-1 so e bem condicionado longe de singularidades.'}];
    end

    function atualizarTextos()
        if isempty(dados),return,end
        d=dados.d;tcpDir=tcpDaDireta();erro=vecnorm(tcpDir-dados.Xtcp_W(1:3,:));
        [descricaoCaminho,tInicioF,tFinalF]=dadosTangentePlano(d);
        tInicio0=d.R0F*tInicioF;tFinal0=d.R0F*tFinalF;
        if isfield(d,'pontosPlano') && ~isempty(d.pontosPlano)
            definicaoPlano=sprintf('Tres pontos: P1=%s; P2=%s; P3=%s; O_0F=P1 e n_0=(P2-P1)x(P3-P1).',mat2str(d.pontosPlano(:,1).',4),mat2str(d.pontosPlano(:,2).',4),mat2str(d.pontosPlano(:,3).',4));
        else
            definicaoPlano=['Orientacao do plano por ' char(d.modoPlano) '.'];
        end
        PaineisRobotica.painel_documentacao(ui.textoE,{...
            'PLATAFORMA DE STEWART 6-UPS - EQUACOES USADAS',... 
            '## POSE E CONVENCOES',...
            'Pose do TCP: X=[x y z phi theta psi]^T; angulos em radianos.',...
            'Euler ZYX: R=Rz(psi)*Ry(theta)*Rx(phi).',...
            '## PLANO E TRAJETORIA',...
            sprintf('Plano {F}: O_0F=%s m; n_0=%s; n_0^T*(p_0-O_0F)=0.',mat2str(d.OF.',4),mat2str(d.nF.'/norm(d.nF),4)),...
            definicaoPlano,...
            descricaoCaminho,...
            sprintf('Tangente inicial em F=%s; final em F=%s; em superficies usam normais locais, nao o eixo z_F fixo.',mat2str(tInicioF.',4),mat2str(tFinalF.',4)),...
            sprintf('Tangente inicial em {0}=%s; final em {0}=%s; a normal local da superficie pode variar.',mat2str(tInicio0.',4),mat2str(tFinal0.',4)),...
            '## TRANSFORMACOES E CINEMATICA',...
            'Transformacoes: p_0=O_0F+R_0F*p_F; p_W=O_W0+R_W0*p_0.',...
            'Ponto da plataforma: A_i=p+R*P_i; vetor da perna: s_i=A_i-B_i.',...
            'Atuador: q_i=||s_i||-L0_i, para i=1,...,6.',...
            'Pernas: ligacao alternada; indices superiores [6 1 2 3 4 5] da lista angular. Ancoragens na borda dos discos, nao no centro.',...
            'Centro de massa simplificado: CM_base=O_W0; CM_plataforma=p_plataforma; CM_total=(m_base*CM_base+m_plataforma*CM_plataforma)/(m_base+m_plataforma).',...
            '## JACOBIANO E CINEMATICA DIRETA',...
            'Jacobiano: dq=Jq*[v;omega], com linha i = [u_i^T  (r_i x u_i)^T].',...
            'A direta resolve ||p+R*P_i-B_i||^2-(q_i+L0_i)^2=0.',...
            '## VALORES ATUAIS',...
            sprintf('Geometria atual: raio base=%.4f m; raio movel=%.4f m; pares=%.2f e %.2f graus.',d.rb,d.rp,rad2deg(d.ab),rad2deg(d.ap)),...
            sprintf('TCP inicial em {0}=%s; TCP final em {0}=%s.',mat2str(d.Xi.',5),mat2str(d.Xf.',5)),...
            sprintf('TCP inicial em W=%s; TCP final em W=%s.',mat2str(dados.Xtcp_W(:,1).',5),mat2str(dados.Xtcp_W(:,end).',5)),...
            sprintf('Perfil=%s; T=%.3f s; amostras=%d.',char(d.perfil),d.T,d.N)});
        resultado=resumo_validacao(dados);situacao=resultado.texto;
        PaineisRobotica.painel_documentacao(ui.textoR,{...
            'RESUMO DA ULTIMA SIMULACAO',...
            sprintf('Assistencia temporal: pedido %.3f s -> efetivo %.3f s; fator %.3f. Veja limites na aba Assistencia.',dados.retemporizacao.tempoOriginal,dados.retemporizacao.tempoNovo,dados.retemporizacao.fator),...
            '## PLANO E TRAJETORIA',...
            sprintf('Plano {F}: O_0F=%s m; normal=%s; direcao x_F=%s.',mat2str(d.OF.',4),mat2str(d.nF.'/norm(d.nF),4),mat2str(d.xF.'/norm(d.xF),4)),...
            definicaoPlano,...
            sprintf('Extremos reais da tarefa em F: %s -> %s m; caminho=%s.',mat2str((d.R0F.'*(dados.Xtcp(1:3,1)-d.OF)).',4),mat2str((d.R0F.'*(dados.Xtcp(1:3,end)-d.OF)).',4),char(d.caminho)),...
            sprintf('Tangente inicial em F=%s; final=%s. Nas superficies a normal e local e variavel.',mat2str(tInicioF.',4),mat2str(tFinalF.',4)),...
            descricaoCaminho,...
            sprintf('Celula W: O_W0=%s m; Euler ZYX=%s rad.',mat2str(d.OW0.',4),mat2str(d.eulerW.',4)),...
            sprintf('TCP dentro da celula em %d de %d amostras.',sum(dados.dentro_celula),numel(dados.dentro_celula)),...
            '## ATUADORES E MASSAS',...
            sprintf('Seis atuadores: limites min=%s m; max=%s m.',mat2str(d.qmin.',4),mat2str(d.qmax.',4)),...
            sprintf('Massas do modelo de CM: base=%.4g kg; plataforma=%.4g kg (pernas nao incluidas).',d.mBase,d.mPlataforma),...
            sprintf('CM total inicial em W=%s m; final=%s m.',mat2str(dados.P_cm_W(:,3,1).',5),mat2str(dados.P_cm_W(:,3,end).',5)),...
            '## VALIDACAO E ERROS',...
            sprintf('Maior cond(J)=%.4g; menor sigma_min(J)=%.4g.',max(dados.condJ),min(dados.smin)),...
            sprintf('Erro maximo TCP desejado x direta=%.3g m; residuo maximo das pernas=%.3g m.',max(erro),max(dados.residuo_direta)),...
            sprintf('Residuos das pernas (formula 5.3 x derivada numerica dos comprimentos): velocidade %.3g m/s; aceleracao %.3g m/s^2.',max(dados.residuo_velocidade),max(dados.residuo_aceleracao)),...
            'Direta local: primeiro palpite perturbado; demais amostras partem da solucao anterior. Nao certifica unicidade do modo de montagem.',...
            sprintf('Pose inicial TCP=%s.',mat2str(dados.Xtcp(:,1).',5)),...
            sprintf('Pose final TCP=%s.',mat2str(dados.Xtcp(:,end).',5)),...
            sprintf('Amostras acima do limite cond(J)=%.4g: %d.',d.condmax,numel(dados.indices_singulares)),...
            sprintf('Inclinacao maxima de uma perna em relacao a vertical da base: %.1f graus (alerta acima de %g; nao reprova).',max(dados.inclinacao_pernas_graus),dados.limite_inclinacao_graus),...
            '## SITUACAO DA TRAJETORIA',...
            situacao,...
            'Os seis atuadores permaneceram dentro dos limites configurados; a celula e a singularidade sao verificadas separadamente.',...
            'Se o cond(J) crescer muito, a plataforma esta proxima de singularidade e pequenas variacoes podem exigir grandes velocidades nos atuadores.'});
    end

    function ajustarLayout(~,~)
        if ~isvalid(fig),return,end
        p=fig.Position;if numel(p)~=4||p(3)<1,return,end
        if modoFoco
            root.ColumnWidth={0,'1x'};
        else
            root.ColumnWidth={max(395,min(465,round(.32*max(900,p(3)-20)))),'1x'};
        end
    end

    function mudarVisualizacao(src,~)
        modoFoco=strcmp(src.Value,'Foco nos graficos');
        if modoFoco
            tgIn.Visible='off';actions.Visible='off';
            barraVisual.ColumnWidth={180,'1x',80,100,90};
            bSimFoco.Visible='on';bPausaFoco.Visible='on';bReiniciarFoco.Visible='on';
        ui.status.Parent=visual;ui.status.Layout.Row=2;ui.status.Layout.Column=1;
        visual.RowHeight={34,48,'1x'};
        else
            tgIn.Visible='on';actions.Visible='on';
            bSimFoco.Visible='off';bPausaFoco.Visible='off';bReiniciarFoco.Visible='off';
        ui.status.Parent=ga;ui.status.Layout.Row=7;ui.status.Layout.Column=[1 2];
        visual.RowHeight={34,0,'1x'};
            barraVisual.ColumnWidth={190,'1x',0,0,0};
        end
        ajustarLayout();
    end

    function ax=criarEixo(parent)
        % Margens simetricas deixam a area de desenho centralizada em cada
        % aba, sem depender da resolucao ou da escala do monitor.
        gAx=uigridlayout(parent,[1 1]);gAx.Padding=[8 8 8 8];ax=uiaxes(gAx);
        try
            ax.Toolbar.Visible='on';
        catch
        end
    end

    function estilizarEixoDoApp(ax)
        try
            ax.Color=[.055 .055 .065];ax.XColor=[.88 .88 .90];ax.YColor=[.88 .88 .90];ax.ZColor=[.88 .88 .90];
            ax.GridColor=[.60 .62 .66];ax.GridAlpha=.27;ax.MinorGridColor=[.35 .37 .40];
            ax.FontName='Arial';ax.Title.Color=[.93 .93 .95];
            ax.XLabel.Color=[.88 .88 .90];ax.YLabel.Color=[.88 .88 .90];ax.ZLabel.Color=[.88 .88 .90];
        catch
        end
    end

    function grupo=criarGrupoSubabas(pai)
        % Faz a subaba preencher a guia principal. Sem este grid, alguns
        % ambientes deixam o conjunto de subabas pequeno e deslocado para
        % baixo apos maximizar/redimensionar a janela.
        gSub=uigridlayout(pai,[1 1]);
        gSub.Padding=[0 0 0 0];
        grupo=uitabgroup(gSub);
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
            JanelasRobotica.registrar_erro_simulador(ME,'Callback Stewart');ui.status.Value=ME.message;
        end
    end
    function sim=janelaDisponivel()
        sim=~fechando && JanelasRobotica.objeto_grafico_ativo(fig) && JanelasRobotica.objeto_grafico_ativo(ui.status);
    end
    function quandoExcluir(~,~)
        fechando=true;encerrarAnimacao();
    end
    function fechar(varargin)
        if fechando,return,end
        fechando=true;encerrarAnimacao();JanelasRobotica.fechar_janela_segura(fig);
    end
end

function h=desenharSolido(ax,V,F,cor,tag)
h=patch(ax,'Vertices',V,'Faces',F,'FaceColor',cor,'EdgeColor','none',...
    'FaceLighting','flat','AmbientStrength',.55,'DiffuseStrength',.65,...
    'SpecularStrength',.18,'Tag',tag,'HandleVisibility','off');
end

function V=verticesDisco(aro,normal,espessura)
aro=aro(:,1:end-1);V=[aro-normal*espessura aro].';
end

function V=verticesTubos(inicio,fim,raio)
% Base ortonormal transversal de cada perna, inclusive quando vertical.
eixo=fim-inicio;eixo=eixo./vecnorm(eixo);
ref=repmat([0;0;1],1,6);vertical=abs(eixo(3,:))>.9;
ref(:,vertical)=repmat([1;0;0],1,nnz(vertical));
u=cross(eixo,ref,1);u=u./vecnorm(u);v=cross(eixo,u,1);
ang=(0:11)*2*pi/12;V=zeros(144,3);
for i=1:6
    aro=raio*(u(:,i)*cos(ang)+v(:,i)*sin(ang));
    V(24*(i-1)+(1:24),:)=[inicio(:,i)+aro fim(:,i)+aro].';
end
end

function F=facesTubos(n,quantidade)
% Duas tampas e n quadrilateros ligam os mesmos vertices nos dois aneis.
i=(1:n).';j=[2:n 1].';faces=nan(n+2,n);
faces(1,:) = n:-1:1;faces(2,:) = n+(1:n);
faces(3:end,1:4)=[i j j+n i+n];
deslocamentos=repelem((0:quantidade-1)*2*n,n+2);
F=repmat(faces,quantidade,1)+deslocamentos(:);
end

function [B,P]=geometria(rb,rp,ab,ap)
% Uma unica definicao de ancoragens atende desenho, IK, direta e testes.
[B,P]=funcoes_stewart('geometria',rb,rp,ab,ap);
end
function R=rotZYX(phi,theta,psi)
R=[cos(psi)*cos(theta),cos(psi)*sin(theta)*sin(phi)-sin(psi)*cos(phi),cos(psi)*sin(theta)*cos(phi)+sin(psi)*sin(phi); sin(psi)*cos(theta),sin(psi)*sin(theta)*sin(phi)+cos(psi)*cos(phi),sin(psi)*sin(theta)*cos(phi)-cos(psi)*sin(phi); -sin(theta),cos(theta)*sin(phi),cos(theta)*cos(phi)];
end
function R=referencialPlano(n,x)
% Constroi {F} a partir de normal e direcao no plano, como no simulador
% de cadeia aberta: z_F normalizado, x_F projetado e y_F=z_F x x_F.
n=n(:);x=x(:);
if norm(n)<1e-10,error('A normal do plano deve ser diferente de zero.');end
z=n/norm(n);x=x-z*(z.'*x);
if norm(x)<1e-10,error('A direcao x_F nao pode ser paralela a normal.');end
x=x/norm(x);y=cross(z,x);y=y/norm(y);x=cross(y,z);R=[x y z];
end
function v=vetor(txt,n,nome)
txt=regexprep(char(txt),'[\[\],;]',' '); v=sscanf(txt,'%f');
if numel(v)~=n || ~isreal(v) || any(~isfinite(v)), error('%s deve ter %d valores reais finitos.',nome,n); end
v=v(:);
end
function x=num(txt,nome)
x=str2double(char(txt)); if ~isfinite(x)||x<=0, error('Informe um valor positivo para %s.',nome); end
end
function v=velAnima(txt)
v=sscanf(char(txt),'%fx'); if isempty(v), v=1; end
end
function nomes=nomes6(prefix), nomes=arrayfun(@(i)sprintf('%s%d',prefix,i),1:6,'UniformOutput',false); end
function linhas=fmt(M)
linhas=cell(size(M,1),1); for i=1:size(M,1), linhas{i}=sprintf('%10.5f  ',M(i,:)); end
end

function liberarCalculoStewart(fig,bSim,bFoco)
if ~isgraphics(fig) || isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
setappdata(fig,'CalculoEmAndamento',false);botoes={bSim,bFoco};
for k=1:numel(botoes)
    if isgraphics(botoes{k}),botoes{k}.Enable='on';end
end
end

function e=eulerZYX(R)
theta=atan2(-R(3,1),hypot(R(1,1),R(2,1)));
if abs(cos(theta))>1e-10,e=[atan2(R(3,2),R(3,3));theta;atan2(R(2,1),R(1,1))];else,e=[0;theta;atan2(-R(1,2),R(2,2))];end
end

function h=criarTriade(ax,estilo)
% Cheia: referencial real da ferramenta. Tracejada: referencial pedido.
if nargin<2,estilo='-';end
h=gobjects(3,1);cores=eye(3);
for j=1:3
    h(j)=quiver3(ax,0,0,0,0,0,0,'Color',cores(j,:),'LineStyle',estilo,...
        'LineWidth',1.6,'AutoScale','off','HandleVisibility','off');
end
end
function atualizarTriade(h,o,R,tamanho)
for j=1:3
    v=tamanho*R(:,j);
    set(h(j),'XData',o(1),'YData',o(2),'ZData',o(3),...
        'UData',v(1),'VData',v(2),'WData',v(3));
end
end
