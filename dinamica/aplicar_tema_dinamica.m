function aplicar_tema_dinamica(fig)
% Contraste explicito para controles classicos; nao altera preferencias globais.
% Evita texto claro herdado do tema escuro sobre fundos claros do aplicativo.
texto=[.08 .11 .15];controle=[.91 .94 .96];linhas=[1 1 1;.94 .96 .98];
tabelas=findall(fig,'Type','uitable');
for k=1:numel(tabelas)
 set(tabelas(k),'ForegroundColor',texto,'BackgroundColor',linhas);
end
paineis=findall(fig,'Type','uipanel');
for k=1:numel(paineis),set(paineis(k),'ForegroundColor',texto);end
controles=findall(fig,'Type','uicontrol');
for k=1:numel(controles)
 h=controles(k);estilo=get(h,'Style');tag=get(h,'Tag');
 if strcmp(estilo,'pushbutton')
  if any(strcmp(tag,{'calcular','calcular_stewart'}))
   set(h,'ForegroundColor',[1 1 1],'BackgroundColor',[0 .38 .33]);
  else
   set(h,'ForegroundColor',texto,'BackgroundColor',controle);
  end
 elseif any(strcmp(estilo,{'popupmenu','listbox','edit'}))
  set(h,'ForegroundColor',texto,'BackgroundColor',[1 1 1]);
 elseif strcmp(estilo,'slider')
  set(h,'ForegroundColor',texto,'BackgroundColor',controle);
 end
end
end
