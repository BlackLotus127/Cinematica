function verificar_simulador_6gl
% PAPEL DESTE ARQUIVO: Verificacao de desenvolvimento: Direta/inversa, orientacao, comprimentos
% e continuidade dos cinco modelos com pulso.
% SE O PROFESSOR PERGUNTAR: Testes verificam casos especificos; passar neles nao certifica todas
% as trajetorias nem colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% VERIFICAR_SIMULADOR_6GL - auditoria numérica do pacote 4/6 GL.
conferirDHnominalEJacobiano();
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
conferirSuperficiesArquiteturas(tipos);
for i=1:numel(tipos)
    cfg=configuracaoTeste(tipos{i});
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

function c=configuracaoTeste(tipo)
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
cfg=configuracaoTeste('Antropomorfico RRR');cfg.intervalos=100;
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
cfg=configuracaoTeste('Antropomorfico RRR');cfg.intervalos=100;
cfg.plano.normal=[0;0;1];cfg.plano.x=[1;0;0];
cfg.piF=[-.30;.02;0];cfg.pfF=[-.30;-.02;0];
cfg.qInicial=[pi-.05;-.8;2];cfg.qmin=-2*pi*ones(3,1);cfg.qmax=2*pi*ones(3,1);
cfg.qPulsoMin=-2*pi*ones(3,1);cfg.qPulsoMax=2*pi*ones(3,1);
cruzamento=planejar_manipuladores_6gl(cfg);
assert(isempty(cruzamento.indices_invalidos),'Cruzamento continuo de quadrante foi rejeitado.');
assert(max(max(abs(diff(cruzamento.q,1,2))))<.05,'Salto no corte de atan2.');
% Singularidades XYX em b=0 e b=pi com centro fixo e orientacao variavel.
cfg=configuracaoTeste('Antropomorfico RRR');cfg.intervalos=100;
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
cfg=configuracaoTeste('Antropomorfico RRR');cfg.qmin(1)=2.5;cfg.qmax(1)=pi;
cfg.qInicial=[pi-.05;-.8;2];cfg.plano.normal=[0;0;1];cfg.plano.x=[1;0;0];
cfg.piF=[-.30;.02;0];cfg.pfF=[-.30;-.02;0];
limitado=planejar_manipuladores_6gl(cfg);
assert(~isempty(limitado.indices_invalidos),'Curso insuficiente deveria reprovar o cruzamento.');
assert(all(all(limitado.q(1:3,:)>=cfg.qmin-1e-10 & limitado.q(1:3,:)<=cfg.qmax+1e-10)),...
    'Continuidade burlou um limite fisico.');
cfg=configuracaoTeste('Antropomorfico RRR');cfg.maxPassoAngular=1e-6;
salto=planejar_manipuladores_6gl(cfg);
assert(~isempty(salto.indices_descontinuos),'Detector de saltos nao foi exercitado.');
fprintf('[OK] RRR: padrao da interface, inviabilidade antiga, quadrantes, XYX singular e limites.\n');
end

function conferirOrientacaoNaFronteiraEuler()
cfg=configuracaoTeste('Cartesiano PPP');cfg.eulerInicial=[0;0;179*pi/180];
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
cfg=configuracaoTeste('Antropomorfico RRR');cfg.eTCP=[.012;-.006;.008];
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
cfg=configuracaoTeste('Antropomorfico RRR');
casca=envoltoria_esferica_rrr(cfg,eye(3));
assert(casca.valida && abs(casca.raioExterno-.94)<1e-12 && ...
    abs(casca.raioInterno-.04)<1e-12,'Casca nominal nao inclui a extensao do TCP.');
assert(norm(casca.centro-[0;0;.30])<1e-12,'Centro da casca incorreto.');
% Confere contra FK nominal, inclusive pontos das duas fronteiras.
Q=amostrar_juntas_workspace(cfg.qmin,cfg.qmax,128);
for k=1:size(Q,2)
    q=Q(:,k);R=rotacoesBracoTeste(cfg.tipo,q);
    p=[0;0;cfg.l(1)]+R(:,:,3)*[cfg.l(2);0;0]+...
        R(:,:,4)*[cfg.l(3)+cfg.lPulso+cfg.lEfetuador;0;0];
    raio=norm(p-casca.centro);
    assert(raio>=casca.raioInterno-1e-10 && raio<=casca.raioExterno+1e-10,...
        'Casca nao contem um ponto FK do corte nominal.');
