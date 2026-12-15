function arquivos=verificar_simulador_robotica(modo)
% PAPEL DESTE ARQUIVO: verificacoes MATLAB reunidas em secoes por assunto.
% Sem argumentos, executa a suite numerica e as regressoes usadas pelo app.
% 'interface' acrescenta testes com janelas ocultas. 'codigo' roda checkcode.
% 'listar' devolve ao diagnostico os nomes dos arquivos de implementacao e teste.
% SE O PROFESSOR PERGUNTAR: os testes comparam casos conhecidos de direta,
% inversa e movimento. Cada secao identifica o modelo e as condicoes avaliadas.
if nargin==0, modo='numerico'; end
arquivos={};
switch modo
    case 'ensaios'
        conferirEnsaiosV2();return
    case 'geometria'
        conferirGeometriaDesenho();conferirCascasArquiteturas();conferirPlanoRecortado();
        [B,P]=geometriaPadrao(.40,.32,pi/9,pi/12);
        par=struct('B',B,'P',P,'L0',zeros(6,1));
        conferirCenaRigida(par);conferirTarefaSuperficie(par);
        fprintf('[OK] Elos, interseccoes 3D, cortes do workspace e orientacao da ferramenta.\n');
        return
    case 'ambiente'
        diagnosticar_compatibilidade;
        return
    case 'listar'
        arquivos=verificar_codigo_simulador('listar');
        return
    case 'codigo'
        arquivos=verificar_codigo_simulador('analisar');
        return
    case {'numerico','interface'}
        incluirInterface=strcmp(modo,'interface');
    otherwise
        error('Use numerico, ensaios, geometria, interface, codigo, ambiente ou listar.');
end
verificar_referencial_ferramenta;
verificar_layout_responsivo(incluirInterface);
verificar_superficies;
verificar_simulador_cadeias_abertas;
verificar_simulador_6gl;
conferirEnsaiosV2();
verificar_planejamento_rrr_robusto;
verificar_stewart(incluirInterface);
fprintf('Verificacao global concluida.\n');
end

