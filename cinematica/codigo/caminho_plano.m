function [p,dp,d2p,normal]=caminho_plano(tipo,pInicial,pf,c,s,pontos,superficie)
% PAPEL DESTE ARQUIVO: Calcula p(s), dp/ds e d2p/ds2 da curva em {F}.
% SE O PROFESSOR PERGUNTAR: Cap. 5: separar caminho geometrico do perfil temporal; v=(dp/ds)*sd
% e a=(d2p/ds2)*sd^2+(dp/ds)*sdd.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% CAMINHO_PLANO Geometrias 2D expressas no plano local {F}.
% 'reta_parabola_reta' e um caminho GEOMETRICO composto, nao o perfil LSPB.
% s varia de 0 a 1. dp e d2p sao derivadas em relacao a s; o perfil
% temporal fornece s_ponto e s_dois_pontos ao planejador.

if nargin<6,pontos=[];end
if nargin<7,superficie=struct;end
normal=[0;0;1];s=min(1,max(0,s));
if startsWith(char(tipo),'superficie_')
    [p,dp,d2p,normal]=caminho_superficie(tipo,superficie,s);return
end
pInicial=pInicial(:);pf=pf(:);c=c(:);
if any(abs([pInicial(3) pf(3) c(3)])>1e-10)
    error('Pi, Pf e C devem ter z_F=0.');
end
switch lower(char(tipo))
    case 'reta'
        dp=pf-pInicial;p=pInicial+s*dp;d2p=zeros(3,1);
    case {'polilinha','varias_retas'}
        [p,dp,d2p]=avaliarPolilinha(pontos,s);
    case 'curva_interpolada'
        [p,dp,d2p]=avaliarCurvaInterpolada(pontos,s);
    case 'elipse'
        a=pInicial-c;b=pf-c;
        if any(~isfinite([a;b])) || ~isreal([a;b]) || norm(a)<1e-10 || norm(b)<1e-10
            error('Elipse: Pi e Pf devem definir semieixos reais finitos e nao nulos a partir de C.');
        end
        if abs(dot(a,b))>1e-8*norm(a)*norm(b)
            error('Elipse: os vetores Pi-C e Pf-C devem ser perpendiculares.');
        end
        theta=2*acos(-1)*s;
        p=c+a*cos(theta)+b*sin(theta);
        dp=2*acos(-1)*(-a*sin(theta)+b*cos(theta));
        d2p=-(2*acos(-1))^2*(a*cos(theta)+b*sin(theta));
    case {'triangulo','quadrado','hexagono'}
        tipos={'triangulo','quadrado','hexagono'};lados=[3 4 6];
        n=lados(strcmpi(char(tipo),tipos));
        a=pInicial-c;
        if any(~isfinite(a)) || ~isreal(a) || norm(a)<1e-10
            error('Poligono regular: Pi deve ser um vertice finito distinto do centro C.');
        end
        b=[-a(2);a(1);0];angulos=(0:n)*2*acos(-1)/n;
        P=c+a*cos(angulos)+b*sin(angulos);P(:,end)=P(:,1);
        [p,dp,d2p]=avaliarSegmentosComParada(P,s);
    case 'polilinha_com_paradas'
        [p,dp,d2p]=avaliarSegmentosComParada(pontos,s);
    case 'parabola'
        p=(1-s)^2*pInicial+2*(1-s)*s*c+s^2*pf;
        dp=2*(1-s)*(c-pInicial)+2*s*(pf-c);
        d2p=2*(pf-2*c+pInicial);
    case {'reta_parabola_reta','rpr'}
        % Com duracoes 0.3/0.4/0.3, a fracao 0.6 iguala dp/ds
        % nos dois encontros. A fracao antiga 0.35 criava salto de velocidade.
        a=pInicial+.60*(c-pInicial);b=pf+.60*(c-pf);
        if s<=.3
            p=pInicial+(s/.3)*(a-pInicial);dp=(a-pInicial)/.3;d2p=zeros(3,1);
        elseif s<.7
            u=(s-.3)/.4;
            p=(1-u)^2*a+2*(1-u)*u*c+u^2*b;
            dp=(2*(1-u)*(c-a)+2*u*(b-c))/.4;
            d2p=2*(b-2*c+a)/(.4^2);
        else
            p=b+((s-.7)/.3)*(pf-b);dp=(pf-b)/.3;d2p=zeros(3,1);
        end
    case 'arco'
        [centro,raio,theta0,delta]=arcoPorTresPontos(pInicial,pf,c);
        theta=theta0+s*delta;
        p=[centro+raio*[cos(theta);sin(theta)];0];
        dp=raio*delta*[-sin(theta);cos(theta);0];
        d2p=raio*delta^2*[-cos(theta);-sin(theta);0];
    case {'circunferencia','circulo'}
        raio=norm(pInicial(1:2)-c(1:2));
        if raio<1e-10,error('Para a circunferencia, Pi deve ser diferente do centro C.');end
        theta0=atan2(pInicial(2)-c(2),pInicial(1)-c(1));theta=theta0+2*acos(-1)*s;
        p=[c(1:2)+raio*[cos(theta);sin(theta)];0];
        dp=raio*2*acos(-1)*[-sin(theta);cos(theta);0];
        d2p=raio*(2*acos(-1))^2*[-cos(theta);-sin(theta);0];
    otherwise
        error('Caminho geometrico invalido: reta, polilinha, curva_interpolada, polilinha_com_paradas, arco, circunferencia, elipse, triangulo, quadrado ou hexagono.');
