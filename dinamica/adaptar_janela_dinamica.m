function canvas = adaptar_janela_dinamica(fig)
% Canvas com rolagem para controles classicos, sem uifigure/uigridlayout.
% Mantem fontes legiveis em telas pequenas e limita expansao em telas grandes.
cor=get(fig,'Color');
canvas=uipanel(fig,'Units','pixels','Position',[1 1 1200 800], ...
 'BorderType','none','BackgroundColor',cor,'Tag','canvas_dinamica');
vertical=uicontrol(fig,'Style','slider','Units','pixels','Min',0,'Max',1,'Value',1, ...
 'Tag','rolagem_vertical','Callback',@rolar);
horizontal=uicontrol(fig,'Style','slider','Units','pixels','Min',0,'Max',1,'Value',0, ...
 'Tag','rolagem_horizontal','Callback',@rolar);
setappdata(fig,'layout_dinamica',struct('canvas',canvas,'vertical',vertical,'horizontal',horizontal, ...
 'minimo',[1200 800],'maximo',[1280 850]));
set(fig,'Resize','on','ResizeFcn',@redimensionar);redimensionar();
 function redimensionar(varargin)
  if ~ishandle(fig),return;end
  u=get(fig,'Units');set(fig,'Units','pixels');p=get(fig,'Position');set(fig,'Units',u);
  w=max(1,p(3));h=max(1,p(4));barra=18;
  % Barras podem reduzir a area util e tornar necessaria a outra barra.
  vh=h<800;hh=w<1200;
  for j=1:2,vw=max(1,w-barra*vh);vt=max(1,h-barra*hh);vh=vt<800;hh=vw<1200;end
  vw=max(1,w-barra*vh);vt=max(1,h-barra*hh);
  cw=min(1280,max(1200,vw));ch=min(850,max(800,vt));
  dx=max(0,cw-vw);dy=max(0,ch-vt);
  if vh,v='on';else,v='off';set(vertical,'Value',1);end
  set(vertical,'Visible',v,'Position',[max(1,w-barra+1) 1+barra*hh barra vt], ...
   'SliderStep',[min(1,45/max(1,dy)) min(1,vt/max(1,dy))]);
  if hh,v='on';else,v='off';set(horizontal,'Value',0);end
  set(horizontal,'Visible',v,'Position',[1 1 vw barra], ...
   'SliderStep',[min(1,60/max(1,dx)) min(1,vw/max(1,dx))]);
  x=1+max(0,(vw-cw)/2)-get(horizontal,'Value')*dx;
  % Value=1 mostra o topo; Value=0 mostra o rodape.
  y=1+barra*hh+max(0,(vt-ch)/2)-get(vertical,'Value')*dy;
  set(canvas,'Position',[x y cw ch]);
 end
 function rolar(varargin)
  redimensionar();
 end
end
