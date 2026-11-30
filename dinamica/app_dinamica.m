function fig = app_dinamica(cfg,visivel)
% APP_DINAMICA Interface classica MATLAB, sem App Designer e sem visualizacao 3D.
% app_dinamica abre SCARA. app_dinamica(configuracao_dinamica(...)) abre um caso.
% O segundo argumento ('on'/'off') permite testes automatizados da janela.
if nargin<1 || isempty(cfg), cfg=configuracao_dinamica(); end
if nargin<2, visivel='on'; end
if islogical(visivel), if visivel, visivel='on'; else, visivel='off'; end; end
familias={'scara','esferico','cilindrico','antropomorfico','cartesiano'};
rotulos={'SCARA - RRP','Esférico - RRP','Cilíndrico - RPP / PRP','Antropomórfico - RRR','Cartesiano - PPP'};
livros={'4.1 - Carrinho e mola','4.2 - Carrinho e pendulo','4.3 - Massas nas pontas','4.4 - Elos distribuidos','4.5 - Braco polar'};
cores=struct('fundo',[.95 .97 .98],'painel',[1 1 1],'texto',[.12 .19 .24], ...
 'muted',[.32 .40 .45],'verde',[0 .38 .33],'erro',[.65 .12 .12]);
S=struct('cfg',cfg,'resultado',[],'ocupado',false,'ultimo_erro','');
posicao=posicao_janela_dinamica();
fig=figure('Name','Dinâmica robótica | Cálculo e conferência','NumberTitle','off', ...
 'MenuBar','none','ToolBar','none','Color',cores.fundo,'Units','pixels', ...
 'Position',posicao, ...
 'Visible','off','Tag','app_dinamica','Resize','on');
conteudo=adaptar_janela_dinamica(fig);
label(conteudo,'DINÂMICA ROBÓTICA',[.025 .935 .58 .045],19,true);
uicontrol(conteudo,'Style','pushbutton','String','Stewart (6 GDL)','Units','normalized', ...
 'Position',[.75 .935 .225 .045],'FontSize',11,'Callback',@(a,b)abrir_stewart_dinamica(),'Tag','abrir_stewart');
label(conteudo,'Dados fisicos > calculo > conferencia. Unidades SI; angulos em radianos.', ...
 [.025 .902 .92 .029],10,false);
H.gl=uicontrol(conteudo,'Style','popupmenu','String',{'3 GL - sem punho','4 GL - punho axial','6 GL - punho RRR'}, ...
 'Units','normalized','Position',[.535 .935 .19 .045],'FontSize',10,'Callback',@mudarGL,'Tag','graus_liberdade');
H.modo=uicontrol(conteudo,'Style','popupmenu','String',{'Manipuladores (3/4/6 GDL)','Exemplos do capitulo 4'}, ...
 'Units','normalized','Position',[.025 .846 .26 .043],'FontSize',11,'Callback',@mudarModo,'Tag','modo');
H.opcao=uicontrol(conteudo,'Style','popupmenu','String',rotulos,'Units','normalized', ...
 'Position',[.30 .846 .32 .043],'FontSize',11,'Callback',@mudarOpcao,'Tag','opcao');
H.ordem=uicontrol(conteudo,'Style','popupmenu','String',{'RPP (padrao)','PRP'}, ...
 'Units','normalized','Position',[.64 .846 .15 .043],'FontSize',10, ...
 'Callback',@mudarOrdem,'Visible','off','Tag','ordem');
H.restaurar=uicontrol(conteudo,'Style','pushbutton','String','Restaurar dados','Units','normalized', ...
 'Position',[.81 .846 .165 .043],'FontSize',10,'Callback',@restaurar,'Tag','restaurar');
esq=uipanel(conteudo,'Units','normalized','Position',[.025 .145 .455 .675], ...
 'BackgroundColor',cores.painel,'BorderType','line','Title',' Entradas ');
dir=uipanel(conteudo,'Units','normalized','Position',[.495 .145 .48 .675], ...
 'BackgroundColor',cores.painel,'BorderType','line','Title',' Resultados ');
