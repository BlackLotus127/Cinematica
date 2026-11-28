function testar_layout_dinamica()
% Simula resolucoes logicas e disposicoes de monitores sem alterar o desktop.
resolucoes=[640 480;800 600;1024 600;1024 768;1366 768;1920 1080;2560 1440;3840 2160];
for k=1:size(resolucoes,1)
 m=[1 1 resolucoes(k,:)];p=posicao_janela_dinamica(m,[2 2]);
 assert(all(p(1:2)>=m(1:2))&&all(p(1:2)+p(3:4)<=m(1:2)+m(3:4)));
 assert(p(3)<=1240&&p(4)<=800);
end
m=[1 1 1920 1080;-1279 1 1280 1024;1 1081 1366 768];
for k=1:3
 p=posicao_janela_dinamica(m,m(k,1:2)+20);
 assert(all(p(1:2)>=m(k,1:2))&&all(p(1:2)+p(3:4)<=m(k,1:2)+m(k,3:4)));
end
fprintf('Abertura: 8 resolucoes, limites e 3 monitores com coordenadas negativas: OK\n');
f1=app_dinamica([],'off');f2=app_stewart([],'off');
limpeza=onCleanup(@()fechar([f1 f2])); %#ok<NASGU>
for f=[f1 f2]
 layout=getappdata(f,'layout_dinamica');
 titulos=findall(f,'Style','text');fontes=get(titulos,'FontSize');
 for k=1:size(resolucoes,1)
  p=get(f,'Position');p(3:4)=resolucoes(k,:);set(f,'Position',p);
  callback=get(f,'ResizeFcn');callback(f,[]);drawnow;
  c=get(layout.canvas,'Position');assert(all(c(3:4)>=[1200 800])&&all(c(3:4)<=[1280 850]));
  assert(isequal(fontes,get(titulos,'FontSize')));
  assert(strcmp(get(layout.horizontal,'Visible'),'on')==(p(3)<1200));
  % Rola aos dois extremos e verifica que as bordas do canvas sao alcancaveis.
  set(layout.horizontal,'Value',0);set(layout.vertical,'Value',1);callback(f,[]);
  c=get(layout.canvas,'Position');v=get(layout.vertical,'Position');
  assert(abs(c(1)-1)<1e-8 || strcmp(get(layout.horizontal,'Visible'),'off'));
  if strcmp(get(layout.vertical,'Visible'),'on')
   assert(abs(c(2)+c(4)-(v(2)+v(4)))<1e-8);
  end
  set(layout.horizontal,'Value',1);set(layout.vertical,'Value',0);callback(f,[]);
  c=get(layout.canvas,'Position');h=get(layout.horizontal,'Position');
  if strcmp(get(layout.horizontal,'Visible'),'on'),assert(abs(c(1)+c(3)-(h(1)+h(3)))<1e-8);end
  if strcmp(get(layout.vertical,'Visible'),'on'),assert(abs(c(2)-(1+18*(strcmp(get(layout.horizontal,'Visible'),'on'))))<1e-8);end
 end
end
% Abrir Stewart pelo botao reutiliza a existente em vez de criar outra.
f=abrir_stewart_dinamica();assert(f==f2&&numel(findall(0,'Tag','app_stewart'))==1);set(f,'Visible','off');
fprintf('Duas interfaces: fontes, canvas, rolagem, 4K e reuso de janela: OK\nLAYOUT_DINAMICA_APROVADO\n');
end
function fechar(fs)
for f=fs,if ishandle(f),close(f);end;end
end
