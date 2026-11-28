function pos = posicao_janela_dinamica(monitores,ponteiro)
% Posicao inicial em pixels logicos: monitor do ponteiro, tamanho limitado.
% Argumentos opcionais permitem testar sem depender do monitor instalado.
if nargin<1
 unidades=get(0,'Units');set(0,'Units','pixels');
 limpeza=onCleanup(@()set(0,'Units',unidades)); %#ok<NASGU>
 try,monitores=get(0,'MonitorPositions');catch,monitores=get(0,'ScreenSize');end
 ponteiro=get(0,'PointerLocation');
end
if nargin<2 && ~exist('ponteiro','var'),ponteiro=monitores(1,1:2);end
assert(isnumeric(monitores)&&size(monitores,2)==4&&~isempty(monitores)&&all(isfinite(monitores(:)))&&all(all(monitores(:,3:4)>0)), ...
 'Monitores devem ter linhas [x y largura altura].');
ind=1;
for k=1:size(monitores,1)
 m=monitores(k,:);
 if all(ponteiro>=m(1:2))&&all(ponteiro<m(1:2)+m(3:4)),ind=k;break;end
end
m=monitores(ind,:);
% Margens para bordas, barra de titulo e barra de tarefas; nao maximiza.
w=min(1240,max(1,m(3)-80));h=min(800,max(1,m(4)-120));
pos=[m(1)+(m(3)-w)/2 m(2)+(m(4)-h)/2 w h];
end