%% Ferramenta
function verificar_referencial_ferramenta
% Verifica geometria, equivariancia e erros, sem interface.
t=[1;2;0];n=[0;0;1];R=referencial_ferramenta(t,n);
assert(norm(R.'*R-eye(3),'fro')<1e-12 && abs(det(R)-1)<1e-12);
assert(norm(R(:,1)+n)<1e-12);
assert(norm(R(:,3)-t/norm(t))<1e-12);
% Arco no quadro de 24/08: x do percurso tangente e z normal.
% O TCP axial X do braco aplica uma rotacao fixa de montagem.
n=n/norm(n);t=t-n*(n.'*t);t=t/norm(t);
Rpercurso=[t cross(n,t) n];
assert(norm(R-Rpercurso*[0 0 1;0 1 0;-1 0 0],'fro')<1e-12);
a=.37;Q=[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];
assert(norm(referencial_ferramenta(Q*t,Q*n)-Q*R,'fro')<1e-12);
assert(norm(referencial_ferramenta(zeros(3,1),n,R)-R,'fro')<1e-12);
for k=1:201
    u=2*pi*(k-1)/200;
    nk=[cos(u);sin(u);.5];tk=[-sin(u);cos(u);0];
    A=referencial_ferramenta(tk,nk);
    assert(norm(A(:,1)+nk/norm(nk))<1e-12 && abs(det(A)-1)<1e-12);
end
falhou=false;
try,referencial_ferramenta([0;0;0],n);catch ME,falhou=strcmp(ME.identifier,'robotica:TangenteIndefinida');end
assert(falhou,'Uma tangente indefinida nao pode gerar uma pose arbitraria.');
% Integracao: cilindrico segue reta vertical com ferramenta normal ao plano.
c=struct('tipo','Cilindrico RPP','l',[.3;0;0],...
    'qInicial',[0;.1;.3],'qmin',[-pi;-.5;.001],'qmax',[pi;.8;1],...
    'eTCP',zeros(3,1),'lPulso',.04,'lEfetuador',.06,...
    'plano',struct('origem',[.4;0;.4],'normal',[-1;0;0],'x',[0;0;1]),...
    'mundo',struct('origemBase',zeros(3,1),'eulerBaseZYX',zeros(3,1),...
    'min',[-2;-2;-2],'max',[2;2;2]),...
    'piF',zeros(3,1),'pfF',[.05;0;0],'cF',zeros(3,1),...
    'caminho','reta','perfil','quinta','tempo',5,'intervalos',100,...
    'orientacaoFerramenta','superficie');
o=planejar_manipuladores_6gl(c);
assert(isempty(o.indices_invalidos));
assert(max(o.erro_posicao)<1e-6 && max(o.erro_orientacao_rad)<1e-6);
assert(max(abs(diff(o.q(1,:))))<1e-6,'A base nao deve girar nesta reta vertical.');
% A mesma tarefa inclinada nao pode inventar inclinacao no pulso axial PPP.
c.tipo='Cartesiano PPP';c.qInicial=zeros(3,1);c.qmin=-ones(3,1);c.qmax=ones(3,1);
c.plano.normal=[-1;0;-1];c.plano.x=[0;1;0];
o=planejar_manipuladores_6gl(c);
assert(~isempty(o.indices_invalidos),'PPP axial aceitou orientacao espacial impossivel.');
% Caso da janela: mesmas dimensoes de bancada, normal e 101 amostras.
c=configuracaoTestePulso('Cartesiano PPP');ref=referencias_bancada(c.tipo);
c.l=ref.l;c.qInicial=ref.qInicial;c.qmin=ref.qmin;c.qmax=ref.qmax;
c.lPulso=ref.lPulso;c.lEfetuador=ref.lEfetuador;c.orientacaoFerramenta='superficie';
o=planejar_manipuladores_6gl(c);
assert(numel(o.indices_invalidos)==101 && all(strcmp(o.status,'orientacao fora dos limites')),...
    'PPP axial aceitou a reta obliqua de demonstracao em modo de contato.');
c.piF=[.23;.12;0];c.pfF=[.23;.02;0];o=planejar_manipuladores_6gl(c);
assert(isempty(o.indices_invalidos) && max(o.erro_orientacao_rad)<1e-6 && ...
    max(o.erro_posicao)<1e-6 && norm(o.P_TCP(:,end)-o.P_TCP(:,1)-[0;0;.10])<1e-8,...
    'PPP axial perdeu a reta vertical de 10 cm ou a orientacao de contato.');
% Mesmos dados usados pelos seletores da janela. Compara a FK com a
% normal e a derivada geometrica de S(u,v), inclusive nas duas paradas.
c.orientacaoFerramenta='contato_indexado';c.pfF=[.13;.02;0];
exemplos=PaineisRobotica.exemplos_superficie([.30;0;0],'PPP');
nomes=[{'reta'};fieldnames(exemplos)];
for j=1:numel(nomes)
    c.caminho=nomes{j};c.superficie=struct;
    if isfield(exemplos,c.caminho),c.superficie=exemplos.(c.caminho);end
    o=planejar_manipuladores_6gl(c);
    assert(numel(o.t)==101 && isempty(o.indices_invalidos) && max(o.erro_posicao)<1e-8 && ...
        max(o.erro_orientacao_rad)<1e-6,'Falhou o contato PPP 4 GL em %s.',c.caminho);
    for k=1:numel(o.t)
        [~,dp,~,n]=caminho_plano(c.caminho,c.piF,c.pfF,c.cF,o.s(k),[],c.superficie);
        assert(norm(o.R_TCP(:,1,k)+o.R0F*n)<1e-6 && norm(o.R_TCP(:,3,k)-o.R0F*dp/norm(dp))<1e-6);
    end
    cursos=max(o.q,[],2)-min(o.q,[],2);
    if strcmp(c.caminho,'superficie_livre')
        assert(all(cursos>[.05;.05;.08;1]),'A helice precisa movimentar os quatro eixos.');
    elseif strcmp(c.caminho,'reta')
        assert(norm(o.P_TCP(:,end)-o.P_TCP(:,1)-[-.1;0;.1])<1e-8);
    else
        assert(cursos(4)>.3,'O arco deve exigir giro real do pulso.');
    end
    fprintf('[OK] PPP 4 GL %s: %d poses; cursos [m m m rad]=%s.\n',c.caminho,numel(o.t),mat2str(cursos.',4));
end
% SCARA 4 GL (livro Cap.1 Fig.1.5 e Ex.2.31): garra sempre vertical para
% baixo e giro so em z. Contato apenas em plano horizontal: x_T=-z e
% z_T tangente ao percurso. Plano vertical deve ser recusado.
s=configuracaoTestePulso('SCARA RRP');ref=referencias_bancada(s.tipo);
s.l=ref.l;s.qInicial=ref.qInicial;s.qmin=ref.qmin;s.qmax=ref.qmax;
s.lPulso=ref.lPulso;s.lEfetuador=ref.lEfetuador;s.orientacaoFerramenta='superficie';
s.plano=struct('origem',[0;0;.10],'normal',[0;0;1],'x',[1;0;0]);s.sequenciaPulso='Z';
s.caminho='reta';s.piF=[.35;-.05;0];s.pfF=[.15;.20;0];s.superficie=struct;
o=planejar_manipuladores_6gl(s);
assert(numel(o.t)==101 && isempty(o.indices_invalidos) && max(o.erro_posicao)<1e-6 && ...
    max(o.erro_orientacao_rad)<1e-6,'Falhou o contato SCARA 4 GL no plano horizontal.');
for k=1:numel(o.t)
    [~,dp]=caminho_plano(s.caminho,s.piF,s.pfF,s.cF,o.s(k),[],s.superficie);
    assert(norm(o.R_TCP(:,1,k)-[0;0;-1])<1e-6 && norm(o.R_TCP(:,3,k)-o.R0F*dp/norm(dp))<1e-6,...
        'SCARA: garra deve ficar vertical para baixo com z tangente.');
end
assert(max(abs(diff(o.q(3,:))))<1e-9,'SCARA: altura q3 deveria ficar constante no plano horizontal.');
cursos=max(o.q,[],2)-min(o.q,[],2);
fprintf('[OK] SCARA 4 GL plano horizontal: garra vertical; cursos [rad rad m rad]=%s.\n',mat2str(cursos.',4));
s.plano=struct('origem',[0;0;.30],'normal',[0;1;0],'x',[1;0;0]);
s.piF=[.23;.12;0];s.pfF=[.23;.02;0];o=planejar_manipuladores_6gl(s);
assert(numel(o.indices_invalidos)==101,'SCARA aceitou contato em plano vertical com garra vertical.');
% A montagem e rigida tambem em um pedido incompativel.
c.caminho='reta';c.pfF=c.piF+[0;-.10;0];o=planejar_manipuladores_6gl(c);
assert(numel(o.indices_invalidos)==101,'A montagem indexada girou sozinha para aceitar outra tangente.');
fprintf('[OK] Referencial axial X: normal, tangente, rotacao de base e degeneracao.\n');
end

%% Regressoes
function verificar_regressoes
% VERIFICAR_REGRESSOES - protege correcoes importantes da interface e dados.
% Esta auditoria estatica complementa as verificacoes numericas: ela evita
% que correcoes de compatibilidade e visualizacao ja resolvidas voltem a
% desaparecer em uma manutencao futura.

raiz=fileparts(mfilename('fullpath'));
conferirDiagnosticoAlcanceRRR();
conferirEntradasInvalidas();
conferirCatalogoTarefas();
conferirAssistenciaPlanejamento();
conferirAvisosPersistentes();
conferirContinuidadeRPR();
conferirPosicoesJanelas();
conferirAmostragemWorkspace();
conferirPlanoRecortado();
conferirCascasArquiteturas();
abertas=lerFonte(raiz,'app_cadeias_abertas_com_pulso.m');
stewart=lerFonte(raiz,'app_stewart.m');
central=lerFonte(raiz,'app_simulador_robotica.m');
assert(~contains(abertas,"WindowState='maximized'") && ~contains(stewart,"WindowState='maximized'") && ~contains(central,"WindowState='maximized'"),...
    'Janelas voltaram a maximizar automaticamente.');
workspace=lerFonte(raiz,'visualizar_workspace.m');
assert(contains(workspace,'JanelasRobotica.posicao_janela_segura([1050 700])') && contains(workspace,'JanelasRobotica.area_rolavel_responsiva(fig,[900 600])') && ...
    ~contains(workspace,'canvas.SizeChangedFcn='),...
    'Workspace perdeu limite inicial ou vistas lado a lado com rolagem.');

% Tela pequena/DPI alto: a rolagem deve estar dentro de cada guia, e nao
% depender do painel externo. O callback de layout exige auto-resize off.
assert(contains(abertas,"f.AutoResizeChildren='off'"),...
    'Regressao de layout: AutoResizeChildren nao esta desligado no app aberto.');
assert(contains(abertas,'f.SizeChangedFcn=@ajustarLayout'),...
    'Regressao de layout: callback responsivo ausente no app aberto.');
assert(contains(abertas,'function conteudo=criarConteudoRolavel') && ...
    contains(abertas,"rolagem.Scrollable='on'"),...
    'Regressao de interface: rolagem das abas de entrada ausente.');
assert(~contains(abertas,'grade.Position='),...
    'Regressao de layout: GridLayout nao pode receber Position diretamente.');

% Acoes permanecem fixas e o espaco de trabalho abre em dimensao limitada.
conferirEspacoRodape(abertas);
assert(contains(abertas,'mostrarWorkspaceUnificado(cfgEspaco,qVisual)') && ...
    contains(workspace,'JanelasRobotica.posicao_janela_segura(') && contains(workspace,'JanelasRobotica.area_rolavel_responsiva('),...
    'Regressao de workspace: janela comum perdeu posicionamento ou rolagem.');

% Comparacao e pulso: cores legiveis em tema escuro e dados da flange.
assert(contains(abertas,"'Color',[1 .82 .08]") && contains(abertas,"'m-'"),...
    'Regressao de grafico: trajetorias desejada/real perderam contraste.');
assert(contains(abertas,'P_flange_W') && contains(abertas,'hPulso'),...
    'Regressao do pulso: flange ou geometria visual ausente.');
assert(contains(abertas,'tiposJuntasDoModelo') && contains(abertas,"'Junta rotativa (R)'") && ...
    contains(abertas,"'Junta prismatica (P)'"),...
    'Regressao do modelo 3D: tipos de junta nao sao mais diferenciados.');

% Stewart: manter rolagem, dimensao da janela e envoltoria amostrada.
assert(contains(stewart,"fig.AutoResizeChildren='off'") && ...
    contains(stewart,"actions.Scrollable='on'"),...
    'Regressao Stewart: layout responsivo ou rolagem foi removido.');
assert(contains(stewart,'visualizar_workspace(w)') && contains(workspace,'boundary(S(1,:).'),...
    'Regressao Stewart: perdeu a envoltoria amostrada na janela comum.');
assert(contains(stewart,"'Xtcp',Xtcp") && contains(stewart,'dados.Xtcp'),...
    'Regressao Stewart: contrato do campo Xtcp esta inconsistente.');

% Timers fechados ou reiniciados precisam ser tratados fora do callback,
% evitando o erro de objeto destruido observado em interfaces anteriores.
assert(contains(abertas,'function pararTimer()') && ...
    contains(abertas,'function tick(src,~,token)'),...
    'Regressao de animacao: protecao do timer contra objeto destruido ausente.');

% A central continua sendo o ponto unico de entrada e nao depende dos
% atalhos antigos que abriam apenas o antropomorfico.
assert(contains(central,'app_cadeias_abertas_com_pulso') && ...
    contains(central,'app_stewart'),...
    'Regressao de abertura: a central nao encaminha para os dois simuladores.');

assert(contains(abertas,'JanelasRobotica.area_rolavel_responsiva(f,') && ...
    contains(stewart,'JanelasRobotica.area_rolavel_responsiva(fig,') && ...
    contains(central,'JanelasRobotica.area_rolavel_responsiva(fig,'),...
    'Regressao: uma janela principal perdeu a area de rolagem para telas pequenas.');
fprintf('[OK] Regressoes de interface, workspace, pulso e abertura: verificadas.\n');
end

function texto=lerFonte(raiz,nome)
arquivo=fullfile(raiz,nome);
assert(exist(arquivo,'file')==2,'Arquivo obrigatorio ausente: %s.',nome);
texto=fileread(arquivo);
end

function conferirPosicoesJanelas()
% Teste numerico do posicionamento: sem depender de monitor ou UI real.
areas=[1 1 640 480;1 1 800 600;1 1 1366 768;1 1 1920 1080;...
    -1920 1 1920 1080;1 -1080 1920 1080;1 1 320 240;...
    1 1 3840 2160;1 1 7680 4320;1 1 3440 1440;1 1 720 1280];
for k=1:size(areas,1)
    area=areas(k,:);p=JanelasRobotica.posicao_janela_segura([1080 690],area);
    assert(all(isfinite(p)) && all(p(3:4)>0),'Janela com dimensoes invalidas.');
    assert(p(1)>=area(1) && p(2)>=area(2) && ...
        p(1)+p(3)<=area(1)+area(3) && p(2)+p(4)<=area(2)+area(4),...
        'Janela abriu fora do monitor.');
    assert(p(3)<=1080 && p(4)<=690,'Janela inicial cresceu com o monitor.');
    q=JanelasRobotica.posicao_janela_segura([10000 10000],area);
    assert(all(q(3:4)<area(3:4)),'Margens de moldura/escala nao reservadas.');
end
fprintf('[OK] Posicionamento: telas pequenas, grandes e monitores com origem negativa.\n');
end

function conferirAmostragemWorkspace()
minimo=[-pi;-.2;-1];maximo=[pi;.8;2];estado=rng;
Q=GeometriaWorkspace.amostrar_juntas_workspace(minimo,maximo,128);
assert(isequal(size(Q),[3 155]) && all(isfinite(Q(:))),'Amostragem incompleta ou nao finita.');
assert(all(all(Q>=minimo & Q<=maximo)),'Amostragem ultrapassou os limites.');
assert(isequal(Q,GeometriaWorkspace.amostrar_juntas_workspace(minimo,maximo,128)),...
    'Amostragem deve ser reproduzivel.');
assert(isequal(estado,rng),'Workspace alterou o estado global do gerador aleatorio.');
for a=0:1
    for b=0:1
        for c=0:1
            canto=minimo+(maximo-minimo).*[a;b;c];
            assert(any(vecnorm(Q-canto)<1e-12),'Um extremo do curso articular nao foi amostrado.');
        end
    end
end
fixo=GeometriaWorkspace.amostrar_juntas_workspace([1;2;3],[1;2;3],8);
assert(all(all(fixo==[1;2;3])),'Juntas fixas nao foram preservadas.');
rejeitou=false;
try
    GeometriaWorkspace.amostrar_juntas_workspace(maximo,minimo,8);
catch
    rejeitou=true;
end
assert(rejeitou,'Limites invertidos deveriam ser rejeitados.');
fprintf('[OK] Workspace: amostragem deterministica, limites, extremos e juntas fixas.\n');
end

function conferirPlanoRecortado()
T=eye(4);P=[-.4 .4;.1 .3;0 0];mn=[-.3;-.2;-.1];mx=[.3;.4;.1];
V=GeometriaWorkspace.poligono_plano_celula(T,P,mn,mx);
assert(size(V,2)>=3 && all(all(V>=mn-1e-10 & V<=mx+1e-10)),...
    'Plano visual ultrapassou a celula W.');
assert(max(abs(V(3,:)))<1e-12,'Recorte tirou vertices do plano.');
T(3,4)=2;fora=GeometriaWorkspace.poligono_plano_celula(T,P,mn,mx);
assert(isempty(fora),'Plano fora da celula deveria produzir desenho vazio.');
T=[1 0 0 0;0 0 -1 0;0 1 0 0;0 0 0 1];
V=GeometriaWorkspace.poligono_plano_celula(T,P,[-1;-1;-.1],[1;1;.2]);
assert(max(abs(V(2,:)))<1e-12 && all(V(3,:)<=.2+1e-12) && all(V(3,:)>=-.1-1e-12),...
    'Recorte de plano inclinado/vertical inconsistente.');
fprintf('[OK] Plano visual: recorte na celula e preservacao do plano, inclusive vertical.\n');
end

function conferirCascasArquiteturas()
cfg=struct('qmin',[-1;-1;-1],'qmax',[1;1;1],'l',[.3;.45;.35],...
    'eTCP',[0;0;0],'e1',[0;0;0],'e2',[0;0;0],'e3',[0;0;0],...
    'lPulso',.06,'lEfetuador',.08,...
    'mundo',struct('origemBase',[0;0;0],'eulerBaseZYX',[0;0;0]));
cfg.tipo='Cartesiano PPP';M=GeometriaWorkspace.superficies_workspace(cfg,eye(3),false);
assert(M.valida && size(M.V,1)==8,'Cartesiano deve usar caixa, nao esfera.');
C=GeometriaWorkspace.corte_malha_workspace(M.V,M.F,3,0);C=C(:,all(isfinite(C),1));
assert(~isempty(C) && max(abs(C(3,:)))<1e-12 && ...
    max(max(abs(C(1:2,:))))<=1+1e-12,'Corte 2D da caixa incorreto.');
% Cada face da caixa deve gerar quatro lados e nenhuma diagonal.
for eixo=1:3
    for nivel=[-1 0 1]
        C=GeometriaWorkspace.corte_malha_workspace(M.V,M.F,eixo,nivel);
        a=C(:,1:3:end);b=C(:,2:3:end);
        assert(all(abs(a(eixo,:)-nivel)<1e-10) && abs(sum(vecnorm(a-b))-8)<1e-9);
        assert(all(sum(abs(a-b)>1e-10,1)==1),'Diagonal interna no corte da caixa.');
    end
    assert(isempty(GeometriaWorkspace.corte_malha_workspace(M.V,M.F,eixo,1.1)));
end
cfg.tipo='Cilindrico RPP';cfg.qmin=[-pi;-.2;.1];cfg.qmax=[pi;.8;.6];
M=GeometriaWorkspace.superficies_workspace(cfg,eye(3),false);
r=sqrt(sum(M.V(:,1:2).^2,2));
assert(M.valida && min(r)>=.1-1e-10 && max(r)<=.6+1e-10,...
    'Cilindrico nao respeitou os raios da casca.');
cfg.tipo='SCARA RRP';cfg.qmin=[-pi;-pi;-.2];cfg.qmax=[pi;pi;.8];
M=GeometriaWorkspace.superficies_workspace(cfg,eye(3),false);r=sqrt(sum(M.V(:,1:2).^2,2));
assert(M.valida && abs(min(r)-.1)<1e-10 && abs(max(r)-.8)<1e-10,...
    'SCARA deve preservar o vazio interno anular.');
% Na tampa coplanar do anel restam os circulos interno e externo.
C=GeometriaWorkspace.corte_malha_workspace(M.V,M.F,3,cfg.l(1)+cfg.qmax(3));
ra=vecnorm(C(1:2,1:3:end));rb=vecnorm(C(1:2,2:3:end));
assert(~isempty(ra) && max(abs(ra-rb))<1e-10 && abs(min(ra)-.1)<1e-10 && abs(max(ra)-.8)<1e-10);
cfg.tipo='Esferico RRP';cfg.l=[.3;.35;0];cfg.qmin=[-pi;-pi;-.3];cfg.qmax=[pi;pi;.6];
M=GeometriaWorkspace.superficies_workspace(cfg,eye(3),false);r=vecnorm(M.V.'-[0;0;.3]);
assert(M.valida && abs(min(r)-.05)<1e-10 && abs(max(r)-.95)<1e-10,...
    'Esferico nao respeitou os limites radiais.');
cfg.qmin(2)=-pi/2;cfg.qmax(2)=pi/2;
M=GeometriaWorkspace.superficies_workspace(cfg,eye(3),false);
assert(M.valida && abs(min(vecnorm(M.V.'-M.centro))-.05)<1e-10,...
    'Elevacao entre os polos deve preservar o vazio central.');
cfg.qmax(2)=0;M=GeometriaWorkspace.superficies_workspace(cfg,eye(3),false);
assert(~M.valida,'Limite parcial nao deve forcar uma esfera completa.');
fprintf('[OK] Cascas: caixa PPP, cilindro RPP, anel SCARA, esfera RRP e cortes 2D.\n');
end

function conferirDiagnosticoAlcanceRRR()
cfg=struct('tipo','Antropomorfico RRR','l',[.2;.4;.3]);
for N=[0 1 5 101]
    centros=repmat([.3;0;.2],1,N);d=GeometriaWorkspace.diagnosticar_alcance_rrr(cfg,centros);
    assert(isscalar(d) && d.aplicavel,'Diagnostico deve ser uma estrutura escalar para qualquer numero de alvos.');
    assert(isequal(size(d.mensagens),[1 N]) && numel(d.margem)==N,...
        'Diagnostico perdeu a correspondencia entre alvos e mensagens.');
    assert(isempty(d.indices_fora),'Alvos dentro da casca foram rejeitados.');
end
centros=[0 .3 .8;0 0 0;.2 .2 .2];d=GeometriaWorkspace.diagnosticar_alcance_rrr(cfg,centros);
assert(isequal(d.indices_fora,[1 3]) && contains(d.mensagens{1},'vazio interno') && ...
    contains(d.mensagens{3},'alcance externo') && isempty(d.mensagens{2}),...
    'Mensagens de alcance nao correspondem aos alvos internos/externos.');
cfg.e2=[0;.01;0];d=GeometriaWorkspace.diagnosticar_alcance_rrr(cfg,centros);
assert(isscalar(d) && ~d.aplicavel && numel(d.mensagens)==3,...
    'Diagnostico com offsets deve permanecer escalar e nao afirmar casca nominal.');
fprintf('[OK] Diagnostico RRR: estrutura escalar, 0/1/5/101 alvos e mensagens de alcance.\n');
end

function conferirEspacoRodape(fonte)
% Confere o orcamento vertical, sem exigir uma altura historica especifica.
% No regexp do MATLAB, use um prefixo explicito em vez de \b.
altura=regexp(fonte,'lado\.RowHeight\s*=\s*\{\s*''1x''\s*,\s*([0-9.]+)\s*\}','tokens','once');
linhas=regexp(fonte,'(?<![A-Za-z0-9_])za\.RowHeight\s*=\s*\{([0-9., ]+)\}','tokens','once');
espaco=regexp(fonte,'(?<![A-Za-z0-9_])za\.RowSpacing\s*=\s*([0-9.]+)','tokens','once');
padding=regexp(fonte,'(?<![A-Za-z0-9_])za\.Padding\s*=\s*\[([0-9. ]+)\]','tokens','once');
assert(~isempty(altura) && ~isempty(linhas) && ~isempty(espaco) && ~isempty(padding),...
    'Regressao de interface: reserva fixa do rodape ou medidas dos controles ausentes.');
h=str2double(altura{1});r=sscanf(strrep(linhas{1},',',' '),'%f');
gap=str2double(espaco{1});margens=sscanf(padding{1},'%f');
assert(numel(margens)==4 && ~isempty(r) && isfinite(h) && isfinite(gap),...
    'Medidas do rodape invalidas.');
necessario=sum(r)+(numel(r)-1)*gap+margens(2)+margens(4)+22;
assert(h>=necessario,...
    'Rodape tem %.0f px, mas botoes, aviso, margens e titulo precisam de %.0f px.',h,necessario);
end

function conferirEntradasInvalidas()
c=struct('tipo','Antropomorfico RRR','l',[.1625;.2;.3922],...
    'tempo',10,'intervalos',100,'eTCP',zeros(3,1),...
    'qmin',-pi*ones(3,1),'qmax',pi*ones(3,1),...
    'plano',struct('origem',zeros(3,1),'normal',[0;1;0],'x',[1;0;0]));
validar_entradas_cinematicas(c);
for caso=1:9
    invalida=c;
    switch caso
        case 1,invalida.l(2)=0;
        case 2,invalida.eTCP(1)=NaN;
        case 3,invalida.tempo=Inf;
        case 4,invalida.intervalos=2.5;
        case 5,invalida.plano.x=invalida.plano.normal;
        case 6,invalida.qmin(1)=invalida.qmax(1)+1;
        case 7,invalida.intervalos=3201;
        case 8,invalida.limiarSingular=NaN;
        case 9,invalida.lambdaDLS=-1;
    end
    rejeitada=false;
    try
        validar_entradas_cinematicas(invalida);
    catch ME
        rejeitada=~isempty(ME.message);
    end
    assert(rejeitada,'Entrada invalida do caso %d chegou aos calculos.',caso);
end
fprintf('[OK] Entradas: comprimentos degenerados, NaN/Inf, intervalos, plano e limites rejeitados.\n');
end

function conferirContinuidadeRPR()
Pi=[.2;-.1;0];Pf=[.4;.2;0];C=[.05;.4;0];h=1e-8;
for junta=[.3 .7]
    [p0,v0]=caminho_plano('reta_parabola_reta',Pi,Pf,C,junta-h);
    [p1,v1]=caminho_plano('reta_parabola_reta',Pi,Pf,C,junta+h);
    assert(norm(p1-p0)<1e-6 && norm(v1-v0)<1e-6,...
        'Caminho RPR apresenta salto de posicao ou velocidade nas emendas.');
end
fprintf('[OK] Caminho RPR: posicao e derivada continua nas duas emendas; aceleracao pode mudar.\n');
end

function conferirCatalogoTarefas()
c=Trajetorias.catalogo();
assert(isempty(intersect(c.plano.valores,c.superficie.valores)),'Planos e superficies foram misturados no catalogo.');
assert(all(ismember({'reta','polilinha','arco','circunferencia','curva_interpolada','triangulo','quadrado','hexagono'},c.plano.valores)),...
    'Falta um percurso planar do quadro.');
assert(numel(c.superficie.valores)==5 && all(startsWith(c.superficie.valores,'superficie_')),...
    'Catalogo de superficies deve conter os cinco casos do quadro.');
assert(numel(c.plano.rotulos)==numel(c.plano.valores) && numel(c.superficie.rotulos)==5,'Rotulos e valores do catalogo inconsistentes.');
for antigo={'varias_retas','circulo','rpr','superficie_esfera','superficie_toroide','livre'}
    [~,normalizado]=Trajetorias.catalogo(antigo{1});
    assert(ismember(normalizado,[c.plano.valores c.superficie.valores]),'Configuracao antiga perdeu seu identificador.');
end
for par={{'quinta','quintica'},{'setima','septima'},{'reta_parabola_reta','lspb'},{'reta_parabola_reta','rpr'}}
    nomes=par{1};
    for t=[0 .25 .4 1 1.7 2]
        [a,b,c2,d]=Trajetorias.perfil(nomes{1},t,2);
        [e,f,g,h]=Trajetorias.perfil(nomes{2},t,2);
        assert(isequal([a b c2 d],[e f g h]));
    end
end
deveFalhar(@()Trajetorias.perfil('desconhecido',1,2));
fprintf('[OK] Catalogo: percursos planares separados das cinco superficies; identificadores antigos preservados.\n');
end

function conferirAssistenciaPlanejamento()
% Dilatacao temporal deve preservar geometria e escalar TODAS as derivadas.
t=linspace(0,2,101);q=[t.^2;sin(t)];dq=[2*t;cos(t)];ddq=[2*ones(size(t));-sin(t)];
o=struct('t',t,'q',q,'dq',dq,'ddq',ddq,'condJ',ones(size(t)),...
    'cfg',struct('tempo',2),'indices_invalidos',[],'sd',ones(size(t)),'sdd',ones(size(t)),...
    'jerk',ones(size(t)),'JdotL',ones(3,2,101),'a_cm_W',ones(3,4,101));
op=struct('ativo',true,'velocidadeMax',[1;1],'aceleracaoMax',[1;1]);
[r,info]=Trajetorias.retemporizar(o,op);
assert(info.aplicado && info.limitesAtendidos && isequal(r.q,q),'Retiming alterou a geometria ou nao satisfez limites amostrados.');
f=info.fator;assert(norm(r.dq-dq/f,'fro')<1e-12 && norm(r.ddq-ddq/f^2,'fro')<1e-12,'Escala das derivadas articulares incorreta.');
assert(max(abs(r.jerk-1/f^3))<1e-12 && max(abs(r.JdotL(:)-1/f))<1e-12 && max(abs(r.a_cm_W(:)-1/f^2))<1e-12,'Derivadas auxiliares nao acompanharam o tempo.');
assert(abs(r.t(end)-2*f)<1e-12 && r.cfg.tempoSolicitado==2,'Tempo efetivo ou pedido original incorreto.');
op.ativo=false;[r,info]=Trajetorias.retemporizar(o,op);assert(isequal(r.t,t) && ~info.limitesAtendidos,'Desabilitar ajuste deveria preservar tempo e sinalizar excesso.');
o.indices_invalidos=20;op.ativo=true;[r,info]=Trajetorias.retemporizar(o,op);assert(isequal(r.q,q) && ~info.geometriaValida && info.fator==1,'Retiming nao pode aprovar geometria rejeitada.');
o.indices_invalidos=[];o.condJ(:)=inf;op.velocidadeMax=[];op.aceleracaoMax=[];
[~,info]=Trajetorias.retemporizar(o,op);assert(info.fator==4,'Condicionamento infinito deve limitar a politica temporal sem remover alerta.');
% Alternativa real PPP: inicio fora do curso; conserva geometria/limites do robo.
c=struct('tipo','Cartesiano PPP','l',zeros(3,1),'m',ones(3,1),'eTCP',zeros(3,1),...
    'qInicial',zeros(3,1),'qmin',[-.25;-1;-1],'qmax',ones(3,1),...
    'plano',struct('origem',zeros(3,1),'normal',[0;0;1],'x',[1;0;0]),...
    'mundo',struct('origemBase',zeros(3,1),'eulerBaseZYX',zeros(3,1),'min',-ones(3,1),'max',ones(3,1)),...
    'piF',[-.3;0;0],'pfF',[-.1;0;0],'cF',[-.2;.1;0],'pontosF',[],...
    'caminho','reta','perfil','quinta','tempo',2,'intervalos',20,'limiarSingular',1e-5);
p=Trajetorias.propor(c,@planejar_cadeia_aberta_plano,'caminho');
assert(p.encontrada && isempty(p.saida.indices_invalidos),'Busca PPP nao encontrou alternativa amostrada conhecida.');
assert(isequal(p.original,c) && isequal(p.cfg.qmin,c.qmin) && isequal(p.cfg.l,c.l),'Proposta modificou pedido original ou relaxou limites.');
p=Trajetorias.propor(c,@planejar_cadeia_aberta_plano,'caminho',@()false);
assert(~p.encontrada && p.tentativas==0,'Cancelamento iniciou calculos.');
fprintf('[OK] Assistencia: dilatacao temporal, limites/derivadas, rejeicao, proposta PPP e cancelamento.\n');
end

function conferirAvisosPersistentes()
o=struct('t',[0 1 2],'indices_invalidos',[],'indices_singulares',[]);
r=resumo_validacao(o);assert(strcmp(r.nivel,'aprovada') && ~r.bloqueiaAnimacao,'Caso regular reprovado.');
o.euler_ZYX=[zeros(1,3);pi/2*ones(1,3);zeros(1,3)];
r=resumo_validacao(o);assert(strcmp(r.nivel,'alerta') && contains(r.texto,'representacao'),'Gimbal lock foi confundido com aprovacao sem alerta.');
o=rmfield(o,'euler_ZYX');
o.indices_singulares=2;r=resumo_validacao(o);assert(strcmp(r.nivel,'alerta') && contains(r.texto,'singularidade'),'Aviso de singularidade ausente.');
o.retemporizacao=struct('limitesAtendidos',false);r=resumo_validacao(o);assert(r.bloqueiaAnimacao && contains(r.texto,'velocidade'),'Excesso temporal foi aprovado.');
o.indices_invalidos=3;o.status=["ok" "ok" "vazio interno"];r=resumo_validacao(o);
assert(contains(r.texto,'vazio interno') && contains(r.texto,'2.000'),'Primeira causa/tempo nao preservados.');
o.indices_fora_sala=2;r=resumo_validacao(o);assert(contains(r.texto,'celula W'),'Celula nao apareceu no resumo.');
fprintf('[OK] Avisos persistentes: singularidade, limites temporais, causa original e celula.\n');
end

%% Superficies
function verificar_superficies
% VERIFICAR_SUPERFICIES Geometria, derivadas, normais e integracao sem GUI.
tipos={'esfera','calota','elipsoide','toroide','livre'};
c=struct('centro',[.3;.02;.01],'raios',[.06;.02;.04],...
    'uvInicial',[.2;.3],'uvFinal',[1.1;.8],'abertura',pi/3);
for i=1:numel(tipos)
    nome=['superficie_' tipos{i}];
    for s=linspace(.02,.98,15)
        [p,d,dd,n]=caminho_superficie(nome,c,s);h=1e-4;
        pm=caminho_superficie(nome,c,s-h);pp=caminho_superficie(nome,c,s+h);
        assert(norm(d-(pp-pm)/(2*h))<2e-6,'Derivada da superficie incorreta.');
        assert(norm(dd-(pp-2*p+pm)/h^2)<2e-5,'Segunda derivada da superficie incorreta.');
        assert(abs(norm(n)-1)<1e-10 && abs(dot(n,d))<1e-6,'Normal deve ser unitaria e perpendicular a tangente.');
        x=p-c.centro;
        if ismember(tipos{i},{'esfera','calota'})
            assert(abs(norm(x)-c.raios(1))<1e-12,'Ponto fora da esfera.');
        elseif strcmp(tipos{i},'elipsoide')
            assert(abs(sum((x./c.raios).^2)-1)<1e-10,'Ponto fora do elipsoide.');
        elseif strcmp(tipos{i},'toroide')
            assert(abs((hypot(x(1),x(2))-c.raios(1))^2+x(3)^2-c.raios(2)^2)<1e-12,'Ponto fora do toroide.');
        end
    end
    fechado=c;fechado.uvInicial=[0;.6];fechado.uvFinal=[2*pi;.6];
    p0=caminho_superficie(nome,fechado,0);p1=caminho_superficie(nome,fechado,1);
    assert(norm(p1-p0)<1e-10,'Volta parametrica nao fechou a posicao.');
    [~,~,~,~,M]=caminho_superficie(nome,c,.5);
    assert(isequal(size(M.X),[19 25]) && all(isfinite([M.X(:);M.Y(:);M.Z(:)])),'Malha invalida.');
end
% Expressao livre polinomial: verifica tambem diferencas unilaterais nas bordas.
f=struct('centro',[0;0;0],'uvInicial',[0;0],'uvFinal',[1;1],...
    'dominio',[0 1;0 1],'expressoes',{{'u','v','u^2+v^2'}});
for s=[0 .25 .5 1]
    [p,d,dd,n]=caminho_superficie('superficie_livre',f,s);
    assert(norm(p-[s;s;2*s^2])<1e-12 && norm(d-[1;1;4*s])<1e-7 && norm(dd-[0;0;4])<1e-5,...
        'Superficie livre polinomial ou derivadas nas bordas incorretas.');
    assert(abs(n.'*d)<1e-6,'Normal livre incorreta.');
end
cRuim=c;cRuim.raios=[.02;.03;.01];deveFalhar(@()caminho_superficie('superficie_toroide',cRuim,.5));
cRuim=c;cRuim.uvFinal=[1;2];deveFalhar(@()caminho_superficie('superficie_calota',cRuim,.5));
fRuim=f;fRuim.expressoes={'u','2*u','0'};deveFalhar(@()caminho_superficie('superficie_livre',fRuim,.5));
fRuim=f;fRuim.expressoes={'system(u)','v','0'};deveFalhar(@()caminho_superficie('superficie_livre',fRuim,.5));
fRuim=f;fRuim.expressoes={'sqrt(-1)','v','u'};deveFalhar(@()caminho_superficie('superficie_livre',fRuim,.5));
fRuim=f;fRuim.uvFinal=[2;1];deveFalhar(@()caminho_superficie('superficie_livre',fRuim,.5));
% Nao enfraquece o contrato dos caminhos planares.
deveFalhar(@()caminho_plano('reta',[0;0;.1],[1;0;0],[0;0;0],.5,[]));
% Grade UV usada para clicar INICIO/FIM na superficie: cada no e S(u,v).
exGrade=PaineisRobotica.exemplos_superficie([.30;0;0],'X');
for nome={'superficie_esfera','superficie_toroide','superficie_livre'}
    g=caminho_superficie(nome{1},exGrade.(nome{1}),'grade');k=round(numel(g.U)/3);
    cg=exGrade.(nome{1});cg.uvInicial=[g.U(k);g.V(k)];cg.uvFinal=cg.uvInicial+[1e-4;1e-4];
    assert(norm(caminho_superficie(nome{1},cg,0)-[g.X(k);g.Y(k);g.Z(k)])<1e-12,'Grade UV de clique diverge da superficie.');
end
conferirPlanejadores(tipos);
% No plano vertical padrao, o pulso Z do PPP consegue
% acompanhar a geratriz do cilindro parabolico com a triade de contato.
exemplos=PaineisRobotica.exemplos_superficie([.30;0;0],'X');
for tipo={'Cartesiano PPP'}
    c=configuracaoTestePulso(tipo{1});b=referencias_bancada(c.tipo);
    c.l=b.l;c.qmin=b.qmin;c.qmax=b.qmax;c.qInicial=b.qInicial;
    c.lPulso=b.lPulso;c.lEfetuador=b.lEfetuador;c.intervalos=24;
    c.caminho='superficie_livre';c.superficie=exemplos.superficie_livre;
    c.orientacaoFerramenta='superficie';r=planejar_manipuladores_6gl(c);
    assert(isempty(r.indices_invalidos) && max(r.erro_orientacao_rad)<1e-6);
    assert(norm(r.P_TCP(:,end)-r.P_TCP(:,1)-[0;0;.09])<1e-6);
    c.caminho='superficie_esfera';c.superficie=exemplos.superficie_esfera;
    r=planejar_manipuladores_6gl(c);assert(~isempty(r.indices_invalidos),...
        'Pulso axial aceitou uma inclinacao inatingivel da normal.');
end
% Triade desenhada sobre o percurso: [t, n x t, n] ortonormal e direta,
% com t tangente ao arco e n a normal recebida.
u=linspace(0,pi,61);P=[.3+.1*cos(u);.1*sin(u);.1*ones(1,61)];
g=PaineisRobotica.referencial_percurso(P,[0;0;2],7);
assert(numel(g.indices)==7 && g.indices(1)==1 && g.indices(end)==61);
for k=1:numel(g.indices)
    R=[g.t(:,k) g.b(:,k) g.n(:,k)];
    assert(norm(R.'*R-eye(3))<1e-12 && abs(det(R)-1)<1e-12);
end
interno=g.indices(2:end-1);
assert(all(abs(sum(g.t(:,2:end-1).*[-sin(u(interno));cos(u(interno));0*interno]))>1-1e-3));
g=PaineisRobotica.referencial_percurso(zeros(3,5),[0;0;1]);
assert(isempty(g.indices),'Percurso parado nao pode gerar tangente.');
fprintf('[OK] Superficies: cinco geometrias, derivadas, normais, malhas, rejeicoes e PPP 3/4 GL.\n');
end

function conferirPlanejadores(tipos)
cfg=struct('tipo','Cartesiano PPP','l',[0;0;0],'m',[1;1;1],...
    'eTCP',[.01;0;0],'qInicial',[.3;0;0],'qmin',[-1;-1;-1],'qmax',[1;1;1],...
    'piF',[0;0;0],'pfF',[0;0;0],'cF',[0;0;0],'pontosF',[],...
    'perfil','quinta','tempo',4,'intervalos',40,'limiarSingular',1e-5,'lambdaDLS',.02,...
    'plano',struct('origem',[0;0;.1],'normal',[.2;.3;1],'x',[1;0;0]),...
    'mundo',struct('origemBase',[.03;-.02;.05],'eulerBaseZYX',[.1;-.1;.2],'min',[-2;-2;-2],'max',[2;2;2]),...
    'qPulso0',0,'qPulsoMin',-pi,'qPulsoMax',pi,'eulerInicial',[0;0;.1],'eulerFinal',[0;0;.2],...
    'lPulso',.02,'lEfetuador',.03,'sequenciaPulso','Z');
for i=1:numel(tipos)
    cfg.caminho=['superficie_' tipos{i}];cfg.superficie=struct('uvInicial',[.2;.3],'uvFinal',[1.1;.8],'raios',[.05;.02;.03]);
    o=planejar_cadeia_aberta_plano(cfg);
    assert(isempty(o.indices_invalidos) && max(vecnorm(o.P_TCP_W-o.P_desejada_W))<1e-6,'PPP 3 GL nao reproduziu superficie.');
    p=planejar_manipuladores_6gl(cfg);
    assert(isempty(p.indices_invalidos) && max(p.erro_posicao)<1e-6,'PPP 4 GL nao reproduziu superficie.');
    assert(size(o.normal_superficie_W,2)==41 && all(abs(vecnorm(o.normal_superficie_W)-1)<1e-9),'Normais nao foram transformadas para W.');
end
cfg.caminho='superficie_esfera';cfg.superficie.centro=[5;0;0];o=planejar_cadeia_aberta_plano(cfg);
assert(~isempty(o.indices_invalidos),'Superficie fora de alcance/limites foi aprovada.');
end

function deveFalhar(f)
falhou=false;
try
    f();
catch
    falhou=true;
end
assert(falhou,'Entrada invalida aceita.');
end

%% Bracos
function conferirEnsaiosV2()
% Tres tarefas suaves em duas arquiteturas. Confere a orientacao REAL do
% TCP pela direta, inclusive com velocidade temporal nula nos extremos.
c=configuracaoTestePulso('Antropomorfico RRR');c.intervalos=40;
c.orientacaoFerramenta='superficie';c.plano.origem=[.38;0;.29];
ang=.12;c.plano.normal=[sin(ang);0;cos(ang)];c.plano.x=[cos(ang);0;-sin(ang)];
c.piF=[0;0;0];c.pfF=[.035;0;0];c.cF=[0;0;0];c.pontosF=[];
[B,P]=geometriaPadrao(.40,.32,pi/9,pi/12);par=struct('B',B,'P',P,'L0',zeros(6,1));
d=par;d.OF=[0;0;.416];d.R0F=[c.plano.x [0;1;0] c.plano.normal];
d.PiF=c.piF;d.PfF=c.pfF;d.CF=c.cF;d.pontosF=[];d.orientacaoFerramenta='superficie';
for caminho={'reta','superficie_elipsoide','superficie_livre'}
    c.caminho=caminho{1};d.caminho=c.caminho;
    c.superficie=struct('centro',[0;0;0],'raios',[.05;.04;.03],...
        'uvInicial',[0;.1],'uvFinal',[0;.2]);
    if strcmp(c.caminho,'superficie_livre')
        c.superficie.expressoes={'u','v','u^2+v^2'};
        c.superficie.dominio=[-.1 .1;-.1 .1];c.superficie.uvInicial=[0;0];c.superficie.uvFinal=[.035;0];
    end
    d.superficie=c.superficie;o=planejar_manipuladores_6gl(c);
    assert(isempty(o.indices_invalidos) && max(o.erro_posicao)<1e-6 && max(o.erro_orientacao_rad)<1e-6);
    semente=[d.OF;0;0;0];
    for k=1:numel(o.s)
        [~,t,~,n]=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,o.s(k),[],d.superficie);
        n=d.R0F*n;t=d.R0F*t;t=t/norm(t);
        assert(norm(o.R_TCP(:,1,k)+n)<1e-6 && norm(o.R_TCP(:,3,k)-t)<1e-6);
        X=funcoes_stewart('pose_caminho',o.s(k),d);
        [ok,q,J]=funcoes_stewart('valido',X,par,.28*ones(6,1),.72*ones(6,1));
        assert(ok && cond(J)<1e4);
        [real,info]=funcoes_stewart('resolver_pose',q,semente,par);
        R=funcoes_stewart('rotacao',real(4),real(5),real(6));
        assert(info.convergiu && norm(real(1:3)-X(1:3))<1e-6 && norm(R(:,3)-n)<1e-6 && norm(R(:,1)-t)<1e-6);
        semente=real;
    end
    fprintf('[OK] RRR e Stewart: %s, %d amostras cada.\n',c.caminho,numel(o.s));
end
end

function conferirGeometriaDesenho()
% Confere a geometria da cena antes da projecao na tela. Inclui base girada.
T0=[0 0 1 .1;1 0 0 -.2;0 1 0 .3;0 0 0 1];
l=[.30;.24;.21];curso=[-.06 .08;-.12 .05;-.10 .12];
tipos={'Cartesiano PPP','Cilindrico RPP','Esferico RRP','SCARA RRP','Antropomorfico RRR'};
% Mesma projecao no plano XZ com e sem cruzamento fisico.
P=[0 0 -1 1;0 0 0 0;0 .4 .2 .2];
assert(GeometriaWorkspace.cruza_coluna_rrr(P));P(2,3:4)=.08;
assert(~GeometriaWorkspace.cruza_coluna_rrr(P));
for i=1:numel(tipos)
    q=[.23;-.1;-.07];
    if i==1,q=zeros(3,1);end
    [~,~,A,B,~,T]=fk_cadeia_aberta(tipos{i},q,l,zeros(3,1));
    T1=T0*A;T2=T1*B;T3=T0*T;
    c=PaineisRobotica.geometria_braco(tipos{i},l,T0,T1,T2,T3,curso);
    [V,F]=PaineisRobotica.malha_elos(c.braco,.01);
    assert(all(isfinite(V(:))) && all(F(:)>=1 & F(:)<=size(V,1)));
    if i==1,assert(isempty(F),'Deslocamento zero gerou elo ficticio.');end
    switch i
        case 1
            % Portico: dois trilhos X nas bordas do curso de Y, ponte Y
            % passando pelo carro X e coluna Z sobre o carro Y.
            trilhos=c.guias(:,all(isfinite(c.guias),1));R0=T0(1:3,1:3);d=diff(curso,1,2);
            assert(size(trilhos,2)==8 && norm(trilhos(:,2:2:8)-trilhos(:,1:2:7)-R0*[d(1) d(1) 0 0;0 0 d(2) 0;0 0 0 d(3)],'fro')<1e-12);
            assert(norm(trilhos(:,1)-T0(1:3,4)-R0*[curso(1,1);curso(2,1);0])<1e-12 && ...
                norm(trilhos(:,3)-T0(1:3,4)-R0*[curso(1,1);curso(2,2);0])<1e-12,'Trilhos X fora das bordas do curso de Y.');
            assert(norm(trilhos(:,5)-T1(1:3,4)-R0(:,2)*curso(2,1))<1e-12 && norm(trilhos(:,7)-T2(1:3,4)-R0(:,3)*curso(3,1))<1e-12);
        case 2
            assert(norm(c.juntas(:,2)-T1(1:3,4)-q(2)*T0(1:3,3))<1e-12);
            % Coluna cobre o carro; braco radial deixa toco de 4 cm atras.
            assert(T0(1:3,3).'*(c.suporte(:,2)-c.juntas(:,2))>0,'Carro acima do topo da coluna.');
            radial=c.guias-T2(1:3,4);x3=T3(1:3,1);
            assert(norm(radial-x3*(x3.'*radial),'fro')<1e-12 && abs(x3.'*radial(:,1)+.04)<1e-12 && ...
                norm(radial(:,2))<1e-12);
        case 3
            assert(norm(diff(c.braco,1,2)-(l(2)+q(3))*T2(1:3,1))<1e-12);
            assert(norm(c.braco(:,end)-T3(1:3,4))<1e-12);
            % Lanca rigida: trecho atras do pivo A, na direcao da lanca.
            cauda=c.guias(:,1)-T1(1:3,4);x2=T2(1:3,1);
            assert(norm(cauda-x2*(x2.'*cauda))<1e-12 && abs(x2.'*cauda+.04)<1e-12 && norm(c.guias(:,2)-T1(1:3,4))<1e-12);
        case 4
            assert(abs(norm(diff(c.braco,1,2))-l(2))<1e-12 && abs(norm(diff(c.distal,1,2))-l(3))<1e-12);
            assert(norm(T0(1:3,3).' * [diff(c.braco,1,2) diff(c.distal,1,2)])<1e-12);
            % Haste: do centro do pulso C ate 3 cm acima da ponta B.
            z0=T0(1:3,3);eixo=c.guias-T2(1:3,4);
            assert(norm(c.guias(:,1)-T3(1:3,4))<1e-12 && ...
                abs(z0.'*eixo(:,2)-(max(0,z0.'*eixo(:,1))+.03))<1e-12);
            assert(norm(eixo-z0*(z0.'*eixo),'fro')<1e-12 && z0.'*eixo(:,2)>0,...
                'Haste do SCARA nao atravessa a ponta do segundo elo.');
        case 5
            assert(norm(c.juntas-[T0(1:3,4) T1(1:3,4) T2(1:3,4)],'fro')<1e-12);
    end
end
end

function verificar_simulador_cadeias_abertas
conferirGeometriaDesenho();
% VERIFICAR_SIMULADOR_CADEIAS_ABERTAS
% Executa uma verificacao numerica basica dos cinco manipuladores antes da
% apresentacao. Nao abre a interface; apenas confere planejadores e dados.

tipos={'Cartesiano PPP','Cilindrico RPP','Esferico RRP','SCARA RRP','Antropomorfico RRR'};
conferirSuperficiesArquiteturasBracos(tipos);
conferirFKsConhecidas();
conferirCondicoesEspecificas3GL();
conferirJacobianosDosFrames();
conferirEixosDasJuntas();
conferirPlanoInclinado();
conferirConvencaoEulerDaCelula();
conferirContinuidadeRRR3GL();
conferirOffsetsNoPlanoInclinado();
conferirPerfisTemporais(tipos);
conferirJacobianoDerivado(tipos);
conferirGeometriasPlano();
conferirCurvaInterpolada();
conferirFigurasFechadasEParadas();
conferirGeometriasNoPlanejador();
conferirTrajetoriasNaoAprovadas();
conferirAmostragemEspacos(tipos);
conferirExcentricidadesRRR();
conferirSingularidadesAbertas();
for i=1:numel(tipos)
    cfg=configuracaoTesteBracos(tipos{i});
    if ~strcmp(tipos{i},'Antropomorfico RRR')
        ref=referencias_bancada(tipos{i});cfg.l=ref.l;cfg.qInicial=ref.qInicial;
        cfg.qmin=ref.qmin;cfg.qmax=ref.qmax;
    end
    if strcmp(cfg.tipo,'Antropomorfico RRR')
        out=planejar_antropomorfico_plano(cfg);
    else
        out=planejar_cadeia_aberta_plano(cfg);
    end
    assert(numel(out.t)==cfg.intervalos+1,'Numero de amostras incorreto.');
    assert(isequal(size(out.q),[3 cfg.intervalos+1]),'Dimensao de q incorreta.');
    assert(all(isfinite(out.P_TCP(:))),'TCP contem valores invalidos.');
    conferirPlanoEReta(out,cfg);
    if ~strcmp(cfg.tipo,'Antropomorfico RRR')
        conferirFKDaTrajetoria(out,cfg);
    end
    conferirContratoDaInterface(out,cfg.intervalos+1);
    assert(isempty(out.indices_invalidos),'A trajetoria padrao nao foi aprovada.');
    cfg.caminho='curva_interpolada';
    cfg.pontosF=[cfg.piF,.5*(cfg.piF+cfg.pfF),cfg.pfF];
    if strcmp(cfg.tipo,'Antropomorfico RRR')
        curva=planejar_antropomorfico_plano(cfg);
    else
        curva=planejar_cadeia_aberta_plano(cfg);
    end
    assert(isempty(curva.indices_invalidos) && max(curva.erro_posicao)<1e-5,...
        'Curva interpolada padrao falhou para %s.',cfg.tipo);
    % Figuras pequenas em torno de uma pose ja validada do mesmo robo.
    inicio=cfg.piF;fim=cfg.pfF;
    figuras={'polilinha_com_paradas','elipse','triangulo','quadrado','hexagono'};
    for jFigura=1:numel(figuras)
        cfg.caminho=figuras{jFigura};cfg.piF=inicio;cfg.pfF=fim;
        if ~strcmp(cfg.caminho,'polilinha_com_paradas')
            cfg.cF=inicio-[.01;0;0];cfg.pfF=cfg.cF+[0;.006;0];
        end
        if strcmp(cfg.tipo,'Antropomorfico RRR')
            figura=planejar_antropomorfico_plano(cfg);
        else
            figura=planejar_cadeia_aberta_plano(cfg);
        end
        assert(isempty(figura.indices_invalidos) && max(figura.erro_posicao)<1e-5,...
            'Figura %s falhou para %s.',cfg.caminho,cfg.tipo);
    end
    fprintf('[OK] %s: %d amostras, erro maximo %.3g m.\n',cfg.tipo,numel(out.t),max(out.erro_posicao));
end

fprintf('Verificacao concluida: os cinco manipuladores de cadeia aberta passaram.\n');
end

function conferirGeometriasPlano()
pInicial=[-.15;-.05;0];pf=[.18;.10;0];c=[0;.22;0];
tipos={'reta','arco','circunferencia'};
for i=1:numel(tipos)
    [p0,dp0]=caminho_plano(tipos{i},pInicial,pf,c,0);
    [p1,dp1]=caminho_plano(tipos{i},pInicial,pf,c,1);
    assert(all(isfinite([p0;p1;dp0;dp1])) && abs(p0(3))<1e-12 && abs(p1(3))<1e-12,...
        'Geometria plana gerou ponto invalido ou fora de z_F=0.');
    assert(norm(dp0)>1e-10 && norm(dp1)>1e-10,'Geometria plana sem tangente valida.');
end
[p0,~]=caminho_plano('circunferencia',pInicial,pf,c,0);
[p1,~]=caminho_plano('circunferencia',pInicial,pf,c,1);
assert(norm(p0-p1)<1e-10,'Circunferencia deve fechar no ponto inicial.');
pontos=[pInicial,[0;.08;0],[.08;.16;0],pf];
[p0,dp0]=caminho_plano('polilinha',pInicial,pf,c,0,pontos);
[p1,dp1]=caminho_plano('polilinha',pInicial,pf,c,1,pontos);
assert(norm(p0-pontos(:,1))<1e-12 && norm(p1-pontos(:,end))<1e-12 && norm(dp0)>1e-10 && norm(dp1)>1e-10,...
    'Polilinha nao respeitou os extremos ou a tangente dos segmentos.');
fprintf('[OK] Geometrias planares da interface: reta, polilinha, arco e circunferencia em z_F=0.\n');
end

function conferirGeometriasNoPlanejador()
% Valida o caminho dentro do planejamento completo, e nao apenas a funcao
% geometrica isolada. PPP e usado aqui porque sua IK e exata e permite
% separar erros de planejamento de limites/articulacoes dos outros robos.
cfg=configuracaoTesteBracos('Cartesiano PPP');
cfg.intervalos=40;
cfg.plano.origem=[.05;-.04;.25];
cfg.plano.normal=[.25;.20;1];
cfg.plano.x=[1;.15;0];
cfg.piF=[.05;-.08;0];cfg.pfF=[-.08;.07;0];cfg.cF=[.02;.15;0];
cfg.pontosF=[cfg.piF,[.08;.10;0],cfg.pfF];
tipos={'reta','polilinha','curva_interpolada','polilinha_com_paradas','arco','circunferencia','elipse','triangulo','quadrado','hexagono'};
normal=cfg.plano.normal/norm(cfg.plano.normal);
for i=1:numel(tipos)
    cfg.caminho=tipos{i};
    cfg.piF=cfg.pontosF(:,1);cfg.pfF=cfg.pontosF(:,end);
    if strcmp(cfg.caminho,'elipse')
        cfg.cF=[0;0;0];cfg.piF=[.08;0;0];cfg.pfF=[0;.05;0];
    else
        cfg.cF=[.02;.15;0];
    end
    if ismember(cfg.caminho,{'polilinha','curva_interpolada','polilinha_com_paradas'})
        cfg.piF=cfg.pontosF(:,1);cfg.pfF=cfg.pontosF(:,end);
    end
    out=planejar_cadeia_aberta_plano(cfg);
    assert(isempty(out.indices_invalidos),...
        'Planejador PPP recusou uma geometria planar valida.');
    assert(all(isfinite([out.P_desejada(:);out.P_TCP(:);out.dq(:);out.ddq(:)])),...
        'Planejador completo gerou dado nao finito.');
    distPlano=normal.'*(out.P_desejada-cfg.plano.origem);
    assert(max(abs(distPlano))<1e-10,'Caminho planejado saiu do plano inclinado.');
    assert(max(out.erro_posicao)<1e-8,'PPP nao reproduziu o caminho planejado.');
    if ismember(cfg.caminho,{'circunferencia','elipse','triangulo','quadrado','hexagono'})
        destino=cfg.piF;
    else
        destino=cfg.pfF;
    end
    assert(norm(out.pF(:,1)-cfg.piF)<1e-10 && norm(out.pF(:,end)-destino)<1e-10,...
        'Extremos da geometria planejada estao incorretos.');
end
cfg.caminho='curva_interpolada';
cfg.mundo.min=[-1e-3;-1e-3;-1e-3];cfg.mundo.max=[1e-3;1e-3;1e-3];
out=planejar_cadeia_aberta_plano(cfg);
assert(~isempty(out.indices_fora_sala) && ~isempty(out.indices_invalidos),...
    'Curva fora da celula deveria ser reprovada.');
cfg.mundo.min=[-1;-1;-1];cfg.mundo.max=[1;1;1];
cfg.qmin=[0;0;0];cfg.qmax=[.001;.001;.001];
out=planejar_cadeia_aberta_plano(cfg);
assert(~isempty(out.indices_invalidos),'Curva que ultrapassa limites deveria ser reprovada.');
fprintf('[OK] Planejador completo: todas as geometrias funcionam em plano inclinado.\n');
end

function conferirAmostragemEspacos(tipos)
% A mesma ideia da figura "Espaco de trabalho": percorre limites min,
% meio e max de cada junta e garante que a FK usada para a nuvem e para
% as tres projecoes nunca forneca ponto invalido. Nao tenta chamar funcoes
% graficas privadas; valida o dado numerico que elas desenham.
for i=1:numel(tipos)
    cfg=configuracaoTesteBracos(tipos{i});
    valores=cell(3,1);
    for j=1:3
        valores{j}=[cfg.qmin(j),mean([cfg.qmin(j) cfg.qmax(j)]),cfg.qmax(j)];
    end
    for i1=1:3
        for i2=1:3
            for i3=1:3
                q=[valores{1}(i1);valores{2}(i2);valores{3}(i3)];
                if strcmp(cfg.tipo,'Antropomorfico RRR')
                    p=fkRRRWorkspace(q,cfg);
                else
                    [p,~]=fk_cadeia_aberta(cfg.tipo,q,cfg.l,cfg.eTCP);
                end
                assert(all(isfinite(p)),'A amostragem do espaco de trabalho produziu coordenada invalida.');
            end
        end
    end
    if strcmp(cfg.tipo,'Cilindrico RPP')
        assert(cfg.qmin(3)>=0,'RPP: o curso radial minimo deve ser nao negativo.');
    elseif strcmp(cfg.tipo,'Esferico RRP')
        assert(cfg.l(2)+cfg.qmin(3)>0,'RRP: o raio minimo l2+q3 deve ser positivo.');
    end
end
fprintf('[OK] Espacos de trabalho: nuvens FK e projecoes XY/XZ/YZ validas para PPP, RPP, RRP, SCARA e RRR.\n');
end

function conferirExcentricidadesRRR()
% Excentricidades precisam entrar tanto na FK de referencia quanto no
% planejador. Este teste impede que um ajuste visual de e1/e2/e3/eTCP
% deixe de ser aplicado na cinematica usada por trajetoria e workspace.
cfg=configuracaoTesteBracos('Antropomorfico RRR');
q=[.30;-.55;.70];
pNominal=fkRRRWorkspace(q,cfg);
cfg.e1=[.015;-.010;.005];cfg.e2=[.010;.012;-.006];
cfg.e3=[.008;-.004;.009];cfg.eTCP=[.025;.010;-.008];
pComOffset=fkRRRWorkspace(q,cfg);
assert(norm(pComOffset-pNominal)>1e-5,...
    'Excentricidades do RRR nao alteraram a FK.');
out=planejar_antropomorfico_plano(cfg);
assert(all(isfinite(out.P_TCP(:))) && all(isfinite(out.JL(:))),...
    'RRR com excentricidades gerou TCP ou Jacobiano invalido.');
assert(max(abs(out.P_TCP(:)-out.P_desejada(:)))<2e-4,...
    'RRR com excentricidades nao recompensou corretamente a IK.');
fprintf('[OK] Excentricidades RRR: e1, e2, e3 e eTCP entram em FK, IK e Jacobiano.\n');
end

function conferirSingularidadesAbertas()
% Dois casos proximos da extensao total: RRR e SCARA devem sinalizar
% sigma minimo pequeno, sem produzir NaN nem apagar os dados de erro.
casos={'Antropomorfico RRR','SCARA RRP'};
for ii=1:numel(casos)
    cfg=configuracaoTesteBracos(casos{ii});
    cfg.limiarSingular=.10;
    cfg.plano.origem=[0;0;cfg.l(1)];cfg.plano.normal=[0;1;0];cfg.plano.x=[1;0;0];
    cfg.piF=[cfg.l(2)+cfg.l(3)-.015;0;0];
    cfg.pfF=[cfg.l(2)+cfg.l(3);0;0];
    if strcmp(cfg.tipo,'Antropomorfico RRR')
        out=planejar_antropomorfico_plano(cfg);
    else
        out=planejar_cadeia_aberta_plano(cfg);
    end
    assert(~isempty(out.indices_singulares) && all(isfinite(out.P_TCP(:))),...
        '%s: singularidade proxima da extensao total nao foi sinalizada.',cfg.tipo);
end
fprintf('[OK] Singularidades abertas: RRR e SCARA sinalizam sigma minimo e preservam os dados da trajetoria.\n');
end

function p=fkRRRWorkspace(q,cfg)
% FK do RRR nominal para auditar a nuvem do workspace sem abrir a GUI.
Rz=@(a)[cos(a) -sin(a) 0 0;sin(a) cos(a) 0 0;0 0 1 0;0 0 0 1];
Ry=@(a)[cos(a) 0 sin(a) 0;0 1 0 0;-sin(a) 0 cos(a) 0;0 0 0 1];
Tr=@(v)[eye(3) v(:);0 0 0 1];
T=Rz(q(1))*Tr([0;0;cfg.l(1)])*Tr(cfg.e1)*Ry(q(2))*Tr([cfg.l(2);0;0])*...
    Tr(cfg.e2)*Ry(q(3))*Tr([cfg.l(3);0;0])*Tr(cfg.e3)*Tr(cfg.eTCP);
p=T(1:3,4);
end

function conferirConvencaoEulerDaCelula()
% A mesma convencao Euler deve valer para PPP/RPP/RRP/SCARA e RRR:
% entrada [phi theta psi] (roll, pitch, yaw), composicao ZYX.
cfg=configuracaoTesteBracos('Cartesiano PPP');
cfg.mundo.origemBase=[.12;-.07;.21];
cfg.mundo.eulerBaseZYX=[.20;-.15;.35];
out=planejar_cadeia_aberta_plano(cfg);
R=rotacaoEulerZYX(cfg.mundo.eulerBaseZYX);
esperado=R*out.P_desejada+cfg.mundo.origemBase(:);
assert(max(abs(out.P_desejada_W(:)-esperado(:)))<1e-10,...
    'PPP: a transformacao da celula W nao respeita Euler ZYX.');

cfg=configuracaoTesteBracos('Antropomorfico RRR');
cfg.mundo.origemBase=[.12;-.07;.21];
cfg.mundo.eulerBaseZYX=[.20;-.15;.35];
out=planejar_antropomorfico_plano(cfg);
esperado=R*out.P_desejada+cfg.mundo.origemBase(:);
assert(max(abs(out.P_desejada_W(:)-esperado(:)))<1e-10,...
    'RRR: a transformacao da celula W nao respeita Euler ZYX.');
fprintf('[OK] Convencao Euler ZYX da celula: [roll pitch yaw] em todos os modelos.\n');
end

function conferirPlanoInclinado()
% O plano nao pode depender apenas do caso vertical XZ. Este teste usa
% normal e direcao x_F nao ortogonais aos eixos da base.
cfg=configuracaoTesteBracos('Cartesiano PPP');
cfg.plano.origem=[.05;-.08;.20];cfg.plano.normal=[.20;.40;1];cfg.plano.x=[1;.10;0];
cfg.piF=[.10;-.05;0];cfg.pfF=[.22;.08;0];
out=planejar_cadeia_aberta_plano(cfg);
conferirPlanoEReta(out,cfg);
assert(isempty(out.indices_invalidos),'Plano inclinado do PPP deveria ser alcancavel.');
fprintf('[OK] Plano inclinado: reta permanece no plano {F}.\n');
end

function conferirJacobianoDerivado(tipos)
% Livro, Cap. 3, secao 3.10: cada elemento do Jacobiano e a derivada de uma
% equacao de posicao em relacao a uma junta. As formulas derivadas estao em
% modelo_simbolico_cadeia_aberta (aba de equacoes e relatorio). Aqui elas sao
% avaliadas nas juntas de uma trajetoria real e comparadas com o Jacobiano
% que os planejadores usam (forma geometrica eixo x braco de alavanca).
pior=0;
for i=1:numel(tipos)
    cfg=configuracaoTesteBracos(tipos{i});
    if strcmp(cfg.tipo,'Antropomorfico RRR'),out=planejar_antropomorfico_plano(cfg);
    else,out=planejar_cadeia_aberta_plano(cfg);end
    expressao=modelo_simbolico_cadeia_aberta(cfg.tipo).jacobiano;
    for k=1:size(out.q,2)
        Jd=avaliarJacobianoDerivado(expressao,cfg.tipo,out.q(:,k),cfg.l);
        diferenca=max(abs(Jd(:)-reshape(out.JL(:,:,k),[],1)));pior=max(pior,diferenca);
        assert(diferenca<1e-12,sprintf('%s: Jacobiano derivado (Cap. 3.10) difere do usado em %.3g.',cfg.tipo,diferenca));
    end
end
fprintf('[OK] Jacobiano derivado das equacoes (Cap. 3.10) igual ao usado nos cinco bracos; maior diferenca %.2g.\n',pior);
end

function J_L=avaliarJacobianoDerivado(expressao,tipo,q,l)
% Variaveis das formulas: q1..q3; SCARA usa l0,l1,l2 e os demais l1,l2,l3.
q1=q(1);q2=q(2);q3=q(3);I_3=eye(3); %#ok<NASGU>
if strcmp(tipo,'SCARA RRP'),l0=l(1);l1=l(2);l2=l(3); %#ok<NASGU>
else,l1=l(1);l2=l(2);l3=l(3);end %#ok<NASGU>
if strcmp(tipo,'Esferico RRP'),r=l2+q3;end %#ok<NASGU>
texto=strrep(strtrim(expressao),'. J_L=','; J_L=');
if texto(end)=='.',texto(end)=[];end
J_L=[];eval([texto ';']);
end

function conferirPerfisTemporais(tipos)
% Verifica os quatro perfis no proprio planejador, e nao apenas as formulas
% isoladas. Assim s/sdot/sdd/jerk, IK e graficos recebem o mesmo contrato.
perfis={'cubica','quinta','setima','reta_parabola_reta'};
tol=1e-9;
% 1) Formulas isoladas: cada derivada deve ser a derivada numerica da
% anterior, e as condicoes de contorno devem ser as de cada perfil.
% Picos esperados com T=1 (relatorio, secao da lei temporal).
T=2;h=1e-5;tt=linspace(0,T,4001);
picos=struct('cubica',[1.5 6],'quinta',[15/8 10/sqrt(3)],'setima',[35/16 7.5132],'reta_parabola_reta',[4/3 16/3]);
for iPerfil=1:numel(perfis)
    nome=perfis{iPerfil};S=zeros(4,numel(tt));
    for k=1:numel(tt),[S(1,k),S(2,k),S(3,k),S(4,k)]=Trajetorias.perfil(nome,tt(k),T);end
    assert(abs(S(1,1))<tol && abs(S(1,end)-1)<tol && abs(S(2,1))<tol && abs(S(2,end))<tol,['Contorno de s/sd errado: ' nome]);
    for k=2:numel(tt)-1
        tk=tt(k);
        if strcmp(nome,'reta_parabola_reta') && min(abs(tk-[T/4 3*T/4]))<2*h,continue,end
        [a0,b0,c0]=Trajetorias.perfil(nome,tk-h,T);[a1,b1,c1]=Trajetorias.perfil(nome,tk+h,T);
        assert(abs((a1-a0)/(2*h)-S(2,k))<1e-6 && abs((b1-b0)/(2*h)-S(3,k))<1e-5 && abs((c1-c0)/(2*h)-S(4,k))<1e-4,...
            ['Derivada do perfil inconsistente: ' nome]);
    end
    esperado=picos.(nome)./[T T^2];
    assert(all(abs([max(abs(S(2,:))) max(abs(S(3,:)))]-esperado)<1e-3*max(esperado)),['Pico de velocidade/aceleracao inesperado: ' nome]);
    if ismember(nome,{'quinta','setima'}),assert(abs(S(3,1))<tol && abs(S(3,end))<tol,['sdd deve ser nula nas pontas: ' nome]);end
    if strcmp(nome,'setima'),assert(abs(S(4,1))<tol && abs(S(4,end))<tol,'jerk deve ser nulo nas pontas no perfil de 7a ordem.');end
    if ismember(nome,{'cubica','reta_parabola_reta'}),assert(abs(S(3,1))>1,['O perfil ' nome ' deveria partir com aceleracao nao nula (salto).']);end
end
% 2) No proprio planejador.
for iTipo=1:numel(tipos)
    for iPerfil=1:numel(perfis)
        cfg=configuracaoTesteBracos(tipos{iTipo});cfg.perfil=perfis{iPerfil};
        if strcmp(cfg.tipo,'Antropomorfico RRR')
            out=planejar_antropomorfico_plano(cfg);
        else
            out=planejar_cadeia_aberta_plano(cfg);
        end
        assert(all(isfinite(out.s)) && all(isfinite(out.sd)) && all(isfinite(out.sdd)) && all(isfinite(out.jerk)),...
            'Perfil temporal contem valor nao finito.');
        assert(abs(out.s(1))<tol && abs(out.s(end)-1)<tol,'Perfil nao inicia em zero ou termina em um.');
        assert(all(diff(out.s)>=-tol),'Perfil temporal nao e monotono.');
        assert(abs(out.sd(1))<tol && abs(out.sd(end))<tol,'Perfil deve partir e chegar com velocidade nula.');
        switch perfis{iPerfil}
            case 'quinta'
                assert(abs(out.sdd(1))<tol && abs(out.sdd(end))<tol,'Perfil quinto deve ter aceleracao nula nas extremidades.');
            case 'setima'
                assert(abs(out.sdd(1))<tol && abs(out.sdd(end))<tol && abs(out.jerk(1))<tol && abs(out.jerk(end))<tol,...
                    'Perfil setimo deve anular aceleracao e jerk nas extremidades.');
        end
        conferirPlanoEReta(out,cfg);
        assert(isempty(out.indices_invalidos),['Perfil ' perfis{iPerfil} ' reprovado para ' cfg.tipo]);
    end
end
fprintf('[OK] Perfis cubica, quinta, setima e LSPB: inicio/fim, monotonia e trajetorias validados.\n');
end

function conferirTrajetoriasNaoAprovadas()
% Quando a tarefa nao cabe nos limites, a interface deve continuar capaz
% de desenhar desejada x realizada e apontar a causa, sem NaN no TCP.
cfg=configuracaoTesteBracos('Cartesiano PPP');cfg.qmax=[.10;.10;.10];
out=planejar_cadeia_aberta_plano(cfg);
assert(~isempty(out.indices_invalidos),'PPP limitado deveria reprovar a trajetoria.');
assert(all(isfinite(out.P_TCP(:))) && max(out.erro_posicao)>1e-4,...
    'PPP limitado deve fornecer TCP fisico e erro de seguimento visivel.');
cfg=configuracaoTesteBracos('Antropomorfico RRR');cfg.qmin=-.10*ones(3,1);cfg.qmax=.10*ones(3,1);
out=planejar_antropomorfico_plano(cfg);
assert(~isempty(out.indices_invalidos),'RRR limitado deveria reprovar a trajetoria.');
assert(all(isfinite(out.P_TCP(:))) && max(out.erro_posicao)>1e-4,...
    'RRR limitado deve fornecer TCP fisico e erro de seguimento visivel.');
fprintf('[OK] Trajetorias inviaveis: erro e pose limitada permanecem disponiveis para Comparacao/Resumo.\n');
end

function conferirEixosDasJuntas()
% Confere a direcao fisica de cada junta. Esses casos isolam uma junta de
% cada vez e protegem contra trocas entre os eixos x, y e z na animacao.
e=[0;0;0];tol=1e-10;
[p,~]=fk_cadeia_aberta('Cartesiano PPP',[.2;0;0],[0;0;0],e);
assert(norm(p-[.2;0;0])<tol,'PPP: q1 deve transladar em x.');
[p,~]=fk_cadeia_aberta('Cartesiano PPP',[0;.2;0],[0;0;0],e);
assert(norm(p-[0;.2;0])<tol,'PPP: q2 deve transladar em y.');
[p,~]=fk_cadeia_aberta('Cartesiano PPP',[0;0;.2],[0;0;0],e);
assert(norm(p-[0;0;.2])<tol,'PPP: q3 deve transladar em z.');
[p,~]=fk_cadeia_aberta('Cilindrico RPP',[pi/2;0;.4],[.3;0;0],e);
assert(norm(p-[0;.4;.3])<tol,'RPP: q1 deve girar o raio ao redor de z.');
[p,~]=fk_cadeia_aberta('Esferico RRP',[pi/2;0;.1],[.3;.35;0],e);
assert(norm(p-[0;.45;.3])<tol,'RRP esferico: q1 deve girar ao redor de z.');
[p,~]=fk_cadeia_aberta('SCARA RRP',[pi/2;0;.1],[.3;.45;.35],e);
assert(norm(p-[0;.8;.4])<tol,'SCARA: q1 deve girar os dois elos no plano XY.');
[p,~]=fk_cadeia_aberta('SCARA RRP',[0;pi/2;.1],[.3;.45;.35],e);
assert(norm(p-[.45;.35;.4])<tol,'SCARA: q2 deve girar apenas o segundo elo.');
end

function conferirPlanoEReta(out,cfg)
n=cfg.plano.normal(:)/norm(cfg.plano.normal);
distancia=abs(n.'*(out.P_desejada-cfg.plano.origem(:)));
assert(max(distancia)<1e-9,'A trajetoria desejada saiu do plano {F}.');
assert(norm(out.pF(:,1)-cfg.piF(:))<1e-12 && norm(out.pF(:,end)-cfg.pfF(:))<1e-12,...
    'PiF/PfF nao coincidem com a reta planejada.');
end

function conferirFKDaTrajetoria(out,cfg)
amostras=unique([1,ceil(numel(out.t)/2),numel(out.t)]);
for k=amostras
    [p,~]=fk_cadeia_aberta(cfg.tipo,out.q(:,k),cfg.l,cfg.eTCP);
    assert(norm(p-out.P_TCP(:,k))<1e-8,'FK e TCP planejado nao coincidem.');
end
end

function conferirFKsConhecidas()
% Casos simples, calculaveis a mao, para impedir trocas de eixo ou um
% comprimento declarado na interface que deixe de entrar na FK.
e=[0;0;0];tol=1e-10;
[p,~]=fk_cadeia_aberta('Cartesiano PPP',[.1;.2;.3],[0;0;0],e);
assert(norm(p-[.1;.2;.3])<tol,'FK PPP nao confere no caso de referencia.');
[p,~]=fk_cadeia_aberta('Cilindrico RPP',[0;.1;.4],[.3;0;0],e);
assert(norm(p-[.4;0;.4])<tol,'FK cilindrica nao confere no caso de referencia.');
[p,~]=fk_cadeia_aberta('Esferico RRP',[0;0;.1],[.3;.35;0],e);
assert(norm(p-[.45;0;.3])<tol,'FK esferica nao confere no caso de referencia.');
[p,~]=fk_cadeia_aberta('SCARA RRP',[0;0;.1],[.3;.45;.35],e);
assert(norm(p-[.8;0;.4])<tol,'FK SCARA nao confere: verifique l0, l1, l2 ou q3.');
end

function conferirContratoDaInterface(out,N)
% Campos lidos pelas abas: animacao, graficos, matrizes, Jacobianos,
% resumo e equacoes. Assim o teste impede que um modelo novo tenha apenas
% o desenho do robo, mas deixe alguma aba sem os dados correspondentes.
campos={'cfg','t','q','dq','ddq','P_TCP','P_TCP_W','P_desejada','P_desejada_W',...
    'v_linear','omega','a_linear','alpha','s','sd','sdd','jerk','R_TCP',...
    'euler_ZYX','euler_desejado_ZYX','erro_posicao','erro_orientacao_rad',...
    'P_frames_W','v_frames_W','a_frames_W','omega_frames_W','alpha_frames_W',...
    'P_cm_W','nomes_frames','nomes_cm','T01','T12','T23','T03','TTCP','TW0',...
    'JL','JA','JdotL','detJ','condJ','sigmaMin','status','indices_singulares',...
    'indices_invalidos','indices_fora_sala'};
for j=1:numel(campos)
    assert(isfield(out,campos{j}),['Campo ausente para a interface: ' campos{j}]);
end
assert(isequal(size(out.P_frames_W),[3 5 N]),'Pontos de juntas/TCP incompletos.');
assert(isequal(size(out.P_cm_W),[3 4 N]),'Centros de massa incompletos.');
assert(isequal(size(out.JL),[3 3 N]) && isequal(size(out.JA),[3 3 N]),'Jacobianos incompletos.');
assert(numel(out.nomes_frames)==5 && numel(out.nomes_cm)==4,'Rotulos de pontos/CM incompletos.');
end

function c=configuracaoTesteBracos(tipo)
c=struct('tipo',tipo,'m',[1;1;1],'e1',[0;0;0],'e2',[0;0;0],'e3',[0;0;0],'eTCP',[0;0;0],...
    'ombro','direito','cotovelo','acima','caminho','reta','perfil','quinta','tempo',5,'intervalos',30,'limiarSingular',1e-5,'lambdaDLS',.02,...
    'piF',[.35;-.05;0],'pfF',[.15;.20;0],...
    'plano',struct('origem',[0;0;.30],'normal',[0;1;0],'x',[1;0;0],'modoOrientacao','Vetores: normal + x_F (anterior)','eulerZYX',[0;0;0]),...
    'mundo',struct('origemBase',[0;0;0],'eulerBaseZYX',[0;0;0],'min',[-1;-1;-.6],'max',[1;1;1.4]));
switch tipo
    case 'Cartesiano PPP',c.l=[0;0;0];c.qInicial=[0;0;0];c.qmin=[-1;-1;-1];c.qmax=[1;1;1];
    case 'Cilindrico RPP',c.l=[.30;0;0];c.qInicial=[0;0;.35];c.qmin=[-pi;-1;.001];c.qmax=[pi;1.5;1.5];
    case 'Esferico RRP',c.l=[.30;.35;0];c.qInicial=[0;0;.15];c.qmin=[-pi;-pi;-.34];c.qmax=[pi;pi;1.2];
    case 'SCARA RRP',c.l=[.30;.45;.35];c.qInicial=[0;0;0];c.qmin=[-pi;-pi;-.2];c.qmax=[pi;pi;.8];
    otherwise,c.l=[.30;.45;.35];c.qInicial=[0;-1.012647;2.258702];c.qmin=[-pi;-pi;-pi];c.qmax=[pi;pi;pi];
end
end

function R=rotacaoEulerZYX(e)
% [phi theta psi]=[roll pitch yaw], Rz(psi)*Ry(theta)*Rx(phi).
e=e(:);phi=e(1);theta=e(2);psi=e(3);
Rz=[cos(psi) -sin(psi) 0;sin(psi) cos(psi) 0;0 0 1];
Ry=[cos(theta) 0 sin(theta);0 1 0;-sin(theta) 0 cos(theta)];
Rx=[1 0 0;0 cos(phi) -sin(phi);0 sin(phi) cos(phi)];
R=Rz*Ry*Rx;
end

function conferirCurvaInterpolada()
P=[0 .08 .12 .20 .35;0 .10 .18 -.04 .10;0 0 0 0 0];
nos=[0 cumsum(sqrt(sum(diff(P,1,2).^2,1)))];nos=nos/nos(end);
for k=1:numel(nos)
    [p,dp,d2p]=caminho_plano('curva_interpolada',P(:,1),P(:,end),zeros(3,1),nos(k),P);
    assert(norm(p-P(:,k))<1e-10,'Spline nao interpolou um ponto.');
    assert(all(isfinite([p;dp;d2p])) && p(3)==0,'Spline invalida ou fora do plano.');
end
for k=2:numel(nos)-1
    h=1e-8;
    [~,v1,a1]=caminho_plano('curva_interpolada',P(:,1),P(:,end),zeros(3,1),nos(k)-h,P);
    [~,v2,a2]=caminho_plano('curva_interpolada',P(:,1),P(:,end),zeros(3,1),nos(k)+h,P);
    assert(norm(v1-v2)<1e-5 && norm(a1-a2)<1e-4,'Spline perdeu continuidade C2.');
end
s=.37;h=1e-5;
[p,v,a]=caminho_plano('curva_interpolada',P(:,1),P(:,end),zeros(3,1),s,P);
pm=caminho_plano('curva_interpolada',P(:,1),P(:,end),zeros(3,1),s-h,P);
pp=caminho_plano('curva_interpolada',P(:,1),P(:,end),zeros(3,1),s+h,P);
assert(norm(v-(pp-pm)/(2*h))<1e-6,'Primeira derivada da spline incorreta.');
assert(norm(a-(pp-2*p+pm)/h^2)<1e-4,'Segunda derivada da spline incorreta.');
[p,v,a]=caminho_plano('curva_interpolada',P(:,1),P(:,end),zeros(3,1),s,P(:,[1 end]));
assert(norm(p-((1-s)*P(:,1)+s*P(:,end)))<1e-12 && ...
    norm(v-(P(:,end)-P(:,1)))<1e-12 && norm(a)<1e-12,'Spline de dois pontos deve ser reta.');
invalidos={P(:,1),P(:,[1 1 end]),[P(1:2,:);ones(1,size(P,2))],P*NaN};
for k=1:numel(invalidos)
    rejeitou=false;
    try
        caminho_plano('curva_interpolada',P(:,1),P(:,end),zeros(3,1),s,invalidos{k});
    catch
        rejeitou=true;
    end
    assert(rejeitou,'Spline aceitou uma lista de pontos invalida.');
end
fprintf('[OK] Spline: interpolacao, continuidade C2, derivadas e entradas invalidas.\n');
end

function conferirFigurasFechadasEParadas()
c=[.15;-.02;0];a=[.12;.05;0];b=[-.025;.06;0];
pInicial=c+a;pf=c+b;
for s=linspace(0,1,61)
    [p,v,ac]=caminho_plano('elipse',pInicial,pf,c,s);
    xy=[a(1:2) b(1:2)]\(p(1:2)-c(1:2));
    assert(abs(sum(xy.^2)-1)<1e-10 && p(3)==0,'Elipse fora da equacao ou plano.');
    assert(all(isfinite([p;v;ac])),'Elipse gerou dados nao finitos.');
end
[p0,v0,a0]=caminho_plano('elipse',pInicial,pf,c,0);
[p1,v1,a1]=caminho_plano('elipse',pInicial,pf,c,1);
assert(norm(p0-p1)<1e-10 && norm(v0-v1)<1e-10 && norm(a0-a1)<1e-10,...
    'Elipse nao fechou com derivadas continuas.');
pTipos={'triangulo','quadrado','hexagono'};lados=[3 4 6];
for i=1:numel(pTipos)
    n=lados(i);vertices=zeros(3,n+1);
    for k=0:n
        [p,v,ac]=caminho_plano(pTipos{i},pInicial,pf,c,k/n);
        vertices(:,k+1)=p;
        assert(norm(v)<1e-10 && norm(ac)<1e-9,'Poligono deve parar nos vertices.');
        assert(abs(norm(p-c)-norm(a))<1e-10 && p(3)==0,'Raio do poligono incorreto.');
    end
    comprimentos=sqrt(sum(diff(vertices,1,2).^2,1));
    assert(max(comprimentos)-min(comprimentos)<1e-10,'Poligono nao regular.');
    assert(norm(vertices(:,1)-vertices(:,end))<1e-10,'Poligono nao fechou.');
end
P=[0 .1 .1;0 0 .2;0 0 0];
nos=[0 1/3 1];
for k=1:3
    [p,v,ac]=caminho_plano('polilinha_com_paradas',P(:,1),P(:,end),c,nos(k),P);
    assert(norm(p-P(:,k))<1e-10 && norm(v)<1e-10 && norm(ac)<1e-9,...
        'Polilinha com paradas perdeu ponto ou condicao de parada.');
end
% Derivadas analiticas contra diferencas finitas, longe dos vertices.
tipos={'elipse','triangulo','quadrado','hexagono','polilinha_com_paradas'};
for k=1:numel(tipos)
    s=.13;h=1e-5;
    [p,v,ac]=caminho_plano(tipos{k},pInicial,pf,c,s,P);
    pm=caminho_plano(tipos{k},pInicial,pf,c,s-h,P);
    pp=caminho_plano(tipos{k},pInicial,pf,c,s+h,P);
    assert(norm(v-(pp-pm)/(2*h))<1e-5 && norm(ac-(pp-2*p+pm)/h^2)<1e-3,...
        'Derivadas incorretas na geometria %s.',tipos{k});
end
rejeitou=false;
try
    caminho_plano('elipse',pInicial,pInicial,c,.2);
catch
    rejeitou=true;
end
assert(rejeitou,'Elipse aceitou semieixos nao perpendiculares.');
rejeitou=false;
try
    caminho_plano('quadrado',c,pf,c,.2);
catch
    rejeitou=true;
end
assert(rejeitou,'Poligono aceitou raio zero.');
fprintf('[OK] Elipse, poligonos regulares e paradas: geometria, derivadas e fechamento.\n');
end

function conferirJacobianosDosFrames()
cfg=configuracaoTesteBracos('Cartesiano PPP');out=planejar_cadeia_aberta_plano(cfg);
assert(isequal(size(out.JL_frames),[3 3 5 numel(out.t)]),...
    'Jacobianos por referencial devem ter dimensao 3x3x5xN.');
esperados=zeros(3,3,5);esperados(:,:,2)=diag([1 0 0]);esperados(:,:,3)=diag([1 1 0]);
esperados(:,:,4)=eye(3);esperados(:,:,5)=eye(3);
for r=1:5
    assert(norm(out.JL_frames(:,:,r,1)-esperados(:,:,r),'fro')<1e-7,...
        'PPP: Jacobiano do referencial %d foi confundido com o Jacobiano terminal.',r);
end
fprintf('[OK] Jacobianos por referencial: base fixa, juntas parciais e TCP distintos.\n');
end

function conferirSuperficiesArquiteturasBracos(tipos)
for i=1:numel(tipos)
    c=configuracaoTesteBracos(tipos{i});c.caminho='superficie_esfera';c.intervalos=40;
    c.superficie=struct('centro',[.35;0;0],'raios',[.012;.006;.009],...
        'uvInicial',[.2;.5],'uvFinal',[.4;.7]);
    if strcmp(c.tipo,'Antropomorfico RRR'),o=planejar_antropomorfico_plano(c);else,o=planejar_cadeia_aberta_plano(c);end
    assert(isempty(o.indices_invalidos) && max(vecnorm(o.P_TCP_W-o.P_desejada_W))<1e-5,'Arquitetura 3 GL nao reproduziu o trecho de superficie.');
    assert(max(abs(vecnorm(o.normal_superficie_W)-1))<1e-9,'Normais da superficie perderam normalizacao em W.');
end
end

function conferirContinuidadeRRR3GL()
ref=referencias_bancada('Antropomorfico RRR');c=configuracaoTesteBracos('Antropomorfico RRR');
c.l=ref.comprimentos;c.qInicial=ref.semente;c.ombro='automatico';c.cotovelo='automatico';c.intervalos=100;c.tempo=10;
Rbase=[1 0 0;0 0 1;0 -1 0];
for pitch=[pi/4 45]
    R=rotacaoEulerZYX([0;pitch;0])*Rbase;c.plano.normal=R(:,3);c.plano.x=R(:,1);
    % A reta original cruza x=y=0 dentro da coluna. O TCP de 3 GL
    % coincide com a extremidade distal neste ensaio (offsets nulos).
    c.plano.origem(3)=.30;
    baixo=planejar_antropomorfico_plano(c);
    k=baixo.indices_cruzamento_eixo;
    assert(isscalar(k),'A reta deveria cruzar o eixo uma unica vez.');
    A=baixo.P_desejada(:,k-1);B=baixo.P_desejada(:,k);
    zCorte=A(3)-A(1)*(B(3)-A(3))/(B(1)-A(1));
    assert(zCorte>0 && zCorte<c.l(1) && ismember(k,baixo.indices_invalidos) && ...
        contains(baixo.status(k),'coluna'),'Travessia da coluna sem diagnostico fisico.');
    i=baixo.indices_invalidos;
    assert(all(i>1) && all(vecnorm(baixo.q(:,i)-baixo.q(:,i-1))<1e-12) && ...
        all(vecnorm(baixo.dq(:,i))==0) && all(vecnorm(baixo.ddq(:,i))==0),...
        'O RRR deveria manter a ultima pose nas amostras bloqueadas.');

    % Mesmo percurso local e inclinacao, agora cruzando o eixo livre
    % acima do ombro. Mantemos as exigencias de precisao e continuidade.
    c.plano.origem(3)=.65;
    o=planejar_antropomorfico_plano(c);
    assert(isempty(o.indices_invalidos) && max(o.erro_posicao)<1e-6,'RRR 3 GL perdeu o seguimento no plano Euler inclinado.');
    assert(max(max(abs(diff(o.q,1,2))))<5*pi/180,'RRR 3 GL mudou de ramo fisico abruptamente.');
    assert(max(o.q(1,:))-min(o.q(1,:))<1e-8,'Primeira junta girou ao atravessar o eixo em tarefa XZ continua.');
    assert(~isempty(o.indices_cruzamento_eixo),'Cruzamento singular entre amostras nao foi diagnosticado.');
    fixo=c;fixo.ombro='direito';fixo.cotovelo='acima';bloqueado=planejar_antropomorfico_plano(fixo);
    assert(~isempty(bloqueado.indices_descontinuos),'Ramo imposto com salto de pi nao foi reprovado.');
    k=bloqueado.indices_descontinuos(1);
    assert(norm(bloqueado.q(:,k)-bloqueado.q(:,k-1))<1e-12 && norm(bloqueado.dq(:,k))==0 && norm(bloqueado.ddq(:,k))==0,...
        'Reprovacao de continuidade nao manteve pose e movimento nulo.');
end
% Representacoes equivalentes devem continuar alem de pi se limites permitirem.
c.plano.origem=[-.35;0;.25];c.plano.normal=[0;0;1];c.plano.x=[1;0;0];c.piF=[0;.02;0];c.pfF=[0;-.02;0];
c.qInicial(1)=pi-.05;c.qmin(1)=-4*pi;c.qmax(1)=4*pi;o=planejar_antropomorfico_plano(c);
assert(isempty(o.indices_invalidos) && o.q(1,end)>pi && max(abs(diff(o.q(1,:))))<.1,...
    'Representacao articular foi enrolada em pi apesar de limites amplos.');
% O proprio ponto amostrado no eixo tem azimute livre; preserva o anterior.
c.plano.origem=[0;0;.3];c.piF=[.03;0;0];c.pfF=[-.03;0;0];c.qInicial=ref.semente;
c.qmin=-pi*ones(3,1);c.qmax=pi*ones(3,1);o=planejar_antropomorfico_plano(c);
assert(isempty(o.indices_invalidos) && ~isempty(o.indices_singulares) && max(abs(o.q(1,:)))<1e-8,...
    'Azimute livre no eixo nao foi preservado.');
fprintf('[OK] RRR 3 GL: Euler 45 graus/45 rad, cruzamento do eixo, continuidade, limites amplos e ramo imposto.\n');
end

function conferirOffsetsNoPlanoInclinado()
c=configuracaoTesteBracos('Antropomorfico RRR');r=referencias_bancada('Antropomorfico RRR');c.l=r.comprimentos;c.qInicial=r.semente;
c.ombro='automatico';c.cotovelo='automatico';c.intervalos=100;
c.plano.origem(3)=.65; % Travessia livre tambem com as excentricidades abaixo.
RF=rotacaoEulerZYX([0;pi/4;0])*[1 0 0;0 0 1;0 -1 0];c.plano.normal=RF(:,3);c.plano.x=RF(:,1);
c.e1=[0;0;.01];c.e2=[.005;0;0];c.e3=[.003;0;0];c.eTCP=[.002;0;0];o=planejar_antropomorfico_plano(c);
assert(isempty(o.indices_invalidos) && max(o.erro_posicao)<1e-6,'Offsets coplanares perderam seguimento no plano inclinado.');
assert(max(max(abs(diff(o.q,1,2))))<=o.cfg.maxPassoAngular+1e-10,'Offsets causaram salto articular.');
k=40;q=o.q(:,k);Jn=zeros(3);h=1e-6;
for j=1:3
    passo=zeros(3,1);passo(j)=h;Jn(:,j)=(fkRRRWorkspace(q+passo,c)-fkRRRWorkspace(q-passo,c))/(2*h);
end
assert(norm(Jn-o.JL(:,:,k),'fro')<1e-6,'Jacobiano nao incluiu as excentricidades.');
% Offset lateral cria raio minimo: DLS nao pode inventar alcance no eixo.
c.e1=[0;.05;0];c.e2=zeros(3,1);c.e3=zeros(3,1);c.eTCP=zeros(3,1);
c.plano.normal=[0;0;1];c.plano.x=[1;0;0];c.plano.origem=[0;0;.3];c.piF=[.03;0;0];c.pfF=[-.03;0;0];c.intervalos=2;
o=planejar_antropomorfico_plano(c);
assert(~isempty(o.indices_invalidos),'Vazio interno causado pelo offset lateral foi aprovado.');
assert(all(all(o.dq(:,o.indices_invalidos)==0)),'Amostra rejeitada por offset deveria permanecer parada.');
fprintf('[OK] RRR inclinado com offsets: FK/J, continuidade e rejeicao de alvo sem alcance lateral.\n');
end

function conferirCondicoesEspecificas3GL()
c=configuracaoTesteBracos('Cilindrico RPP');r=.3;
c.plano.origem=[0;0;.3];c.plano.normal=[0;0;1];c.plano.x=[1;0;0];
c.caminho='arco';c.cF=[-r;0;0];c.piF=[r*cos(170*pi/180);r*sin(170*pi/180);0];c.pfF=[r*cos(190*pi/180);r*sin(190*pi/180);0];
c.qInicial=[170*pi/180;0;r];c.qmin(1)=-4;c.qmax(1)=4;
a=planejar_cadeia_aberta_plano(c);
assert(isempty(a.indices_invalidos) && max(a.erro_posicao)<1e-7,'RPP perdeu a continuacao no corte atan2 com cursos amplos.');
assert(max(abs(diff(a.q(1,:))))<.1,'RPP deu volta artificial ao cruzar pi.');
for k=1:numel(a.t)
    assert(norm(a.a_linear(:,k)-a.JL(:,:,k)*a.ddq(:,k)-a.JdotL(:,:,k)*a.dq(:,k))<1e-9,'Aceleracao nao respeita J*ddq+Jdot*dq.');
end
c.qmin(1)=-pi;c.qmax(1)=pi;b=planejar_cadeia_aberta_plano(c);
assert(~isempty(b.indices_descontinuos),'Curso fechado em +/-pi nao sinalizou falta de continuacao fisica.');
k=b.indices_descontinuos(1);assert(norm(b.q(:,k)-b.q(:,k-1))<1e-12 && norm(b.dq(:,k))==0 && norm(b.ddq(:,k))==0,'Amostra reprovada deveria manter pose e derivadas nulas.');
c=configuracaoTesteBracos('SCARA RRP');c.qmin(2)=-pi;c.qmax(2)=-.05;c.qInicial=[.5;-2;0];
a=planejar_cadeia_aberta_plano(c);assert(isempty(a.indices_invalidos) && all(a.q(2,:)<0),'SCARA ignorou ramo negativo permitido pelo curso.');
c=configuracaoTesteBracos('Cartesiano PPP');c.qmax=[.05;.05;.05];c.qInicial=zeros(3,1);
a=planejar_cadeia_aberta_plano(c);i=a.indices_invalidos;
assert(~isempty(i) && all(all(a.dq(:,i)==0)) && all(all(a.ddq(:,i)==0)),'PPP reprovado exibiu derivadas do movimento desejado.');
fprintf('[OK] Condicoes 3 GL: corte atan2, limites, ramo SCARA negativo, retencao e aceleracao consistente.\n');
end

%% Pulso
function verificar_simulador_6gl
% VERIFICAR_SIMULADOR_6GL - auditoria numérica do pacote 4/6 GL.
conferirDLS();
conferirDHnominalEJacobiano();
% Centro do pulso atras da base. Somente a elevacao acima de pi/2 cabe.
c=configuracaoTestePulso('Esferico RRP');c.lPulso=0;c.lEfetuador=0;
c.plano.origem=[0;0;0];c.plano.normal=[0;0;1];c.plano.x=[1;0;0];
c.piF=[-.35;0;0];c.pfF=[-.32;0;0];c.qInicial=[0;2.4;.1];
c.qmin=[-.1;pi/2;0];c.qmax=[.1;pi;.3];
esferico=planejar_manipuladores_6gl(c);
assert(isempty(esferico.indices_invalidos) && max(esferico.erro_posicao)<1e-8,...
    'Inversa esferica perdeu o ramo de elevacao permitido.');

% SCARA dobrado sobre a base: movimento vertical a azimute constante.
c=configuracaoTestePulso('SCARA RRP');c.l=[.3;.25;.25];c.lPulso=0;c.lEfetuador=0;
c.piF=[0;0;0];c.pfF=[0;-.04;0];c.qInicial=[.75;pi;0];
c.qmin(1)=.7;c.qmax(1)=.8;
scara=planejar_manipuladores_6gl(c);
assert(isempty(scara.indices_invalidos) && max(abs(scara.q(1,:)-.75))<1e-8,...
    'SCARA dobrado perdeu o azimute livre durante a translacao.');
% Dois cotovelos posicionam a ponta, mas so um respeita o curso do pulso.
c.plano.origem=[.25;.25;.30];c.qInicial=[0;pi/2;0];
c.qmin(1)=-pi;c.qmax(1)=pi;c.qPulsoMin=-.1;c.qPulsoMax=.1;
scara=planejar_manipuladores_6gl(c);
assert(isempty(scara.indices_invalidos) && max(scara.erro_posicao)<1e-8 && ...
    max(scara.erro_orientacao_rad)<1e-7 && all(scara.q(2,:)<0),...
    'SCARA rejeitou o cotovelo que permite executar a pose completa.');

conferirExemploRRRDimensionado();
conferirContinuidadeRRR();
conferirOrientacaoNaFronteiraEuler();
conferirDiscretizacaoComExcentricidade();
conferirCascaEsfericaWorkspace();
conferirReferenciaERamosRRR();
conferirFinalPPP();
conferirComprimentosRRR();
conferirPoseCompletaRRR();
conferirEloCurtoCaminhoAfastado();
conferirDobradoNoOmbro();
tipos={'Cartesiano PPP','Cilindrico RPP','Esferico RRP','SCARA RRP','Antropomorfico RRR'};
conferirSuperficiesArquiteturasPulso(tipos);
for i=1:numel(tipos)
    cfg=configuracaoTestePulso(tipos{i});
    if ~strcmp(tipos{i},'Antropomorfico RRR')
        ref=referencias_bancada(tipos{i});cfg.l=ref.l;cfg.qInicial=ref.qInicial;
        cfg.qmin=ref.qmin;cfg.qmax=ref.qmax;
        cfg.lPulso=ref.lPulso;cfg.lEfetuador=ref.lEfetuador;
    end
    if ismember(tipos{i},{'Cilindrico RPP','Esferico RRP','Antropomorfico RRR'})
        nEsperado=6;
        % Orientacao nao nula audita a IK do pulso de tres eixos; testar
        % apenas Euler zero esconderia erros na sequencia do pulso.
        cfg.eulerFinal=[.05;-.04;.08];
        if ~strcmp(tipos{i},'Antropomorfico RRR')
            % Mesmo padrao da janela: ferramenta para baixo, longe de q5=0
            % (singularidade do pulso X-Y-X, secao 6.1 do relatorio).
            cfg.eulerInicial=[0;pi/2;0];cfg.eulerFinal=[.05;pi/2-.04;.08];
        end
    else
        nEsperado=4;
        % PPP e SCARA possuem pulso axial Z: a referencia compativel e
        % uma rotacao apenas em yaw.
        cfg.eulerFinal=[0;0;.12];
    end
    if strcmp(tipos{i},'Antropomorfico RRR')
        % Confere tambem o deslocamento terminal alem de e1/e2/e3.
        cfg.eTCP=[.012;-.006;.008];
        % O mesmo caminho com offset exige mais resolucao perto do pulso
        % quase singular; 100 intervalos acionam o diagnostico de 45 graus.
        cfg.intervalos=200;
    end
    out=planejar_manipuladores_6gl(cfg);
    if ~isempty(out.indices_descontinuos)
        kSalto=out.indices_descontinuos(1);
        error('Passo articular excessivo para %s: %.3f graus na amostra %d. Refine intervalos e confira limites/ramos; nao afrouxe a tolerancia.',...
            tipos{i},out.passo_angular_proposto(kSalto)*180/pi,kSalto);
    end
    assert(isempty(out.indices_invalidos),'Padrao de bancada foi rejeitado para %s.',tipos{i});
    assert(all(all(out.q(1:3,:)>=cfg.qmin-1e-9 & out.q(1:3,:)<=cfg.qmax+1e-9)),...
        'Padrao de bancada ultrapassou um limite articular.');
    if ~strcmp(tipos{i},'Antropomorfico RRR')
        comOffset=cfg;comOffset.eTCP=[.012;-.006;.008];comOffset.intervalos=200;
        deslocado=planejar_manipuladores_6gl(comOffset);
        assert(isempty(deslocado.indices_invalidos) && max(deslocado.erro_posicao)<3e-4 && ...
            max(deslocado.erro_orientacao_rad)<5e-3,...
            'Padrao de bancada com deslocamento TCP foi rejeitado para %s.',tipos{i});
    end
    conferirAngularesDosElos(out);
    assert(size(out.q,1)==nEsperado,'Numero de juntas incorreto para %s.',tipos{i});
    assert(numel(out.t)==cfg.intervalos+1,'N intervalos devem gerar N+1 amostras.');
    assert(all(isfinite(out.q(:))) && all(isfinite(out.P_TCP(:))),'Resultado nao finito para %s.',tipos{i});
    assert(max(out.erro_posicao)<3e-4,'Erro de posicao alto para %s.',tipos{i});
    assert(max(out.erro_orientacao_rad)<5e-3,'Erro de orientacao alto para %s.',tipos{i});
    assert(all(abs(out.pF(3,:))<1e-10),'Caminho saiu do plano {F}.');
    assert(isequal(size(out.Pontos),[3 7 numel(out.t)]),'Pontos geometricos do pulso incompletos para %s.',tipos{i});
    dPulso=sqrt(sum((out.Pontos(:,6,:)-out.Pontos(:,5,:)).^2,1));
    dEfetuador=sqrt(sum((out.Pontos(:,7,:)-out.Pontos(:,6,:)).^2,1));
    assert(max(abs(dPulso(:)-cfg.lPulso))<1e-8,'Comprimento l_p incorreto para %s.',tipos{i});
    comprimentoTerminal=norm([cfg.lEfetuador;0;0]+cfg.eTCP(:));
    assert(max(abs(dEfetuador(:)-comprimentoTerminal))<1e-8,'Comprimento l_e/eTCP incorreto para %s.',tipos{i});
    assert(max(abs(out.q(4:end,end)-out.q(4:end,1)))>1e-5,...
        'O pulso nao respondeu a orientacao solicitada para %s.',tipos{i});
    cfg.caminho='curva_interpolada';
    cfg.pontosF=[cfg.piF,.5*(cfg.piF+cfg.pfF),cfg.pfF];
    curva=planejar_manipuladores_6gl(cfg);
    assert(isempty(curva.indices_invalidos) && max(curva.erro_posicao)<3e-4 && ...
        max(curva.erro_orientacao_rad)<5e-3,'Spline com pulso falhou para %s.',tipos{i});
    % Figuras pequenas em torno de uma pose ja validada do mesmo robo.
    inicio=cfg.piF;fim=cfg.pfF;
    figuras={'polilinha_com_paradas','elipse','triangulo','quadrado','hexagono'};
    for jFigura=1:numel(figuras)
        cfg.caminho=figuras{jFigura};cfg.piF=inicio;cfg.pfF=fim;
        if ~strcmp(cfg.caminho,'polilinha_com_paradas')
            cfg.cF=inicio-[.01;0;0];cfg.pfF=cfg.cF+[0;.006;0];
        end
        figura=planejar_manipuladores_6gl(cfg);
        assert(isempty(figura.indices_invalidos) && max(figura.erro_posicao)<3e-4 && ...
            max(figura.erro_orientacao_rad)<5e-3,'Figura %s com pulso falhou para %s.',cfg.caminho,cfg.tipo);
    end
    fprintf('[OK] %s: %d GL, %d amostras, erro pos. max %.3g m, orient. max %.3g rad.\n',tipos{i},nEsperado,numel(out.t),max(out.erro_posicao),max(out.erro_orientacao_rad));
end
fprintf('Verificacao concluida: os cinco manipuladores com pulso e suas geometrias l_p/l_e passaram.\n');
end

function c=configuracaoTestePulso(tipo)
c=struct('tipo',tipo,'plano',struct('origem',[0;0;.30],'normal',[0;1;0],'x',[1;0;0]),...
    'mundo',struct('origemBase',[0;0;0],'eulerBaseZYX',[0;0;0],'min',[-1;-1;-.6],'max',[1;1;1.4]),...
    'piF',[.35;-.05;0],'pfF',[.15;.20;0],'cF',[.15;-.05;0],'pontosF',[],...
    'caminho','reta','perfil','quinta','tempo',5,'intervalos',100,'eTCP',[0;0;0],...
    'lPulso',.06,'lEfetuador',.08,...
    'eulerInicial',[0;0;0],'eulerFinal',[0;0;0],'limiarSingular',1e-5,...
    'e1',[0;0;0],'e2',[0;0;0],'e3',[0;0;0]);
switch tipo
    case 'Cartesiano PPP',c.l=[0;0;0];c.qInicial=[0;0;0];c.qmin=[-1;-1;-1];c.qmax=[1;1;1];c.qPulso0=0;c.qPulsoMin=-pi;c.qPulsoMax=pi;
    case 'Cilindrico RPP',c.l=[.30;0;0];c.qInicial=[0;0;.35];c.qmin=[-pi;-.5;.001];c.qmax=[pi;.8;1];c.qPulso0=zeros(3,1);c.qPulsoMin=-pi*ones(3,1);c.qPulsoMax=pi*ones(3,1);
    case 'Esferico RRP'
        % Mesma configuracao inicial mostrada na interface: ela deixa
        % margem para o recuo l_p+l_e e para a orientacao do pulso.
        c.l=[.30;.35;0];c.qInicial=[0;0;.15];
        c.qmin=[-pi;-pi;-.34];c.qmax=[pi;pi;1.2];
        c.qPulso0=zeros(3,1);c.qPulsoMin=-pi*ones(3,1);c.qPulsoMax=pi*ones(3,1);
        c.lPulso=.07;c.lEfetuador=.10;
    case 'SCARA RRP',c.l=[.30;.45;.35];c.qInicial=[0;0;0];c.qmin=[-pi;-pi;-.2];c.qmax=[pi;pi;.8];c.qPulso0=0;c.qPulsoMin=-pi;c.qPulsoMax=pi;c.lPulso=.02;c.lEfetuador=.02;
    otherwise,c.l=[.30;.45;.35];c.qInicial=[0;-1.012647;2.258702];c.qmin=-pi*ones(3,1);c.qmax=pi*ones(3,1);c.qPulso0=zeros(3,1);c.qPulsoMin=-pi*ones(3,1);c.qPulsoMax=pi*ones(3,1);
end
end

function conferirContinuidadeRRR()
% Regressao do padrao didatico anterior; a referencia dimensional atual
% e conferida separadamente em conferirReferenciaERamosRRR.
cfg=configuracaoTestePulso('Antropomorfico RRR');cfg.intervalos=100;
cfg.lPulso=.06;cfg.lEfetuador=.08;cfg.eulerFinal=[.05;-.04;.08];
out=planejar_manipuladores_6gl(cfg);
assert(isempty(out.indices_invalidos),'O padrao RRR da interface deve ser viavel.');
assert(max(out.erro_posicao)<3e-4 && max(out.erro_orientacao_rad)<5e-3,...
    'O padrao RRR nao rastreou a pose.');
assert(max(max(abs(diff(out.q,1,2))))<.35,'Salto articular no padrao RRR.');
% Mesmas amostras normalizadas: mudar T nao muda caminho ou ramo de IK.
cfg.tempo=10;lento=planejar_manipuladores_6gl(cfg);
assert(isempty(lento.indices_invalidos),'A duracao de 10 s reprovou o padrao RRR.');
assert(max(abs(lento.q(:)-out.q(:)))<1e-8,'Alterar duracao mudou o percurso articular.');
assert(max(abs(lento.dq(:)-out.dq(:)/2))<1e-8,'Duplicar T nao dividiu dq por dois.');
assert(max(abs(lento.ddq(:)-out.ddq(:)/4))<1e-8,'Duplicar T nao dividiu ddq por quatro.');
assert(max(abs(lento.P_desejada(:)-out.P_desejada(:)))<1e-10,...
    'Alterar duracao mudou o caminho cartesiano.');

% A extensao antiga realmente entra no vazio interno; nao aprovar nem
% tentar animar uma IK inexistente. Mantem a pose anterior nas falhas.
cfg.lPulso=.08;cfg.lEfetuador=.12;
falha=planejar_manipuladores_6gl(cfg);
assert(~isempty(falha.indices_invalidos),'O antigo padrao inviavel foi aprovado.');
for k=falha.indices_invalidos
    if k>1
        assert(norm(falha.q(:,k)-falha.q(:,k-1))<1e-12,...
            'Uma amostra inviavel trocou a configuracao fisica.');
    end
end
% Cruzamento de atan2 com curso suficiente: nao normalizar a base de
% +pi para -pi, pois isso cria uma volta completa em q/dq/animacao.
cfg=configuracaoTestePulso('Antropomorfico RRR');cfg.intervalos=100;
cfg.plano.normal=[0;0;1];cfg.plano.x=[1;0;0];
cfg.piF=[-.30;.02;0];cfg.pfF=[-.30;-.02;0];
cfg.qInicial=[pi-.05;-.8;2];cfg.qmin=-2*pi*ones(3,1);cfg.qmax=2*pi*ones(3,1);
cfg.qPulsoMin=-2*pi*ones(3,1);cfg.qPulsoMax=2*pi*ones(3,1);
cruzamento=planejar_manipuladores_6gl(cfg);
assert(isempty(cruzamento.indices_invalidos),'Cruzamento continuo de quadrante foi rejeitado.');
assert(max(max(abs(diff(cruzamento.q,1,2))))<.05,'Salto no corte de atan2.');
% Singularidades XYX em b=0 e b=pi com centro fixo e orientacao variavel.
cfg=configuracaoTestePulso('Antropomorfico RRR');cfg.intervalos=100;
cfg.plano.normal=[0;0;1];cfg.plano.x=[1;0;0];
cfg.piF=[.4;0;0];cfg.pfF=cfg.piF;cfg.lPulso=0;cfg.lEfetuador=0;
a3=acos((.4^2-.45^2-.35^2)/(2*.45*.35));
a2=-atan2(.35*sin(a3),.45+.35*cos(a3));beta=a2+a3;
cfg.qInicial=[0;a2;a3];cfg.qPulsoMin=[-pi;-2*pi;-pi];cfg.qPulsoMax=[pi;2*pi;pi];
for centro=[0 pi]
    cfg.qPulso0=[0;centro-.1;0];
    cfg.eulerInicial=[0;beta+centro-.1;0];cfg.eulerFinal=[0;beta+centro+.1;0];
    singular=planejar_manipuladores_6gl(cfg);
    assert(isempty(singular.indices_invalidos) && ~isempty(singular.indices_singulares),...
        'Passagem XYX singular deve ser sinalizada, sem perder a pose.');
    assert(max(max(abs(diff(singular.q,1,2))))<.02,'Troca de ramo no pulso XYX singular.');
    assert(max(singular.erro_orientacao_rad)<1e-5,'Erro de orientacao no pulso XYX singular.');
end
% Um curso limitado nao pode ser burlado por unwrap fora dos limites.
cfg=configuracaoTestePulso('Antropomorfico RRR');cfg.qmin(1)=2.5;cfg.qmax(1)=pi;
cfg.qInicial=[pi-.05;-.8;2];cfg.plano.normal=[0;0;1];cfg.plano.x=[1;0;0];
cfg.piF=[-.30;.02;0];cfg.pfF=[-.30;-.02;0];
limitado=planejar_manipuladores_6gl(cfg);
assert(~isempty(limitado.indices_invalidos),'Curso insuficiente deveria reprovar o cruzamento.');
assert(all(all(limitado.q(1:3,:)>=cfg.qmin-1e-10 & limitado.q(1:3,:)<=cfg.qmax+1e-10)),...
    'Continuidade burlou um limite fisico.');
cfg=configuracaoTestePulso('Antropomorfico RRR');cfg.maxPassoAngular=1e-6;
salto=planejar_manipuladores_6gl(cfg);
assert(~isempty(salto.indices_descontinuos),'Detector de saltos nao foi exercitado.');
fprintf('[OK] RRR: padrao da interface, inviabilidade antiga, quadrantes, XYX singular e limites.\n');
end

function conferirOrientacaoNaFronteiraEuler()
cfg=configuracaoTestePulso('Cartesiano PPP');cfg.eulerInicial=[0;0;179*pi/180];
cfg.eulerFinal=[0;0;-179*pi/180];cfg.qPulso0=179*pi/180;
cfg.qPulsoMin=170*pi/180;cfg.qPulsoMax=190*pi/180;
out=planejar_manipuladores_6gl(cfg);
assert(isempty(out.indices_invalidos),'Menor rotacao ao cruzar +/-pi foi rejeitada.');
assert(abs(out.q(4,end)-out.q(4,1)-2*pi/180)<1e-6,...
    'Interpolacao Euler gerou uma volta artificial de quase 360 graus.');
assert(max(out.erro_orientacao_rad)<1e-5,'Orientacao axial nao foi reproduzida.');
cfg.eulerInicial=[0;0;0];cfg.eulerFinal=[0;0;pi];cfg.qPulso0=0;
cfg.qPulsoMin=0;cfg.qPulsoMax=2*pi;
meiaVolta=planejar_manipuladores_6gl(cfg);
assert(isempty(meiaVolta.indices_invalidos) && max(meiaVolta.erro_orientacao_rad)<1e-5,...
    'Interpolacao de exatamente 180 graus falhou.');
assert(all(isfinite(meiaVolta.R_desejada(:))),'Rotacao de 180 graus gerou dados invalidos.');
fprintf('[OK] Orientacao: +179 a -179 graus percorre dois graus respeitando os limites.\n');
end

function conferirAngularesDosElos(out)
assert(isequal(size(out.omega_braco),[3 4 numel(out.t)]) && ...
    isequal(size(out.alpha_braco),[3 4 numel(out.t)]),'Dados angulares dos elos incompletos.');
for k=unique(round(linspace(1,numel(out.t),5)))
    q=out.q(1:3,k);dq=out.dq(1:3,k);ddq=out.ddq(1:3,k);h=1e-4;
    R=rotacoesBracoTeste(out.cfg.tipo,q);
    Rp=rotacoesBracoTeste(out.cfg.tipo,q+h*dq+.5*h^2*ddq);
    Rm=rotacoesBracoTeste(out.cfg.tipo,q-h*dq+.5*h^2*ddq);
    for j=1:4
        dR=(Rp(:,:,j)-Rm(:,:,j))/(2*h);
        ddR=(Rp(:,:,j)-2*R(:,:,j)+Rm(:,:,j))/h^2;
        W=dR*R(:,:,j)';A=ddR*R(:,:,j)'+dR*dR';
        w=[W(3,2)-W(2,3);W(1,3)-W(3,1);W(2,1)-W(1,2)]/2;
        a=[A(3,2)-A(2,3);A(1,3)-A(3,1);A(2,1)-A(1,2)]/2;
        assert(norm(w-out.omega_braco(:,j,k))<1e-5,...
            'Velocidade angular do elo inconsistente com sua FK.');
        assert(norm(a-out.alpha_braco(:,j,k))<1e-4,...
            'Aceleracao angular do elo inconsistente com sua FK.');
    end
end
end

function R=rotacoesBracoTeste(tipo,q)
% Referencia independente por composicao de rotacoes; compara derivadas
% das matrizes com os campos angulares que alimentam os graficos.
R=repmat(eye(3),1,1,4);
Rz=@(a)[cos(a) -sin(a) 0;sin(a) cos(a) 0;0 0 1];
Ry=@(a)[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];
switch char(tipo)
    case 'Cartesiano PPP'
        return
    case 'Cilindrico RPP'
        R(:,:,2)=Rz(q(1));R(:,:,3)=R(:,:,2);R(:,:,4)=R(:,:,2);
    case 'SCARA RRP'
        R(:,:,2)=Rz(q(1));R(:,:,3)=Rz(q(1))*Rz(q(2));R(:,:,4)=R(:,:,3);
    case 'Esferico RRP'
        R(:,:,2)=Rz(q(1));R(:,:,3)=Rz(q(1))*Ry(q(2));R(:,:,4)=R(:,:,3);
    otherwise
        R(:,:,2)=Rz(q(1));R(:,:,3)=Rz(q(1))*Ry(q(2));R(:,:,4)=R(:,:,3)*Ry(q(3));
end
end

function conferirDiscretizacaoComExcentricidade()
% Regressao do caso informado pelo MATLAB R2026b: nao confundir a pose
% mantida pela protecao de continuidade com erro de algebra da IK.
cfg=configuracaoTestePulso('Antropomorfico RRR');cfg.eTCP=[.012;-.006;.008];
cfg.eulerFinal=[.05;-.04;.08];cfg.intervalos=100;
grosseiro=planejar_manipuladores_6gl(cfg);
assert(~isempty(grosseiro.indices_descontinuos),...
    'O caso subamostrado com excentricidade deveria acionar a protecao.');
k=grosseiro.indices_descontinuos(1);
assert(grosseiro.passo_angular_proposto(k)>grosseiro.cfg.maxPassoAngular && ...
    norm(grosseiro.q(:,k)-grosseiro.q(:,k-1))<1e-12,...
    'A protecao nao reteve a pose apos o salto proposto.');
cfg.intervalos=200;refinado=planejar_manipuladores_6gl(cfg);
assert(isempty(refinado.indices_invalidos) && isempty(refinado.indices_descontinuos),...
    'Refinamento do mesmo caminho nao resolveu a continuidade.');
assert(max(refinado.erro_posicao)<3e-4 && max(refinado.erro_orientacao_rad)<5e-3,...
    'O caso refinado com excentricidade nao respeitou a pose desejada.');
assert(refinado.cfg.maxPassoAngular==grosseiro.cfg.maxPassoAngular && ...
    isequal(refinado.cfg.qMinTotal,grosseiro.cfg.qMinTotal) && ...
    isequal(refinado.cfg.qMaxTotal,grosseiro.cfg.qMaxTotal),...
    'Refinamento nao pode afrouxar limites nem protecao.');
assert(norm(refinado.P_desejada(:,1)-grosseiro.P_desejada(:,1))<1e-12 && ...
    norm(refinado.P_desejada(:,end)-grosseiro.P_desejada(:,end))<1e-12,...
    'Refinamento mudou os extremos do caminho.');
mesmosPontos=refinado.P_desejada(:,1:2:end)-grosseiro.P_desejada;
mesmasRotacoes=refinado.R_desejada(:,:,1:2:end)-grosseiro.R_desejada;
assert(max(abs(mesmosPontos(:)))<1e-12 && max(abs(mesmasRotacoes(:)))<1e-12,...
    'Refinamento alterou a pose pedida nas amostras coincidentes.');
assert(max(refinado.passo_angular_proposto)<refinado.cfg.maxPassoAngular,...
    'Caso refinado ainda tem passos excessivos.');
fprintf('[OK] Excentricidade RRR: protecao em 100 intervalos; mesma tarefa valida em 200.\n');
end

function conferirCascaEsfericaWorkspace()
cfg=configuracaoTestePulso('Antropomorfico RRR');
casca=GeometriaWorkspace.envoltoria_esferica_rrr(cfg,eye(3));
assert(casca.valida && abs(casca.raioExterno-.94)<1e-12 && ...
    abs(casca.raioInterno-.04)<1e-12,'Casca nominal nao inclui a extensao do TCP.');
assert(norm(casca.centro-[0;0;.30])<1e-12,'Centro da casca incorreto.');
% Confere contra FK nominal, inclusive pontos das duas fronteiras.
Q=GeometriaWorkspace.amostrar_juntas_workspace(cfg.qmin,cfg.qmax,128);
for k=1:size(Q,2)
    q=Q(:,k);R=rotacoesBracoTeste(cfg.tipo,q);
    p=[0;0;cfg.l(1)]+R(:,:,3)*[cfg.l(2);0;0]+...
        R(:,:,4)*[cfg.l(3)+cfg.lPulso+cfg.lEfetuador;0;0];
    raio=norm(p-casca.centro);
    assert(raio>=casca.raioInterno-1e-10 && raio<=casca.raioExterno+1e-10,...
        'Casca nao contem um ponto FK do corte nominal.');
end
parcial=cfg;parcial.qmax(2)=0;
cascaParcial=GeometriaWorkspace.envoltoria_esferica_rrr(parcial,eye(3));
assert(~cascaParcial.valida,...
    'Limites parciais nao permitem afirmar uma casca completa.');
comOffset=cfg;comOffset.e2=[0;.01;0];
cascaOffset=GeometriaWorkspace.envoltoria_esferica_rrr(comOffset,eye(3));
assert(~cascaOffset.valida,...
    'Offset local nao nominal deveria impedir casca exata.');
comOffset=cfg;comOffset.eTCP=[0;.01;0];
cascaOffset=GeometriaWorkspace.envoltoria_esferica_rrr(comOffset,eye(3));
assert(~cascaOffset.valida,...
    'Componente lateral nao deve ser escondida por uma esfera.');
cfg.mundo.origemBase=[.2;-.3;.1];cfg.mundo.eulerBaseZYX=[0;pi/2;0];
movida=GeometriaWorkspace.envoltoria_esferica_rrr(cfg,eye(3));
assert(norm(movida.centro-[.5;-.3;.1])<1e-12,'Casca nao respeitou a celula W.');
fprintf('[OK] Workspace RRR: casca analitica, vazio interno, FK e rejeicao de casos nao esfericos.\n');
end

function conferirReferenciaERamosRRR()
ref=referencias_bancada('Antropomorfico RRR');cfg=configuracaoTestePulso('Antropomorfico RRR');
cfg.l=ref.comprimentos;cfg.qInicial=ref.semente;cfg.eulerFinal=[.05;-.04;.08];cfg.tempo=10;
base=planejar_manipuladores_6gl(cfg);
assert(isempty(base.indices_invalidos) && max(base.erro_posicao)<3e-4,...
    'Nova escala dimensional RRR nao reproduziu o caminho padrao.');
assert(max(base.erro_orientacao_rad)<5e-3,'Nova escala RRR perdeu orientacao.');
assert(norm(ref.comprimentos-[.1625;.425;.3922])<1e-12 && contains(ref.fonte,'UniversalRobots'),...
    'Referencia dimensional perdeu valores ou rastreabilidade.');
assert(norm(ref.comprimentos-[ref.dhD(1);abs(ref.dhA(2));abs(ref.dhA(3))])<1e-12,...
    'A escala didatica nao corresponde aos parametros DH de referencia.');
% Tarefa curta com quatro ramos viaveis; nao se exige que todo ramo
% reproduza qualquer caminho longo com quaisquer limites de pulso.
cfg.pfF=[.34;-.04;0];cfg.eulerFinal=[.005;-.004;.008];cfg.intervalos=100;
ombros={'direito','esquerdo'};cotovelos={'acima','abaixo'};poses=zeros(3,4);i=0;
for o=1:2
    for c=1:2
        cfg.ombro=ombros{o};cfg.cotovelo=cotovelos{c};out=planejar_manipuladores_6gl(cfg);i=i+1;
        assert(isempty(out.indices_invalidos),'Um dos quatro ramos viaveis foi rejeitado.');
        assert(max(out.erro_posicao)<3e-4 && max(out.erro_orientacao_rad)<5e-3,...
            'Escolher ramo mudou a pose solicitada do TCP.');
        centros=zeros(3,numel(out.t));d=[cfg.lPulso+cfg.lEfetuador;0;0]+cfg.eTCP;
        for k=1:numel(out.t),centros(:,k)=out.P_desejada(:,k)-out.R_desejada(:,:,k)*d;end
        radial=cos(out.q(1,:)).*centros(1,:)+sin(out.q(1,:)).*centros(2,:);
        if o==1,assert(all(radial>=-1e-8),'Ombro direito nao foi preservado.');
        else,assert(all(radial<=1e-8),'Ombro esquerdo nao foi preservado.');end
        if c==1,assert(all(sin(out.q(3,:))>=-1e-8),'Cotovelo acima nao foi preservado.');
        else,assert(all(sin(out.q(3,:))<=1e-8),'Cotovelo abaixo nao foi preservado.');end
        poses(:,i)=out.q(1:3,1);
    end
end
assert(size(unique(round(poses.'*1e5),'rows'),1)==4,'Os seletores nao produziram quatro posturas distintas.');
cfg.ombro='esquerdo';cfg.cotovelo='acima';cfg.qmin(1)=-.5;cfg.qmax(1)=.5;
fora=planejar_manipuladores_6gl(cfg);
assert(~isempty(fora.indices_invalidos) && any(contains(fora.status,'ramo escolhido')),...
    'Ramo bloqueado pelos limites nao pode trocar silenciosamente para outro.');
fprintf('[OK] Referencia RRR e quatro ramos 6 GL: pose preservada, posturas distintas e limites respeitados.\n');
end

function conferirFinalPPP()
% Formula independente: PPP + pulso Z, ferramenta de 15 cm e excentricidade.
cfg=configuracaoTestePulso('Cartesiano PPP');ref=referencias_bancada(cfg.tipo);
cfg.l=ref.l;cfg.qInicial=ref.qInicial;cfg.qmin=ref.qmin;cfg.qmax=ref.qmax;
cfg.lPulso=ref.lPulso;cfg.lEfetuador=ref.lEfetuador;cfg.eulerFinal=[0;0;.12];
cfg.eTCP=[.012;-.006;.008];
cfg.mundo.origemBase=[.10;-.08;.05];cfg.mundo.eulerBaseZYX=[.05;-.08;.15];
out=planejar_manipuladores_6gl(cfg);q=out.q(:,end);yaw=q(4);
Rz=[cos(yaw) -sin(yaw) 0;sin(yaw) cos(yaw) 0;0 0 1];
tcp=q(1:3)+Rz*([cfg.lPulso+cfg.lEfetuador;0;0]+cfg.eTCP);
destino=out.P_desejada(:,end);
assert(isempty(out.indices_invalidos) && norm(tcp-destino)<1e-8,...
    'PPP: centro do pulso confundido com TCP na posicao final.');
assert(norm(out.TW0(1:3,1:3)*tcp+out.TW0(1:3,4)-out.P_TCP_W(:,end))<1e-8,...
    'PPP: posicao final nao respeita o referencial W.');
fprintf('[OK] PPP final: deslocamentos XYZ + pulso Z + ferramenta + eTCP, com base movida.\n');
end

function conferirComprimentosRRR()
ref=referencias_bancada('Antropomorfico RRR');cfg=configuracaoTestePulso('Antropomorfico RRR');
cfg.l=ref.comprimentos;cfg.qInicial=ref.semente;cfg.eulerFinal=[.05;-.04;.08];
cfg.intervalos=200;cfg.ombro='automatico';cfg.cotovelo='automatico';
% Segundo elo alterado: nao se deve exigir os comprimentos do padrao.
for comprimento=[.35 .40 .425]
    cfg.l(2)=comprimento;out=planejar_manipuladores_6gl(cfg);
    assert(isempty(out.indices_invalidos) && max(out.erro_posicao)<3e-4 && ...
        max(out.erro_orientacao_rad)<5e-3,...
        'RRR com segundo elo %.3f m falhou em caminho geometricamente viavel.',comprimento);
end
for comprimento=[.30 .45 .50]
    cfg.l(2)=comprimento;out=planejar_manipuladores_6gl(cfg);d=out.diagnostico_alcance;
    assert(d.aplicavel && ~isempty(d.indices_fora),'Variacao deveria atingir o vazio interno.');
    assert(all(ismember(d.indices_fora,out.indices_invalidos)),...
        'DLS ou tolerancias aprovaram pontos sem alcance geometrico.');
    assert(all(contains(out.status(d.indices_fora),'vazio interno')),...
        'Inalcancabilidade foi confundida com singularidade ou limites.');
end
% O mesmo robo modificado pode seguir outro caminho viavel: a falha nao
% significa dependencia dos comprimentos padrao. Nao altera o alvo original.
originalPi=cfg.piF;originalPf=cfg.pfF;
cfg.piF=[.45;-.05;0];cfg.pfF=[.35;.20;0];
for comprimento=[.20 .30 .35 .40 .425 .45 .50]
    cfg.l(2)=comprimento;alternativa=planejar_manipuladores_6gl(cfg);
    assert(isempty(alternativa.indices_invalidos) && max(alternativa.erro_posicao)<3e-4 && ...
        max(alternativa.erro_orientacao_rad)<5e-3,...
        'RRR modificado nao reproduziu o caminho alternativo viavel.');
end
cfg.piF=originalPi;cfg.pfF=originalPf;
% Fronteira da casca e alcancavel mas singular; nao e ponto fora do alcance.
cfg.l=[.1625;.35;.3922];cfg.lPulso=0;cfg.lEfetuador=0;cfg.qInicial=zeros(3,1);
cfg.plano.origem=[0;0;cfg.l(1)];cfg.piF=[sum(cfg.l(2:3));0;0];cfg.pfF=cfg.piF;
cfg.eulerFinal=zeros(3,1);
fronteira=planejar_manipuladores_6gl(cfg);
assert(isempty(fronteira.diagnostico_alcance.indices_fora) && ...
    ~isempty(fronteira.indices_singulares),'Fronteira singular confundida com ponto inalcancavel.');
% Offsets invalidam a afirmacao de uma casca nominal: usar FK/IK completa.
cfg.e2=[0;.01;0];d=GeometriaWorkspace.diagnosticar_alcance_rrr(cfg,[.4;0;.3]);
assert(~d.aplicavel,'Casca nominal nao pode certificar geometria excentrica.');
fprintf('[OK] RRR: seis variacoes do segundo elo, alcance vs singularidade e offsets.\n');
end

function conferirPoseCompletaRRR()
% O braco mais perto da semente nao admite a orientacao dentro do curso
% do pulso; outro cotovelo admite exatamente a mesma pose cartesiana.
cfg=configuracaoTestePulso('Antropomorfico RRR');cfg.l=[.2;.3;.3];
cfg.qInicial=[0;-.6;1.2];cfg.lPulso=0;cfg.lEfetuador=0;
cfg.plano.origem=[0;0;.2];cfg.piF=[.6*cos(.6);0;0];cfg.pfF=cfg.piF;
cfg.eulerInicial=[0;-.1;0];cfg.eulerFinal=cfg.eulerInicial;
cfg.qPulsoMin=[-.1;.4;-.1];cfg.qPulsoMax=[.1;.6;.1];cfg.qPulso0=[0;.5;0];
cfg.ombro='direito';cfg.cotovelo='automatico';
out=planejar_manipuladores_6gl(cfg);
assert(isempty(out.indices_invalidos) && ~isempty(out.indices_recuperados),...
    'Escolha separada do braco bloqueou uma pose viavel do pulso.');
assert(max(out.erro_posicao)<3e-4 && max(out.erro_orientacao_rad)<1e-5,...
    'Recuperacao completa alterou a pose solicitada.');
assert(all(sin(out.q(3,:))<0),'Recuperacao nao escolheu o cotovelo compativel com o pulso.');
assert(max(max(abs(diff(out.q,1,2))))<1e-6,'Pose constante nao deve provocar troca de ramo.');
cfg.cotovelo='acima';restrito=planejar_manipuladores_6gl(cfg);
assert(~isempty(restrito.indices_invalidos),'Recuperacao ignorou a escolha explicita de cotovelo.');
fprintf('[OK] RRR: pose completa, limites do pulso, ramo explicito e continuidade preservados.\n');
end

function conferirEloCurtoCaminhoAfastado()
% Caso real: l2=20 cm, caminho do atalho e orientacao padrao nao nula.
cfg=configuracaoTestePulso('Antropomorfico RRR');ref=referencias_bancada('Antropomorfico RRR');
cfg.l=[.1625;.20;.3922];cfg.qInicial=ref.semente;
cfg.piF=[.45;-.05;0];cfg.pfF=[.35;.20;0];cfg.eulerFinal=[.05;-.04;.08];
cfg.ombro='automatico';cfg.cotovelo='automatico';cfg.tempo=10;cfg.intervalos=100;
grosseiro=planejar_manipuladores_6gl(cfg);
assert(isempty(grosseiro.diagnostico_alcance.indices_fora),...
    'O caso relatado nao deve ser confundido com falta de alcance.');
assert(~isempty(grosseiro.indices_descontinuos),'Amostragem grosseira deveria exigir refinamento.');
assert(grosseiro.indices_descontinuos(1)<numel(grosseiro.t),...
    'Primeira falha foi confundida com aviso acumulado no fim.');
for k=grosseiro.indices_descontinuos
    assert(norm(grosseiro.q(:,k)-grosseiro.q(:,k-1))<1e-12,...
        'Amostra grosseira nao pode animar o salto rejeitado.');
end
cfg.intervalos=200;refinado=planejar_manipuladores_6gl(cfg);
assert(isempty(refinado.indices_invalidos) && max(refinado.erro_posicao)<3e-4 && ...
    max(refinado.erro_orientacao_rad)<5e-3,'Refinar o caso de 20 cm perdeu a pose.');
assert(max(max(abs(diff(refinado.q,1,2))))<pi/4,...
    'Refinamento deve respeitar a protecao angular existente.');
fprintf('[OK] RRR l2=20 cm: 100 intervalos rejeitados; 200 preservam pose e continuidade.\n');
end

function conferirDobradoNoOmbro()
% Singularidade geometrica com coordenada livre: a FK nao pode determinar q2.
cfg=configuracaoTestePulso('Antropomorfico RRR');cfg.l=[.2;.3;.3];
cfg.qInicial=[.7;.4;pi];cfg.lPulso=0;cfg.lEfetuador=0;
cfg.plano.origem=[0;0;.2];cfg.piF=zeros(3,1);cfg.pfF=cfg.piF;
cfg.eulerInicial=[pi;-.4;.7+pi];cfg.eulerFinal=cfg.eulerInicial;
cfg.ombro='direito';cfg.cotovelo='acima';
out=planejar_manipuladores_6gl(cfg);
assert(isempty(out.indices_invalidos) && ~isempty(out.indices_singulares),...
    'Braco dobrado no ombro deve ser alcancavel, singular e diagnosticado.');
assert(max(abs(out.q(1,:)-cfg.qInicial(1)))<1e-8 && ...
    max(abs(out.q(2,:)-cfg.qInicial(2)))<1e-8,...
    'Coordenadas livres do braco singular foram substituidas arbitrariamente.');
assert(max(out.erro_posicao)<1e-7 && max(out.erro_orientacao_rad)<1e-7,...
    'Preservar coordenadas livres perdeu a pose valida.');
fprintf('[OK] RRR dobrado no ombro: coordenadas livres preservadas e singularidade sinalizada.\n');
end

function conferirSuperficiesArquiteturasPulso(tipos)
for i=1:numel(tipos)
    c=configuracaoTestePulso(tipos{i});c.caminho='superficie_esfera';c.intervalos=40;
    c.superficie=struct('centro',[.35;0;0],'raios',[.012;.006;.009],...
        'uvInicial',[.2;.5],'uvFinal',[.4;.7]);
    c.eulerInicial=[0;0;0];c.eulerFinal=[0;0;0];c.lPulso=.02;c.lEfetuador=.02;
    o=planejar_manipuladores_6gl(c);
    assert(isempty(o.indices_invalidos) && max(o.erro_posicao)<1e-5,'Arquitetura com pulso nao reproduziu o trecho de superficie.');
    assert(max(abs(vecnorm(o.normal_superficie_W)-1))<1e-9,'Normais da superficie perderam normalizacao em W.');
end
end

function conferirExemploRRRDimensionado()
for l={[.1625;.425;.3922],[.15185;.24355;.2132]}
    c=configuracaoTestePulso('Antropomorfico RRR');c.l=l{1};
    c.ombro='automatico';c.cotovelo='automatico';
    c.lPulso=.06;c.lEfetuador=.08;c.eTCP=zeros(3,1);
    c.eulerInicial=zeros(3,1);c.eulerFinal=[.05;-.04;.08];
    a=sum(c.l(2:3));d=c.lPulso+c.lEfetuador;
    c.plano.origem=[0;0;c.l(1)+.10*a];
    c.plano.normal=[0;1;0];c.plano.x=[1;0;0];
    c.piF=[.60*a+d;-.10*a;0];c.pfF=[.55*a+d;.10*a;0];
    c.cF=(c.piF+c.pfF)/2;c.pontosF=[c.piF c.pfF];
    c.caminho='reta';c.intervalos=200;
    o=planejar_rrr_robusto(c);
    assert(isempty(o.indices_invalidos) && isempty(o.indices_mal_condicionados),...
        'Exemplo RRR dimensionado: falha de alcance ou condicionamento.');
    assert(max(o.erro_posicao)<1e-8 && max(o.erro_orientacao_rad)<1e-8,...
        'Exemplo RRR dimensionado: erro de pose.');
end
end

function conferirDLS()
% Relatorio, secao 6.2: (A'A+mu^2 I)x=A'b, ganho sigma/(sigma^2+mu^2) e
% mu suave entre os limiares. Inclui matriz de posto deficiente.
A=[1 0 0;0 1e-3 0;0 0 0];b=[1;1;1];
[x,mu]=passo_dls(A,b,1e-2,1e-1,0,.05);
assert(abs(mu-.05)<1e-15,'mu deveria ser o maximo com sigma_min=0.');
assert(norm((A'*A+mu^2*eye(3))*x-A'*b)<1e-12,'DLS nao resolve a equacao normal amortecida.');
assert(abs(x(3))<1e-15 && abs(x(2)-1e-3/(1e-6+mu^2))<1e-12,'Ganho por direcao singular incorreto.');
[x,mu]=passo_dls(diag([2 1 .5]),[1;1;1],1e-2,1e-1,0,.05);
assert(mu==0 && norm(x-[.5;1;2])<1e-14,'Longe da singularidade o DLS deve ser a inversa.');
[~,mu]=passo_dls(diag([1 1 .055]),[1;1;1],1e-2,1e-1,0,.05);
assert(abs(mu-.025)<1e-12,'mu deveria seguir 3s^2-2s^3 no meio do intervalo.');
fprintf('[OK] DLS da secao 6.2: posto deficiente, inversa regular e amortecimento suave.\n');
end

function conferirDHnominalEJacobiano()
% Cap. 2: DH deve reproduzir a FK nominal, incluindo orientacao.
% Cap. 3: diferencas finitas sao usadas APENAS como oraculo de teste.
tipos={'Cartesiano PPP','Cilindrico RPP','Esferico RRP','SCARA RRP','Antropomorfico RRR'};
for i=1:numel(tipos)
    c=configuracaoTestePulso(tipos{i});c.eTCP=[.012;-.006;.008];
    if numel(c.qPulso0)==1,c.eulerFinal=[0;0;.12];else,c.eulerFinal=[.05;-.04;.08];end
    o=planejar_manipuladores_6gl(c);
    for k=unique([1 round(numel(o.t)/2) numel(o.t)])
        q=o.q(:,k);T=referenciaDHcomPulso(q,o.cfg);J=zeros(6,numel(q));h=1e-6;
        for j=1:numel(q)
            qp=q;qm=q;qp(j)=qp(j)+h;qm(j)=qm(j)-h;
            Tp=referenciaDHcomPulso(qp,o.cfg);Tm=referenciaDHcomPulso(qm,o.cfg);
            J(1:3,j)=(Tp(1:3,4)-Tm(1:3,4))/(2*h);
            W=((Tp(1:3,1:3)-Tm(1:3,1:3))/(2*h))*T(1:3,1:3).';
            J(4:6,j)=[W(3,2);W(1,3);W(2,1)];
        end
        assert(norm(T-o.T_TCP(:,:,k),'fro')<1e-10,'DH e FK do pulso discordam.');
        assert(norm(J-o.J(:,:,k),'fro')<2e-7,'Jacobiano exato difere da referencia DH perturbada.');
    end
    for k=1:30
        q=[.3*sin(k);-.4*cos(k);.2*sin(2*k)];m=modelo_simbolico_cadeia_aberta(c.tipo,q,c.l);
        Rs=rotacoesBracoTeste(c.tipo,q);R=Rs(:,:,4);
        if strcmp(c.tipo,'Antropomorfico RRR')
            rho=c.l(2)*cos(q(2))+c.l(3)*cos(q(2)+q(3));
            p=[cos(q(1))*rho;sin(q(1))*rho;c.l(1)-c.l(2)*sin(q(2))-c.l(3)*sin(q(2)+q(3))];
        else,p=fk_cadeia_aberta(c.tipo,q,c.l,zeros(3,1));end
        assert(norm(m.TnominalDH-[R p;0 0 0 1],'fro')<1e-12,'Tabela DH nominal incorreta.');
    end
end
% Casos B/C do relatorio (secao 3.7): dr e dv entram na propria tabela D-H.
l=[.3;.45;.35];
for k=1:20
    q=[.3*sin(k);-.4*cos(k);.2*sin(2*k)];
    exc=struct('e1',[.04;0;0],'e2',[0;0;.03*(k>10)],'e3',[0;0;0]);
    m=modelo_simbolico_cadeia_aberta('Antropomorfico RRR',q,l,exc);
    [~,~,T01,T12,T23]=fk_cadeia_aberta('Antropomorfico RRR',q,l,[],exc);
    assert(norm(m.TnominalDH-T01*T12*T23,'fro')<1e-12,'Tabela DH com dr/dv difere da direta.');
end
% Casos B e C nos planejadores: a inversa fechada da secao 3.7 deve fechar
% a pose no arredondamento, sem depender da busca numerica.
for caso=1:2
    c=configuracaoTestePulso('Antropomorfico RRR');c.eulerFinal=[.05;-.04;.08];c.intervalos=200;
    c.plano.origem=[0;.25;.30];c.piF=[.40;-.05;0];c.pfF=[.25;.10;0];
    c.e1=[.05;0;0];if caso==2,c.e2=[0;0;.03];end
    o=planejar_manipuladores_6gl(c);
    assert(isempty(o.indices_invalidos) && max(o.erro_posicao)<1e-12 && max(o.erro_orientacao_rad)<1e-12,...
        'Inversa fechada do caso %s nao fechou a pose com pulso.',char('A'+caso));
    c=rmfield(c,{'eulerInicial','eulerFinal','lPulso','lEfetuador'});
    o=planejar_antropomorfico_plano(c);
    assert(isempty(o.indices_invalidos) && max(o.erro_posicao)<1e-12,...
        'Inversa fechada do caso %s nao fechou a posicao sem pulso.',char('A'+caso));
end
fprintf('[OK] Cinco tabelas DH e Jacobianos geometricos exatos conferidos.\n');
end

function T=referenciaDHcomPulso(q,c)
% Secao 8.4 do relatorio: com pulso X-Y-X ou Z, as linhas do pulso entram
% na propria tabela D-H. Outras sequencias multiplicam as rotacoes.
if any(strcmp(c.sequenciaPulso,{'XYX','Z'}))
    m=modelo_simbolico_cadeia_aberta(c.tipo,q,c.l,c);T=m.TnominalDH;
else
    m=modelo_simbolico_cadeia_aberta(c.tipo,q(1:3),c.l,c);T=m.TnominalDH;
    for j=4:numel(q)
        a=q(j);R=eye(3);
        switch c.sequenciaPulso(j-3)
            case 'X',R=[1 0 0;0 cos(a) -sin(a);0 sin(a) cos(a)];
            case 'Y',R=[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];
            case 'Z',R=[cos(a) -sin(a) 0;sin(a) cos(a) 0;0 0 1];
        end
        T=T*[R zeros(3,1);0 0 0 1];
    end
end
% SCARA do livro: garra vertical fixa G depois do giro em z.
if strcmp(char(c.tipo),'SCARA RRP'),T=T*[Trajetorias.garraSCARA() zeros(3,1);0 0 0 1];end
d=[c.lPulso+c.lEfetuador;0;0]+c.eTCP(:);T=T*[eye(3) d;0 0 0 1];
end

%% Antropomorfico
function verificar_planejamento_rrr_robusto
% VERIFICAR_PLANEJAMENTO_RRR_ROBUSTO Testa a camada usada pelo botao SIMULAR.
c=base();c.ombro='direito';c.cotovelo='acima';
a=planejar_rrr_robusto(c);
assert(isempty(a.indices_invalidos) && a.cfg.intervalos>c.intervalos,...
    'O caso de elo curto deve refinar automaticamente sem relaxar a protecao.');
conferirTarefa(a,c);
assert(all(strcmp({a.planejamento.tentativas.ombro},'direito')) && ...
    all(strcmp({a.planejamento.tentativas.cotovelo},'acima')),...
    'Busca automatica mudou um ramo imposto pelo usuario.');
c.maxIntervalosAutomaticos=100;b=planejar_rrr_robusto(c);
assert(~isempty(b.indices_invalidos) && b.cfg.intervalos==100,...
    'Esgotar o limite da busca nao pode aprovar descontinuidades.');
c=base();c.ombro='automatico';c.cotovelo='automatico';b=planejar_rrr_robusto(c);
assert(isempty(b.indices_invalidos) && numel(b.planejamento.tentativas)>1,...
    'Modo automatico nao explorou ramos da trajetoria completa.');
conferirTarefa(b,c);
assert(min(b.sigmaMinNormalizada)>=min(a.sigmaMinNormalizada)-1e-8,...
    'Busca automatica selecionou margem pior que o ramo viavel conhecido.');
% Excentricidades e escala: mesma tarefa geometrica normalizada.
for escala=[.5 1 2]
    c=base();c.l=[.1625;.4;.3922]*escala;c.lPulso=.06*escala;c.lEfetuador=.08*escala;
    c.e1=[0;.003;0]*escala;c.e2=[0;.01;0]*escala;c.e3=[.004;0;.003]*escala;
    c.eTCP=[.006;-.003;.004]*escala;
    c.plano.origem=c.plano.origem*escala;c.piF=[.45;-.05;0]*escala;c.pfF=[.44;-.04;0]*escala;
    c.eulerFinal=[.005;-.004;.008];c.intervalos=30;c.ombro='direito';c.cotovelo='acima';
    b=planejar_rrr_robusto(c);assert(isempty(b.indices_invalidos),'Busca falhou com offsets e escala %.1f.',escala);
    conferirTarefa(b,c);
    c.caminho='curva_interpolada';c.pontosF=[c.piF,[.445;-.047;0]*escala,c.pfF];
    curva=planejar_rrr_robusto(c);
    assert(isempty(curva.indices_invalidos),'Spline com offsets foi rejeitada na escala %.1f.',escala);
    conferirTarefa(curva,c);
end
% Falta de alcance e independente do ramo e nao se resolve aumentando N.
c=base();c.piF=[.35;-.05;0];c.pfF=[.15;.20;0];b=planejar_rrr_robusto(c);
assert(~isempty(b.diagnostico_alcance.indices_fora) && isscalar(b.planejamento.tentativas),...
    'Busca insistiu em caminho geometricamente fora da casca.');
% Uma singularidade alcancavel nao deve ser rotulada como falta de alcance.
c=base();c.lPulso=0;c.lEfetuador=0;c.qInicial=zeros(3,1);c.intervalos=10;
c.piF=[sum(c.l(2:3));0;0];c.pfF=c.piF;c.plano.origem=[0;0;c.l(1)];
c.eulerFinal=zeros(3,1);c.ombro='direito';c.cotovelo='acima';
b=planejar_rrr_robusto(c);
assert(isempty(b.diagnostico_alcance.indices_fora) && ~isempty(b.indices_mal_condicionados),...
    'Configuracao singular alcancavel nao recebeu alerta de condicionamento.');
fprintf('[OK] Planejamento RRR: refinamento, ramos, offsets, escala, busca limitada e diagnosticos.\n');
end

function conferirTarefa(out,c)
assert(max(out.erro_posicao)<3e-4 && max(out.erro_orientacao_rad)<5e-3,...
    'Planejamento robusto perdeu a pose pedida.');
assert(out.t(end)==c.tempo && isequal(out.cfg.piF,c.piF) && isequal(out.cfg.pfF,c.pfF) && ...
    isequal(out.cfg.eulerInicial,c.eulerInicial) && isequal(out.cfg.eulerFinal,c.eulerFinal),...
    'Busca modificou caminho, orientacao ou duracao.');
assert(max(max(abs(diff(out.q,1,2))))<=pi/4+1e-10,...
    'Planejamento robusto relaxou o passo angular.');
end

function c=base()
c=struct('tipo','Antropomorfico RRR','l',[.1625;.2;.3922],...
    'qInicial',[0;-1.48436847;2.129763],'qmin',-pi*ones(3,1),'qmax',pi*ones(3,1),...
    'e1',zeros(3,1),'e2',zeros(3,1),'e3',zeros(3,1),'eTCP',zeros(3,1),...
    'plano',struct('origem',[0;0;.30],'normal',[0;1;0],'x',[1;0;0]),...
    'mundo',struct('origemBase',zeros(3,1),'eulerBaseZYX',zeros(3,1),'min',[-2;-2;-1],'max',[2;2;2]),...
    'piF',[.45;-.05;0],'pfF',[.35;.20;0],'cF',[.4;.075;0],...
    'caminho','reta','perfil','quinta','tempo',10,'intervalos',100,...
    'lPulso',.06,'lEfetuador',.08,'eulerInicial',zeros(3,1),'eulerFinal',[.05;-.04;.08]);
end

%% Stewart
function verificar_stewart(incluirTesteGrafico)
% VERIFICAR_STEWART - verificacao numerica basica da plataforma 6-UPS.
% Nao abre a interface. Confere geometria, IK, Jacobiano e limites do
% exemplo padrao usado por app_stewart.

% true acrescenta regressao grafica com uma unica janela oculta.
if nargin<1,incluirTesteGrafico=false;end
validateattributes(incluirTesteGrafico,{'logical'},{'scalar'});
[B,P]=geometriaPadrao(.40,.32,deg2rad(20),deg2rad(15));
par=struct('B',B,'P',P,'L0',zeros(6,1));
X=[-.08;-.064;.416;0;0;0];
q=funcoes_stewart('inversa',X,par);
J=funcoes_stewart('jacobiano',X,par);

assert(all(isfinite(q)) && all(q>0),'A IK produziu comprimento de perna invalido.');
assert(isequal(size(J),[6 6]) && all(isfinite(J(:))),'Jacobiano Stewart invalido.');
assert(norm(J(1:3,1:3),'fro')>0,'Jacobiano sem parte linear.');
assert(abs(det(J))>1e-9,'Geometria padrao esta singular na pose inicial.');
[ok,q2,J2]=funcoes_stewart('valido',X,par,.28*ones(6,1),.72*ones(6,1));
assert(ok && norm(q-q2)<1e-12 && norm(J-J2,'fro')<1e-12,...
    'A pose padrao nao respeita os limites ou IK/Jacobiano divergem.');

% A orientacao ZYX deve produzir comprimentos finitos e positivos.
Xrot=[0;0;.464;.08;-.06;.10];
qrot=funcoes_stewart('inversa',Xrot,par);
assert(all(isfinite(qrot)) && all(qrot>0),'Pose orientada gerou perna invalida.');

% Secao 5.3: dl e ddl analiticos devem coincidir com as diferencas
% finitas dos comprimentos ao longo de uma pose suave da ferramenta.
eT=[.01;-.02;.08]; h=1e-4; t0=.7;
Xf=@(t)[.02*sin(t);.03*cos(2*t);.50+.02*t^2;.1*sin(t);.05*t;-.08*cos(t)];
Rf=@(t)funcoes_stewart('rotacao',.1*sin(t),.05*t,-.08*cos(t));
pf=@(t)[.02*sin(t);.03*cos(2*t);.50+.02*t^2];
wf=@(t)veeM((Rf(t+h)-Rf(t-h))/(2*h)*Rf(t).');
qf=@(t)funcoes_stewart('inversa',funcoes_stewart('pose_plataforma',Xf(t),eT),par);
vT=(pf(t0+h)-pf(t0-h))/(2*h); aT=(pf(t0+h)-2*pf(t0)+pf(t0-h))/h^2;
[dl,ddl]=funcoes_stewart('velocidades_pernas',Xf(t0),[vT;wf(t0)],[aT;(wf(t0+h)-wf(t0-h))/(2*h)],par,eT);
assert(max(abs(dl-(qf(t0+h)-qf(t0-h))/(2*h)))<1e-8 && ...
    max(abs(ddl-(qf(t0+h)-2*qf(t0)+qf(t0-h))/h^2))<1e-5,...
    'Velocidades/aceleracoes das pernas (secao 5.3) divergem das diferencas finitas.');

% Plano horizontal padrão: Pi, Pf e C pertencem ao plano z=0 de {F};
% O_F desloca a trajetória para z=0.416 m no referencial da base.
OF=[0;0;.416]; Pi=[-.08;-.064;0]; Pf=[.096;.08;0]; C=[0;.144;0];
assert(abs(Pi(3))<eps && abs(Pf(3))<eps && abs(C(3))<eps,...
    'Os pontos de planejamento não pertencem ao plano padrão.');
for s=linspace(0,1,31)
    p=OF+(1-s)*Pi+s*Pf;
    Xtraj=[p; s*[.08;-.06;.10]];
    [ok,qtraj,Jtraj]=funcoes_stewart('valido',Xtraj,par,.28*ones(6,1),.72*ones(6,1));
    assert(cond(Jtraj)<1e4,'Reta padrao Stewart aproximou-se excessivamente da singularidade.');
    assert(ok && all(isfinite(qtraj)),...
        'A reta padrão possui uma amostra fora dos limites dos atuadores.');
end
conferirCenaRigida(par);
if incluirTesteGrafico,conferirRedesenhoSemRastro();end
conferirTarefaSuperficie(par);
conferirDominioGeometrico(par);
conferirOrientacaoEspecial();
conferirHistoricoPoses();
conferirCorteWorkspace(par);
conferirRecuperacaoIndependente(par);
conferirCatalogoPlanarStewart(par);
fprintf('[OK] Stewart 6-UPS: IK, Jacobiano, limites, plano e trajetória padrão validados.\n');
end

function conferirCorteWorkspace(par)
% Audita o mesmo corte translacional que a janela de espaco de trabalho
% exibe: orientacao fixa e validacao por limites/condicionamento de J.
% Basta haver poses validas; poses fora dos limites nao fazem parte da nuvem.
xs=linspace(-.22,.22,5);ys=linspace(-.22,.22,5);zs=linspace(.35,.72,5);
nValidas=0;
for ix=1:numel(xs)
    for iy=1:numel(ys)
        for iz=1:numel(zs)
            X=[xs(ix);ys(iy);zs(iz);0;0;0];
            [ok,q,J]=funcoes_stewart('valido',X,par,.28*ones(6,1),.72*ones(6,1));
            assert(all(isfinite(q)) && all(isfinite(J(:))),...
                'Workspace Stewart: IK ou Jacobiano invalido em uma pose amostrada.');
            nValidas=nValidas+ok;
        end
    end
end
assert(nValidas>0,'Workspace Stewart: nenhuma pose valida no corte padrao.');
fprintf('[OK] Espaco de trabalho Stewart: corte translacional e projecoes possuem %d poses validas na malha de auditoria.\n',nValidas);
end

function [B,P]=geometriaPadrao(rb,rp,ab,ap)
[B,P]=funcoes_stewart('geometria',rb,rp,ab,ap);
% Confere o pareamento fisico independentemente da lista de permutacao.
assert(max(abs(sqrt(sum(B.^2,1))-rb))<1e-12);
assert(max(abs(sqrt(sum(P.^2,1))-rp))<1e-12);
delta=atan2(sin(atan2(P(2,:),P(1,:))-atan2(B(2,:),B(1,:))),...
    cos(atan2(P(2,:),P(1,:))-atan2(B(2,:),B(1,:))));
assert(all(delta(1:2:6)<0) && all(delta(2:2:6)>0),...
    'As pernas devem alternar o sentido azimutal na geometria padrao.');
assert(max(abs(abs(delta)-(pi/3-ab-ap)))<1e-12,...
    'Cada perna deve girar 60-ab-ap graus em azimute (25 graus no padrao).');
end

function conferirRecuperacaoIndependente(par)
% Recupera a pose a partir das pernas, nunca com a pose alvo como semente.
palpite=[-.077;-.066;.420;.005;-.004;.003];
eTCP=[.012;-.006;.008];
RW=funcoes_stewart('rotacao',.10,-.20,.30);OW=[.20;-.10;.05];
for s=linspace(0,1,151)
    alvo=[-.08+.176*s;-.064+.144*s;.416;.08*s;-.06*s;.10*s];
    R=funcoes_stewart('rotacao',alvo(4),alvo(5),alvo(6));
    plataforma=alvo;plataforma(1:3)=alvo(1:3)-R*eTCP;
    q=funcoes_stewart('inversa',plataforma,par);
    [recuperada,info]=funcoes_stewart('resolver_pose',q,palpite,par,1e-10,.01);
    assert(info.convergiu && info.residuo<=1e-10,'Direta local Stewart nao convergiu.');
    Rdir=funcoes_stewart('rotacao',recuperada(4),recuperada(5),recuperada(6));
    tcpW=RW*(recuperada(1:3)+Rdir*eTCP)+OW;
    assert(norm(tcpW-(RW*alvo(1:3)+OW))<2e-7,...
        'Comparacao Stewart usou centro da plataforma ou referencial errado.');
    assert(norm(Rdir-R,'fro')<2e-6,'Direta recuperou orientacao incorreta.');
    palpite=recuperada;
end
[~,falha]=funcoes_stewart('resolver_pose',-ones(6,1),palpite,par,1e-10,.01,3);
assert(~falha.convergiu && falha.residuo>1e-10,...
    'Passo pequeno ou fim de iteracoes nao podem certificar convergencia.');
fprintf('[OK] Direta Stewart independente: semente anterior, TCP excentrico, base movida e rejeicao sem convergencia.\n');
end

function conferirCatalogoPlanarStewart(par)
catalogo=Trajetorias.catalogo();Pi=[.04;0;0];Pf=[0;.03;0];C=[0;0;0];pontos=[Pi [.02;.025;0] Pf];
RF=[cos(.25) 0 sin(.25);0 1 0;-sin(.25) 0 cos(.25)];OF=[0;0;.416];e=[.01;-.005;.007];
for i=1:numel(catalogo.plano.valores)
    tipo=catalogo.plano.valores{i};palpite=[];
    for s=linspace(0,1,9)
        [p,dp,ddp]=caminho_plano(tipo,Pi,Pf,C,s,pontos);
        assert(abs(p(3))<1e-12 && all(isfinite([p;dp;ddp])),'Percurso planar saiu do plano ou gerou derivadas invalidas.');
        alvo=OF+RF*p;X=[alvo-e;0;0;0];
        [ok,q,~]=funcoes_stewart('valido',X,par,.28*ones(6,1),.72*ones(6,1));
        assert(ok,'Percurso de teste do catalogo fora do alcance da Stewart.');
        if isempty(palpite),palpite=X+[.003;-.002;.002;.003;-.002;.001];end
        [recuperada,info]=funcoes_stewart('resolver_pose',q,palpite,par,1e-10,.01);
        R=funcoes_stewart('rotacao',recuperada(4),recuperada(5),recuperada(6));
        assert(info.convergiu && norm(recuperada(1:3)+R*e-alvo)<1e-7,'Stewart nao recuperou o TCP no percurso do catalogo.');
        palpite=recuperada;
    end
end
fprintf('[OK] Stewart: catalogo planar completo, plano inclinado, TCP excentrico e direta independente.\n');
end

function conferirOrientacaoEspecial()
Ri=funcoes_stewart('rotacao',0,0,179*pi/180);Rf=funcoes_stewart('rotacao',0,0,-179*pi/180);
for s=linspace(0,1,21)
    [R,w,a]=interpolar_orientacao(Ri,Rf,s);
    assert(abs(norm(w)-2*pi/180)<1e-12 && norm(a)==0 && abs(det(R)-1)<1e-12,'SO3 tomou volta longa artificial.');
end
R=interpolar_orientacao(Ri,Rf,1);assert(norm(R-Rf,'fro')<1e-12,'Orientacao final SO3 incorreta.');
[~,w,a]=interpolar_orientacao(zeros(3,1),[0;0;4*pi],.5,'euler_zyx');
assert(abs(w(3)-4*pi)<1e-12 && norm(a)==0,'Voltas Euler explicitas foram apagadas.');
e0=[.2;-.4;.7];ef=[-.1;.5;1.1];u=.4;h=1e-6;
[~,~,a]=interpolar_orientacao(e0,ef,u,'euler_zyx');
[~,wp]=interpolar_orientacao(e0,ef,u+h,'euler_zyx');[~,wm]=interpolar_orientacao(e0,ef,u-h,'euler_zyx');
assert(norm(a-(wp-wm)/(2*h))<1e-8,'Aceleracao angular Euler esqueceu a derivada da matriz E.');
[R,~,~]=interpolar_orientacao(eye(3),funcoes_stewart('rotacao',pi,0,0),1);
assert(norm(R-funcoes_stewart('rotacao',pi,0,0),'fro')<1e-12,'SO3 falhou em meia volta.');
fprintf('[OK] Orientacao: corte +/-pi, meia volta, voltas explicitas e aceleracao angular.\n');
end

function conferirHistoricoPoses()
% Orientacao deve variar tambem nos frames exportados e no recuo do TCP.
X=zeros(6,31);e=[.03;-.02;.01];primeira=eye(3);
for k=1:31
 s=(k-1)/30;X(:,k)=[-.08+.176*s;-.064+.144*s;.416;.08*s;-.06*s;.10*s];
 [p,Tbp,Tbtcp]=funcoes_stewart('pose_plataforma',X(:,k),e);
 R=funcoes_stewart('rotacao',X(4,k),X(5,k),X(6,k));
 assert(norm(Tbp(1:3,1:3)-R,'fro')<1e-12 && norm(Tbtcp(1:3,1:3)-R,'fro')<1e-12,...
  'Historico Stewart congelou orientacao na primeira amostra.');
 assert(norm(p(1:3)+R*e-X(1:3,k))<1e-12 && norm(Tbtcp(1:3,4)-X(1:3,k))<1e-12,...
  'Recuo do TCP ou translacao exportada inconsistente.');
end
assert(norm(Tbp(1:3,1:3)-primeira,'fro')>.01,'Teste nao exercitou orientacoes diferentes.');
% O app deve usar a mesma rotina com uma COLUNA do historico.
fonte=fileread(fullfile(fileparts(mfilename('fullpath')),'app_stewart.m'));
assert(contains(fonte,'funcoes_stewart(''pose_plataforma'',Xtcp(:,k),d.e)') && ...
 ~contains(fonte,'rotZYX(Xtcp(4),Xtcp(5),Xtcp(6))'),...
 'App Stewart nao usa a orientacao da amostra atual.');
fprintf('[OK] Stewart: historico com rotacao variavel, recuo TCP e frames por amostra.\n');
end

function conferirTarefaSuperficie(par)
d=par;d.e=[.01;-.005;.02];d.OF=[0;0;.416];d.R0F=eye(3);
d.PiF=[-.03;-.02;0];d.PfF=[.04;.02;0];d.CF=zeros(3,1);
d.pontosF=[];d.superficie=struct;d.caminho='reta';
d.Xi=[d.OF+d.PiF;0;0;0];d.Xf=[d.OF+d.PfF;.02;-.03;.04];
d.orientacaoFerramenta='superficie';
for tipo=1:2
    if tipo==2
        d.caminho='superficie_elipsoide';
        d.superficie=struct('centro',[0;0;0],'raios',[.05;.04;.03],...
            'uvInicial',[0;.1],'uvFinal',[0;.2]);
    end
    for u=linspace(0,1,11)
        [X,n,~,~,w,a]=funcoes_stewart('pose_caminho',u,d);
        R=funcoes_stewart('rotacao',X(4),X(5),X(6));
        assert(norm(R(:,3)-d.R0F*n)<1e-8,'Eixo Z nao acompanha a normal.');
        [~,t]=caminho_plano(d.caminho,d.PiF,d.PfF,d.CF,u,d.pontosF,d.superficie);
        assert(dot(R(:,1),d.R0F*t)>0 && abs(det(R)-1)<1e-10);
        assert(all(isfinite([w;a])),'Derivadas angulares invalidas.');
        if strcmp(d.caminho,'reta')
            assert(norm(w)<1e-7 && norm(a)<1e-5);
        else
            % Meridiano elipsoidal: inclinacao beta=atan2(c*sin(v),a*cos(v)).
            v=.1+.1*u;aa=.05;cc=.03;den=aa^2*cos(v)^2+cc^2*sin(v)^2;
            betaS=aa*cc*.1/den;
            betaSS=2*aa*cc*(aa^2-cc^2)*sin(v)*cos(v)*.1^2/den^2;
            assert(norm(w-[0;betaS;0])<1e-5 && norm(a-[0;betaSS;0])<1e-4,...
                'Derivadas da orientacao nao coincidem com o meridiano analitico.');
        end
        [Xp,~,~]=funcoes_stewart('pose_plataforma',X,d.e);
        q=funcoes_stewart('inversa',Xp,par);
        [rec,info]=funcoes_stewart('resolver_pose',q,Xp+[.002;-.001;.003;.004;-.003;.002],par);
        assert(info.convergiu && norm(rec(1:3)-Xp(1:3))<1e-5);
        Rrec=funcoes_stewart('rotacao',rec(4),rec(5),rec(6));
        assert(norm(Rrec-R,'fro')<1e-4,'Direta recuperou outro modo de montagem.');
    end
end
% Compatibilidade: modo manual ainda usa Euler inicial/final.
d.orientacaoFerramenta='manual';X=funcoes_stewart('pose_caminho',0,d);
assert(norm(X(4:6)-d.Xi(4:6))<1e-10);
fprintf('[OK] Stewart: normal/tangente, derivadas finitas e direta/inversa com offset.\n');
end

function conferirDominioGeometrico(par)
d=par;d.e=[.01;-.02;.03];d.qmin=.28*ones(6,1);d.qmax=.72*ones(6,1);
R=funcoes_stewart('rotacao',.1,-.08,.2);
[mn,mx]=funcoes_stewart('dominio_workspace',d,R);
% Nao fornece caminho ou pontos: o dominio deve depender so da geometria.
assert(all(mn<mx));
for x=linspace(-.5,.5,7)
    for y=linspace(-.5,.5,7)
        for z=linspace(.1,.8,7)
            centro=[x;y;z];A=centro+R*d.P;
            q=vecnorm(A-d.B).'-d.L0;
            if all(q>=d.qmin & q<=d.qmax) && all(A(3,:)>0)
                tcp=centro+R*d.e;
                assert(all(tcp>=mn-1e-10 & tcp<=mx+1e-10),'Caixa excluiu pose valida.');
            end
        end
    end
end
% Compare o filtro em lote com o fechamento escalar de cada perna.
% A orientacao e o TCP excentrico fazem centro do disco e ponta diferirem.
tcp=GeometriaWorkspace.amostrar_juntas_workspace(mn,mx,257);
for limite=[10 100 1e4]
    d.condmax=limite;classes=funcoes_stewart('classificar_workspace',tcp,R,d);
    for k=1:size(tcp,2)
        centro=tcp(:,k)-R*d.e;
        A=centro+R*d.P;pernas=A-d.B;L=vecnorm(pernas);q=L.'-d.L0;
        esperado=0;
        if all(q>=d.qmin & q<=d.qmax) && min(A(3,:))>0
            J=zeros(6);
            for i=1:6
                u=pernas(:,i)/L(i);
                J(i,:)=[u.' cross(R*d.P(:,i),u).'];
            end
            sv=svd(J);condicao=inf;
            if sv(end)>eps,condicao=sv(1)/sv(end);end
            esperado=1+(condicao>limite/10)+(condicao>limite);
        end
        assert(classes(k)==esperado,'Classificacao incorreta na pose %d.',k);
    end
end
fprintf('[OK] Stewart: dominio do workspace independente da trajetoria.\n');
end

function conferirCenaRigida(par)
d=par;d.rp=norm(par.P(:,1));d.qmin=.28*ones(6,1);d.e=[.01;-.005;.02];
d.RW0=funcoes_stewart('rotacao',.1,-.2,.3);d.OW0=[.2;-.1;.05];
for u=linspace(0,1,31)
    X=[-.08+.10*u;-.064+.05*u;.416;.08*u;-.06*u;.10*u];
    g=funcoes_stewart('cena',X,d);
    assert(max(abs(vecnorm(g.disco-g.centro)-d.rp))<1e-12,...
        'Disco deformado ou fora do centro da pose atual.');
    assert(max(abs(vecnorm(g.A-g.centro)-d.rp))<1e-12,...
        'Ancoragens nao acompanham o mesmo disco.');
    assert(max(abs(vecnorm(g.transicao-g.B)-.55*.28))<1e-12,...
        'Corpo fixo do atuador mudou de comprimento.');
    assert(max(abs(vecnorm(g.transicao-g.B)+vecnorm(g.A-g.transicao)-g.comprimentos))<1e-12,...
        'Haste/cilindro nao formam a perna entre as ancoragens.');
end
fprintf('[OK] Stewart: disco e ancoragens rigidos; corpos fixos e hastes colineares.\n');
end

function conferirRedesenhoSemRastro()
fig=app_stewart(false);limpar=onCleanup(@()JanelasRobotica.fechar_janela_segura(fig));
ax=findall(fig,'Tag','EixoStewart3D');
assert(isscalar(ax) && isequal(findall(fig,'-isa','matlab.ui.control.UIAxes'),ax),...
    'Abrir a Stewart deve preparar apenas o eixo da animacao 3D.');
assert(strcmp(fig.Visible,'off') && isempty(getappdata(fig,'WorkspaceFigura')),...
    'Abertura oculta da Stewart exibiu uma janela ou calculou o workspace.');

atalho=findall(fig,'Tag','IrParaAbaStewart');cb=atalho.ValueChangedFcn;
for i=1:6
    atalho.Value=i;cb(atalho,[]);drawnow;
    entrada=ancestor(findall(fig,'Tag','CursoMinStewart'),'uitabgroup');
    aba=entrada.SelectedTab;canvas=findall(aba,'Tag','CanvasResponsivo');
    assert(isscalar(canvas) && strcmp(canvas.Parent.Scrollable,'on'));
    grade=canvas.Children(1);h=grade.RowHeight;
    fixa=sum([h{cellfun(@isnumeric,h)}])+(numel(h)-1)*grade.RowSpacing+sum(grade.Padding([2 4]));
    assert(canvas.Position(4)>=fixa,'O fim da aba Stewart ultrapassa a area rolavel.');
end
sim=findall(fig,'Tag','SimularStewart');pausa=findall(fig,'Tag','PausarStewart');
% Primeiro clique: apenas workspace, sem disco de trajetoria calculado.
cb=sim.ButtonPushedFcn;cb(sim,[]);drawnow;
ws=getappdata(fig,'WorkspaceFigura');limparWS=onCleanup(@()JanelasRobotica.fechar_janela_segura(ws));
assert(isgraphics(ws) && ~isempty(getappdata(fig,'WorkspaceConfiguracao')));
assert(isempty(findall(ax,'Tag','DiscoMovelStewart')),...
    'Primeiro SIMULAR planejou a trajetoria antes da etapa do workspace.');
conferirLigacoesDosBotoes(fig);
for tentativa=1:2
    if tentativa==2
        tarefas=findall(fig,'Tag','TipoTarefa');tarefas.Value='superficie_elipsoide';
        cb=tarefas.ValueChangedFcn;cb(tarefas,[]);
    end
    cb=sim.ButtonPushedFcn;cb(sim,[]);
    amostra=findall(fig,'Tag','AmostraStewart');reiniciar=findall(fig,'Tag','ReiniciarStewart');
    conferirReproducao(pausa,reiniciar,@()amostra.Value);
    if tentativa==2,assert(isscalar(findall(ax,'Tag','SuperficieTarefa3D')));end
    for nome={'CamisasStewart','HastesStewart'}
        malha=findall(ax,'Tag',nome{1});assert(isscalar(malha) && isequal(size(malha.Vertices),[144 3]));
        assert(all(isfinite(malha.Vertices(:))),'Pernas com vertices indefinidos.');
    end
    assert(isscalar(findall(ax,'Tag','DiscoMovelStewart')),...
        'Simular novamente deixou mais de um disco movel.');
    assert(isscalar(findall(ax,'Tag','DiscoFixoStewart')),...
        'Redesenhar deixou mais de uma base fixa.');
    assert(isequal(getappdata(fig,'WorkspaceFigura'),ws),...
        'Recalculou workspace sem mudanca geometrica.');
    grupo=ancestor(ax,'uitabgroup');
    atuadores=findall(grupo,'Type','uitab','Title','Atuadores');
    grupo.SelectedTab=atuadores;cb=grupo.SelectionChangedFcn;cb(grupo,[]);
    aba=findall(atuadores,'Type','uitab','Title','Comprimentos q');
    eixoQ=getappdata(aba,'EixosResultado');
    assert(isscalar(eixoQ) && numel(findall(eixoQ,'Type','line'))==6,...
        'A consulta deve desenhar os comprimentos dos seis atuadores.');
    assert(isequal(getappdata(aba,'VersaoResultado'),tentativa),...
        'O grafico consultado pertence a uma simulacao anterior.');
    if tentativa==1,eixoAnterior=eixoQ;else,assert(isequal(eixoQ,eixoAnterior));end
    grupo.SelectedTab=ancestor(ax,'uitab');

end
% Uma geometria admissivel na leitura, mas sem fechamento, deve falhar
% de novo na tentativa seguinte; nunca pode liberar a etapa da trajetoria.
minimo=findall(fig,'Tag','CursoMinStewart');maximo=findall(fig,'Tag','CursoMaxStewart');
minimo.Value='[.001 .001 .001 .001 .001 .001]';maximo.Value='[.002 .002 .002 .002 .002 .002]';
for tentativa=1:2
    cb=sim.ButtonPushedFcn;cb(sim,[]);
    assert(isempty(getappdata(fig,'WorkspaceConfiguracao')),...
        'Uma falha de workspace ficou marcada como sucesso.');
end
JanelasRobotica.fechar_janela_segura(fig);
fprintf('[OK] Stewart: simulacoes repetidas preservam um unico disco por plataforma.\n');
end

%% Layout
function verificar_layout_responsivo(incluirTesteGrafico)
% VERIFICAR_LAYOUT_RESPONSIVO Padrao sem criar janelas ou timers.
% true testa uma figura minima e a interface de cadeias abertas, ambas ocultas.
if nargin<1,incluirTesteGrafico=false;end
validateattributes(incluirTesteGrafico,{'logical'},{'scalar'});
verificar_regressoes;
fprintf('[INFO] Contratos de layout conferidos; aparencia dos apps requer inspecao manual.\n');
if ~incluirTesteGrafico,return,end
try
fig=uifigure('Visible','off','Position',JanelasRobotica.posicao_janela_segura([1000 700]));
limpar=onCleanup(@()JanelasRobotica.fechar_janela_segura(fig));
canvas=JanelasRobotica.area_rolavel_responsiva(fig,[900 600]);
g=uigridlayout(canvas,[1 2]);g.ColumnWidth={300,'1x'};
guias=uitabgroup(g);uitab(guias,'Title','Plano');aba=uitab(guias,'Title','Superficies');
setappdata(fig,'SuperficieAtivada',false);
painel=PaineisRobotica.painel_superficie(aba,[.30;0;0],@()setappdata(fig,'SuperficieAtivada',true));uiaxes(g);
painel.selecionar('superficie_toroide');
assert(strcmp(painel.tipo(),'superficie_toroide'),'Tipo antigo nao foi preservado antes de construir a aba.');
guias.SelectedTab=aba;painel.mostrar();
seletor=findall(fig,'Tag','TipoSuperficie');assert(isscalar(seletor),'Seletor de superficie ausente ou duplicado.');
catalogo=Trajetorias.catalogo();assert(isequal(string(seletor.ItemsData(:)),string(catalogo.superficie.valores(:))),'Menu de superficie misturou percursos planares.');
dados=painel.ler();painel.aplicar(dados);painel.mostrar();
assert(strcmp(painel.tipo(),dados.tipo) && isscalar(findall(fig,'Tag','TipoSuperficie')),'Restaurar ou mostrar aba duplicou controles/perdeu tipo.');
assert(~getappdata(fig,'SuperficieAtivada'),'Restaurar parametros ativou tarefa sem escolha do usuario.');
seletor.Value='superficie_esfera';callback=seletor.ValueChangedFcn;callback(seletor,[]);
assert(getappdata(fig,'SuperficieAtivada') && strcmp(painel.tipo(),'superficie_esfera'),...
    'Escolher superficie nao notificou ativacao ou perdeu tipo.');
setappdata(fig,'SuperficieAtivada',false);
botao=findall(fig,'Tag','AtivarSuperficie');assert(isscalar(botao),'Botao para usar superficie atual ausente.');
callback=botao.ButtonPushedFcn;callback(botao,[]);
assert(getappdata(fig,'SuperficieAtivada'),'Usar superficie atual nao notificou ativacao.');
assert(isscalar(findall(fig,'Tag','ClicarSuperficie')),'Botao para clicar INICIO/FIM na superficie ausente.');

abaAssistencia=uitab(guias,'Title','Assistencia');
ajuda=PaineisRobotica.painel_assistencia(abaAssistencia,@(~,~)disp('Proposta nao executada no teste de layout.'),@(~,~)disp('Restauracao nao executada.'));
assert(isempty(findall(fig,'Tag','LimiteVelocidadeAssistencia')),'Assistencia criou controles antes de abrir a aba.');
op=ajuda.ler();op.ativo=false;op.velocidadeMax=[.1 .2];ajuda.aplicar(op);ajuda.mensagem({'Configuracao restaurada antes de abrir.'});
guias.SelectedTab=abaAssistencia;ajuda.mostrar();ajuda.mostrar();
assert(isscalar(findall(fig,'Tag','LimiteVelocidadeAssistencia')),'Assistencia duplicou controles.');
restaurada=ajuda.ler();assert(~restaurada.ativo && isequal(restaurada.velocidadeMax,[.1 .2]),'Assistencia perdeu configuracao restaurada.');
JanelasRobotica.aplicar_tema_escuro(fig);
tamanhos=[480 360;640 480;800 600;1366 768;1920 1080];
for k=1:size(tamanhos,1)
    fig.Position=JanelasRobotica.posicao_janela_segura(tamanhos(k,:));drawnow;
    p=canvas.Position;viewport=canvas.Parent;area=viewport.InnerPosition;
    assert(p(3)>=900 && p(4)>=600,'Canvas comprimiu os controles abaixo do minimo.');
    assert(p(3)>=area(3)-20 && p(4)>=area(4)-20,'Canvas nao acompanha a area disponivel.');
    assert(strcmp(viewport.Scrollable,'on'),'Rolagem indisponivel.');
    assert(~isequal(getappdata(viewport,'LayoutEmAtualizacao'),true),...
        'Protecao de redimensionamento nao foi liberada apos o callback.');
    fprintf('[OK] Layout solicitado %.0fx%.0f; janela real %.0fx%.0f; conteudo %.0fx%.0f.\n',...
        tamanhos(k,1),tamanhos(k,2),fig.Position(3),fig.Position(4),p(3),p(4));
end
JanelasRobotica.fechar_janela_segura(fig);
assert(~isgraphics(fig),'A figura de teste permaneceu aberta.');
JanelasRobotica.fechar_janela_segura(fig);
fprintf('[OK] Figura minima com eixos: fechamento e repeticao seguros.\n');

% Exercita os controles reais da simulacao em varios tamanhos, sem simular.
app=app_cadeias_abertas_com_pulso('Com pulso (4/6 GL)',false);
limparApp=onCleanup(@()JanelasRobotica.fechar_janela_segura(app));
sel=findall(app,'Tag','SeletorReferencial');faixa=findall(app,'Tag','LegendaReferenciais');
assert(isscalar(sel) && isscalar(faixa),'Legenda ou seletor de referenciais ausente.');
assert(strcmp(sel.Value,'apresentar'),'A cena inicial deve mostrar as juntas e o TCP.');
juntas=findall(app,'Tag','MostrarJuntas');plano=findall(app,'Tag','MostrarPlano');
assert(juntas.Value && plano.Value,...
    'A cena deve mostrar as juntas e o suporte da tarefa ao abrir.');
for k=1:size(tamanhos,1)
    app.Position=JanelasRobotica.posicao_janela_segura(tamanhos(k,:));drawnow;
    conteudo=findall(app,'Tag','CanvasResponsivo');conteudo=conteudo(1);
    assert(conteudo.Position(3)>=900 && conteudo.Position(4)>=560);
    assert(strcmp(conteudo.Parent.Scrollable,'on'));
    assert(faixa.Position(4)>=50 && sel.Position(3)>=260,...
        'Faixa da legenda ou seletor comprimidos; usar rolagem em telas pequenas.');
end
modo=findall(app,'Tag','ModoVisualizacao');modo.Value='Foco nos graficos';
cb=modo.ValueChangedFcn;cb(modo,[]);drawnow;
mensagem=findall(app,'Tag','StatusSimulacao');
assert(isequal(mensagem.Parent,faixa.Parent) && mensagem.Layout.Row~=faixa.Layout.Row,...
    'No modo foco, a mensagem nao pode ocupar a faixa da legenda.');
modo.Value='Configuracao e graficos';cb(modo,[]);drawnow;
cores={[1 .30 .30],[.25 .90 .35],[.35 .55 1]};nomes={'→ X vermelho','→ Y verde','→ Z azul'};
for k=1:3
    rotulo=findall(app,'Text',nomes{k});
    assert(isscalar(rotulo) && norm(rotulo.FontColor-cores{k})<1e-12,...
        'O tema sobrescreveu a cor da legenda dos eixos.');
end
% Trajetoria invalida nao impede a etapa geometrica anterior.
inicio=findall(app,'Tag','InicioTrajetoriaCadeia');inicio.Value='[.35, -.050, 0]';
robo=findall(app,'Tag','TipoRobo');robo.Value='Cartesiano PPP';cb=robo.ValueChangedFcn;cb(robo,[]);
orientacao=findall(app,'Tag','OrientacaoFerramenta');
assert(strcmp(orientacao.Value,'contato_indexado') && strcmp(inicio.Value,'[0.23 0.12 0]'),'PPP nao preparou a diagonal ao selecionar o modelo.');
inicio.Value='ainda nao definido';
sim=findall(app,'Tag','SimularCadeia');cb=sim.ButtonPushedFcn;cb(sim,[]);
ws=getappdata(app,'WorkspaceFigura');limparWS=onCleanup(@()JanelasRobotica.fechar_janela_segura(ws));
assert(isgraphics(ws) && ~isempty(getappdata(app,'WorkspaceConfiguracao')),...
    'Workspace dependeu dos pontos de trajetoria.');
% Percurso realizavel pelo pulso axial. A escolha explicita tambem corrige
% a entrada planar invalida usada acima, sem precisar reabrir a janela.
exemplo=findall(app,'Text','Exemplo cartesiano no plano');cb=exemplo.ButtonPushedFcn;cb(exemplo,[]);
cb=sim.ButtonPushedFcn;cb(sim,[]);
tcp=findall(app,'Tag','TcpAnimado');assert(isscalar(tcp),'Simular nao criou o TCP do PPP.');
pausa=findall(app,'Tag','PausarCadeia');inicioAnim=findall(app,'Tag','ReiniciarCadeia');
conferirReproducao(pausa,inicioAnim,@()tcp.UserData);
suporte=findall(app,'Tag','PlanoTarefa3D');assert(isscalar(suporte));
percurso=findall(app,'Tag','ReferencialPercurso');silhuetas=findall(app,'Tag','PosesExtremas');
assert(isscalar(percurso) && isscalar(silhuetas) && isempty(findall(app,'Tag','PedestalBase')),...
    'A cena do PPP deve ter a triade do percurso e as poses extremas, sem disco de coluna.');
assert(size(percurso.XData,2)>=2,'A triade do percurso precisa de mais de um ponto.');
cb=plano.ValueChangedFcn;
for mostrar=[false true]
    plano.Value=mostrar;cb(plano,[]);assert(strcmp(suporte.Visible,'on')==mostrar);
end
% Recursos de explicacao abrem desligados e tem caixas proprias.
setas=findall(app,'Tag','MostrarReferencialPercurso');poses=findall(app,'Tag','MostrarPosesExtremas');
assert(~setas.Value && ~poses.Value && strcmp(percurso.Visible,'off') && strcmp(silhuetas.Visible,'off'),...
    'Triade do percurso e poses extremas devem abrir ocultas.');
for mostrar=[true false]
    setas.Value=mostrar;cb=setas.ValueChangedFcn;cb(setas,[]);assert(strcmp(percurso.Visible,'on')==mostrar);
    poses.Value=mostrar;cb=poses.ValueChangedFcn;cb(poses,[]);assert(strcmp(silhuetas.Visible,'on')==mostrar);
end
menu=findall(app,'Tag','AbaResultadoCadeia');cb=menu.ValueChangedFcn;
for i=2:numel(menu.Items)
    menu.Value=menu.Items{i};cb(menu,[]);
    assert(strcmp(menu.Value,'Selecionar aba...'),'Falha ao abrir uma aba de resultado.');
end
dom=findall(app,'Tag','TipoTarefa');catalogo=Trajetorias.catalogo();cb=dom.ValueChangedFcn;
inicio.Value='ignorado na superficie';
for item=catalogo.superficie.valores
    dom.Value=item{1};cb=dom.ValueChangedFcn;cb(dom,[]);
    secundario=findall(app,'Tag','TipoSuperficie');assert(strcmp(secundario.Value,item{1}));
    cb=sim.ButtonPushedFcn;cb(sim,[]);
    tcp=findall(app,'Tag','TcpAnimado');assert(isscalar(findall(app,'Tag','SuperficieTarefa3D')));
    aguardarAvanco(@()tcp.UserData,1);cb=pausa.ButtonPushedFcn;cb(pausa,[]);
end
% Trocar de arquitetura com uma superficie aberta deve preparar o plano
% seguinte e preservar rascunhos digitados, mesmo que estejam incompletos.
robo.Value='Antropomorfico RRR';cb=robo.ValueChangedFcn;cb(robo,[]);
assert(strcmp(inicio.Value,'ignorado na superficie'),'Perdeu o rascunho do plano inativo.');
inicio.Value='[0.35 -0.05 0]';fim=findall(app,'Tag','FimTrajetoriaCadeia');fim.Value='[0.15 0.20 0]';
robo.Value='Cartesiano PPP';cb(robo,[]);
dom.Value='plano';cb=dom.ValueChangedFcn;cb(dom,[]);
assert(strcmp(inicio.Value,'[0.23 0.12 0]') && strcmp(fim.Value,'[0.13 0.02 0]'),...
    'Trocar de robo em uma superficie deixou a reta do robo anterior.');
conferirLigacoesDosBotoes(app);
JanelasRobotica.fechar_janela_segura(app);
fprintf('[OK] Controles reais: referenciais, legenda colorida e acesso por rolagem.\n');

catch ME
    JanelasRobotica.registrar_erro_simulador(ME,'Verificacao de layout');
    rethrow(ME);
end
end

function conferirLigacoesDosBotoes(fig)
% Inclui controles de arquivos e confirmacoes sem abrir dialogos nativos.
botoes=findall(fig,'-isa','matlab.ui.control.Button');
assert(~isempty(botoes));
for i=1:numel(botoes)
    assert(~isempty(botoes(i).ButtonPushedFcn),'Botao sem acao: %s',botoes(i).Text);
end
end

function conferirReproducao(pausa,reiniciar,indice)
% Le a pose efetivamente desenhada. Verificar apenas o texto do botao
% deixaria passar um timer que inicia, mas nunca sai da primeira amostra.
aguardarAvanco(indice,1);
clicar=pausa.ButtonPushedFcn;clicar(pausa,[]);k=indice();
assert(strcmp(pausa.Text,'CONTINUAR'));pause(.15);assert(indice()==k);
clicar(pausa,[]);assert(strcmp(pausa.Text,'PAUSAR'));aguardarAvanco(indice,k);
clicar(pausa,[]);cb=reiniciar.ButtonPushedFcn;cb(reiniciar,[]);
assert(indice()==1 && strcmp(pausa.Text,'PAUSAR'),'Reiniciar nao voltou a primeira pose.');
aguardarAvanco(indice,1);clicar(pausa,[]);
end

function aguardarAvanco(indice,k)
relogio=tic;
while indice()<=k && toc(relogio)<10,pause(.05);end
assert(indice()>k,'O timer nao avancou a pose exibida.');
end

%% Ambiente MATLAB
function diagnosticar_compatibilidade
% PAPEL DESTE ARQUIVO: Confere versao MATLAB, recursos e arquivos necessarios.
% SE O PROFESSOR PERGUNTAR: Um ambiente compativel nao comprova que a cinematica esta correta;
% execute tambem as verificacoes numericas.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% DIAGNOSTICAR_COMPATIBILIDADE - confere requisitos do simulador neste PC.
% Execute antes da apresentacao em outro computador ou use o botao da
% central. Nao altera configuracoes nem abre janelas.

raiz=fileparts(mfilename('fullpath'));
fprintf('--- Diagnostico do simulador de robotica ---\n');
fprintf('MATLAB: %s (release %s)\n',version,version('-release'));

% uigridlayout e o recurso mais novo indispensavel a este projeto.
if verLessThan('matlab','9.7')
    error(['Este simulador requer MATLAB R2019b ou mais novo. ', ...
        'A versao instalada nao possui todos os recursos de layout usados pelo app.']);
end
fprintf('[OK] Versao atende ao minimo base R2019b; conferindo recursos da interface.\n');

recursos={'uifigure','uigridlayout','uiaxes','tiledlayout','timer','uiconfirm','readmatrix','uispinner','vecnorm'};
for k=1:numel(recursos)
    % Em MATLAB Online, algumas funcoes de graficos podem ser entregues
    % como P-code, class method ou recurso interno; seus codigos de EXIST
    % nao sao necessariamente 2 (arquivo M) nem 5 (builtin). Qualquer
    % valor diferente de zero significa que o recurso foi localizado.
    if exist(recursos{k},'file')==0 && exist(recursos{k},'builtin')==0
        error('Recurso MATLAB ausente: %s.',recursos{k});
    end
end
% Metadados publicos: nao cria figuras nem inicia renderer/timers.
conferirPropriedades('matlab.ui.container.Panel',{'Scrollable','AutoResizeChildren','SizeChangedFcn'});
conferirPropriedades('matlab.ui.control.Label',{'WordWrap'});
conferirPropriedades('matlab.ui.container.GridLayout',{'RowHeight','ColumnWidth','Padding'});
fprintf('[OK] Componentes e propriedades essenciais disponiveis (sem abrir janelas).\n');

% Reusa o inventario unico, sem duplicar listas que podem divergir.
arquivos=verificar_simulador_robotica('listar');
for k=1:numel(arquivos)
    if exist(fullfile(raiz,arquivos{k}),'file')~=2
        error('Arquivo obrigatorio ausente: %s.',arquivos{k});
    end
end
fprintf('[OK] Todos os arquivos essenciais estao na mesma pasta.\n');

try
    tela=get(groot,'ScreenSize');
    fprintf('Area grafica informada pelo MATLAB: %.0f x %.0f pixels.\n',tela(3),tela(4));
catch
    fprintf('Area grafica: nao informada por este ambiente remoto.\n');
end

if exist('exportgraphics','file')==0 && exist('exportgraphics','builtin')==0
    fprintf('[AVISO] Exportar imagem PNG pode nao estar disponivel nesta versao; a simulacao continua funcionando.\n');
end
fprintf('[INFO] Tamanhos usam pixels reportados pelo MATLAB; polegadas nao definem a area util.\n');
fprintf('[INFO] Janelas iniciam limitadas e sem maximizacao automatica. Zoom/DPI e navegador requerem conferencia visual.\n');
fprintf(['[INFO] Layout com grids e areas rolaveis disponivel. Execute ', ...
    'verificar_simulador_robotica(''interface'') e confira a interface no seu MATLAB.\n']);
fprintf('Diagnostico concluido. Pode executar app_simulador_robotica.\n');
end

function conferirPropriedades(nome,requeridas)
c=meta.class.fromName(nome);
if isempty(c),error('robotica:RecursoAusente','Classe de interface ausente: %s.',nome);end
p=c.PropertyList;if iscell(p),p=[p{:}];end
nomes={p.Name};ausentes=setdiff(requeridas,nomes);
if ~isempty(ausentes)
    error('robotica:RecursoAusente','Esta instalacao nao oferece %s em %s. Atualize o MATLAB; versao minima nao substitui recursos.',strjoin(ausentes,', '),nome);
end
end

%% Codigo
function arquivos=verificar_codigo_simulador(acao)
% VERIFICAR_CODIGO_SIMULADOR
% Executa o analisador do MATLAB nos arquivos do pacote limpo. Se houver
% qualquer apontamento, informa arquivo, linha, coluna, ID e mensagem.
% Use antes da apresentacao juntamente com verificar_simulador_cadeias_abertas.

arquivos={...
    'GeometriaWorkspace.m',...
    'JanelasRobotica.m',...
    'PaineisRobotica.m',...
    'app_cadeias_abertas_com_pulso.m',...
    'app_simulador_robotica.m',...
    'app_stewart.m',...
    'caminho_plano.m',...
    'caminho_superficie.m',...
    'Trajetorias.m',...
    'fk_cadeia_aberta.m',...
    'funcoes_stewart.m',...
    'interpolar_orientacao.m',...
    'modelo_simbolico_cadeia_aberta.m',...
    'passo_dls.m',...
    'jacobiano_pontos_cadeia.m',...
    'planejar_antropomorfico_plano.m',...
    'planejar_cadeia_aberta_plano.m',...
    'planejar_manipuladores_6gl.m',...
    'planejar_rrr_robusto.m',...
    'referencial_ferramenta.m',...
    'referencias_bancada.m',...
    'resumo_validacao.m',...
    'validar_entradas_cinematicas.m',...
    'verificar_simulador_robotica.m',...
    'visualizar_workspace.m'};

% Lista centralizada: o diagnostico pode consulta-la sem executar checkcode.
if nargin<1,acao='analisar';end
if strcmp(acao,'listar'),return,end
if ~strcmp(acao,'analisar'),error('Use analisar ou listar.');end
teveApontamento=false;
raiz=fileparts(mfilename('fullpath'));
for i=1:numel(arquivos)
    arquivo=arquivos{i};
    arquivoCompleto=fullfile(raiz,arquivo);
    if exist(arquivoCompleto,'file')~=2
        error('Arquivo obrigatorio ausente do pacote: %s',arquivo);
    end
    % Analisa explicitamente a copia que esta no pacote atual, mesmo que
    % exista outro arquivo com o mesmo nome em uma pasta antiga do MATLAB.
    apontamentos=checkcode(arquivoCompleto,'-id');
    if isempty(apontamentos)
        fprintf('[OK] %s: sem apontamentos do checkcode.\n',arquivo);
        continue
    end
    teveApontamento=true;
    fprintf('\n[REVISAR] %s\n',arquivo);
    for j=1:numel(apontamentos)
        a=apontamentos(j);
        fprintf('  L %d (C %s): %s: %s\n',a.line,mat2str(a.column),a.id,a.message);
    end
end

if teveApontamento
    error('O checkcode encontrou apontamentos. Corrija-os antes de apresentar.');
end
fprintf('\nVerificacao de codigo concluida: nenhum apontamento encontrado.\n');
end

function v=veeM(M)
% Vetor de uma matriz antissimetrica: [w]x -> w.
v=[M(3,2);M(1,3);M(2,1)];
end
