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
bAdd=findall(f,'Tag','AdicionarCargaIntegrada');adicionar=bAdd.ButtonPushedFcn;adicionar(bAdd,[]);
cargas=findall(f,'Tag','CargasAdicionaisIntegradas');cargas.Data{1,2}=3;cargas.Data{1,8}=-2;
editarCarga=cargas.CellEditCallback;editarCarga(cargas,[]);cb(b,[]);
rCarga=getappdata(f,'ResultadoDinamicaIntegrada');
assert(~isempty(rCarga)&&norm(rCarga.esforcos-[0;0;11.81])<1e-9,'Carga adicional no corpo nao chegou ao motor.');
cargas.Data=cell(0,11);editarCarga(cargas,[]);cb(b,[]);

guias=findall(f,'Tag','AbasDinamicaIntegrada');amostra=findall(f,'Tag','AbaEsforcosAmostra');
trajetoria=findall(f,'Tag','AbaEsforcosTrajetoria');
axA=findall(f,'Tag','GraficoEsforcosAmostra');axT=findall(f,'Tag','GraficoEsforcosTrajetoria');
assert(isscalar(guias)&&isscalar(amostra)&&isscalar(trajetoria)&&isscalar(axA)&&isscalar(axT),...
 'Abas/eixos de esforcos ausentes.');
assert(isequal(guias.SelectedTab,amostra)&&~isempty(findall(axA,'Type','bar')),...
 'Consulta de amostra nao abriu o grafico separado.');
bTudo=findall(f,'Tag','CalcularTrajetoriaIntegrada');calcularTudo=bTudo.ButtonPushedFcn;calcularTudo(bTudo,[]);
rTrajetoria=getappdata(f,'ResultadoDinamicaIntegrada');
assert(isequal(guias.SelectedTab,trajetoria)&&numel(rTrajetoria.t)==2 && ...
 ~isempty(findall(axT,'Type','line')),'Trajetoria nao abriu grafico separado.');
guias.SelectedTab=amostra;selecionar=guias.SelectionChangedFcn;selecionar(guias,[]);
r=getappdata(f,'ResultadoDinamicaIntegrada');
assert(numel(r.t)==1&&~isempty(findall(axT,'Type','line')),...
 'Alternar abas perdeu a amostra ou apagou a trajetoria.');
conferirConsultaMatrizes(rTrajetoria,fechar);
testar_interface_pernas_stewart();


% Uma edicao real deve invalidar consulta/exportacao antes de recalcular.
a.Data(1,1)=2;editar=a.CellEditCallback;editar(a,[]);
assert(isempty(getappdata(f,'ResultadoDinamicaIntegrada')),'Edicao conservou resultado fisico antigo como atual.');
guias.SelectedTab=trajetoria;selecionar(guias,[]);
assert(isempty(getappdata(f,'ResultadoDinamicaIntegrada')),'Edicao fisica conservou trajetoria antiga em outra aba.');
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

function conferirConsultaMatrizes(r,fechar)
f=abrir_matrizes_integradas(r,1,false);
limpar=onCleanup(@()fecharSeAberta(f,fechar));
M=findall(f,'Tag','TabelaMIntegrada');C=findall(f,'Tag','TabelaCIntegrada');
termos=findall(f,'Tag','TabelaTermosIntegrada');estado=findall(f,'Tag','TabelaEstadoIntegrada');
energia=findall(f,'Tag','TabelaEnergiaIntegrada');etapas=findall(f,'Tag','TabelaEtapasIntegrada');
seletor=findall(f,'Tag','AmostraMatrizesIntegradas');
assert(isscalar(M)&&isscalar(C)&&isscalar(termos)&&isscalar(estado)&&isscalar(seletor),...
 'Consulta matricial nao criou tabelas e seletor.');
assert(isequal(M.Data,r.M(:,:,1))&&isequal(C.Data,r.C(:,:,1)),...
 'Tabelas matriciais alteraram os valores do resultado.');
seletor.Value=numel(r.t);cb=seletor.ValueChangedFcn;cb(seletor,[]);
k=numel(r.t);
assert(getappdata(f,'AmostraMatrizesIntegradas')==r.indices(k) && ...
 isequal(termos.Data,[r.termos(:,:,k) r.esforcos(:,k)]) && ...
 isequal(estado.Data,r.estados(:,:,k)),'Trocar amostra nao atualizou tabelas.');
assert(~any(M.ColumnEditable)&&~any(C.ColumnEditable),'Consulta permitiu editar matrizes calculadas.');
assert(isscalar(energia)&&energia.Data{1,1}==r.energias(1,k)&&energia.Data{2,1}==r.energias(2,k),'Energias nao chegaram a consulta.');
assert(isscalar(etapas)&&isequal(etapas.Data,[r.etapas.semAtritoCargas(:,k),r.etapas.comViscoso(:,k),r.etapas.comCargasQdis(:,k)]),'Comparacao de etapas nao corresponde ao mesmo estado.');
fechar(f);
end
function fecharSeAberta(fig,fechar)
if isgraphics(fig),fechar(fig);end
end
