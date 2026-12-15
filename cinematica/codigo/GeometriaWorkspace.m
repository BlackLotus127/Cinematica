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

    function sim=cruza_coluna_rrr(P)
    % Distancia entre as linhas centrais em 3D. So considera interiores
    % da coluna base-ombro e do elo cotovelo-punho (nao ha raios CAD).
    a=P(:,1);u=P(:,2)-a;b=P(:,3);v=P(:,4)-b;sim=false;
    lu=norm(u);lv=norm(v);tol=1e-9*max([1 lu lv]);
    if min(lu,lv)<=tol,return,end
    u=u/lu;v=v/lv;w=b-a;n=cross(u,v);nn=dot(n,n);
    if nn<1e-16
        if norm(cross(w,u))>tol,return,end
        proj=sort([dot(w,u) dot(P(:,4)-a,u)]);
        sim=min(lu,proj(2))-max(0,proj(1))>tol;
    else
        t=dot(cross(w,v),n)/nn;s=dot(cross(w,u),n)/nn;
        sim=t>tol && t<lu-tol && s>tol && s<lv-tol && norm(a+t*u-b-s*v)<tol;
    end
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
    tol=1e-10*max(1,max(max(V)-min(V)));
    % Unificar vertices da costura (0 e 2*pi) antes de contar incidencias.
    [~,ia,ic]=unique(round((V-min(V))/tol),'rows');
    V=V(ia,:);F=reshape(ic(F),size(F));
    area=cross(V(F(:,2),:)-V(F(:,1),:),V(F(:,3),:)-V(F(:,1),:),2);
    F=F(vecnorm(area,2,2)>tol^2,:);
    dz=V(:,eixo)-nivel;noPlano=abs(dz)<=tol;dz(noPlano)=0;
    coplanar=all(reshape(noPlano(F),size(F)),2);Fc=F(coplanar,:);
    % De uma face coplanar so interessa o contorno. A diagonal entre
    % triangulos pertence a duas faces e desaparece na contagem.
    arestas=sort([Fc(:,[1 2]);Fc(:,[2 3]);Fc(:,[3 1])],2);
    segmentos=zeros(0,6);
    if ~isempty(arestas)
        [arestas,~,grupo]=unique(arestas,'rows');
        borda=arestas(accumarray(grupo,1)==1,:);
        segmentos=[V(borda(:,1),:) V(borda(:,2),:)];
    end
    F=F(~coplanar,:);lados=[1 2;2 3;3 1];
    pares=zeros(size(F,1),6);n=0;
    for k=1:size(F,1)
        id=F(k,:);d=dz(id);T=V(id,:);P=T(d==0,:);
        for j=1:3
            a=lados(j,1);b=lados(j,2);
            if d(a)*d(b)<0
                P(end+1,:)=T(a,:)+(T(b,:)-T(a,:))*d(a)/(d(a)-d(b)); %#ok<AGROW>
            end
        end
        if size(P,1)==2 && norm(P(1,:)-P(2,:))>tol
            n=n+1;pares(n,:)=[P(1,:) P(2,:)];
        end
    end
    segmentos=[segmentos;pares(1:n,:)];
    if isempty(segmentos),return,end
    A=segmentos(:,1:3);B=segmentos(:,4:6);A(:,eixo)=nivel;B(:,eixo)=nivel;
    % Uma aresta sobre o plano tambem pode pertencer a duas faces obliquas.
    [~,~,ids]=unique(round(([A;B]-min(V))/tol),'rows');
    [~,i]=unique(sort(reshape(ids,[],2),2),'rows');
    linhas=nan(3,3*numel(i));linhas(:,1:3:end)=A(i,:).';linhas(:,2:3:end)=B(i,:).';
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
            casca=GeometriaWorkspace.envoltoria_esferica_rrr(c,Rpulso);if ~casca.valida,return,end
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

    %% envoltoria_esferica_rrr
    function casca=envoltoria_esferica_rrr(cfg,Rpulso)
    % PAPEL DESTE ARQUIVO: Fornece casca esferica somente quando o modelo nominal permite.
    % SE O PROFESSOR PERGUNTAR: Cap. 2: alcance interno/externo do 2R; offsets laterais e limites
    % parciais impedem generalizar a esfera.
    % LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
    % GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
    % demonstracao.
    % ENVOLTORIA_ESFERICA_RRR Casca exata do corte posicional nominal, se valida.
    % Com pulso fixo, a extensao terminal integra o vetor distal. Uma componente
    % lateral y ou limites parciais impedem afirmar que o volume e esferico.
    casca=struct('valida',false,'centro',zeros(3,1),'raioInterno',NaN,'raioExterno',NaN);
    if ~strcmp(cfg.tipo,'Antropomorfico RRR'),return,end
    if any(cfg.qmax(:)-cfg.qmin(:)<2*pi-1e-8) || ...
            norm([cfg.e1(:);cfg.e2(:);cfg.e3(:)])>1e-10 || any(cfg.l(2:3)<=0)
        return
    end
    if ~isequal(size(Rpulso),[3 3]) || any(~isfinite(Rpulso(:))) || ...
            norm(Rpulso'*Rpulso-eye(3),'fro')>1e-8 || det(Rpulso)<0
        return
    end
    d=Rpulso*([cfg.lPulso+cfg.lEfetuador;0;0]+cfg.eTCP(:));
    v=[cfg.l(3);0;0]+d;
    if abs(v(2))>1e-10,return,end
    lDistal=norm(v([1 3]));
    e=cfg.mundo.eulerBaseZYX(:);
    Rx=[1 0 0;0 cos(e(1)) -sin(e(1));0 sin(e(1)) cos(e(1))];
    Ry=[cos(e(2)) 0 sin(e(2));0 1 0;-sin(e(2)) 0 cos(e(2))];
    Rz=[cos(e(3)) -sin(e(3)) 0;sin(e(3)) cos(e(3)) 0;0 0 1];
    casca.centro=cfg.mundo.origemBase(:)+Rz*Ry*Rx*[0;0;cfg.l(1)];
    casca.raioInterno=abs(cfg.l(2)-lDistal);casca.raioExterno=cfg.l(2)+lDistal;
    casca.valida=true;
    end


    %% diagnosticar_alcance_rrr
    function d=diagnosticar_alcance_rrr(cfg,centros)
    % PAPEL DESTE ARQUIVO: Verifica o alcance radial nominal do RRR antes da busca de IK.
    % SE O PROFESSOR PERGUNTAR: Cap. 2: lei triangular |a-b|<=distancia<=a+b. Estar nessa casca nao
    % garante limites articulares nem orientacao viavel.
    % LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
    % GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
    % demonstracao.
    % DIAGNOSTICAR_ALCANCE_RRR Casca posicional nominal do braco Rz-Ry-Ry.
    % centros sao alvos da junta 3, apos recuar pulso/ferramenta em 6 GL.
    % Estar na casca e necessario, mas nao garante limites, orientacao ou
    % continuidade. Com offsets nos elos nao se afirma uma casca nominal.
    N=size(centros,2);
    d=struct('aplicavel',false,'raioInterno',NaN,'raioExterno',NaN,...
        'distancia',nan(1,N),'margem',nan(1,N),'indices_fora',[],...
        'indices_fronteira',[]);
    % Atribui a cell depois: usa-la no construtor expandiria d para 1xN.
    d.mensagens=repmat({''},1,N);
    if isfield(cfg,'tipo') && ~strcmp(char(cfg.tipo),'Antropomorfico RRR'),return,end
    for nome={'e1','e2','e3'}
        if isfield(cfg,nome{1}) && norm(cfg.(nome{1}))>1e-12,return,end
    end
    l=cfg.l(:);if numel(l)~=3 || any(~isfinite(l)) || any(l<=0),return,end
    d.aplicavel=true;d.raioInterno=abs(l(2)-l(3));d.raioExterno=l(2)+l(3);
    d.distancia=sqrt(sum((centros-[0;0;l(1)]).^2,1));
    d.margem=min(d.distancia-d.raioInterno,d.raioExterno-d.distancia);
    tol=1e-10*max(1,d.raioExterno);
    d.indices_fora=find(d.margem < -tol);
    d.indices_fronteira=find(abs(d.margem)<=tol);
    for k=d.indices_fora
        if d.distancia(k)<d.raioInterno,zona='vazio interno';else,zona='alem do alcance externo';end
        d.mensagens{k}=sprintf('centro do braco no %s: raio %.5g m; permitido [%.5g, %.5g] m. Ajuste caminho, geometria ou orientacao; DLS nao cria alcance',...
            zona,d.distancia(k),d.raioInterno,d.raioExterno);
    end
    end

    function [S,cotovelo,ombros]=inversa_rrr(w,l,dr,dv,qAnterior)
    % Relatorio, secao 3.7 (casos A/B/C): inversa fechada do antropomorfico
    % com e1=[dr 0 0] e e2=[0 0 dv]. Para cada ombro (r,q1)=(rho,atan2) ou
    % (-rho,atan2+pi): S=r-dr, Z=h-wz, L*=hypot(l2,dv), delta=atan2(dv,l2),
    % c_beta=(S^2+Z^2-L*^2-l3^2)/(2L*l3), beta=atan2(+-sqrt(1-c^2),c),
    % theta=atan2(Z,S)-atan2(l3 sin(beta),L*+l3 cos(beta)),
    % q2=theta+delta, q3=beta-delta. Com dr=dv=0 recai na lei dos cossenos.
    % Colunas de S: ombro direito/esquerdo x cotovelo acima/abaixo, so as
    % alcancaveis. cotovelo(j)=+1 (acima, beta>=0) ou -1 (abaixo);
    % ombros(j)=+1 (direito, r=rho) ou -1 (esquerdo, r=-rho).
    w=w(:);l=l(:);qAnterior=qAnterior(:);
    rho=hypot(w(1),w(2));Z=l(1)-w(3);Ls=hypot(l(2),dv);delta=atan2(dv,l(2));
    azimute=atan2(w(2),w(1));if rho<1e-10,azimute=qAnterior(1);end
    S=zeros(3,0);cotovelo=zeros(1,0);ombros=zeros(1,0);
    for ombro=[1 -1]
        r=ombro*rho;q1=azimute+(ombro<0)*pi;Sr=r-dr;
        c=(Sr^2+Z^2-Ls^2-l(3)^2)/(2*Ls*l(3));
        if abs(c)>1+1e-10,continue,end
        c=max(-1,min(1,c));
        for sinal=[1 -1]
            beta=atan2(sinal*sqrt(max(0,1-c^2)),c);
            if hypot(Sr,Z)<1e-10 && abs(Ls-l(3))<1e-10
                theta=qAnterior(2)-delta; % (S,Z)=(0,0) com L*=l3: theta livre.
            else
                theta=atan2(Z,Sr)-atan2(l(3)*sin(beta),Ls+l(3)*cos(beta));
            end
            S(:,end+1)=[q1;theta+delta;beta-delta]; %#ok<AGROW>
            cotovelo(end+1)=sinal;ombros(end+1)=ombro; %#ok<AGROW>
        end
    end
    S=atan2(sin(S),cos(S));
    end

    function sim=excentricidade_padrao_rrr(cfg)
    % Verdadeiro quando os offsets sao os dos casos A/B/C do relatorio:
    % e1=[dr 0 0], e2=[0 0 dv], e3=0. Outros offsets usam a busca DLS.
    e1=[0;0;0];e2=e1;e3=e1;
    if isfield(cfg,'e1'),e1=cfg.e1(:);end
    if isfield(cfg,'e2'),e2=cfg.e2(:);end
    if isfield(cfg,'e3'),e3=cfg.e3(:);end
    sim=norm(e1(2:3))<1e-12 && norm(e2(1:2))<1e-12 && norm(e3)<1e-12;
    end
end
end
