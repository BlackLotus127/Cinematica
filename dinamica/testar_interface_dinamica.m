function testar_interface_dinamica(incluir_livro)
% Testes dos controles/callbacks da interface classica (requer ambiente grafico).
if nargin<1,incluir_livro=true;end
f=app_dinamica([], 'off'); limpeza=onCleanup(@()fechar(f)); %#ok<NASGU>
s=guidata(f);h=s.handles;
assert(~isempty(s.resultado) && s.resultado.coincide && isempty(s.ultimo_erro));
% Troca de abas deve mostrar precisamente a selecionada.
for k=1:5
 acionar(h.abasEntrada(k));
 for j=1:5,assert(strcmp(get(h.entrada(j),'Visible'),liga(j==k)));end
end
for k=1:4
 acionar(h.abasSaida(k));
 for j=1:4,assert(strcmp(get(h.saida(j),'Visible'),liga(j==k)));end
end
% Editar uma entrada invalida resultados e exportacao anteriores.
dados=get(h.estado,'Data');dados{1,4}=.7;set(h.estado,'Data',dados);editar(h.estado);
s=guidata(f);assert(isempty(s.resultado) && strcmp(get(h.exportar,'Enable'),'off'));
acionar(h.calcular);s=guidata(f);assert(s.resultado.coincide && isempty(s.ultimo_erro));
assert(abs(s.resultado.configuracao.ddq(1)-.7)<eps);
% Dados invalidos sao explicados e nao deixam um resultado antigo visivel.
dados=get(h.estado,'Data');dados{1,5}=-1;set(h.estado,'Data',dados);editar(h.estado);
acionar(h.calcular);s=guidata(f);
assert(isempty(s.resultado) && ~isempty(s.ultimo_erro));
assert(strcmp(get(h.exportar,'Enable'),'off') && isempty(get(h.tau,'Data')));
acionar(h.restaurar);acionar(h.calcular);s=guidata(f);assert(s.resultado.coincide);
% Todos os modelos, inclusive as duas ordens cilindricas.
for k=1:5
 set(h.opcao,'Value',k);acionar(h.opcao);acionar(h.calcular);
 s=guidata(f);assert(isempty(s.ultimo_erro) && s.resultado.coincide);
 assert(size(get(h.estado,'Data'),1)==3);
 if k==3
  assert(strcmp(s.resultado.tipo,'RPP'));
  set(h.ordem,'Value',2);acionar(h.ordem);acionar(h.calcular);
  s=guidata(f);assert(strcmp(s.resultado.tipo,'PRP') && s.resultado.coincide);
 end
end
fprintf('Janela: abas, edicao, invalidacao, erros, cinco familias e RPP/PRP: OK\n');
if incluir_livro
 set(h.modo,'Value',2);acionar(h.modo);
 for k=1:5
  set(h.opcao,'Value',k);acionar(h.opcao);acionar(h.calcular);
  s=guidata(f);assert(isempty(s.ultimo_erro) && s.resultado.coincide);
  assert(size(get(h.estado,'Data'),1)==numel(s.cfg.tipo));
  assert(size(get(h.conferencia,'Data'),1)==numel(s.cfg.tipo));
  assert(all(~get(h.corpos,'ColumnEditable')));
 end
 % A tabela derivada do livro acompanha os parametros apos recalcular.
 dados=get(h.parametros,'Data'); linha=find(strcmp(dados(:,1),'m1'),1);
 dados{linha,2}=3.25;set(h.parametros,'Data',dados);editar(h.parametros);acionar(h.calcular);
 s=guidata(f);corpos=get(h.corpos,'Data');
 assert(abs(corpos(1,1)-3.25)<1e-12);
 assert(abs(corpos(1,2)-3.25*s.cfg.parametros.l1^2/12)<1e-12);
 % Uma carga ativa com atrito mantem correta a comparacao do gabarito.
 dados=get(h.cargas,'Data');dados{1,1}=true;dados{1,6}=2;dados{1,11}=.4;
 set(h.cargas,'Data',dados);editar(h.cargas);
 dados=get(h.estado,'Data');dados{1,5}=.2;set(h.estado,'Data',dados);editar(h.estado);
 acionar(h.calcular);s=guidata(f);assert(s.resultado.coincide && norm(s.resultado.dinamica.Qext)>0);
 fprintf('Janela: cinco exemplos, unidades/dimensoes e gabarito com cargas: OK\n');
end
% Controles permanecem no canvas; telas menores usam rolagem, sem encolher fontes.
for dim={[1000 680],[1360 860]}
 p=get(f,'Position');p(3:4)=dim{1};set(f,'Position',p);drawnow;
 for obj=[h.modo h.opcao h.calcular h.exportar]
  layout=getappdata(f,'layout_dinamica');cp=get(layout.canvas,'Position');
  pos=getpixelposition(obj,false);assert(pos(1)>=0 && pos(2)>=0 && ...
   pos(1)+pos(3)<=cp(3)+2 && pos(2)+pos(4)<=cp(4)+2);
 end
end
fprintf('Redimensionamento e INTERFACE_GRAFICA_APROVADA\n');
end
function acionar(h)
f=get(h,'Callback');feval(f,h,[]);drawnow;
end
function editar(h)
f=get(h,'CellEditCallback');feval(f,h,[]);drawnow;
end
function s=liga(v)
if v,s='on';else,s='off';end
end
function fechar(f)
if ishandle(f),close(f);end
end
