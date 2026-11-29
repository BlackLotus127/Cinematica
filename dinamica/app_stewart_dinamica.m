function fig = app_stewart_dinamica(cfg,visivel)
% Interface de dinamica Stewart; pernas inerciais opcionais, sem toolboxes.
if nargin<1||isempty(cfg)
 cfg=struct('p',parametros_stewart(),'q',[0;0;.8;0;0;0],'dq',zeros(6,1), ...
 'ddq',zeros(6,1),'forcas',zeros(6,1),'Qdis',zeros(6,1), ...
 'carga',struct('forca',zeros(3,1),'momento',zeros(3,1),'ponto',zeros(3,1)),'modo',1);
end
if nargin<2,visivel='on';end
if ~isfield(cfg.p,'pernas'),cfg.p.pernas=parametros_pernas_stewart();end
janelaPernas=[];
bg=[.95 .97 .98];fg=[.12 .19 .24];verde=[0 .38 .33];
fig=figure('Name','Stewart | Dinamica de cadeia fechada','NumberTitle','off','MenuBar','none', ...
 'ToolBar','none','Color',bg,'Units','pixels','Position',posicao_janela_dinamica(),'Visible','off','Tag','app_stewart');
conteudo=adaptar_janela_dinamica(fig);
S=struct('configuracao',cfg,'resultado',[],'ultimo_erro','','handles',struct());
texto(conteudo,'STEWART: DINAMICA DE CADEIA FECHADA',[.025 .94 .95 .045],18);
texto(conteudo,'Plataforma rigida; massas/inercia das pernas opcionais na aba Atuadores. Dados ilustrativos.', ...
 [.025 .903 .95 .028],11);
H.modo=uicontrol(conteudo,'Style','popupmenu','String',{'Inversa: movimento -> seis forcas','Direta: seis forcas -> aceleracao'}, ...
 'Units','normalized','Position',[.025 .844 .43 .045],'Value',cfg.modo,'Callback',@mudar,'Tag','modo_stewart');
texto(conteudo,'SI: metros, kg, segundos, radianos, N e N*m.',[.5 .85 .47 .03],11);
L=uipanel(conteudo,'Title','1. Informe os dados','Units','normalized','Position',[.025 .16 .46 .67],'BackgroundColor','w');
R=uipanel(conteudo,'Title','2. Consulte os resultados','Units','normalized','Position',[.5 .16 .475 .67],'BackgroundColor','w');
nomes={'Estado','Fixacoes','Corpo','Cargas','Atuadores'};
for j=1:5
 H.abas(j)=uicontrol(L,'Style','pushbutton','String',nomes{j},'Units','normalized', ...
  'Position',[.01+(j-1)*.197 .91 .19 .065],'Callback',@(a,b)aba(j,true));
 H.paineis(j)=uipanel(L,'Units','normalized','Position',[.01 .01 .98 .89],'BorderType','none','BackgroundColor','w','Visible','off');
end
p=H.paineis(1);
texto(p,'Pose e movimento da plataforma',[.02 .86 .96 .1],13);
texto(p,{'q = [x; y; z; roll; pitch; yaw]. R = Rz*Ry*Rx.', ...
 'Inversa usa ddq. Direta usa f (forca axial de cada perna).', ...
 'f > 0: empurra da base para a plataforma. Use numeros decimais.'},[.02 .64 .96 .2],10);
H.estado=tab(p,[.02 .18 .96 .44],{'q','dq','ddq','f (N)'},[true true true true]);
set(H.estado,'Data',[cfg.q cfg.dq cfg.ddq cfg.forcas],'RowName',{'x (m) / perna 1','y (m) / perna 2','z (m) / perna 3','roll (rad) / perna 4','pitch (rad) / perna 5','yaw (rad) / perna 6'},'ColumnWidth',{85 85 85 85});
texto(p,'Velocidades: m/s e rad/s. Aceleracoes: m/s^2 e rad/s^2.',[.02 .04 .96 .1],10);
p=H.paineis(2);
texto(p,{'Pontos de fixacao (m), um par por perna.', ...
 'B: eixos da base. A: eixos locais da plataforma.', ...
 'A origem da plataforma e definida por x, y, z. Cada linha liga Bi a Ai.'},[.02 .71 .96 .23],11);
H.fixacoes=tab(p,[.02 .19 .96 .49],{'Bx','By','Bz','Ax','Ay','Az'},true(1,6));
set(H.fixacoes,'Data',[cfg.p.base.' cfg.p.plataforma.'],'RowName',{'Perna 1','Perna 2','Perna 3','Perna 4','Perna 5','Perna 6'},'ColumnWidth',repmat({78},1,6));
texto(p,'Edite os 6 pares para representar outra geometria 6-UPS.',[.02 .04 .96 .1],10);
p=H.paineis(3);
texto(p,{'Massa e tensor da plataforma COM eventual carga rigida.', ...
 'Centro de massa e tensor no referencial local; tensor em relacao ao CM.', ...
 'Ixy, Ixz, Iyz sao elementos do tensor (nao produtos sem sinal).'},[.02 .72 .96 .23],10);