nomesAbas={'Estado','Geometria','Corpos','Cargas','Base'};
for j=1:5
 H.abasEntrada(j)=uicontrol(esq,'Style','pushbutton','String',nomesAbas{j}, ...
  'Units','normalized','Position',[.02+(j-1)*.194 .918 .184 .055], ...
  'FontSize',10,'Callback',@(a,b) mostrarEntrada(j));
 H.entrada(j)=uipanel(esq,'Units','normalized','Position',[.01 .01 .98 .89], ...
  'BorderType','none','BackgroundColor',cores.painel,'Visible','off');
end
p=H.entrada(1);
label(p,'Estado e esforços adicionais',[.025 .89 .95 .075],13,true);
label(p,{'q = posicao, dq = velocidade, ddq = aceleracao.', ...
 'R: rad / rad/s / rad/s^2. P: m / m/s / m/s^2.'},[.025 .74 .95 .14],10,false);
H.estado=tabela(p,[.025 .38 .95 .34],{'Junta','q','dq','ddq','b viscoso','Qdis','Unid. q'}, ...
 [false true true true true true false],[65 80 80 80 80 80 60]);
set(H.estado,'Tag','estado','ColumnFormat',{'char','short g','short g','short g','short g','short g','char'});
H.ajudaEstado=label(p,{'b >= 0: atrito viscoso, D = b*dq.', ...
 'Qdis: esforco aplicado ao mecanismo, separado do viscoso.', ...
 'Atrito que se opoe ao movimento tem Qdis*dq <= 0.', ...
 'Use numeros decimais, nao expressoes como pi/6.'},[.025 .08 .95 .25],10,false);
p=H.entrada(2);
label(p,'Geometria e gravidade',[.025 .89 .95 .075],13,true);
H.parametros=tabela(p,[.025 .29 .95 .57],{'Parametro','Valor','Unidade'}, ...
 [false true false],[130 125 100]); set(H.parametros,'Tag','parametros');
label(p,{'Ao alterar comprimentos, revise CM, inercias e pontos de carga.', ...
 'Os valores iniciais sao ilustrativos; substitua pelos do seu robo.', ...
 'Nos exemplos 4.4/4.5: barras uniformes, Icm = m*l^2/12.'}, ...
 [.025 .04 .95 .21],10,false);
p=H.entrada(3);
label(p,'Massas, centros de massa e tensores',[.025 .89 .95 .075],13,true);
H.corpos=tabela(p,[.025 .45 .95 .38],{'m','CMx','CMy','CMz','Ixx','Iyy','Izz','Ixy','Ixz','Iyz'}, ...
 true(1,10),repmat(65,1,10)); set(H.corpos,'Tag','corpos');
label(p,{'Manipuladores: CM nos eixos DH do proprio elo (m).', ...
 'Inercia no centro de massa, em kg*m^2. Tensor simetrico.', ...
 'Ixy, Ixz, Iyz sao entradas do tensor, com seus sinais.', ...
 'Livro: dados derivados das hipoteses do enunciado; nao editaveis.'}, ...
 [.025 .09 .95 .28],10,false);
p=H.entrada(4);
label(p,'Forças e momentos externos',[.025 .89 .95 .075],13,true);
H.cargas=tabela(p,[.025 .45 .95 .38], ...
 {'Usar','Corpo','px','py','pz','Fx','Fy','Fz','Mx','My','Mz'}, ...
 true(1,11),[45 52 repmat(60,1,9)]); set(H.cargas,'Tag','cargas');
set(H.cargas,'ColumnFormat',[{'logical'} repmat({'numeric'},1,10)]);
label(p,{'Ponto local (m): referencial DH do elo, nos manipuladores.', ...
 'Nos exemplos do livro, o ponto e local ao CM/corpo escolhido.', ...
 'Forca (N) e momento (N*m): sempre no referencial fixo.', ...
 'O momento e um binario adicional; nao repita o braco da forca.', ...
 'Ative a linha para usar a carga. Tabela com rolagem horizontal.'}, ...
 [.025 .06 .95 .33],10,false);