end
parcial=cfg;parcial.qmax(2)=0;
cascaParcial=envoltoria_esferica_rrr(parcial,eye(3));
assert(~cascaParcial.valida,...
    'Limites parciais nao permitem afirmar uma casca completa.');
comOffset=cfg;comOffset.e2=[0;.01;0];
cascaOffset=envoltoria_esferica_rrr(comOffset,eye(3));
assert(~cascaOffset.valida,...
    'Offset local nao nominal deveria impedir casca exata.');
comOffset=cfg;comOffset.eTCP=[0;.01;0];
cascaOffset=envoltoria_esferica_rrr(comOffset,eye(3));
assert(~cascaOffset.valida,...
    'Componente lateral nao deve ser escondida por uma esfera.');
cfg.mundo.origemBase=[.2;-.3;.1];cfg.mundo.eulerBaseZYX=[0;pi/2;0];
movida=envoltoria_esferica_rrr(cfg,eye(3));
assert(norm(movida.centro-[.5;-.3;.1])<1e-12,'Casca nao respeitou a celula W.');
fprintf('[OK] Workspace RRR: casca analitica, vazio interno, FK e rejeicao de casos nao esfericos.\n');
end

function conferirReferenciaERamosRRR()
ref=referencia_dimensional_rrr();cfg=configuracaoTeste('Antropomorfico RRR');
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
cfg=configuracaoTeste('Cartesiano PPP');ref=referencias_bancada(cfg.tipo);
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
ref=referencia_dimensional_rrr();cfg=configuracaoTeste('Antropomorfico RRR');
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
cfg.e2=[0;.01;0];d=diagnosticar_alcance_rrr(cfg,[.4;0;.3]);
assert(~d.aplicavel,'Casca nominal nao pode certificar geometria excentrica.');
fprintf('[OK] RRR: seis variacoes do segundo elo, alcance vs singularidade e offsets.\n');
end

function conferirPoseCompletaRRR()
% O braco mais perto da semente nao admite a orientacao dentro do curso
% do pulso; outro cotovelo admite exatamente a mesma pose cartesiana.
cfg=configuracaoTeste('Antropomorfico RRR');cfg.l=[.2;.3;.3];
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
cfg=configuracaoTeste('Antropomorfico RRR');ref=referencia_dimensional_rrr();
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
cfg=configuracaoTeste('Antropomorfico RRR');cfg.l=[.2;.3;.3];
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

function conferirSuperficiesArquiteturas(tipos)
for i=1:numel(tipos)
    c=configuracaoTeste(tipos{i});c.caminho='superficie_esfera';c.intervalos=40;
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
    c=configuracaoTeste('Antropomorfico RRR');c.l=l{1};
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

function conferirDHnominalEJacobiano()
% Cap. 2: DH deve reproduzir a FK nominal, incluindo orientacao.
% Cap. 3: diferencas finitas sao usadas APENAS como oraculo de teste.
tipos={'Cartesiano PPP','Cilindrico RPP','Esferico RRP','SCARA RRP','Antropomorfico RRR'};
for i=1:numel(tipos)
    c=configuracaoTeste(tipos{i});c.eTCP=[.012;-.006;.008];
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
fprintf('[OK] Cinco tabelas DH e Jacobianos geometricos exatos conferidos.\n');
end

function T=referenciaDHcomPulso(q,c)
m=modelo_simbolico_cadeia_aberta(c.tipo,q(1:3),c.l);T=m.TnominalDH;
for j=4:numel(q)
    a=q(j);R=eye(3);
    switch c.sequenciaPulso(j-3)
        case 'X',R=[1 0 0;0 cos(a) -sin(a);0 sin(a) cos(a)];
        case 'Y',R=[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];
        case 'Z',R=[cos(a) -sin(a) 0;sin(a) cos(a) 0;0 0 1];
    end
    T=T*[R zeros(3,1);0 0 0 1];
end
d=[c.lPulso+c.lEfetuador;0;0]+c.eTCP(:);T=T*[eye(3) d;0 0 0 1];
end
