function out = calcular_simbolico_dinamica(cfg,progresso)
% Equacoes parametricas: nao substitui dados numericos do painel.
% Modelos canonicos; cargas simbolicas no ponto padrao (livro) ou corpo final.
if nargin<2,progresso=[];end
assert(exist('sym','file')~=0||exist('sym','class')~=0,'A resolucao simbolica exige Symbolic Math Toolbox.');
if strcmp(cfg.fonte,'rrr6_integrado')
 out=rrr6_simbolico_parametrico('integrado',cfg.origem,progresso);return
end
persistent cache
if isempty(cache),cache=struct();end
if strcmp(cfg.fonte,'livro')
 chave=sprintf('livro_%d',cfg.numero);
elseif strcmp(cfg.fonte,'stewart')
 chave='stewart';
else
 assert(strcmp(cfg.fonte,'manipulador'),'Fonte simbolica invalida.');
 gl=numel(cfg.tipo);ordem='RPP';punho='ZYZ';
 if isfield(cfg.parametros,'ordem'),ordem=cfg.parametros.ordem;end
 if strcmp(cfg.nome,'antropomorfico'),punho='XYX';end
 if gl==6&&isfield(cfg.parametros,'punho'),punho=cfg.parametros.punho;end
 chave=sprintf('%s_%d_%s_%s',cfg.nome,gl,ordem,punho);
end
if isfield(cache,chave),out=cache.(chave);return;end
if strcmp(cfg.fonte,'manipulador')&&strcmp(cfg.nome,'antropomorfico')&&gl==6&&strcmp(punho,'XYX')
 out=rrr6_simbolico_parametrico('canonico',struct,progresso);cache.(chave)=out;return
end
parametros=cell(0,3);aux=sym(zeros(0,1));expAux=aux;descrAux={};unAux={};grupos={[],[],[]};
if strcmp(cfg.fonte,'livro')
 informar('Derivando o exemplo do livro com parametros livres...');
 s=modelo_cap4(cfg.numero);n=numel(s.q);tipo=cfg.tipo;
 if cfg.numero>=4
  campos={'M','C','H1','H2','h','G','K','P','Q'};
  for i=1:numel(campos),s.(campos{i})=simplify(subs(s.(campos{i}),s.inercias,s.barras));end
 end
 Jv=jacobian(s.ponto_carga,s.q);Jw=s.Jangular;
 referencia=resposta_livro(cfg.numero,s);verifica_zero(s.Q-referencia,'Equacao simbolica diverge do livro.');
 nome=sprintf('Exemplo 4.%d - equacao do livro',cfg.numero);
 nomes=configuracao_dinamica('livro',cfg.numero);nomes=nomes.campos;
 for i=1:numel(nomes)
  np=nomes{i};un='m';descricao='Comprimento do exemplo';
  if any(strcmp(np,{'m','m1','m2'})),un='kg';descricao='Massa do exemplo';end
  if strcmp(np,'g'),un='m/s^2';descricao='Modulo da gravidade (eixo vertical do livro)';end
  if strcmp(np,'k'),un='N/m';descricao='Rigidez da mola';end
  parametro(np,descricao,un);
 end
 notas={'Carrinho horizontal e mola; um grau de liberdade.', ...
  'Carrinho e massa pendular; mola e gravidade.', ...
  'Duas massas nas pontas; hastes ideais sem massa; zero angular vertical.', ...
  'Elos distribuidos uniformes; Icm=m*l^2/12; zero angular horizontal.', ...
  'Braco polar; r e distancia ate o CM; barras uniformes, Icm=m*l^2/12.'};
 nota=[notas{cfg.numero} ' A equacao base nao inclui atrito ou cargas extras. ' ...
  'Na extensao, a carga simbolica atua no ponto padrao do exemplo, nao no ponto numerico da aba Cargas.'];
else
 if strcmp(cfg.fonte,'stewart')
  [s,Jv,Jw,tipo,nome,nota]=stewart();n=6;
 else
  [s,Jv,Jw,tipo,nome,nota]=serial();n=numel(tipo);
 end
 referencia=sym([]);
end
informar('Organizando parcelas e cargas simbolicas...');
% Extensao explicita opcional; nao contamina a equacao base do livro.
b=sym(zeros(n,1));Qd=sym(zeros(n,1));
for i=1:n
 unB='N*s/m';unQ='N';descB='Coeficiente viscoso; fisicamente nao negativo';descQ='Esforco adicional aplicado, separado do viscoso';
 if strcmp(cfg.fonte,'stewart')
  descB='Coeficiente viscoso axial da perna';descQ='Forca axial adicional aplicada na perna';
 elseif tipo(i)=='R'
  unB='N*m*s/rad';
  unQ='N*m';
 end
 b(i)=parametro(sprintf('b_%d',i),descB,unB);
 Qd(i)=parametro(sprintf('Qdis_%d',i),descQ,unQ);
