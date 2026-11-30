function relatorio=auditar_projeto(incluirSimbolico,incluirInterface)
% Auditoria nativa combinada; false/false nao inicia consultas simbolicas/GUI.
% auditar_projeto(true,true) inclui Symbolic e interfaces: feche os apps antes.
% Relatorios TXT/MAT sao gravados na raiz, inclusive quando um passo falha.
if nargin<1,incluirSimbolico=false;end
if nargin<2,incluirInterface=false;end
validateattributes(incluirSimbolico,{'logical'},{'scalar'});
validateattributes(incluirInterface,{'logical'},{'scalar'});
raiz=fileparts(mfilename('fullpath'));anterior=pwd;pathAnterior=path;rngAnterior=rng;
limpar=onCleanup(@()restaurar(anterior,pathAnterior,rngAnterior));
addpath(raiz,fullfile(raiz,'integracao'),fullfile(raiz,'dinamica'),fullfile(raiz,'cinematica'));
cd(raiz);
relatorio=struct('data',char(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),'versaoMATLAB',version,...
 'raiz',raiz,'simbolicoSolicitado',incluirSimbolico,'interfaceSolicitada',incluirInterface,...
 'passos',struct('nome',{},'estado',{},'segundos',{},'mensagem',{}),...
 'codigo',struct('arquivo',{},'apontamentos',{}),'requisitos',requisitos(raiz),...
 'aprovadoNoEscopoExecutado',false,'auditoriaCompletaAprovada',false);
% Evita confundir disponibilidade de fonte com validacao de funcionamento.
executar('Arquivos dos requisitos registrados',@conferirRequisitos);
executar('Code Analyzer de todos os arquivos MATLAB',@conferirCodigo);
executar('Integracao + suites numericas de cinematica/dinamica',@()verificar_integracao(true));
if incluirSimbolico
 disponivel=exist('sym','file')~=0||exist('sym','class')~=0;
 if disponivel
  executar('Dinamica simbolica e exemplos do professor',@()auditarDinamica(true,incluirInterface));
 else
  registrar('Dinamica simbolica','nao_executado',0,'Symbolic Math Toolbox nao foi localizado.');
  if incluirInterface,executar('Interfaces numericas independentes da dinamica',@()auditarDinamica(false,true));end
 end
elseif incluirInterface
 executar('Interfaces independentes da dinamica',@()auditarDinamica(false,true));
end
if ~incluirSimbolico,registrar('Dinamica simbolica','nao_executado',0,'Opcao incluirSimbolico=false.');end
if incluirInterface
 executar('Interfaces da ponte e editor de pernas',@testar_interface_integracao);
else
 registrar('Interfaces','nao_executado',0,'Opcao incluirInterface=false.');
end
estados={relatorio.passos.estado};
relatorio.aprovadoNoEscopoExecutado=~any(strcmp(estados,'falhou'))&&~any(strcmp(estados,'com_apontamentos'));
relatorio.auditoriaCompletaAprovada=relatorio.aprovadoNoEscopoExecutado&&~any(strcmp(estados,'nao_executado'));
relatorio.limites={'Presenca de arquivo nao equivale a execucao nem a garantia para qualquer enunciado.';...
 'Inspecao visual em monitor/DPI reais permanece manual, mesmo com testes GUI aprovados.';...
 'Stewart simbolica usa pernas ideais; pernas inerciais sao numericas.';...
 'Controle, integracao temporal da planta e colisoes volumetricas nao sao certificados por esta auditoria.'};
try
 save(fullfile(raiz,'relatorio_auditoria_projeto.mat'),'relatorio','-v7');
 gravarTexto(fullfile(raiz,'relatorio_auditoria_projeto.txt'),relatorio);
catch err
 warning('robotica:SalvarAuditoria','Nao foi possivel gravar relatorio: %s',err.message);
end
fprintf('\nAuditoria no escopo executado: %d. Todas as etapas automaticas solicitadas/cobertas: %d.\n',...
 relatorio.aprovadoNoEscopoExecutado,relatorio.auditoriaCompletaAprovada);