val=[cfg.p.massa;cfg.p.cm;cfg.p.inercia(1,1);cfg.p.inercia(2,2);cfg.p.inercia(3,3);cfg.p.inercia(1,2);cfg.p.inercia(1,3);cfg.p.inercia(2,3);cfg.p.gravidade];
H.corpo=tab(p,[.02 .04 .96 .65],{'Valor'},true);
set(H.corpo,'Data',val,'RowName',{'massa (kg)','CMx (m)','CMy (m)','CMz (m)','Ixx (kg*m^2)','Iyy (kg*m^2)','Izz (kg*m^2)','Ixy (kg*m^2)','Ixz (kg*m^2)','Iyz (kg*m^2)','gx (m/s^2)','gy (m/s^2)','gz (m/s^2)'},'ColumnWidth',{260});
p=H.paineis(4);
texto(p,{'Forca e momento livre expressos nos eixos globais.', ...
 'Ponto de aplicacao expresso nos eixos LOCAIS da plataforma.', ...
 'O braco de alavanca e incluido automaticamente no momento.'},[.02 .71 .96 .23],11);
H.carga=tab(p,[.02 .27 .96 .39],{'X','Y','Z'},true(1,3));
set(H.carga,'Data',[cfg.carga.forca.';cfg.carga.momento.';cfg.carga.ponto.'],'RowName',{'Forca (N)','Momento (N*m)','Ponto local (m)'},'ColumnWidth',{110 110 110});
p=H.paineis(5);
texto(p,{'Atrito viscoso b >= 0. Mola k >= 0; comprimento livre l0.', ...
 'Qdis: esforco axial aplicado, separado do viscoso.', ...
 'Se resiste ao movimento, Qdis_i * dl_i <= 0.', ...
 'Limites sao de comprimento total; nao verificam colisoes/juntas.'},[.02 .69 .96 .27],10);
H.atuadores=tab(p,[.02 .18 .96 .48],{'b (N*s/m)','k (N/m)','l0 (m)','Qdis (N)','min (m)','max (m)'},true(1,6));
set(H.atuadores,'Data',[cfg.p.b cfg.p.k cfg.p.l0 cfg.Qdis cfg.p.comprimento_min cfg.p.comprimento_max], ...
 'RowName',{'Perna 1','Perna 2','Perna 3','Perna 4','Perna 5','Perna 6'},'ColumnWidth',repmat({82},1,6));
H.pernas=uicontrol(p,'Style','pushbutton','String','Massas e inercias das pernas...', ...
 'Units','normalized','Position',[.02 .04 .96 .09],'Callback',@abrirPernas,'Tag','EditarPernasStewart');
nomes={'Resumo','Massa M','Coriolis C','Termos','Cadeia fechada'};
for j=1:5
 H.abasR(j)=uicontrol(R,'Style','pushbutton','String',nomes{j},'Units','normalized', ...
  'Position',[.01+(j-1)*.197 .91 .19 .065],'Callback',@(a,b)aba(j,false));
 H.paineisR(j)=uipanel(R,'Units','normalized','Position',[.01 .01 .98 .89],'BorderType','none','BackgroundColor','w','Visible','off');
end
p=H.paineisR(1);
texto(p,'Forcas e movimento dos seis atuadores',[.02 .86 .96 .1],13);
H.resumo=tab(p,[.02 .44 .96 .4],{'f (N)','l (m)','dl (m/s)','ddl (m/s^2)'},false(1,4));
set(H.resumo,'ColumnWidth',{112 112 112 112},'RowName',{'Perna 1','Perna 2','Perna 3','Perna 4','Perna 5','Perna 6'});
H.movimento=tab(p,[.02 .035 .96 .37],{'ddq calculado','Unidade'},[false false]);
set(H.movimento,'ColumnWidth',{200 160},'RowName',{'x','y','z','roll','pitch','yaw'});
H.M=tab(H.paineisR(2),[.02 .3 .96 .57],{'x','y','z','roll','pitch','yaw'},false(1,6));
texto(H.paineisR(2),{'Matriz de massa nas coordenadas da plataforma.', ...
 'Energia cinetica K = dq''*M*dq/2. Nao e massa de cada atuador.', ...
 'Blocos: translacao kg; acoplamento kg*m; rotacao kg*m^2.'},[.02 .04 .96 .23],11);
H.C=tab(H.paineisR(3),[.02 .3 .96 .57],{'x','y','z','roll','pitch','yaw'},false(1,6));
texto(H.paineisR(3),{'C*dq = H1 + H2. C usa a convencao de Christoffel.', ...
 'H1: termos de velocidades ao quadrado; H2: termos cruzados.', ...
 'As colunas correspondem a x, y, z, roll, pitch, yaw.'},[.02 .04 .96 .23],11);
H.termos=tab(H.paineisR(4),[.02 .3 .96 .57],{'Inercia','H1','H2','Viscoso','Potencial','-Externo','-Qdis'},false(1,7));
set(H.termos,'ColumnWidth',repmat({100},1,7),'RowName',{'Perna 1','Perna 2','Perna 3','Perna 4','Perna 5','Perna 6'});
texto(H.paineisR(4),{'Cada linha corresponde a uma perna; valores em N.', ...
 'A soma das sete colunas e a forca total f.', ...
 'Potencial inclui gravidade e molas. Arraste colunas para ampliar.'},[.02 .04 .96 .23],11);
H.restricao=tab(H.paineisR(5),[.02 .36 .96 .48],{'lambda (N)','residuo aceleracao'},[false false]);
set(H.restricao,'ColumnWidth',{210 210},'RowName',{'Perna 1','Perna 2','Perna 3','Perna 4','Perna 5','Perna 6'});
H.conferencia=texto(H.paineisR(5),'Calcule para conferir.',[.02 .02 .96 .30],10);
H.calcular=uicontrol(conteudo,'Style','pushbutton','String','Calcular dinamica','Units','normalized', ...
 'Position',[.025 .085 .23 .05],'BackgroundColor',verde,'ForegroundColor','w','FontWeight','bold','Callback',@calcular,'Tag','calcular_stewart');
H.exportar=uicontrol(conteudo,'Style','pushbutton','String','Exportar .MAT','Units','normalized', ...
 'Position',[.27 .085 .17 .05],'Enable','off','Callback',@exportar);
H.status=texto(conteudo,'Edite os dados e calcule.',[.46 .075 .51 .07],11);
texto(conteudo,'6-UPS rigida: cilindros/hastes e inercia refletida opcionais; sem folgas, flexibilidade ou limites de forca.',[.025 .02 .95 .04],10);
H.simbolico=uicontrol(conteudo,'Style','pushbutton','String','Simbolico: pernas ideais','Units','normalized', ...
 'Position',[.755 .94 .22 .045],'FontSize',10, ...
 'Callback',@(a,b)app_equacoes_dinamica(struct('fonte','stewart')),'Tag','calcular_simbolico');
H.ajuda=uicontrol(conteudo,'Style','pushbutton','String','Entenda os termos','Units','normalized', ...
 'Position',[.755 .89 .22 .04],'FontSize',10, ...
 'Callback',@(a,b)app_ajuda_dinamica(),'Tag','ajuda_dinamica');
set(fig,'CloseRequestFcn',@fecharTudo);
S.handles=H;guidata(fig,S);aba(1,true);aba(1,false);ajustarModo();aplicar_tema_dinamica(fig);set(fig,'Visible',visivel);calcular();
 function fecharTudo(~,~)
  if ~isempty(janelaPernas)&&isgraphics(janelaPernas),delete(janelaPernas);end
  delete(fig);
 end
 function abrirPernas(~,~)
  if ~isempty(janelaPernas)&&isgraphics(janelaPernas),figure(janelaPernas);return,end
  geometria=S.configuracao.p;vFix=get(H.fixacoes,'Data');geometria.base=vFix(:,1:3).';geometria.plataforma=vFix(:,4:6).';
  geometria.pernas=parametros_pernas_stewart();vEstado=get(H.estado,'Data');pose=vEstado(:,1);referencia=nucleo_stewart(geometria,pose);
  janelaPernas=uifigure('Name','Stewart: propriedades das pernas','Position',posicao_janela_dinamica(),'Tag','EditorPernasStewart');
  raizP=uigridlayout(janelaPernas,[2 1]);raizP.RowHeight={'1x',36};
  conteudoP=uipanel(raizP);editorP=painel_pernas_stewart(conteudoP,S.configuracao.p.pernas,referencia.comprimentos);
  uibutton(raizP,'Text','Aplicar propriedades e recalcular depois','ButtonPushedFcn',@aplicarPernas);
  function aplicarPernas(~,~)
   if ~ishandle(fig),delete(janelaPernas);return,end
   try
    dadosPernas=editorP.ler();S.configuracao.p.pernas=dadosPernas;mudar([],[]);delete(janelaPernas);
   catch erroPernas,uialert(janelaPernas,erroPernas.message,'Propriedades invalidas');end
  end
 end
 function h=texto(parent,str,pos,tam)
  if strcmp(get(parent,'Type'),'figure'),cor=get(parent,'Color');else,cor=get(parent,'BackgroundColor');end
  h=uicontrol(parent,'Style','text','String',str,'Units','normalized','Position',pos, ...
   'FontSize',tam,'HorizontalAlignment','left','ForegroundColor',fg,'BackgroundColor',cor);
 end
 function h=tab(parent,pos,col,edit)
  h=uitable(parent,'Units','normalized','Position',pos,'ColumnName',col,'ColumnEditable',edit, ...
   'Data',[],'FontSize',10,'CellEditCallback',@mudar,'ColumnFormat',repmat({'short g'},1,numel(col)));
 end
 function aba(j,entrada)
  if entrada,pa=H.paineis;bo=H.abas;else,pa=H.paineisR;bo=H.abasR;end
  for k=1:5
   if k==j,v='on';peso='bold';else,v='off';peso='normal';end
   set(pa(k),'Visible',v);set(bo(k),'FontWeight',peso);
  end
 end
 function ajustarModo()
  inversa=get(H.modo,'Value')==1;
  set(H.estado,'ColumnEditable',[true true inversa ~inversa]);
 end
 function mudar(~,~)
  ajustarModo();
  S.resultado=[];S.ultimo_erro='';limpar();set(H.status,'String','Dados alterados. Clique Calcular dinamica.','ForegroundColor',fg);guidata(fig,S);
 end
 function limpar()
  for h=[H.resumo H.movimento H.M H.C H.termos H.restricao],set(h,'Data',[]);end
  set(H.exportar,'Enable','off');set(H.conferencia,'String','Resultado pendente.');
 end
 function calcular(varargin)
  try
   set(H.status,'String','Calculando...');drawnow;
   c=S.configuracao;v=get(H.estado,'Data');c.q=v(:,1);c.dq=v(:,2);c.ddq=v(:,3);c.forcas=v(:,4);c.modo=get(H.modo,'Value');
   v=get(H.fixacoes,'Data');c.p.base=v(:,1:3).';c.p.plataforma=v(:,4:6).';
   v=get(H.corpo,'Data');c.p.massa=v(1);c.p.cm=v(2:4);c.p.gravidade=v(11:13);
   c.p.inercia=[v(5) v(8) v(9);v(8) v(6) v(10);v(9) v(10) v(7)];
   v=get(H.carga,'Data');c.carga=struct('forca',v(1,:).','momento',v(2,:).','ponto',v(3,:).');
   v=get(H.atuadores,'Data');c.p.b=v(:,1);c.p.k=v(:,2);c.p.l0=v(:,3);c.Qdis=v(:,4);c.p.comprimento_min=v(:,5);c.p.comprimento_max=v(:,6);
   if c.modo==1
    t=dinamica_stewart(c.p,c.q,c.dq,c.ddq,c.carga,c.Qdis);
   else
    [~,t]=dinamica_direta_stewart(c.p,c.q,c.dq,c.forcas,c.carga,c.Qdis);
   end
   S.configuracao=c;S.resultado=t;S.ultimo_erro='';
   set(H.resumo,'Data',[t.forcas t.comprimentos t.velocidades t.aceleracoes]);
   dados=[num2cell(t.ddq) {'m/s^2';'m/s^2';'m/s^2';'rad/s^2';'rad/s^2';'rad/s^2'}];
   set(H.movimento,'ColumnFormat',{'short g','char'},'Data',dados);
   set(H.M,'Data',t.M);set(H.C,'Data',t.C);set(H.termos,'Data',t.termos);
   set(H.restricao,'Data',[t.lambda t.residuo_restricao]);
   set(H.conferencia,'String',sprintf(['phi=l(q)-l=0; Jphi=[J -I]. lambda: convencao do quadro.\n' ...
    'Residuo dinamico: %.2g; restricao: %.2g\nErro Newton-Euler nas forcas: %.2g N\n' ...
    'K=%.5g J; P=%.5g J; rcond(J)=%.3g'],norm(t.residuo_dinamica,inf), ...
    norm(t.residuo_restricao,inf),norm(t.erro,inf),t.K,t.P,t.rcondJ));
   set(H.exportar,'Enable','on');set(H.status,'String',['Calculo concluido (' t.modeloPernas '). Confira Resumo e Cadeia fechada.'],'ForegroundColor',verde);
  catch err
   S.resultado=[];S.ultimo_erro=err.message;limpar();set(H.status,'String',['Erro: ' err.message],'ForegroundColor',[.7 .1 .1]);
  end
  guidata(fig,S);
 end
 function exportar(~,~)
  if isempty(S.resultado),return;end
  [nome,pasta]=uiputfile('*.mat','Salvar dinamica Stewart','resultado_stewart.mat');
  if isequal(nome,0),return;end
  resultado=S.resultado;configuracao=S.configuracao; %#ok<NASGU>
  save(fullfile(pasta,nome),'resultado','configuracao','-v7');
 end
end