p=H.entrada(5);
label(p,'Base e ferramenta',[.025 .89 .95 .075],13,true);
label(p,'Transformacao da base',[.025 .80 .95 .06],10,true);
H.base=tabela(p,[.025 .47 .95 .32],{'1','2','3','4'},true(1,4),repmat(80,1,4));set(H.base,'Tag','base');
label(p,'Transformacao da ferramenta',[.025 .38 .95 .06],10,true);
H.ferramenta=tabela(p,[.025 .05 .95 .32],{'1','2','3','4'},true(1,4),repmat(80,1,4));
set(H.ferramenta,'Tag','ferramenta');
abasSaida={'Esforços','Matriz M','Matriz C','Conferência'};
for j=1:4
 H.abasSaida(j)=uicontrol(dir,'Style','pushbutton','String',abasSaida{j}, ...
  'Units','normalized','Position',[.02+(j-1)*.244 .918 .234 .055], ...
  'FontSize',10,'Callback',@(a,b) mostrarSaida(j));
 H.saida(j)=uipanel(dir,'Units','normalized','Position',[.01 .01 .98 .89], ...
  'BorderType','none','BackgroundColor',cores.painel,'Visible','off');
end
p=H.saida(1);
label(p,'Esforços necessários dos atuadores',[.025 .89 .95 .075],13,true);
H.tau=tabela(p,[.025 .61 .95 .25],{'Junta','Esforco total','Unidade'},false(1,3),[130 155 100]);
set(H.tau,'Tag','resultado_tau');
H.tituloTermos=label(p,'Contribuições para o esforço total',[.025 .49 .95 .07],11,true);
H.termos=tabela(p,[.025 .13 .95 .34], ...
 {'M*ddq','H1','H2','D','G','-Qext','-Qdis'},false(1,7),repmat(80,1,7));
set(H.termos,'Tag','resultado_termos');
H.equacao=label(p,'tau = M*ddq + H1 + H2 + D + G - Qext - Qdis',[.025 .025 .95 .08],10,false);
for j=2:3
 p=H.saida(j); titulo='Matriz de massa M'; if j==3,titulo='Matriz C (h = C*dq)';end
 label(p,titulo,[.025 .89 .95 .075],13,true);
 H.matrizes(j-1)=tabela(p,[.025 .35 .95 .49],{},false,[]);
 label(p,{'Linhas e colunas seguem a ordem das juntas.', ...
  'Com juntas R/P misturadas, nao ha uma unidade unica para a matriz.', ...
  'Os dados exportados preservam toda a precisao numerica.'},[.025 .07 .95 .23],10,false);
end
p=H.saida(4);
H.tituloConferencia=label(p,'Conferencia independente',[.025 .88 .95 .09],12,true);
H.conferencia=tabela(p,[.025 .48 .95 .35], ...
 {'Referencia','Calculado','Erro'},false(1,3),[135 135 135]); set(H.conferencia,'Tag','conferencia');
H.verificacao=label(p,'Calcule para conferir os resultados.',[.025 .36 .95 .09],11,true);
H.energia=label(p,'',[.025 .23 .95 .11],10,false);
label(p,{'A comparacao usa M*ddq + h + G, sem atrito/cargas adicionais.', ...
 'O esforco total, com as suas entradas, aparece na aba Esforcos.'}, ...
 [.025 .055 .95 .15],10,false);
H.calcular=uicontrol(conteudo,'Style','pushbutton','String','Resolução numérica', ...
 'Units','normalized','Position',[.025 .075 .225 .05],'FontSize',12,'FontWeight','bold', ...
 'BackgroundColor',cores.verde,'ForegroundColor',[1 1 1],'Callback',@calcular,'Tag','calcular');
H.exportar=uicontrol(conteudo,'Style','pushbutton','String','Exportar numérico .MAT', ...
 'Units','normalized','Position',[.685 .075 .29 .05],'FontSize',11, ...
 'Callback',@exportar,'Enable','off','Tag','exportar');
H.simbolico=uicontrol(conteudo,'Style','pushbutton','String','Resolução simbólica', ...
 'Units','normalized','Position',[.265 .075 .225 .05],'FontSize',11, ...
 'Callback',@calcularSimbolico,'Tag','calcular_simbolico');
H.ajuda=uicontrol(conteudo,'Style','pushbutton','String','Entenda os termos', ...
 'Units','normalized','Position',[.505 .075 .165 .05],'FontSize',10, ...
 'Callback',@(a,b)app_ajuda_dinamica(),'Tag','ajuda_dinamica');
H.status=label(conteudo,'Carregando dados...',[.025 .037 .95 .027],10,true);
label(conteudo,'Numerico dos manipuladores: sem toolboxes. Livro/modo simbolico: Symbolic Math Toolbox. Valores exibidos com 7 algarismos.', ...
 [.025 .004 .95 .025],8,false);