fprintf('Consulte relatorio_auditoria_projeto.txt e .mat; itens nao executados nao sao aprovados.\n');
    function executar(nome,fun)
        fprintf('\n--- %s ---\n',nome);inicio=tic;
        try
            fun();registrar(nome,'aprovado',toc(inicio),'Verificacoes executadas sem falha.');
        catch err
            registrar(nome,'falhou',toc(inicio),getReport(err,'extended','hyperlinks','off'));
            fprintf(2,'FALHOU: %s\n',err.message);
        end
        cd(raiz);
    end
    function registrar(nome,estado,segundos,mensagem)
        relatorio.passos(end+1)=struct('nome',nome,'estado',estado,'segundos',segundos,'mensagem',mensagem);
    end
    function conferirRequisitos()
        assert(all([relatorio.requisitos.presente]),'Arquivo de requisito ausente; veja relatorio.requisitos.');
    end
    function conferirCodigo()
        pastas={raiz,fullfile(raiz,'cinematica'),fullfile(raiz,'dinamica'),fullfile(raiz,'integracao')};
        for ip=1:numel(pastas)
            arquivos=dir(fullfile(pastas{ip},'*.m'));
            for ia=1:numel(arquivos)
                arquivo=fullfile(pastas{ip},arquivos(ia).name);
                notas=checkcode(arquivo,'-id');
                relatorio.codigo(end+1)=struct('arquivo',arquivo,'apontamentos',{notas});
            end
        end
        quantidade=sum(arrayfun(@(x)numel(x.apontamentos),relatorio.codigo));
        fprintf('Code Analyzer: %d arquivos, %d apontamentos.\n',numel(relatorio.codigo),quantidade);
        if quantidade>0
            % Registra diagnosticos sem chama-los de erro de calculo.
            registrar('Apontamentos do Code Analyzer','com_apontamentos',0,...
                sprintf('%d apontamentos; veja relatorio.codigo. Nao sao automaticamente erros numericos.',quantidade));
        end
    end
    function auditarDinamica(simbolico,interface)
        cd(fullfile(raiz,'dinamica'));r=auditar_programa(simbolico,interface);
        assert(r.aprovado,'Auditoria de dinamica falhou; consulte a saida das baterias.');
    end
end
function r=requisitos(raiz)
% Rastreabilidade da conversa/anotacoes; nao e uma rubrica desconhecida.
linhas={...
 'Arquiteturas e GL','cinematica/planejar_manipuladores_6gl.m';...
 'Plano e percursos','cinematica/caminho_plano.m';...
 'Cinco superficies separadas','cinematica/catalogo_trajetorias.m';...
 'Superficie parametrica','cinematica/caminho_superficie.m';...
 'Singularidades e ramos RRR','cinematica/planejar_rrr_robusto.m';...
 'Diagnostico e alternativas','cinematica/propor_trajetoria.m';...
 'Layout/workspace','cinematica/visualizar_workspace.m';...
 'Conversao mesmo robo','integracao/modelo_cinematica_dinamica.m';...
 'Dinamica serial','dinamica/dinamica_manipulador.m';...
 'Newton-Euler serial','dinamica/newton_euler_dh.m';...
 'Livro e etapas do professor','dinamica/executar_etapas_professor.m';...
 'RRR 6 GL parametrico','dinamica/rrr6_simbolico_parametrico.m';...
 'Stewart inversa','dinamica/dinamica_stewart.m';...
 'Stewart direta/restricoes','dinamica/dinamica_direta_stewart.m';...
 'Stewart cilindros/hastes','dinamica/nucleo_pernas_stewart.m';...
 'Exemplo didatico explicito','dinamica/exemplo_pernas_stewart.m';...
 'Cargas/trabalho virtual','integracao/cargas_da_integracao.m';...
 'Atrito/molas/propriedades','integracao/painel_complementos_integracao.m';...
 'Matrizes/etapas/energias','integracao/abrir_matrizes_integradas.m';...
 'Recarga do mesmo robo','integracao/validar_fisica_salva.m'};
r=struct('item',{},'arquivo',{},'presente',{});
for k=1:size(linhas,1)
 r(k)=struct('item',linhas{k,1},'arquivo',linhas{k,2},'presente',exist(fullfile(raiz,linhas{k,2}),'file')==2);
end
end
function gravarTexto(arquivo,r)
fid=fopen(arquivo,'w');assert(fid>=0,'Falha ao abrir o relatorio TXT.');fechar=onCleanup(@()fclose(fid));
fprintf(fid,'Auditoria do projeto — %s\nMATLAB: %s\n\n',r.data,r.versaoMATLAB);
for k=1:numel(r.passos)
 p=r.passos(k);fprintf(fid,'[%s] %s (%.2f s)\n%s\n\n',p.estado,p.nome,p.segundos,p.mensagem);
end
fprintf(fid,'PRESENCA DE IMPLEMENTACAO (nao equivale a teste aprovado):\n');
for k=1:numel(r.requisitos),p=r.requisitos(k);fprintf(fid,'%d | %s | %s\n',p.presente,p.item,p.arquivo);end
fprintf(fid,'\nCODE ANALYZER:\n');
for k=1:numel(r.codigo)
 c=r.codigo(k);
 for j=1:numel(c.apontamentos)
  a=c.apontamentos(j);fprintf(fid,'%s:%d: %s\n',c.arquivo,a.line,a.message);
 end
end
fprintf(fid,'\nEscopo executado aprovado: %d\nEtapas automaticas completas aprovadas: %d\n',r.aprovadoNoEscopoExecutado,r.auditoriaCompletaAprovada);
for k=1:numel(r.limites),fprintf(fid,'- %s\n',r.limites{k});end
end
function restaurar(pasta,caminho,estadoRng)
cd(pasta);path(caminho);rng(estadoRng);
end
