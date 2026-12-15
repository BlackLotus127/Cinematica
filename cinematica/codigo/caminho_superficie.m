function [p,dp,d2p,normal,malha]=caminho_superficie(tipo,config,s)
% PAPEL DESTE ARQUIVO: Calcula posicao, derivadas e normal local na superficie parametrizada.
% SE O PROFESSOR PERGUNTAR: Cap. 2/3: em S(u,v), normal e proporcional a Su cross Sv; o
% movimento percorre uma curva UV, nao toda a superficie.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% CAMINHO_SUPERFICIE Curva parametrica sobre uma superficie em {F}.
% u(s),v(s) interpolam uvInicial/uvFinal. Angulos em radianos; medidas em m.
% A orientacao do TCP continua sendo uma entrada independente da tarefa.
persistent ultimaChave modelo
if nargin<2 || isempty(config),config=struct;end
if nargin<3,s=0;end
if (ischar(s) || isstring(s)) && strcmp(char(s),'grade')
    % Modo auxiliar da interface: amostra S(u,v) em todo o dominio para o
    % usuario clicar na superficie e escolher os extremos UV do percurso.
    p=gradeUV(char(tipo),config);dp=[];d2p=[];normal=[];malha=[];return
end
validateattributes(s,{'numeric'},{'real','finite','scalar','>=',0,'<=',1});
chave=struct('tipo',char(tipo),'config',config);
if isempty(ultimaChave) || ~isequaln(chave,ultimaChave)
    novo=normalizar(char(tipo),config);
    modelo=novo;ultimaChave=chave;
end
m=modelo;uv=m.uvInicial+s*(m.uvFinal-m.uvInicial);d=m.uvFinal-m.uvInicial;
[p,dp,d2p,normal]=avaliar(m,uv(1),uv(2),d);
if nargout>4
    if strcmp(m.tipo,'livre'),dom=m.dominio;else,dom=[0 2*pi;0 m.vmax];end
    [U,V]=meshgrid(linspace(dom(1,1),dom(1,2),25),linspace(dom(2,1),dom(2,2),19));
    P=zeros(3,numel(U));
    for k=1:numel(U),P(:,k)=posicao(m,U(k),V(k));end
    malha=struct('X',reshape(P(1,:),size(U)),'Y',reshape(P(2,:),size(U)),...
        'Z',reshape(P(3,:),size(U)),'tipo',m.tipo,'parametros',config);
end
end

function g=gradeUV(tipo,c)
% Grade (u,v) cobrindo o dominio inteiro; os extremos atuais sao trocados
% por valores validos so para montar o modelo.
dom=[0 2*pi;0 1];
if strcmp(erase(tipo,'superficie_'),'livre')
    if isfield(c,'dominio') && isequal(size(c.dominio),[2 2]),dom=c.dominio;end
    c.uvInicial=dom(:,1);c.uvFinal=dom(:,1)+(dom(:,2)-dom(:,1))/2;
else
    c.uvInicial=[0;0];c.uvFinal=[1e-3;1e-3];
end
m=normalizar(tipo,c);
if ~strcmp(m.tipo,'livre'),dom=[0 2*pi;0 m.vmax];else,dom=m.dominio;end
[U,V]=meshgrid(linspace(dom(1,1),dom(1,2),73),linspace(dom(2,1),dom(2,2),49));
P=zeros(3,numel(U));
for k=1:numel(U),P(:,k)=posicao(m,U(k),V(k));end
g=struct('U',U,'V',V,'X',reshape(P(1,:),size(U)),'Y',reshape(P(2,:),size(U)),...
    'Z',reshape(P(3,:),size(U)),'dominio',dom);
end

function m=normalizar(tipo,c)
tipo=erase(tipo,'superficie_');
if ~ismember(tipo,{'esfera','calota','elipsoide','toroide','livre'})
    error('robotica:SuperficieInvalida','Superficie desconhecida: %s.',tipo);