S.handles=H;
carregar(cfg); mostrarEntrada(1); mostrarSaida(1);
if strcmp(cfg.fonte,'manipulador'), calcular([],[]); end
aplicar_tema_dinamica(fig);set(fig,'Visible',visivel); publicar();

 function h=label(parent,texto,pos,tamanho,negrito)
  peso='normal'; if negrito,peso='bold';end
  if strcmp(get(parent,'Type'),'figure'),bg=get(parent,'Color');else,bg=get(parent,'BackgroundColor');end
  h=uicontrol(parent,'Style','text','String',texto,'Units','normalized','Position',pos, ...
   'HorizontalAlignment','left','FontSize',tamanho,'FontWeight',peso, ...
   'BackgroundColor',bg,'ForegroundColor',cores.texto);
 end
 function h=tabela(parent,pos,colunas,editavel,larguras)
  h=uitable(parent,'Units','normalized','Position',pos,'Data',{}, ...
   'ColumnName',colunas,'ColumnEditable',editavel,'FontSize',10, ...
   'ForegroundColor',[.08 .11 .15],'BackgroundColor',[1 1 1;.94 .96 .98],'CellEditCallback',@alterado);
  if ~isempty(larguras),set(h,'ColumnWidth',num2cell(larguras));end
 end
 function publicar()
  if ishandle(fig)
   S.ocupado=isequal(getappdata(fig,'DinamicaOcupada'),true);guidata(fig,S);
  end
 end
 function mostrarEntrada(indice)
  for ii=1:5
   set(H.entrada(ii),'Visible',liga(ii==indice));
   set(H.abasEntrada(ii),'FontWeight',peso(ii==indice));
  end
 end
 function mostrarSaida(indice)
  for ii=1:4
   set(H.saida(ii),'Visible',liga(ii==indice));
   set(H.abasSaida(ii),'FontWeight',peso(ii==indice));
  end
 end
 function carregar(c)
  S.cfg=c; S.resultado=[]; S.ultimo_erro='';
  if strcmp(c.fonte,'manipulador')
   opcoesGL=[3 4 6];set(H.gl,'Visible','on','Value',find(opcoesGL==numel(c.tipo),1));
   rotulosAtuais=rotulos;
   for ir=1:numel(rotulos)
    if numel(c.tipo)==4,rotulosAtuais{ir}=[rotulos{ir} ' + R axial'];end
    if numel(c.tipo)==6
     punho='ZYZ';if strcmp(familias{ir},'antropomorfico'),punho='XYX';end
     if strcmp(c.nome,familias{ir})&&isfield(c.parametros,'punho'),punho=c.parametros.punho;end
     rotulosAtuais{ir}=[rotulos{ir} ' + ' punho];
    end
   end
   set(H.modo,'Value',1);set(H.opcao,'String',rotulosAtuais,'Value',find(strcmp(c.nome,familias),1));
   if strcmp(c.nome,'cilindrico')
    set(H.ordem,'Visible','on','Value',1+strcmp(c.parametros.ordem,'PRP'));
   else
    set(H.ordem,'Visible','off');
   end
  else
   set(H.gl,'Visible','off');
   set(H.modo,'Value',2);set(H.opcao,'String',livros,'Value',c.numero);set(H.ordem,'Visible','off');
  end
  n=numel(c.tipo);
  if n>3
   set(H.estado,'Position',[.025 .30 .95 .42]);set(H.ajudaEstado,'Position',[.025 .015 .95 .27]);
   set(H.corpos,'Position',[.025 .39 .95 .44]);set(H.tau,'Position',[.025 .48 .95 .38]);
   set(H.tituloTermos,'Position',[.025 .395 .95 .06]);set(H.termos,'Position',[.025 .07 .95 .32]);
   set(H.equacao,'Position',[.025 .005 .95 .055]);
  else
   set(H.estado,'Position',[.025 .38 .95 .34]);set(H.ajudaEstado,'Position',[.025 .08 .95 .25]);
   set(H.corpos,'Position',[.025 .45 .95 .38]);set(H.tau,'Position',[.025 .61 .95 .25]);
   set(H.tituloTermos,'Position',[.025 .49 .95 .07]);set(H.termos,'Position',[.025 .13 .95 .34]);
   set(H.equacao,'Position',[.025 .025 .95 .08]);
  end
  dados=cell(n,7);
  for ii=1:n
   dados(ii,:)={sprintf('%d (%c)',ii,c.tipo(ii)),c.q(ii),c.dq(ii),c.ddq(ii),c.b(ii),c.Qdis(ii),unidade(c.tipo(ii))};
  end
  set(H.estado,'Data',dados,'RowName',[]);
  dados=cell(numel(c.campos),3);
  for ii=1:numel(c.campos)
   dados(ii,:)={c.campos{ii},valorParametro(c,c.campos{ii}),c.unidades_param{ii}};
  end
  set(H.parametros,'Data',dados,'RowName',[]);
  atualizarCorpos(c);
  dados=cell(numel(c.cargas),11);
  for ii=1:numel(c.cargas)
   cc=c.cargas(ii); dados(ii,:)=[{logical(cc.ativa),cc.elo} num2cell([cc.ponto(:);cc.forca(:);cc.momento(:)].')];
  end
  set(H.cargas,'Data',dados,'RowName',[]);
  if strcmp(c.fonte,'manipulador')
   set(H.base,'Data',c.parametros.base,'Enable','on');set(H.ferramenta,'Data',c.parametros.ferramenta,'Enable','on');
  else
   set(H.base,'Data',eye(4),'Enable','off');set(H.ferramenta,'Data',eye(4),'Enable','off');
  end
  limpar();set(H.status,'String','Dados ilustrativos carregados. Revise e pressione Resolucao numerica.','ForegroundColor',cores.muted); publicar();
 end
 function atualizarCorpos(c)
  if strcmp(c.fonte,'manipulador')
   p=c.parametros; dados=zeros(numel(p.massas),10);
   for ii=1:numel(p.massas)
    I=p.inercias(:,:,ii); dados(ii,:)=[p.massas(ii) p.cm(:,ii).' I(1,1) I(2,2) I(3,3) I(1,2) I(1,3) I(2,3)];
   end
   set(H.corpos,'Data',dados,'ColumnName',{'m','CMx','CMy','CMz','Ixx','Iyy','Izz','Ixy','Ixz','Iyz'}, ...
    'ColumnEditable',true(1,10),'ColumnWidth',num2cell(repmat(65,1,10)),'Enable','on');
  else
   p=c.parametros;
   if c.numero==1, dados=[p.m 0]; else,dados=[p.m1 0;p.m2 0];end
   if c.numero>=4,dados(:,2)=[p.m1*p.l1^2/12;p.m2*p.l2^2/12];end
   set(H.corpos,'Data',dados,'ColumnName',{'Massa (kg)','Icm z (kg*m^2)'}, ...
    'ColumnEditable',[false false],'ColumnWidth',{130 180},'Enable','on');
  end
 end
 function c=lerEntradas()
  c=S.cfg; dados=get(H.estado,'Data');
  x=numeros(dados(:,2:6)); c.q=x(:,1);c.dq=x(:,2);c.ddq=x(:,3);c.b=x(:,4);c.Qdis=x(:,5);
  dados=get(H.parametros,'Data');
  for ii=1:numel(c.campos),c=definirParametro(c,c.campos{ii},numeros(dados(ii,2)));end
  if strcmp(c.fonte,'manipulador')
   dados=numeros(get(H.corpos,'Data'));c.parametros.massas=dados(:,1);c.parametros.cm=dados(:,2:4).';
   for ii=1:size(dados,1)
    v=dados(ii,5:10); c.parametros.inercias(:,:,ii)=[v(1) v(4) v(5);v(4) v(2) v(6);v(5) v(6) v(3)];
   end
   c.parametros.base=numeros(get(H.base,'Data'));c.parametros.ferramenta=numeros(get(H.ferramenta,'Data'));
   c.parametros.B=diag(c.b);
  end
  dados=get(H.cargas,'Data');
  for ii=1:size(dados,1)
   ativa=dados{ii,1};assert(isscalar(ativa) && (islogical(ativa)||isnumeric(ativa)) && any(ativa==[0 1]),'Marque Usar como verdadeiro ou falso.');
   c.cargas(ii).ativa=logical(ativa);
   if ~ativa,continue;end
   v=numeros(dados(ii,2:11));c.cargas(ii).elo=v(1);c.cargas(ii).ponto=v(2:4).';
   c.cargas(ii).forca=v(5:7).';c.cargas(ii).momento=v(8:10).';
  end
 end
 function limpar()
  set(H.tau,'Data',{});set(H.termos,'Data',{});
  set(H.matrizes,'Data',{});set(H.conferencia,'Data',{});
  set(H.exportar,'Enable','off');set(H.verificacao,'String','Sem resultado atual.');set(H.energia,'String','');
 end
 function alterado(~,~)
  S.resultado=[];S.ultimo_erro='';limpar();
  set(H.status,'String','Entradas alteradas. Revise CM/inercias e recalcule.','ForegroundColor',cores.muted);publicar();
 end
 function calcular(~,~)
  if isequal(getappdata(fig,'DinamicaOcupada'),true),return;end
  setappdata(fig,'DinamicaOcupada',true);S.ocupado=true;S.resultado=[];S.ultimo_erro='';limpar();
  set(H.calcular,'Enable','off');set(H.simbolico,'Enable','off');set(fig,'Pointer','watch');
  limpeza=onCleanup(@()liberarDinamica(fig,H));
  set(H.status,'String','Calculando e conferindo...','ForegroundColor',cores.muted);drawnow;
  if ~ishandle(fig),return,end
  try
   c=lerEntradas();out=calcular_painel_dinamica(c);
   S.cfg=c; S.resultado=out;
   if strcmp(c.fonte,'livro'),atualizarCorpos(c);end
   n=numel(out.tipo); dados=cell(n,3);
   for ii=1:n,dados(ii,:)={sprintf('%d (%c)',ii,out.tipo(ii)),sprintf('%.7g',out.dinamica.tau(ii)),out.unidades{ii}};end
   set(H.tau,'Data',dados,'RowName',[]);set(H.termos,'Data',formatar(out.termos(:,1:7)));
   nomes=arrayfun(@(ii)sprintf('Junta %d',ii),1:n,'UniformOutput',false);
   set(H.termos,'RowName',nomes);
   set(H.matrizes(1),'Data',formatar(out.dinamica.M),'RowName',nomes,'ColumnName',nomes);
   set(H.matrizes(2),'Data',formatar(out.dinamica.C),'RowName',nomes,'ColumnName',nomes);
   set(H.conferencia,'Data',formatar([out.referencia out.base out.erro]),'RowName',nomes);
   set(H.tituloConferencia,'String',out.verificacao);
   if out.coincide
    set(H.verificacao,'String','APROVADO - diferenca dentro da tolerancia.','ForegroundColor',cores.verde);
    set(H.status,'String','Conferencia aprovada. Resultados atuais.','ForegroundColor',cores.verde);
   else
    set(H.verificacao,'String','DIVERGENCIA - confira os dados e as equacoes.','ForegroundColor',cores.erro);
    set(H.status,'String','Divergencia na conferencia. Resultado disponivel para analise.','ForegroundColor',cores.erro);
   end
   if isfield(out.dinamica,'K')
    set(H.energia,'String',sprintf('K = %.7g J\nP = %.7g J',out.dinamica.K,out.dinamica.P));
   else
    set(H.energia,'String','Referencia independente: Newton-Euler.');
   end
   set(H.exportar,'Enable','on');publicar();
  catch erro
   S.ultimo_erro=erro.message;set(H.status,'String',['Confira as entradas: ' erro.message],'ForegroundColor',cores.erro);publicar();
   if strcmp(get(fig,'Visible'),'on'),errordlg(erro.message,'Dados invalidos','modal');end
  end
 end
 function calcularSimbolico(~,~)
  if isequal(getappdata(fig,'DinamicaOcupada'),true),return;end
  % Apenas a estrutura identifica o caso; nao substitui numeros das tabelas.
  setappdata(fig,'DinamicaOcupada',true);S.ocupado=true;publicar();set(H.calcular,'Enable','off');set(H.simbolico,'Enable','off');
  limpezaSimbolica=onCleanup(@()liberarDinamica(fig,H));
  app_equacoes_dinamica(S.cfg);
 end
 function n=glAtual()
  opcoes=[3 4 6];n=opcoes(get(H.gl,'Value'));
 end
 function mudarGL(~,~)
  ordem='RPP';if strcmp(S.cfg.nome,'cilindrico'),ordem=S.cfg.parametros.ordem;end
  carregar(configuracao_dinamica('manipulador',S.cfg.nome,ordem,glAtual()));
  mostrarEntrada(1);mostrarSaida(1);
 end
 function mudarModo(~,~)
  if get(H.modo,'Value')==1,carregar(configuracao_dinamica());
  else,carregar(configuracao_dinamica('livro',1));end
  mostrarEntrada(1);mostrarSaida(1);
 end
 function mudarOpcao(~,~)
  ind=get(H.opcao,'Value');
  if get(H.modo,'Value')==1,carregar(configuracao_dinamica('manipulador',familias{ind},'RPP',glAtual()));
  else,carregar(configuracao_dinamica('livro',ind));end
  mostrarEntrada(1);mostrarSaida(1);
 end
 function mudarOrdem(~,~)
  ordens={'RPP','PRP'};carregar(configuracao_dinamica('manipulador','cilindrico',ordens{get(H.ordem,'Value')},glAtual()));
  mostrarEntrada(1);mostrarSaida(1);
 end
 function restaurar(~,~)
  if strcmp(S.cfg.fonte,'livro')
   c=configuracao_dinamica('livro',S.cfg.numero);
  elseif strcmp(S.cfg.nome,'cilindrico'),c=configuracao_dinamica('manipulador','cilindrico',S.cfg.parametros.ordem,glAtual());
  else
   c=configuracao_dinamica('manipulador',S.cfg.nome,'RPP',glAtual());
  end
  carregar(c);
 end
 function exportar(~,~)
  if isempty(S.resultado),return;end
  [arquivo,pasta]=uiputfile('*.mat','Salvar resultado e entradas','resultado_dinamica.mat');
  if isequal(arquivo,0),return;end
  resultado=S.resultado;configuracao=resultado.configuracao;
  try
   save(fullfile(pasta,arquivo),'resultado','configuracao','-v7');
   set(H.status,'String','Arquivo .MAT salvo com resultados e entradas.','ForegroundColor',cores.verde);
  catch erro
   set(H.status,'String',['Falha ao salvar: ' erro.message],'ForegroundColor',cores.erro);
  end
 end
end
function texto=liga(v)
if v,texto='on';else,texto='off';end
end
function texto=peso(v)
if v,texto='bold';else,texto='normal';end
end
function u=unidade(tipo)
if tipo=='R',u='rad';else,u='m';end
end
function x=numeros(dados)
if iscell(dados)
 x=zeros(size(dados));
 for i=1:numel(dados)
  v=dados{i};assert(isnumeric(v) && isreal(v) && isscalar(v) && isfinite(v), ...
   'Use numeros reais finitos em formato decimal, nao expressoes.');x(i)=v;
 end
else
 x=dados;
end
assert(isnumeric(x) && isreal(x) && all(isfinite(x(:))),'Use numeros reais finitos.');
end
function v=valorParametro(c,k)
p=c.parametros;
if strcmp(c.fonte,'livro'),v=p.(k);return;end
switch k
 case 'L1',v=p.L(1);
 case 'L2',v=p.L(2);
 case 'gx',v=p.gravidade(1);
 case 'gy',v=p.gravidade(2);
 case 'gz',v=p.gravidade(3);
 otherwise,v=p.(k);
end
end
function c=definirParametro(c,k,v)
if strcmp(c.fonte,'livro'),c.parametros.(k)=v;return;end
switch k
 case 'L1',c.parametros.L(1)=v;
 case 'L2',c.parametros.L(2)=v;
 case 'gx',c.parametros.gravidade(1)=v;
 case 'gy',c.parametros.gravidade(2)=v;
 case 'gz',c.parametros.gravidade(3)=v;
 otherwise,c.parametros.(k)=v;
end
end
function dados=formatar(x)
dados=cell(size(x));for i=1:numel(x),dados{i}=sprintf('%.7g',x(i));end
end

function liberarDinamica(fig,H)
% Captura apenas handles: a limpeza nao depende do workspace compartilhado S.
if ~ishandle(fig),return,end
setappdata(fig,'DinamicaOcupada',false);
dados=guidata(fig);
if isstruct(dados),dados.ocupado=false;guidata(fig,dados);end
if ishandle(H.calcular),set(H.calcular,'Enable','on');end
if ishandle(H.simbolico),set(H.simbolico,'Enable','on');end
set(fig,'Pointer','arrow');
end
