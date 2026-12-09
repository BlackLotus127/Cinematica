function verificar_regressoes
% PAPEL DESTE ARQUIVO: Verificacao de desenvolvimento: Contratos de dados, geometria e
% comportamentos que ja foram corrigidos.
% SE O PROFESSOR PERGUNTAR: Testes verificam casos especificos; passar neles nao certifica todas
% as trajetorias nem colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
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
assert(contains(workspace,'posicao_janela_segura([1050 700])') && contains(workspace,'area_rolavel_responsiva(fig,[1040 740])') && ...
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
    contains(workspace,'posicao_janela_segura(') && contains(workspace,'area_rolavel_responsiva('),...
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

assert(contains(abertas,'area_rolavel_responsiva(f,') && ...
    contains(stewart,'area_rolavel_responsiva(fig,') && ...
    contains(central,'area_rolavel_responsiva(fig,'),...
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
    area=areas(k,:);p=posicao_janela_segura([1080 690],area);
    assert(all(isfinite(p)) && all(p(3:4)>0),'Janela com dimensoes invalidas.');
    assert(p(1)>=area(1) && p(2)>=area(2) && ...
        p(1)+p(3)<=area(1)+area(3) && p(2)+p(4)<=area(2)+area(4),...
        'Janela abriu fora do monitor.');
    assert(p(3)<=1080 && p(4)<=690,'Janela inicial cresceu com o monitor.');
    q=posicao_janela_segura([10000 10000],area);
    assert(all(q(3:4)<area(3:4)),'Margens de moldura/escala nao reservadas.');
end
fprintf('[OK] Posicionamento: telas pequenas, grandes e monitores com origem negativa.\n');
end

function conferirAmostragemWorkspace()
minimo=[-pi;-.2;-1];maximo=[pi;.8;2];estado=rng;
Q=amostrar_juntas_workspace(minimo,maximo,128);
assert(isequal(size(Q),[3 155]) && all(isfinite(Q(:))),'Amostragem incompleta ou nao finita.');
assert(all(all(Q>=minimo & Q<=maximo)),'Amostragem ultrapassou os limites.');
assert(isequal(Q,amostrar_juntas_workspace(minimo,maximo,128)),...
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
fixo=amostrar_juntas_workspace([1;2;3],[1;2;3],8);
assert(all(all(fixo==[1;2;3])),'Juntas fixas nao foram preservadas.');
rejeitou=false;
try
    amostrar_juntas_workspace(maximo,minimo,8);
catch
    rejeitou=true;
end
assert(rejeitou,'Limites invertidos deveriam ser rejeitados.');
fprintf('[OK] Workspace: amostragem deterministica, limites, extremos e juntas fixas.\n');
end

function conferirPlanoRecortado()
T=eye(4);P=[-.4 .4;.1 .3;0 0];mn=[-.3;-.2;-.1];mx=[.3;.4;.1];
V=poligono_plano_celula(T,P,mn,mx);
assert(size(V,2)>=3 && all(all(V>=mn-1e-10 & V<=mx+1e-10)),...
    'Plano visual ultrapassou a celula W.');
assert(max(abs(V(3,:)))<1e-12,'Recorte tirou vertices do plano.');
T(3,4)=2;fora=poligono_plano_celula(T,P,mn,mx);
assert(isempty(fora),'Plano fora da celula deveria produzir desenho vazio.');
T=[1 0 0 0;0 0 -1 0;0 1 0 0;0 0 0 1];
V=poligono_plano_celula(T,P,[-1;-1;-.1],[1;1;.2]);
assert(max(abs(V(2,:)))<1e-12 && all(V(3,:)<=.2+1e-12) && all(V(3,:)>=-.1-1e-12),...
    'Recorte de plano inclinado/vertical inconsistente.');
fprintf('[OK] Plano visual: recorte na celula e preservacao do plano, inclusive vertical.\n');
end

function conferirCascasArquiteturas()
cfg=struct('qmin',[-1;-1;-1],'qmax',[1;1;1],'l',[.3;.45;.35],...
    'eTCP',[0;0;0],'e1',[0;0;0],'e2',[0;0;0],'e3',[0;0;0],...
    'lPulso',.06,'lEfetuador',.08,...
    'mundo',struct('origemBase',[0;0;0],'eulerBaseZYX',[0;0;0]));
cfg.tipo='Cartesiano PPP';M=superficies_workspace(cfg,eye(3),false);
assert(M.valida && size(M.V,1)==8,'Cartesiano deve usar caixa, nao esfera.');
C=corte_malha_workspace(M.V,M.F,3,0);C=C(:,all(isfinite(C),1));
assert(~isempty(C) && max(abs(C(3,:)))<1e-12 && ...
    max(max(abs(C(1:2,:))))<=1+1e-12,'Corte 2D da caixa incorreto.');
cfg.tipo='Cilindrico RPP';cfg.qmin=[-pi;-.2;.1];cfg.qmax=[pi;.8;.6];
M=superficies_workspace(cfg,eye(3),false);
r=sqrt(sum(M.V(:,1:2).^2,2));
assert(M.valida && min(r)>=.1-1e-10 && max(r)<=.6+1e-10,...
    'Cilindrico nao respeitou os raios da casca.');
cfg.tipo='SCARA RRP';cfg.qmin=[-pi;-pi;-.2];cfg.qmax=[pi;pi;.8];
M=superficies_workspace(cfg,eye(3),false);r=sqrt(sum(M.V(:,1:2).^2,2));
assert(M.valida && abs(min(r)-.1)<1e-10 && abs(max(r)-.8)<1e-10,...
    'SCARA deve preservar o vazio interno anular.');
cfg.tipo='Esferico RRP';cfg.l=[.3;.35;0];cfg.qmin=[-pi;-pi;-.3];cfg.qmax=[pi;pi;.6];
M=superficies_workspace(cfg,eye(3),false);r=vecnorm(M.V.'-[0;0;.3]);
assert(M.valida && abs(min(r)-.05)<1e-10 && abs(max(r)-.95)<1e-10,...
    'Esferico nao respeitou os limites radiais.');
cfg.qmax(2)=0;M=superficies_workspace(cfg,eye(3),false);
assert(~M.valida,'Limite parcial nao deve forcar uma esfera completa.');
fprintf('[OK] Cascas: caixa PPP, cilindro RPP, anel SCARA, esfera RRP e cortes 2D.\n');
end

function conferirDiagnosticoAlcanceRRR()
cfg=struct('tipo','Antropomorfico RRR','l',[.2;.4;.3]);
for N=[0 1 5 101]
    centros=repmat([.3;0;.2],1,N);d=diagnosticar_alcance_rrr(cfg,centros);
    assert(isscalar(d) && d.aplicavel,'Diagnostico deve ser uma estrutura escalar para qualquer numero de alvos.');
    assert(isequal(size(d.mensagens),[1 N]) && numel(d.margem)==N,...
        'Diagnostico perdeu a correspondencia entre alvos e mensagens.');
    assert(isempty(d.indices_fora),'Alvos dentro da casca foram rejeitados.');
end
centros=[0 .3 .8;0 0 0;.2 .2 .2];d=diagnosticar_alcance_rrr(cfg,centros);
assert(isequal(d.indices_fora,[1 3]) && contains(d.mensagens{1},'vazio interno') && ...
    contains(d.mensagens{3},'alcance externo') && isempty(d.mensagens{2}),...
    'Mensagens de alcance nao correspondem aos alvos internos/externos.');
cfg.e2=[0;.01;0];d=diagnosticar_alcance_rrr(cfg,centros);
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
c=catalogo_trajetorias();
assert(isempty(intersect(c.plano.valores,c.superficie.valores)),'Planos e superficies foram misturados no catalogo.');
assert(all(ismember({'reta','polilinha','arco','circunferencia','curva_interpolada','triangulo','quadrado','hexagono'},c.plano.valores)),...
    'Falta um percurso planar do quadro.');
assert(numel(c.superficie.valores)==5 && all(startsWith(c.superficie.valores,'superficie_')),...
    'Catalogo de superficies deve conter os cinco casos do quadro.');
assert(numel(c.plano.rotulos)==numel(c.plano.valores) && numel(c.superficie.rotulos)==5,'Rotulos e valores do catalogo inconsistentes.');
for antigo={'varias_retas','circulo','rpr','superficie_esfera','superficie_toroide','livre'}
    [~,normalizado]=catalogo_trajetorias(antigo{1});
    assert(ismember(normalizado,[c.plano.valores c.superficie.valores]),'Configuracao antiga perdeu seu identificador.');
end
fprintf('[OK] Catalogo: percursos planares separados das cinco superficies; identificadores antigos preservados.\n');
end

function conferirAssistenciaPlanejamento()
% Dilatacao temporal deve preservar geometria e escalar TODAS as derivadas.
t=linspace(0,2,101);q=[t.^2;sin(t)];dq=[2*t;cos(t)];ddq=[2*ones(size(t));-sin(t)];
o=struct('t',t,'q',q,'dq',dq,'ddq',ddq,'condJ',ones(size(t)),...
    'cfg',struct('tempo',2),'indices_invalidos',[],'sd',ones(size(t)),'sdd',ones(size(t)),...
    'jerk',ones(size(t)),'JdotL',ones(3,2,101),'a_cm_W',ones(3,4,101));
op=struct('ativo',true,'velocidadeMax',[1;1],'aceleracaoMax',[1;1]);
[r,info]=retemporizar_trajetoria(o,op);
assert(info.aplicado && info.limitesAtendidos && isequal(r.q,q),'Retiming alterou a geometria ou nao satisfez limites amostrados.');
f=info.fator;assert(norm(r.dq-dq/f,'fro')<1e-12 && norm(r.ddq-ddq/f^2,'fro')<1e-12,'Escala das derivadas articulares incorreta.');
assert(max(abs(r.jerk-1/f^3))<1e-12 && max(abs(r.JdotL(:)-1/f))<1e-12 && max(abs(r.a_cm_W(:)-1/f^2))<1e-12,'Derivadas auxiliares nao acompanharam o tempo.');
assert(abs(r.t(end)-2*f)<1e-12 && r.cfg.tempoSolicitado==2,'Tempo efetivo ou pedido original incorreto.');
op.ativo=false;[r,info]=retemporizar_trajetoria(o,op);assert(isequal(r.t,t) && ~info.limitesAtendidos,'Desabilitar ajuste deveria preservar tempo e sinalizar excesso.');
o.indices_invalidos=20;op.ativo=true;[r,info]=retemporizar_trajetoria(o,op);assert(isequal(r.q,q) && ~info.geometriaValida && info.fator==1,'Retiming nao pode aprovar geometria rejeitada.');
o.indices_invalidos=[];o.condJ(:)=inf;op.velocidadeMax=[];op.aceleracaoMax=[];
[~,info]=retemporizar_trajetoria(o,op);assert(info.fator==4,'Condicionamento infinito deve limitar a politica temporal sem remover alerta.');
% Alternativa real PPP: inicio fora do curso; conserva geometria/limites do robo.
c=struct('tipo','Cartesiano PPP','l',zeros(3,1),'m',ones(3,1),'eTCP',zeros(3,1),...
    'qInicial',zeros(3,1),'qmin',[-.25;-1;-1],'qmax',ones(3,1),...
    'plano',struct('origem',zeros(3,1),'normal',[0;0;1],'x',[1;0;0]),...
    'mundo',struct('origemBase',zeros(3,1),'eulerBaseZYX',zeros(3,1),'min',-ones(3,1),'max',ones(3,1)),...
    'piF',[-.3;0;0],'pfF',[-.1;0;0],'cF',[-.2;.1;0],'pontosF',[],...
    'caminho','reta','perfil','quinta','tempo',2,'intervalos',20,'limiarSingular',1e-5);
p=propor_trajetoria(c,@planejar_cadeia_aberta_plano,'caminho');
assert(p.encontrada && isempty(p.saida.indices_invalidos),'Busca PPP nao encontrou alternativa amostrada conhecida.');
assert(isequal(p.original,c) && isequal(p.cfg.qmin,c.qmin) && isequal(p.cfg.l,c.l),'Proposta modificou pedido original ou relaxou limites.');
p=propor_trajetoria(c,@planejar_cadeia_aberta_plano,'caminho',@()false);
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