end
if ~isstruct(c) || ~isscalar(c),error('Parametros da superficie devem ser uma estrutura escalar.');end
m=c;m.tipo=tipo;
m=padrao(m,'centro',[.30;0;0]);m=padrao(m,'raios',[.05;.04;.03]);
m=padrao(m,'uvInicial',[0;.25]);m=padrao(m,'uvFinal',[2*pi;.75]);
m=padrao(m,'abertura',pi/3);m=padrao(m,'dominio',[0 2*pi;0 1]);
m=padrao(m,'expressoes',{'0.05*cos(u)','0.05*sin(u)','0.02*v+0.01*sin(2*u)'});
for nome={'centro','raios','uvInicial','uvFinal'}
    n=nome{1};tamanho=3;if startsWith(n,'uv'),tamanho=2;end
    validateattributes(m.(n),{'numeric'},{'real','finite','numel',tamanho},mfilename,n);
    valor=m.(n);m.(n)=valor(:);
end
if any(m.raios<=0),error('robotica:SuperficieInvalida','Raios/semieixos devem ser positivos.');end
if norm(m.uvFinal-m.uvInicial)<1e-12,error('A curva parametrica deve ter extremos UV distintos.');end
m.vmax=pi;
if strcmp(tipo,'calota')
    validateattributes(m.abertura,{'numeric'},{'real','finite','scalar','>',0,'<=',pi});m.vmax=m.abertura;
elseif strcmp(tipo,'toroide')
    if m.raios(1)<=m.raios(2),error('Toroide: raio maior R deve ser maior que o raio do tubo r.');end
    m.vmax=2*pi;
elseif strcmp(tipo,'livre')
    validateattributes(m.dominio,{'numeric'},{'real','finite','size',[2 2]});
    if any(m.dominio(:,1)>=m.dominio(:,2)),error('Dominio UV: minimos devem ser menores que maximos.');end
    if any(min(m.uvInicial,m.uvFinal)<m.dominio(:,1)-1e-10) || any(max(m.uvInicial,m.uvFinal)>m.dominio(:,2)+1e-10)
        error('O caminho UV deve permanecer dentro do dominio da superficie livre.');
    end
    if isstring(m.expressoes),m.expressoes=cellstr(m.expressoes);end
    if ~iscell(m.expressoes) || numel(m.expressoes)~=3,error('Informe tres expressoes x(u,v), y(u,v), z(u,v).');end
    m.funcoes=cell(1,3);
    for k=1:3,m.funcoes{k}=compilar(m.expressoes{k});end
end
if ~strcmp(tipo,'livre') && (min([m.uvInicial(2) m.uvFinal(2)])<0 || max([m.uvInicial(2) m.uvFinal(2)])>m.vmax+1e-10)
    error('Parametro v fora do intervalo [0, %.6g] da superficie.',m.vmax);
end
end

function [p,dp,d2p,n]=avaliar(m,u,v,d)
a=m.raios(1);b=m.raios(2);c=m.raios(3);du=d(1);dv=d(2);
if ismember(m.tipo,{'esfera','calota','elipsoide'})
    if ~strcmp(m.tipo,'elipsoide'),b=a;c=a;end
    x=[a*sin(v)*cos(u);b*sin(v)*sin(u);c*cos(v)];p=m.centro+x;
    dp=[a*(dv*cos(v)*cos(u)-du*sin(v)*sin(u));b*(dv*cos(v)*sin(u)+du*sin(v)*cos(u));-c*dv*sin(v)];
    d2p=[a*(-(du^2+dv^2)*sin(v)*cos(u)-2*du*dv*cos(v)*sin(u));...
        b*(-(du^2+dv^2)*sin(v)*sin(u)+2*du*dv*cos(v)*cos(u));-c*dv^2*cos(v)];
    n=[x(1)/a^2;x(2)/b^2;x(3)/c^2];n=n/norm(n);
