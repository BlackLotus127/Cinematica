function verificar_simulador_cadeias_abertas
% PAPEL DESTE ARQUIVO: Verificacao de desenvolvimento: Direta/inversa e verificacoes dos modelos
% sem pulso.
% SE O PROFESSOR PERGUNTAR: Testes verificam casos especificos; passar neles nao certifica todas
% as trajetorias nem colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% VERIFICAR_SIMULADOR_CADEIAS_ABERTAS
% Executa uma verificacao numerica basica dos cinco manipuladores antes da
% apresentacao. Nao abre a interface; apenas confere planejadores e dados.

tipos={'Cartesiano PPP','Cilindrico RPP','Esferico RRP','SCARA RRP','Antropomorfico RRR'};
conferirSuperficiesArquiteturas(tipos);
conferirFKsConhecidas();
conferirCondicoesEspecificas3GL();
conferirJacobianosDosFrames();
conferirEixosDasJuntas();
conferirPlanoInclinado();
conferirConvencaoEulerDaCelula();
conferirContinuidadeRRR3GL();
conferirOffsetsNoPlanoInclinado();
conferirPerfisTemporais(tipos);
conferirGeometriasPlano();
conferirCurvaInterpolada();
conferirFigurasFechadasEParadas();
conferirGeometriasNoPlanejador();
conferirTrajetoriasNaoAprovadas();
conferirAmostragemEspacos(tipos);
conferirExcentricidadesRRR();
conferirSingularidadesAbertas();
for i=1:numel(tipos)
    cfg=configuracaoTeste(tipos{i});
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
cfg=configuracaoTeste('Cartesiano PPP');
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
    cfg=configuracaoTeste(tipos{i});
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
cfg=configuracaoTeste('Antropomorfico RRR');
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
    cfg=configuracaoTeste(casos{ii});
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
cfg=configuracaoTeste('Cartesiano PPP');
cfg.mundo.origemBase=[.12;-.07;.21];
cfg.mundo.eulerBaseZYX=[.20;-.15;.35];
out=planejar_cadeia_aberta_plano(cfg);
R=rotacaoEulerZYX(cfg.mundo.eulerBaseZYX);
esperado=R*out.P_desejada+cfg.mundo.origemBase(:);
assert(max(abs(out.P_desejada_W(:)-esperado(:)))<1e-10,...
    'PPP: a transformacao da celula W nao respeita Euler ZYX.');

cfg=configuracaoTeste('Antropomorfico RRR');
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
cfg=configuracaoTeste('Cartesiano PPP');
cfg.plano.origem=[.05;-.08;.20];cfg.plano.normal=[.20;.40;1];cfg.plano.x=[1;.10;0];
cfg.piF=[.10;-.05;0];cfg.pfF=[.22;.08;0];
out=planejar_cadeia_aberta_plano(cfg);
conferirPlanoEReta(out,cfg);
assert(isempty(out.indices_invalidos),'Plano inclinado do PPP deveria ser alcancavel.');
fprintf('[OK] Plano inclinado: reta permanece no plano {F}.\n');
end

function conferirPerfisTemporais(tipos)
% Verifica os quatro perfis no proprio planejador, e nao apenas as formulas
% isoladas. Assim s/sdot/sdd/jerk, IK e graficos recebem o mesmo contrato.
perfis={'cubica','quinta','setima','reta_parabola_reta'};
tol=1e-9;
for iTipo=1:numel(tipos)
    for iPerfil=1:numel(perfis)
        cfg=configuracaoTeste(tipos{iTipo});cfg.perfil=perfis{iPerfil};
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
cfg=configuracaoTeste('Cartesiano PPP');cfg.qmax=[.10;.10;.10];
out=planejar_cadeia_aberta_plano(cfg);
assert(~isempty(out.indices_invalidos),'PPP limitado deveria reprovar a trajetoria.');
assert(all(isfinite(out.P_TCP(:))) && max(out.erro_posicao)>1e-4,...
    'PPP limitado deve fornecer TCP fisico e erro de seguimento visivel.');
cfg=configuracaoTeste('Antropomorfico RRR');cfg.qmin=-.10*ones(3,1);cfg.qmax=.10*ones(3,1);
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

function c=configuracaoTeste(tipo)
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
cfg=configuracaoTeste('Cartesiano PPP');out=planejar_cadeia_aberta_plano(cfg);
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

function conferirSuperficiesArquiteturas(tipos)
for i=1:numel(tipos)
    c=configuracaoTeste(tipos{i});c.caminho='superficie_esfera';c.intervalos=40;
    c.superficie=struct('centro',[.35;0;0],'raios',[.012;.006;.009],...
        'uvInicial',[.2;.5],'uvFinal',[.4;.7]);
    if strcmp(c.tipo,'Antropomorfico RRR'),o=planejar_antropomorfico_plano(c);else,o=planejar_cadeia_aberta_plano(c);end
    assert(isempty(o.indices_invalidos) && max(vecnorm(o.P_TCP_W-o.P_desejada_W))<1e-5,'Arquitetura 3 GL nao reproduziu o trecho de superficie.');
    assert(max(abs(vecnorm(o.normal_superficie_W)-1))<1e-9,'Normais da superficie perderam normalizacao em W.');
end
end

function conferirContinuidadeRRR3GL()
ref=referencia_dimensional_rrr();c=configuracaoTeste('Antropomorfico RRR');
c.l=ref.comprimentos;c.qInicial=ref.semente;c.ombro='automatico';c.cotovelo='automatico';c.intervalos=100;c.tempo=10;
Rbase=[1 0 0;0 0 1;0 -1 0];
for pitch=[pi/4 45]
    R=rotacaoEulerZYX([0;pitch;0])*Rbase;c.plano.normal=R(:,3);c.plano.x=R(:,1);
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
c=configuracaoTeste('Antropomorfico RRR');r=referencia_dimensional_rrr();c.l=r.comprimentos;c.qInicial=r.semente;
c.ombro='automatico';c.cotovelo='automatico';c.intervalos=100;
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
c=configuracaoTeste('Cilindrico RPP');r=.3;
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
c=configuracaoTeste('SCARA RRP');c.qmin(2)=-pi;c.qmax(2)=-.05;c.qInicial=[.5;-2;0];
a=planejar_cadeia_aberta_plano(c);assert(isempty(a.indices_invalidos) && all(a.q(2,:)<0),'SCARA ignorou ramo negativo permitido pelo curso.');
c=configuracaoTeste('Cartesiano PPP');c.qmax=[.05;.05;.05];c.qInicial=zeros(3,1);
a=planejar_cadeia_aberta_plano(c);i=a.indices_invalidos;
assert(~isempty(i) && all(all(a.dq(:,i)==0)) && all(all(a.ddq(:,i)==0)),'PPP reprovado exibiu derivadas do movimento desejado.');
fprintf('[OK] Condicoes 3 GL: corte atan2, limites, ramo SCARA negativo, retencao e aceleracao consistente.\n');
end
