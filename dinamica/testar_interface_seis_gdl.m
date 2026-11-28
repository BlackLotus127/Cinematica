function testar_interface_seis_gdl()
f=app_dinamica([],'off');limpeza=onCleanup(@()close(f)); %#ok<NASGU>
s=guidata(f);h=s.handles;
for escolha=1:3
 n=[3 4 6];n=n(escolha);set(h.gl,'Value',escolha);acionar(h.gl);
 for familia=1:5
  set(h.opcao,'Value',familia);acionar(h.opcao);acionar(h.calcular);s=guidata(f);
  assert(isempty(s.ultimo_erro)&&s.resultado.coincide&&numel(s.cfg.tipo)==n);
  assert(size(get(h.estado,'Data'),1)==n&&size(get(h.corpos,'Data'),1)==n);
  assert(isequal(size(get(h.matrizes(1),'Data')),[n n]));
  if n>3
   dados=get(h.cargas,'Data');dados{1,1}=true;dados{1,2}=n;dados{1,11}=.2;
   set(h.cargas,'Data',dados);acionar(h.calcular);s=guidata(f);
   assert(isempty(s.ultimo_erro)&&s.resultado.coincide&&numel(s.resultado.dinamica.Qext)==n);
  end
  acionar(h.restaurar);s=guidata(f);assert(numel(s.cfg.tipo)==n);
 end
end
set(h.opcao,'Value',3);acionar(h.opcao);set(h.ordem,'Value',2);acionar(h.ordem);acionar(h.calcular);
s=guidata(f);assert(strcmp(s.cfg.tipo,'PRPRRR')&&s.resultado.coincide);
set(h.modo,'Value',2);acionar(h.modo);assert(strcmp(get(h.gl,'Visible'),'off'));
set(h.modo,'Value',1);acionar(h.modo);s=guidata(f);assert(numel(s.cfg.tipo)==3&&strcmp(get(h.gl,'Visible'),'on'));
fprintf('Interface: 3/4/6 GL, cinco familias, corpos, cargas no punho, matrizes, PRP e restauracao: OK\nINTERFACE_SEIS_GDL_APROVADA\n');
end
function acionar(h)
f=get(h,'Callback');f(h,[]);drawnow;
end