end
F=sym(zeros(3,1));mom=F;
for i=1:3
 F(i)=parametro(sprintf('Fext_%d',i),'Componente da forca externa','N');
 mom(i)=parametro(sprintf('Mext_%d',i),'Componente do momento livre externo','N*m');
end
s.Jv=Jv;s.Jw=Jw;s.Qext=Jv.'*F+Jw.'*mom;
if strcmp(cfg.fonte,'stewart')
 s.D=s.J.'*(b.*(s.J*s.dq));s.Qdis=s.J.'*Qd;
 nota=[nota ' As forcas axiais sao a solucao do sistema J.''*f=Q_completo; nao se expande a inversa simbolica de J.'];
else
 s.D=b.*s.dq;s.Qdis=Qd;
end
if strcmp(cfg.fonte,'stewart'),s.Rayleigh=sum(b.*(s.J*s.dq).^2)/2;else,s.Rayleigh=s.dq.'*s.D/2;end;s.tau=s.Q+s.D-s.Qext-s.Qdis;
s.inercia=s.M*s.ddq;s.L=s.K-s.P;
out=struct('nome',nome,'fonte',cfg.fonte,'tipo',tipo,'s',s,'parametros',{parametros}, ...
 'referencia',referencia,'nota',nota, ...
 'auxiliares',struct('simbolos',aux,'expressoes',expAux,'descricao',{descrAux},'unidade',{unAux},'grupos',{grupos}), ...
 'aviso','Parametros livres: os numeros das tabelas nao sao substituidos aqui. O resultado numerico permanece na janela original.');
