function malha=superficies_workspace(cfg,Rpulso,comPulso)
% PAPEL DESTE ARQUIVO: Monta superficies limite das cadeias quando ha formula aplicavel.
% SE O PROFESSOR PERGUNTAR: O workspace depende de geometria, cursos e offsets; nos casos gerais
% usa-se aproximacao amostrada, identificada como tal.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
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
        if any(mx(1:2)-mn(1:2)<2*pi-1e-8) || abs(d(2))>1e-10,return,end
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
