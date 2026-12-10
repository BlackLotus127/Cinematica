function verificar_layout_responsivo(incluirTesteGrafico)
% PAPEL DESTE ARQUIVO: Verificacao de desenvolvimento: Verificacoes de layout e recursos de
% interface; nao valida geometria do robo.
% SE O PROFESSOR PERGUNTAR: Testes verificam casos especificos; passar neles nao certifica todas
% as trajetorias nem colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% VERIFICAR_LAYOUT_RESPONSIVO Padrao sem criar janelas ou timers.
% true testa uma figura minima e a interface de cadeias abertas, ambas ocultas.
if nargin<1,incluirTesteGrafico=false;end
validateattributes(incluirTesteGrafico,{'logical'},{'scalar'});
verificar_regressoes;
fprintf('[INFO] Contratos de layout conferidos; aparencia dos apps requer inspecao manual.\n');
if ~incluirTesteGrafico,return,end
try
fig=uifigure('Visible','off','Position',posicao_janela_segura([1000 700]));
limpar=onCleanup(@()fechar_janela_segura(fig));
canvas=area_rolavel_responsiva(fig,[900 600]);
g=uigridlayout(canvas,[1 2]);g.ColumnWidth={300,'1x'};
guias=uitabgroup(g);uitab(guias,'Title','Plano');aba=uitab(guias,'Title','Superficies');
setappdata(fig,'SuperficieAtivada',false);
painel=painel_superficie(aba,[.30;0;0],@()setappdata(fig,'SuperficieAtivada',true));uiaxes(g);
painel.selecionar('superficie_toroide');
assert(strcmp(painel.tipo(),'superficie_toroide'),'Tipo antigo nao foi preservado antes de construir a aba.');
guias.SelectedTab=aba;painel.mostrar();
seletor=findall(fig,'Tag','TipoSuperficie');assert(isscalar(seletor),'Seletor de superficie ausente ou duplicado.');
catalogo=catalogo_trajetorias();assert(isequal(string(seletor.ItemsData(:)),string(catalogo.superficie.valores(:))),'Menu de superficie misturou percursos planares.');
dados=painel.ler();painel.aplicar(dados);painel.mostrar();
assert(strcmp(painel.tipo(),dados.tipo) && isscalar(findall(fig,'Tag','TipoSuperficie')),'Restaurar ou mostrar aba duplicou controles/perdeu tipo.');
assert(~getappdata(fig,'SuperficieAtivada'),'Restaurar parametros ativou tarefa sem escolha do usuario.');
seletor.Value='superficie_esfera';callback=seletor.ValueChangedFcn;callback(seletor,[]);
assert(getappdata(fig,'SuperficieAtivada') && strcmp(painel.tipo(),'superficie_esfera'),...
    'Escolher superficie nao notificou ativacao ou perdeu tipo.');
setappdata(fig,'SuperficieAtivada',false);
botao=findall(fig,'Tag','AtivarSuperficie');assert(isscalar(botao),'Botao para usar superficie atual ausente.');
callback=botao.ButtonPushedFcn;callback(botao,[]);
assert(getappdata(fig,'SuperficieAtivada'),'Usar superficie atual nao notificou ativacao.');

abaAssistencia=uitab(guias,'Title','Assistencia');
ajuda=painel_assistencia(abaAssistencia,@(~,~)disp('Proposta nao executada no teste de layout.'),@(~,~)disp('Restauracao nao executada.'));
assert(isempty(findall(fig,'Tag','LimiteVelocidadeAssistencia')),'Assistencia criou controles antes de abrir a aba.');
op=ajuda.ler();op.ativo=false;op.velocidadeMax=[.1 .2];ajuda.aplicar(op);ajuda.mensagem({'Configuracao restaurada antes de abrir.'});
guias.SelectedTab=abaAssistencia;ajuda.mostrar();ajuda.mostrar();
assert(isscalar(findall(fig,'Tag','LimiteVelocidadeAssistencia')),'Assistencia duplicou controles.');
restaurada=ajuda.ler();assert(~restaurada.ativo && isequal(restaurada.velocidadeMax,[.1 .2]),'Assistencia perdeu configuracao restaurada.');
aplicar_tema_escuro(fig);
tamanhos=[480 360;640 480;800 600;1366 768;1920 1080];
for k=1:size(tamanhos,1)
    fig.Position=posicao_janela_segura(tamanhos(k,:));drawnow;
    p=canvas.Position;viewport=canvas.Parent;area=viewport.InnerPosition;
    assert(p(3)>=900 && p(4)>=600,'Canvas comprimiu os controles abaixo do minimo.');
    assert(p(3)>=area(3)-20 && p(4)>=area(4)-20,'Canvas nao acompanha a area disponivel.');
    assert(strcmp(viewport.Scrollable,'on'),'Rolagem indisponivel.');
    assert(~isequal(getappdata(viewport,'LayoutEmAtualizacao'),true),...
        'Protecao de redimensionamento nao foi liberada apos o callback.');
    fprintf('[OK] Layout solicitado %.0fx%.0f; janela real %.0fx%.0f; conteudo %.0fx%.0f.\n',...
        tamanhos(k,1),tamanhos(k,2),fig.Position(3),fig.Position(4),p(3),p(4));