cache.(chave)=out;
 function v=auxiliar(nome,expr,descricao,unidade,grupo)
  v=sym(nome,'real');aux(end+1,1)=v;expAux(end+1,1)=expr;
  descrAux{end+1}=descricao;unAux{end+1}=unidade;grupos{grupo}(end+1)=numel(aux);
 end
 function informar(mensagem)
  if ~isempty(progresso),progresso(mensagem);end
 end
 function v=parametro(nome,descricao,unidade)
  v=sym(nome,'real');
  if isempty(parametros)||~any(strcmp(parametros(:,1),nome)),parametros(end+1,:)={nome,descricao,unidade};end
 end
 function [s,Jv,Jw,tipo,nome,nota]=serial()
  p=parametros_manipulador(cfg.nome,gl);p.h=0;p.r0=0;p.L=[0 0];p.d2=0;
  if strcmp(cfg.nome,'cilindrico'),p.ordem=ordem;end
  if gl==6,p.punho=punho;end
  r=criar_manipulador(cfg.nome,p);tipo=r.tipo;n=numel(tipo);
  q=vetor_real('q',n);v=vetor_real('dq',n);a=vetor_real('ddq',n);
  dh=sym(r.dh,'r');
  % Substitui angulos estruturais por multiplos exatos de pi/2.
  for j=1:n
   dh(j,1)=sym(round(r.dh(j,1)/(pi/2)))*sym(pi)/2;
   dh(j,4)=sym(round(r.dh(j,4)/(pi/2)))*sym(pi)/2;
  end
  h=parametro('h','Deslocamento fixo da familia','m');
  switch cfg.nome
   case 'scara'
    dh(1,2)=h;dh(1,3)=parametro('L1','Comprimento do primeiro braco','m');dh(2,3)=parametro('L2','Comprimento do segundo braco','m');
   case 'antropomorfico'
    dh(1,2)=h;dh(2,3)=parametro('L1','Comprimento do primeiro braco','m');dh(3,3)=parametro('L2','Comprimento do segundo braco','m');
   case 'esferico'
    dh(1,2)=h;dh(2,2)=parametro('d2','Offset lateral','m');dh(3,2)=parametro('r0','Offset radial','m');
   case 'cilindrico'
    dh(1,2)=h;dh(3,2)=parametro('r0','Offset radial','m');
  end
  T=sym(r.base,'r');if strcmp(cfg.nome,'cartesiano'),T(3,4)=h;end
  g=sym(zeros(3,1));for j=1:3,g(j)=parametro(sprintf('g_%d',j),'Gravidade na base canonica','m/s^2');end
  Jo=sym(zeros(3,n));Jomega=Jo;
  potencialSerial=sym(0);
  hb=sym(zeros(n,1));Gb=hb;wb=sym(zeros(3,1));ab=wb;aob=wb;
  passos=cell(n,1);massas=passos;centros=passos;inercias=passos;
  for j=1:n
   informar(sprintf('Corpo %d/%d: jacobianos, inercia e esforcos simbolicos...',j,n));
   th=dh(j,1);d=dh(j,2);al=dh(j,4);aa=dh(j,3);sg=r.sentido(j);
   if tipo(j)=='R',th=th+sg*q(j);else,d=d+sg*q(j);end
   pre=sym(r.pre_rotacoes(:,:,j));A=transformacao_dh(th,d,aa,al);Rt=pre*A(1:3,1:3);
   anterior=Rt.'*Jomega;
   desloc=[aa;d*sin(al);d*cos(al)];
   Jo=Rt.'*Jo-cruz(desloc)*anterior;Jomega=anterior;
   if tipo(j)=='R'
    Jomega(:,j)=Jomega(:,j)+sg*[0;sin(al);cos(al)];
    Jo(:,j)=Jo(:,j)+sg*[0;aa*cos(al);-aa*sin(al)];
   else
    Jo(:,j)=Jo(:,j)+sg*[0;sin(al);cos(al)];
   end
   T(1:3,1:3)=T(1:3,1:3)*pre;T=T*A;R=T(1:3,1:3);
   c=sym(zeros(3,1));for k=1:3,c(k)=parametro(sprintf('c%d_%d',j,k),sprintf('Coordenada do CM do corpo %d nos eixos DH',j),'m');end
   massa=parametro(sprintf('m_%d',j),sprintf('Massa do corpo %d',j),'kg');
   I=tensor(sprintf('I%d',j));Jc=Jo-cruz(c)*Jomega;
   Sv=sg*[sym(0);sin(al);cos(al)];Sw=sym(zeros(3,1));
   if tipo(j)=='R',Sw=Sv;Sv=sg*[sym(0);aa*cos(al);-aa*sin(al)];end
   passos{j}=struct('R',Rt,'tp',pre*[aa*cos(th);aa*sin(th);d],'tl',desloc,'t2',aa^2+d^2,'Sv',Sv,'Sw',Sw);
   massas{j}=massa;centros{j}=c;inercias{j}=I;
   potencialSerial=potencialSerial-massa*g.'*(T(1:3,4)+R*c);
   % Bias por Newton-Euler local: conserva produtos fatorados, sem derivar M.
   wp=Rt.'*wb;ap=Rt.'*ab;ao=Rt.'*aob;eixo=sg*[sym(0);sin(al);cos(al)];
   if tipo(j)=='R'
    wi=wp+eixo*v(j);ai=ap+cross(wp,eixo*v(j));
    ao=ao+cross(ai,desloc)+cross(wi,cross(wi,desloc));
   else
    wi=wp;ai=ap;ao=ao+cross(ai,desloc)+cross(wi,cross(wi,desloc))+2*cross(wi,eixo*v(j));
   end
   acm=ao+cross(ai,c)+cross(wi,cross(wi,c));
   hb=hb+Jc.'*(massa*acm)+Jomega.'*(I*ai+cross(wi,I*wi));
   Gb=Gb-Jc.'*(massa*(R.'*g));wb=wi;ab=ai;aob=ao;
  end
  % Forma local evita multiplicar R*I*R' e depois cancelar R'*R.
  % Nenhuma simplificacao global custosa em modelos de seis juntas.
  informar('Montando M, C e termos de velocidade. Em 6 GL esta etapa pode demorar...');
  M=massa_simbolica_composta(passos,massas,centros,inercias);
  s=montar_termos_simbolicos(q,v,a,M,potencialSerial,hb,Gb,@informar);
  pe=sym(zeros(3,1));for k=1:3,pe(k)=parametro(sprintf('pe_%d',k),'Ponto da carga no corpo final (eixos DH)','m');end
  Jv=R*(Jo-cruz(pe)*Jomega);Jw=R*Jomega;
  nome=sprintf('%s - %d GL - parametrico',cfg.nome,n);
  nota=['Familia canonica, base fixa. Massas, CM, tensores e geometria livres; g e cargas nos eixos dessa base. ' ...
   'A carga simbolica atua no corpo final em pe. Outras geometrias exigem outro modelo.'];
 end
 function I=tensor(prefixo)
  nomes={'xx','yy','zz','xy','xz','yz'};u=sym(zeros(6,1));
  for k=1:6,u(k)=parametro([prefixo '_' nomes{k}],'Elemento do tensor no CM, nos eixos locais','kg*m^2');end
  I=[u(1) u(4) u(5);u(4) u(2) u(6);u(5) u(6) u(3)];
 end
 function [s,Jv,Jw,tipo,nome,nota]=stewart()
  q=vetor_real('q',6);v=vetor_real('dq',6);a=vetor_real('ddq',6);
  ph=q(4);th=q(5);ps=q(6);
  R=rz(ps)*ry(th)*rx(ph);
  E=[rz(ps)*ry(th)*[1;0;0] rz(ps)*[0;1;0] [0;0;1]];
  zz=sym(0);um=sym(1);
  Eb=[um zz -sin(th);zz cos(ph) sin(ph)*cos(th);zz -sin(ph) cos(ph)*cos(th)];
  c=sym(zeros(3,1));g=c;pe=c;
  for k=1:3
   c(k)=parametro(sprintf('c_%d',k),'CM da plataforma em eixos locais','m');
   g(k)=parametro(sprintf('g_%d',k),'Gravidade global','m/s^2');
   pe(k)=parametro(sprintf('pe_%d',k),'Ponto da carga em eixos da plataforma','m');
  end
  massa=parametro('m','Massa da plataforma e carga rigida','kg');I=tensor('Icm');
  Jc=[sym(eye(3)) -cruz(R*c)*E];
  acoplamento=-massa*R*cruz(c)*Eb;
  Iorigem=I+massa*((c.'*c)*sym(eye(3))-c*c.');
  M=[massa*sym(eye(3)) acoplamento;acoplamento.' Eb.'*Iorigem*Eb];
  P=-massa*g.'*(q(1:3)+R*c);J=sym(zeros(6));l=sym(zeros(6,1));
  Gb=-Jc.'*(massa*g);
  for j=1:6
   informar(sprintf('Stewart: restricao geometrica da perna %d/6...',j));
   B=sym(zeros(3,1));A=B;
   for k=1:3
    B(k)=parametro(sprintf('B%d_%d',j,k),'Fixacao na base','m');
    A(k)=parametro(sprintf('A%d_%d',j,k),'Fixacao local na plataforma','m');
   end
   rpExpr=R*A;rp=sym(zeros(3,1));
   for k=1:3,rp(k)=auxiliar(sprintf('r%d_%d',j,k),rpExpr(k),'Fixacao relativa global R*A','m',1);end
   dist=q(1:3)-B;
   l(j)=auxiliar(sprintf('ell_%d',j),sqrt(dist.'*dist+A.'*A+2*dist.'*rp),'Comprimento geometrico da perna; depende de q','m',2);
   u=sym(zeros(3,1));
   for k=1:3,u(k)=auxiliar(sprintf('u%d_%d',j,k),(dist(k)+rp(k))/l(j),'Direcao unitaria da perna; depende de q','1',3);end
   J(j,:)=[u.' cross(rp,u).'*E];
   ks=parametro(sprintf('k_%d',j),'Rigidez axial da mola opcional','N/m');
   l0=parametro(sprintf('l0_%d',j),'Comprimento livre da mola','m');
   P=P+ks*(l(j)-l0)^2/2;Gb=Gb+J(j,:).'*ks*(l(j)-l0);
  end
  informar('Stewart: montando dinamica da plataforma e potenciais...');
  wc=Eb*v(4:6);alc=jacobian(wc,q)*v;
  informar('Stewart: formando os esforcos inerciais...');
  acmLocal=cross(alc,c)+cross(wc,cross(wc,c));
  hb=[massa*R*acmLocal;Eb.'*(I*alc+cross(wc,I*wc)+cross(c,massa*acmLocal))];
  s=montar_termos_simbolicos(q,v,a,M,P,hb,Gb,@informar);s.J=J;s.comprimentos=l;s.Jphi=[J -sym(eye(6))];
  Jv=[sym(eye(3)) -cruz(R*pe)*E];Jw=[sym(zeros(3)) E];
  tipo='PPPRRR';nome='Stewart 6-UPS - parametrica';
  nota=['Modelo reduzido de plataforma rigida; pernas ideais sem massa. q=[x;y;z;roll;pitch;yaw], R=Rz*Ry*Rx. ' ...
   'r, ell e u sao abreviacoes dependentes de q: consulte Definicoes auxiliares, nao sao parametros independentes.'];
 end
end
function A=cruz(v),z=sym(0);A=[z -v(3) v(2);v(3) z -v(1);-v(2) v(1) z];end
function R=rx(a),z=sym(0);u=sym(1);R=[u z z;z cos(a) -sin(a);z sin(a) cos(a)];end
function R=ry(a),z=sym(0);u=sym(1);R=[cos(a) z sin(a);z u z;-sin(a) z cos(a)];end
function R=rz(a),z=sym(0);u=sym(1);R=[cos(a) -sin(a) z;sin(a) cos(a) z;z z u];end

function v=vetor_real(prefixo,n)
% Construtores explicitos nao reescrevem o workspace/cache como assume sem saida.
v=sym(zeros(n,1));
for k=1:n,v(k)=sym(sprintf('%s%d',prefixo,k),'real');end
end