end
end

function [p,dp,d2p]=avaliarPolilinha(P,s)
if size(P,1)~=3 || size(P,2)<2,error('A polilinha deve ser uma matriz 3xN, com N >= 2.');end
if any(abs(P(3,:))>1e-10),error('Os pontos da polilinha devem ter z_F=0.');end
trechos=diff(P,1,2);comprimentos=sqrt(sum(trechos.^2,1));
if any(comprimentos<1e-10),error('A polilinha nao pode conter dois pontos consecutivos iguais.');end
total=sum(comprimentos);acumulado=[0 cumsum(comprimentos)]/total;
if s>=1
    i=numel(comprimentos);u=1;
else
    i=find(s<acumulado(2:end),1,'first');
    if isempty(i),i=numel(comprimentos);end
    u=(s-acumulado(i))/(acumulado(i+1)-acumulado(i));
end
p=P(:,i)+u*trechos(:,i);
dp=trechos(:,i)/(acumulado(i+1)-acumulado(i));
d2p=zeros(3,1);
end

function [centro,raio,theta0,delta]=arcoPorTresPontos(pInicial,pf,c)
a=pInicial(1:2);b=pf(1:2);m=c(1:2);
den=2*(a(1)*(b(2)-m(2))+b(1)*(m(2)-a(2))+m(1)*(a(2)-b(2)));
if abs(den)<1e-10,error('Para o arco, Pi, Pf e C devem ser nao colineares.');end
aa=sum(a.^2);bb=sum(b.^2);mm=sum(m.^2);
cx=(aa*(b(2)-m(2))+bb*(m(2)-a(2))+mm*(a(2)-b(2)))/den;
cy=(aa*(m(1)-b(1))+bb*(a(1)-m(1))+mm*(b(1)-a(1)))/den;
centro=[cx;cy];raio=norm(a-centro);theta0=atan2(a(2)-cy,a(1)-cx);
thetaC=atan2(m(2)-cy,m(1)-cx);thetaF=atan2(b(2)-cy,b(1)-cx);
volta=2*acos(-1);
deltaCCW=mod(thetaF-theta0,volta);deltaC=mod(thetaC-theta0,volta);
if deltaC<=deltaCCW
    delta=deltaCCW;
else
    delta=deltaCCW-volta;
end
end

function [p,dp,d2p]=avaliarCurvaInterpolada(P,s)
% Spline cubica not-a-knot, parametrizada pela distancia acumulada dos
% segmentos (nao pelo comprimento de arco exato). C2 nos nos internos;
% dois pontos produzem uma reta e tres pontos uma parabola. Nao impomos
% parada nos pontos nem continuidade de jerk. Pode haver overshoot.
if ~isnumeric(P) || ~isreal(P) || ~ismatrix(P) || size(P,1)~=3 || size(P,2)<2 || any(~isfinite(P(:)))
    error('A curva precisa de pontos finitos reais em uma matriz 3xN, N >= 2.');
end
if any(abs(P(3,:))>1e-10),error('Os pontos da curva devem ter z_F=0.');end
comprimentos=sqrt(sum(diff(P,1,2).^2,1));
if any(comprimentos<1e-10),error('A curva nao pode conter pontos consecutivos iguais.');end
nos=[0 cumsum(comprimentos)];nos=nos/nos(end);
p=zeros(3,1);dp=p;d2p=p;
for j=1:2
    pp=spline(nos,P(j,:));
    [quebras,coef]=unmkpp(pp);
    ordem=size(coef,2);
    coefD=coef(:,1:end-1).*(ordem-1:-1:1);
    p(j)=ppval(pp,s);
    dp(j)=ppval(mkpp(quebras,coefD),s);
    if ordem>2
        coefDD=coefD(:,1:end-1).*(ordem-2:-1:1);
        d2p(j)=ppval(mkpp(quebras,coefDD),s);
    end
end
end

function [p,dp,d2p]=avaliarSegmentosComParada(P,s)
% Mantem os segmentos retos com velocidade e aceleracao nulas em cada
% vertice. Interpolacao quintica local; tempo relativo proporcional ao
% comprimento dos segmentos no parametro s. Nao garante jerk continuo.
if ~isnumeric(P) || ~isreal(P) || ~ismatrix(P) || size(P,1)~=3 || size(P,2)<2 || any(~isfinite(P(:)))
    error('Caminho com paradas precisa de uma matriz 3xN real finita, N >= 2.');
end
if any(abs(P(3,:))>1e-10),error('Os pontos devem ter z_F=0.');end
comprimentos=sqrt(sum(diff(P,1,2).^2,1));
if any(comprimentos<1e-10),error('Pontos consecutivos devem ser distintos.');end
nos=[0 cumsum(comprimentos)];nos=nos/nos(end);
i=find(s<nos(2:end),1,'first');
if isempty(i),i=numel(comprimentos);end
h=nos(i+1)-nos(i);u=(s-nos(i))/h;
w=10*u^3-15*u^4+6*u^5;
dw=30*u^2*(1-u)^2/h;
ddw=60*u*(1-u)*(1-2*u)/h^2;
d=P(:,i+1)-P(:,i);
p=P(:,i)+w*d;dp=dw*d;d2p=ddw*d;
end
