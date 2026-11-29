function fig = app_equacoes_dinamica(cfg,visivel)
% Janela separada: resultados simbolicos nao substituem os numericos.
if nargin<1,cfg=configuracao_dinamica('livro',1);end
if nargin<2,visivel='on';end
antiga=findall(0,'Type','figure','Tag','equacoes_simbolicas_dinamica');
for k=1:numel(antiga),close(antiga(k));end
fig=figure('Name','Dinamica - resolucao simbolica (sem valores)','NumberTitle','off', ...
 'MenuBar','none','ToolBar','none','Color',[.95 .97 .98],'Units','pixels', ...
 'Position',posicao_janela_dinamica(),'Visible','off','Tag','equacoes_simbolicas_dinamica');
c=adaptar_janela_dinamica(fig);out=[];
rotulos={'Equacao base (livro/modelo)','Equacao completa (acrescimos)','Matriz M','Matriz C','H1','H2','G (potenciais)', ...
 'D (viscoso)','Qext','Qdis','Jv (linear)','Jw (angular)','J (Stewart)','Jphi (restricoes)','K (energia cinetica)','P (energia potencial)','M*ddq (inercia)','L (lagrangiano)','Rayleigh (viscoso)','Parametros','Como ler','Definicoes auxiliares'};
campos={'Q','tau','M','C','H1','H2','G','D','Qext','Qdis','Jv','Jw','J','Jphi','K','P','inercia','L','Rayleigh','parametros','guia','definicoes'};
label('RESOLUCAO SIMBOLICA - SEM VALORES NUMERICOS',[.025 .93 .95 .05],17);
label('Parametros livres. O resultado numerico do painel original e preservado. Requer Symbolic Math Toolbox.',[.025 .88 .95 .04],10);
secao=uicontrol(c,'Style','popupmenu','Units','normalized','Position',[.025 .81 .43 .045], ...
 'String',rotulos,'FontSize',11,'Callback',@trocar,'Enable','off','Tag','secao_simbolica');
label('Linha (0 = todas)',[.48 .855 .18 .025],9);
linha=uicontrol(c,'Style','popupmenu','Units','normalized','Position',[.48 .81 .14 .045],'String',{'0'},'Callback',@mostrar,'Enable','off');
label('Coluna (0 = todas)',[.65 .855 .18 .025],9);
coluna=uicontrol(c,'Style','popupmenu','Units','normalized','Position',[.65 .81 .14 .045],'String',{'0'},'Callback',@mostrar,'Enable','off');
uicontrol(c,'Style','pushbutton','Units','normalized','Position',[.815 .81 .16 .045], ...
 'String','Entenda os termos','Callback',@(a,b)app_ajuda_dinamica());
texto=uicontrol(c,'Style','edit','Min',0,'Max',2,'Units','normalized','Position',[.025 .18 .95 .59], ...
 'HorizontalAlignment','left','FontName','FixedWidth','FontSize',10,'Tag','texto_simbolico', ...
 'String',{'Preparando as equacoes com parametros livres...';'Modelos de 6 GL podem exigir mais tempo e memoria.'});
exportar=uicontrol(c,'Style','pushbutton','Units','normalized','Position',[.025 .09 .25 .055], ...
 'String','Exportar equacao .TXT / .TEX','Callback',@salvar,'Enable','off','Tag','exportar_simbolico');
status=label('Calculando...',[.30 .08 .675 .07],10);
label('O texto pode ser selecionado e copiado. Em modelos grandes, prefira consultar um componente de cada vez.',[.025 .02 .95 .04],10);
aplicar_tema_dinamica(fig);set(fig,'Visible',visivel,'Pointer','watch');drawnow;
limpezaCalculo=onCleanup(@()cursor_padrao(fig)); %#ok<NASGU>
try
 out=calcular_simbolico_dinamica(cfg,@progresso);
 if ~ishandle(fig),return;end
 set(secao,'Enable','on');set(linha,'Enable','on');set(coluna,'Enable','on');set(exportar,'Enable','on');
 set(status,'String','Equacoes geradas. Escolha um termo ou consulte Como ler.','ForegroundColor',[0 .38 .33]);
 guidata(fig,struct('resultado',out,'configuracao',cfg,'ultimo_erro','', ...
  'handles',struct('secao',secao,'linha',linha,'coluna',coluna,'texto',texto,'exportar',exportar)));
 if numel(out.tipo)>3,set(secao,'Value',3);end
 trocar();
catch err
 if ishandle(fig)
  set(texto,'String',['Nao foi possivel gerar as equacoes: ' err.message]);
  set(status,'String',err.message,'ForegroundColor',[.7 .1 .1]);
  guidata(fig,struct('resultado',[],'ultimo_erro',err.message));
 end
end
if ishandle(fig),set(fig,'Pointer','arrow');end
 function progresso(mensagem)
  if ishandle(status),set(status,'String',mensagem);drawnow;end
  if ~ishandle(fig),error('robotica:ConsultaFechada','Consulta simbolica fechada.');end
 end
 function h=label(t,p,tam)
  h=uicontrol(c,'Style','text','String',t,'Units','normalized','Position',p,'FontSize',tam, ...
   'HorizontalAlignment','left','BackgroundColor',[.95 .97 .98],'ForegroundColor',[.08 .11 .15]);
 end
 function trocar(varargin)
  campo=campos{get(secao,'Value')};dim=[1 1];
  if isfield(out.s,campo),dim=size(out.s.(campo));end
  if strcmp(campo,'definicoes')&&isfield(out,'representacao'),dim=[numel(out.auxiliares.simbolos) 1];end
  set(linha,'String',arrayfun(@num2str,0:dim(1),'UniformOutput',false),'Value',1);
  set(coluna,'String',arrayfun(@num2str,0:dim(2),'UniformOutput',false),'Value',1);
  if numel(out.tipo)>3&&isfield(out.s,campo)&&numel(out.s.(campo))>1
   set(linha,'Value',2);set(coluna,'Value',2);
  end
  if strcmp(campo,'definicoes')&&dim(1)>1,set(linha,'Value',2);end
  mostrar();
 end
 function mostrar(varargin)
  try
   str=texto_equacoes_dinamica(out,campos{get(secao,'Value')},get(linha,'Value')-1,get(coluna,'Value')-1);
   set(texto,'String',str);
  catch err,set(status,'String',err.message,'ForegroundColor',[.7 .1 .1]);end
 end
 function salvar(varargin)
  [nome,pasta]=uiputfile({'*.txt','Texto da equacao';'*.tex','Expressao LaTeX'},'Salvar expressao simbolica','equacao_dinamica.txt');
  if isequal(nome,0),return;end
  try
   [~,~,ext]=fileparts(nome);estilo='texto';if strcmpi(ext,'.tex'),estilo='latex';end
   str=texto_equacoes_dinamica(out,campos{get(secao,'Value')},get(linha,'Value')-1,get(coluna,'Value')-1,estilo,true);
   fid=fopen(fullfile(pasta,nome),'w');assert(fid>=0,'Nao foi possivel abrir o arquivo.');
   limpeza=onCleanup(@()fclose(fid)); %#ok<NASGU>
   fprintf(fid,'%s',str);set(status,'String','Expressao salva. Os resultados numericos nao foram alterados.');
  catch err,set(status,'String',err.message,'ForegroundColor',[.7 .1 .1]);end
 end
end

function cursor_padrao(fig)
if ishandle(fig),set(fig,'Pointer','arrow');end
end