elseif strcmp(m.tipo,'toroide')
    A=a+b*cos(v);AD=-b*sin(v)*dv;ADD=-b*cos(v)*dv^2;
    p=m.centro+[A*cos(u);A*sin(u);b*sin(v)];
    dp=[AD*cos(u)-A*sin(u)*du;AD*sin(u)+A*cos(u)*du;b*cos(v)*dv];
    d2p=[ADD*cos(u)-2*AD*sin(u)*du-A*cos(u)*du^2;ADD*sin(u)+2*AD*cos(u)*du-A*sin(u)*du^2;-b*sin(v)*dv^2];
    n=[cos(v)*cos(u);cos(v)*sin(u);sin(v)];
else
    p=posicao(m,u,v);duv=m.uvFinal-m.uvInicial;
    % Cinco pontos dentro do dominio; derivadas numericas somente no caso livre.
    s=dot([u;v]-m.uvInicial,duv)/dot(duv,duv);s=min(1,max(0,s));
    [nos,w1,w2]=pesos(s,0,1);P=zeros(3,5);
    for k=1:5,uv=m.uvInicial+nos(k)*duv;P(:,k)=posicao(m,uv(1),uv(2))-p;end
    dp=P*w1;d2p=P*w2;
    [nos,wu]=pesos(u,m.dominio(1,1),m.dominio(1,2));P=zeros(3,5);
    for k=1:5,P(:,k)=posicao(m,nos(k),v)-p;end
    Su=P*wu;
    [nos,wv]=pesos(v,m.dominio(2,1),m.dominio(2,2));
    for k=1:5,P(:,k)=posicao(m,u,nos(k))-p;end
    Sv=P*wv;n=cross(Su,Sv);
    if norm(Su)==0 || norm(Sv)==0 || norm(n)<=1e-9*norm(Su)*norm(Sv)
        error('robotica:SuperficieDegenerada','Superficie livre sem normal definida no ponto UV solicitado.');
    end
    n=n/norm(n);
end
if any(~isfinite([p;dp;d2p;n])) || ~isreal([p;dp;d2p;n]),error('Superficie gerou valores complexos ou nao finitos.');end
end

function p=posicao(m,u,v)
if strcmp(m.tipo,'livre')
    p=zeros(3,1);
    for k=1:3
        valor=m.funcoes{k}(u,v);
        if ~isnumeric(valor) || ~isscalar(valor) || ~isreal(valor) || ~isfinite(valor)
            error('robotica:ExpressaoInvalida','Expressao da superficie deve produzir um escalar real finito.');
        end
        p(k)=valor;
    end
    p=p+m.centro;
else
    [p,~,~,~]=avaliar(m,u,v,[0;0]);
end
end

function [nos,w1,w2]=pesos(x,lo,hi)
h=(hi-lo)*1e-3;base=min(max(x-2*h,lo),hi-4*h);nos=base+(0:4)*h;
a=(nos-x)/h;V=zeros(5);
for j=0:4,V(j+1,:)=a.^j;end
w1=(V\[0;1;0;0;0])/h;w2=(V\[0;0;2;0;0])/h^2;
end

function f=compilar(expr)
expr=char(expr);
if isempty(expr) || numel(expr)>300 || ~isempty(regexp(expr,'[^0-9A-Za-z_+*/^().,\s-]','once'))
    error('robotica:ExpressaoInvalida','Use somente expressoes aritmeticas em u,v e funcoes matematicas permitidas.');
end
semNumeros=regexprep(expr,'(?<![A-Za-z_])(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?','0');
nomes=regexp(semNumeros,'[A-Za-z_]\w*','match');
permitidos={'u','v','pi','sin','cos','tan','asin','acos','atan','atan2','sqrt','abs','exp','log','sinh','cosh','tanh','min','max'};
if any(~ismember(nomes,permitidos)),error('robotica:ExpressaoInvalida','Identificador nao permitido na expressao da superficie.');end
try
    f=str2func(['@(u,v)' expr]);
catch
    error('robotica:ExpressaoInvalida','Expressao matematica invalida.');
end
end

function c=padrao(c,nome,valor)
if ~isfield(c,nome) || isempty(c.(nome)),c.(nome)=valor;end
end