end
fechar_janela_segura(fig);
assert(~isgraphics(fig),'A figura de teste permaneceu aberta.');
fechar_janela_segura(fig);
fprintf('[OK] Figura minima com eixos: fechamento e repeticao seguros.\n');

% Exercita os controles reais da simulacao em varios tamanhos, sem simular.
app=app_cadeias_abertas_com_pulso('Com pulso (4/6 GL)',false);
limparApp=onCleanup(@()fechar_janela_segura(app));
sel=findall(app,'Tag','SeletorReferencial');faixa=findall(app,'Tag','LegendaReferenciais');
assert(isscalar(sel) && isscalar(faixa),'Legenda ou seletor de referenciais ausente.');
assert(strcmp(sel.Value,'tcp'),'Modo inicial deve destacar somente a ferramenta.');
juntas=findall(app,'Tag','MostrarJuntas');plano=findall(app,'Tag','MostrarPlano');
assert(~juntas.Value && ~plano.Value,...
    'Cena inicial deve deixar plano e marcadores opcionais ocultos.');
for k=1:size(tamanhos,1)
    app.Position=posicao_janela_segura(tamanhos(k,:));drawnow;
    conteudo=findall(app,'Tag','CanvasResponsivo');conteudo=conteudo(1);
    assert(conteudo.Position(3)>=1080 && conteudo.Position(4)>=720);
    assert(strcmp(conteudo.Parent.Scrollable,'on'));
    assert(faixa.Position(4)>=50 && sel.Position(3)>=260,...
        'Faixa da legenda ou seletor comprimidos; usar rolagem em telas pequenas.');
end
modo=findall(app,'Tag','ModoVisualizacao');modo.Value='Foco nos graficos';
cb=modo.ValueChangedFcn;cb(modo,[]);drawnow;
mensagem=findall(app,'Tag','StatusSimulacao');
assert(isequal(mensagem.Parent,faixa.Parent) && mensagem.Layout.Row~=faixa.Layout.Row,...
    'No modo foco, a mensagem nao pode ocupar a faixa da legenda.');
modo.Value='Configuracao e graficos';cb(modo,[]);drawnow;
cores={[1 .30 .30],[.25 .90 .35],[.35 .55 1]};nomes={'→ X vermelho','→ Y verde','→ Z azul'};
for k=1:3
    rotulo=findall(app,'Text',nomes{k});
    assert(isscalar(rotulo) && norm(rotulo.FontColor-cores{k})<1e-12,...
        'O tema sobrescreveu a cor da legenda dos eixos.');
end
% Trajetoria invalida nao impede a etapa geometrica anterior.
inicio=findall(app,'Tag','InicioTrajetoriaCadeia');inicio.Value='ainda nao definido';
sim=findall(app,'Tag','SimularCadeia');cb=sim.ButtonPushedFcn;cb(sim,[]);
ws=getappdata(app,'WorkspaceFigura');limparWS=onCleanup(@()fechar_janela_segura(ws));
assert(isgraphics(ws) && ~isempty(getappdata(app,'WorkspaceConfiguracao')),...
    'Workspace dependeu dos pontos de trajetoria.');
fechar_janela_segura(app);
fprintf('[OK] Controles reais: referenciais, legenda colorida e acesso por rolagem.\n');

catch ME
    registrar_erro_simulador(ME,'Verificacao de layout');
    rethrow(ME);
end
end
