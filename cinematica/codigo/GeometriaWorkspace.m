classdef GeometriaWorkspace
% PAPEL DESTE ARQUIVO: Amostragem, fronteiras e cortes geometricos do espaco de trabalho.
methods (Static)
    %% amostrar_juntas_workspace
    function Q=amostrar_juntas_workspace(qmin,qmax,quantidade)
    % PAPEL DESTE ARQUIVO: Distribui amostras entre limites para estimar o workspace.
    % SE O PROFESSOR PERGUNTAR: Amostragem deterministica de baixa discrepancia nao prova a
    % fronteira exata.
    % AMOSTRAR_JUNTAS_WORKSPACE Amostragem deterministica sem toolbox ou RNG.
    % Sequencias de baixa discrepancia distribuem o interior sem os raios de
    % uma grade angular regular. Inclui limites e pontos medios explicitamente.
    qmin=qmin(:);qmax=qmax(:);
    if ~isnumeric(qmin) || ~isnumeric(qmax) || numel(qmin)~=3 || numel(qmax)~=3 || ~isreal(qmin) || ~isreal(qmax) || ...
            any(~isfinite([qmin;qmax])) || any(qmin>qmax)
        error('Informe tres limites articulares reais finitos com minimo <= maximo.');
    end
    if ~isnumeric(quantidade) || ~isscalar(quantidade) || ~isreal(quantidade) || ~isfinite(quantidade) || ...
            quantidade<1 || quantidade~=round(quantidade)
        error('Quantidade de amostras deve ser um inteiro positivo.');
    end
    bases=[2 3 5];U=zeros(3,quantidade);
    for j=1:3
        indices=1:quantidade;peso=1/bases(j);
        while any(indices>0)
            U(j,:)=U(j,:)+peso*mod(indices,bases(j));
            indices=floor(indices/bases(j));peso=peso/bases(j);
        end
    end
    [a,b,c]=ndgrid([0 .5 1],[0 .5 1],[0 .5 1]);
    U=[U,[a(:).';b(:).';c(:).']];
    Q=qmin+(qmax-qmin).*U;
    end

    %% corte_malha_workspace
    function linhas=corte_malha_workspace(V,F,eixo,nivel)
    % PAPEL DESTE ARQUIVO: Intersecciona a malha 3D com um plano coordenado.
    % SE O PROFESSOR PERGUNTAR: E uma secao dos triangulos, diferente da projecao de todos os pontos
    % sobre o plano.
    % CORTE_MALHA_WORKSPACE Interseccao de triangulos com plano coordenado.
    % Devolve segmentos 3D separados por NaN. A secao e da malha discretizada,
    % nao de uma superficie analitica continua nem de uma faixa de amostras.
    linhas=zeros(3,0);
    if isempty(F),return,end
    tol=1e-10*max(1,max(max(V)-min(V)));arestas=[1 2;2 3;3 1];
    segmentos=nan(3,3*size(F,1));n=0;
    for k=1:size(F,1)
        T=V(F(k,:),:).';P=zeros(3,0);
        for j=1:3
            A=T(:,arestas(j,1));B=T(:,arestas(j,2));da=A(eixo)-nivel;db=B(eixo)-nivel;
            if abs(da)<=tol,P(:,end+1)=A;end %#ok<AGROW>
            if da*db<0 && abs(da)>tol && abs(db)>tol
                P(:,end+1)=A+(B-A)*da/(da-db); %#ok<AGROW>
            end
        end
        if size(P,2)<2,continue,end
        melhor=0;a=1;b=1;
        for i=1:size(P,2)
            for j=i+1:size(P,2)
                d=sum((P(:,i)-P(:,j)).^2);
                if d>melhor,melhor=d;a=i;b=j;end
            end
        end
        if melhor>tol^2
            segmentos(:,n+(1:3))=[P(:,a),P(:,b),nan(3,1)];n=n+3;
        end
    end
    linhas=segmentos(:,1:n);
    end

    %% poligono_plano_celula
    function PW=poligono_plano_celula(TWF,pontosF,minimo,maximo)
    % PAPEL DESTE ARQUIVO: Recorta visualmente um poligono do plano pela celula W.
    % SE O PROFESSOR PERGUNTAR: Transformacoes rigidas levam F a W; o recorte e grafico, nao um
    % ajuste da trajetoria.
    % POLIGONO_PLANO_CELULA Retangulo de contexto recortado pela celula W.
    % Recorta somente o desenho do plano; nao move a trajetoria nem a aprova.
    if size(pontosF,1)~=3 || isempty(pontosF) || any(~isfinite(pontosF(:)))
        error('Os pontos do caminho devem ser uma matriz 3xN finita.');
    end
    lo=min(pontosF(1:2,:),[],2);hi=max(pontosF(1:2,:),[],2);
    margem=max(.10,.20*max(hi-lo));lo=lo-margem;hi=hi+margem;
    P=TWF*[lo(1) hi(1) hi(1) lo(1);lo(2) lo(2) hi(2) hi(2);zeros(1,4);ones(1,4)];
    PW=P(1:3,:);minimo=minimo(:);maximo=maximo(:);
    for eixo=1:3
        for lado=1:2
            if lado==1,limite=minimo(eixo);sinal=-1;else,limite=maximo(eixo);sinal=1;end
            entrada=PW;PW=zeros(3,0);
            if isempty(entrada),return,end
            for k=1:size(entrada,2)
                A=entrada(:,k);B=entrada(:,mod(k,size(entrada,2))+1);
                da=sinal*(A(eixo)-limite);db=sinal*(B(eixo)-limite);
                dentroA=da<=1e-12;dentroB=db<=1e-12;
                if dentroA,PW(:,end+1)=A;end %#ok<AGROW>
                if dentroA~=dentroB
                    PW(:,end+1)=A+(B-A)*da/(da-db); %#ok<AGROW>
                end
            end
        end
    end
    end

    %% superficies_workspace
    function malha=superficies_workspace(cfg,Rpulso,comPulso)
    % PAPEL DESTE ARQUIVO: Monta superficies limite das cadeias quando ha formula aplicavel.
    % SE O PROFESSOR PERGUNTAR: O workspace depende de geometria, cursos e offsets; nos casos gerais
    % usa-se aproximacao amostrada, identificada como tal.
    % SUPERFICIES_WORKSPACE Geometria propria de cada cadeia aberta.
    % So usa formulas quando os limites e offsets permitem. Caso contrario,
    % o chamador deve usar a envoltoria amostrada, identificada como aproximada.
    malha=struct('valida',false,'V',zeros(0,3),'F',zeros(0,3),...
        'descricao','Envoltoria amostrada (aproximacao)','centro',zeros(3,1));
    if ~comPulso,Rpulso=eye(3);d=cfg.eTCP(:);else,d=Rpulso*([cfg.lPulso+cfg.lEfetuador;0;0]+cfg.eTCP(:));end
    mn=cfg.qmin(:);mx=cfg.qmax(:);l=cfg.l(:);V=zeros(0,3);F=zeros(0,3);
    theta=linspace(0,2*pi,73);
    % descricao e centro sao definidos em cada caso valido; os demais retornam.
    switch char(cfg.tipo)
        case 'Cartesiano PPP'
            [x,y,z]=ndgrid([mn(1) mx(1)],[mn(2) mx(2)],[mn(3) mx(3)]);
            V=[x(:) y(:) z(:)]+d.';
            F=[1 2 4;1 4 3;5 7 8;5 8 6;1 5 6;1 6 2;3 4 8;3 8 7;1 3 7;1 7 5;2 6 8;2 8 4];
            descricao='Caixa cartesiana (geometria analitica)';centro=(mn+mx)/2+d;
        case 'Cilindrico RPP'
            if mx(1)-mn(1)<2*pi-1e-8
                if abs(d(2))>1e-10 || mn(3)+d(1)<0,return,end
                theta=linspace(mn(1),mx(1),73);
            end
            r=[mn(3)+d(1),mx(3)+d(1)];ri=min(abs(r));
            if r(1)<=0 && r(2)>=0,ri=0;end
            ri=hypot(ri,d(2));ro=max(hypot(r,d(2)));
            z=[l(1)+mn(2)+d(3),l(1)+mx(2)+d(3)];
            cilindro(ri,ro,z,theta);
            descricao='Cilindro/setor anular (geometria analitica)';centro=[0;0;mean(z)];
        case 'SCARA RRP'
            if any(mx(1:2)-mn(1:2)<2*pi-1e-8),return,end
            distal=hypot(l(3)+d(1),d(2));ri=abs(l(2)-distal);ro=l(2)+distal;
            z=l(1)+[mn(3) mx(3)]+d(3);cilindro(ri,ro,z,theta);
            descricao='Cilindro anular SCARA (geometria analitica)';centro=[0;0;mean(z)];
        case 'Esferico RRP'
            % Uma volta de azimute e um intervalo continuo entre os dois
            % polos bastam para cobrir as direcoes de uma ferramenta radial.
            primeiroPolo=pi/2+pi*ceil((mn(2)-pi/2-1e-8)/pi);
            cobrePolos=primeiroPolo+pi<=mx(2)+1e-8;
            elevacaoCompleta=mx(2)-mn(2)>=2*pi-1e-8;
            if mx(1)-mn(1)<2*pi-1e-8 || abs(d(2))>1e-10 || ...
                    ~(elevacaoCompleta || (cobrePolos && abs(d(3))<1e-10))
                return
            end
            r=l(2)+[mn(3) mx(3)]+d(1);ri=min(abs(r));
            if r(1)<=0 && r(2)>=0,ri=0;end
            ri=hypot(ri,d(3));ro=max(hypot(r,d(3)));
            centro=[0;0;l(1)];esfera(ri,ro,centro);
            descricao='Casca esferica RRP (geometria analitica)';
        case 'Antropomorfico RRR'
            c=cfg;if ~comPulso,c.lPulso=0;c.lEfetuador=0;end
            casca=envoltoria_esferica_rrr(c,Rpulso);if ~casca.valida,return,end
            % Converte o centro de W para {0}; aplicaremos TW0 a toda a malha.
            centro=[0;0;l(1)];esfera(casca.raioInterno,casca.raioExterno,centro);
            descricao='Casca esferica RRR (geometria analitica)';
        otherwise
            return
    end
    e=cfg.mundo.eulerBaseZYX(:);
    Rx=[1 0 0;0 cos(e(1)) -sin(e(1));0 sin(e(1)) cos(e(1))];
    Ry=[cos(e(2)) 0 sin(e(2));0 1 0;-sin(e(2)) 0 cos(e(2))];
    Rz=[cos(e(3)) -sin(e(3)) 0;sin(e(3)) cos(e(3)) 0;0 0 1];R=Rz*Ry*Rx;
    malha.V=V*R.'+cfg.mundo.origemBase(:).';malha.F=F;
    malha.centro=R*centro+cfg.mundo.origemBase(:);malha.descricao=descricao;malha.valida=~isempty(F);

        function adicionar(X,Y,Z)
            [nr,nc]=size(X);inicio=size(V,1);V=[V;X(:) Y(:) Z(:)];
            [a,b]=ndgrid(1:nr-1,1:nc-1);i=a(:)+(b(:)-1)*nr;
            F=[F;inicio+[i i+1 i+nr];inicio+[i+1 i+nr+1 i+nr]];
        end
        function esfera(ri,ro,c)
            [x,y,z]=sphere(36);adicionar(c(1)+ro*x,c(2)+ro*y,c(3)+ro*z);
            if ri>1e-10,adicionar(c(1)+ri*x,c(2)+ri*y,c(3)+ri*z);end
        end
        function cilindro(ri,ro,z,t)
            [T,Z]=meshgrid(t,z);adicionar(ro*cos(T),ro*sin(T),Z);
            if ri>1e-10,adicionar(ri*cos(T),ri*sin(T),Z);end
            [T,Rad]=meshgrid(t,[ri ro]);adicionar(Rad.*cos(T),Rad.*sin(T),z(1)*ones(size(T)));
            adicionar(Rad.*cos(T),Rad.*sin(T),z(2)*ones(size(T)));
            if t(end)-t(1)<2*pi-1e-8
                [Rad,Z]=meshgrid([ri ro],z);
                adicionar(Rad*cos(t(1)),Rad*sin(t(1)),Z);adicionar(Rad*cos(t(end)),Rad*sin(t(end)),Z);
            end
        end
    end
end
end
