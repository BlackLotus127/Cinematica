function testar_interface_integracao()
% Uma figura oculta; sem prompts, simulacao longa ou alteracao dos apps antigos.
raiz=fileparts(mfilename('fullpath'));caminho=path;
addpath(fullfile(raiz,'dinamica'),'-end');addpath(fullfile(raiz,'cinematica'),'-begin');addpath(fullfile(raiz,'integracao'),'-begin');
c=struct('tipo','Cartesiano PPP','l',zeros(3,1),'eTCP',zeros(3,1),'m',ones(3,1),...
 'mundo',struct('origemBase',zeros(3,1),'eulerBaseZYX',zeros(3,1)));
o=struct('cfg',c,'t',[0 1],'q',zeros(3,2),'dq',zeros(3,2),'ddq',zeros(3,2),...
 'TW0',eye(4),'P_TCP',zeros(3,2),'R_TCP',repmat(eye(3),1,1,2),'indices_invalidos',[]);
try
 f=abrir_dinamica_integrada(o,false);
catch ME
 path(caminho);rethrow(ME);
end
% Uma unica limpeza garante fechar ANTES de remover os helpers do path.
fechar=@fechar_janela_segura;
limpar=onCleanup(@()finalizarTeste(f,caminho,fechar));
a=findall(f,'Tag','FisicaMesmoRobo');b=findall(f,'Tag','CalcularDinamicaIntegrada');
assert(isscalar(a)&&isscalar(b),'Controles integrados ausentes.');
assert(any(isnan(a.Data(:))),'Propriedades fisicas ausentes foram inventadas.');
a.Data=repmat([1 0 0 0 .002 .003 .004 0 0 0],3,1);
cb=b.ButtonPushedFcn;cb(b,[]);r=getappdata(f,'ResultadoDinamicaIntegrada');
assert(~isempty(r)&&norm(r.esforcos-[0;0;9.81])<1e-9,'Interface nao calculou o mesmo PPP estatico.');
% Uma edicao real deve invalidar consulta/exportacao antes de recalcular.
a.Data(1,1)=2;editar=a.CellEditCallback;editar(a,[]);
assert(isempty(getappdata(f,'ResultadoDinamicaIntegrada')),'Edicao conservou resultado fisico antigo como atual.');
a.Data(1,5)=NaN;cb(b,[]);
assert(isempty(getappdata(f,'ResultadoDinamicaIntegrada')),'Falha conservou um resultado antigo como atual.');
assert(~getappdata(f,'DinamicaCalculando'),'Protecao de calculo ficou presa.');
finalizarTeste(f,caminho,fechar);
assert(~isgraphics(f)&&strcmp(path,caminho),'Limpeza nao fechou figura/restaurou o path.');
fprintf('INTERFACE_INTEGRACAO_APROVADA_NO_ESCOPO_EXECUTADO\n');
end

function finalizarTeste(fig,caminho,fechar)
% Idempotente: o destructor pode chamar novamente depois da limpeza explicita.
try
 if isgraphics(fig),fechar(fig);end
catch ME
 path(caminho);rethrow(ME);
end
path(caminho);
end
