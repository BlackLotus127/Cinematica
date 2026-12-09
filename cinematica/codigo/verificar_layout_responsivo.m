function verificar_layout_responsivo(incluirTesteGrafico)
% PAPEL DESTE ARQUIVO: Verificacao de desenvolvimento: Verificacoes de layout e recursos de
% interface; nao valida geometria do robo.
% SE O PROFESSOR PERGUNTAR: Testes verificam casos especificos; passar neles nao certifica todas
% as trajetorias nem colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% VERIFICAR_LAYOUT_RESPONSIVO Padrao sem criar janelas ou timers.
% true testa somente uma figura minima oculta; nao abre os aplicativos.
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
catch ME
    registrar_erro_simulador(ME,'Verificacao de layout');
    rethrow(ME);
end
end
