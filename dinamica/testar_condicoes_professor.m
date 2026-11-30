function testar_condicoes_professor()
% Condicoes adicionais: altera parametros, estados e esforcos, nao so q.
rng(2511);nomes={'scara','esferico','cilindrico','antropomorfico','cartesiano'};
estados={[0;0;0],[pi;0;0],[0;pi/2;.2],[pi/2;-pi/2;0]};
for familia=1:5
 for k=1:24
  p=parametros_manipulador(nomes{familia});p.L=.1+2*rand(1,2);p.h=.2+rand;p.r0=.1+rand;
  p.massas=.05+20*rand(3,1);p.cm=.3*randn(3,3);
  for i=1:3
   [U,~]=qr(randn(3));v=.001+.1*rand(3,1);
   p.inercias(:,:,i)=U*diag([v(2)+v(3) v(1)+v(3) v(1)+v(2)])*U.';
  end
  % B acoplada simetrica PSD, fora da interface por-junta.
  A=randn(3);p.B=A.'*A;
  if mod(k,3)==0,p.gravidade=zeros(3,1);else,p.gravidade=randn(3,1)*9.81;end
  [R,~]=qr(randn(3));if det(R)<0,R(:,1)=-R(:,1);end
  p.base(1:3,1:3)=R;p.base(1:3,4)=randn(3,1);
  p.ferramenta(1:3,4)=[.2;-.1;.3];
  if strcmp(nomes{familia},'esferico'),p.d2=.2;end
  if strcmp(nomes{familia},'cilindrico')&&mod(k,2)==0,p.ordem='PRP';end
  r=criar_manipulador(nomes{familia},p);q=estados{mod(k-1,4)+1};
  dq=randn(3,1);ddq=randn(3,1);
  if mod(k,4)==0,dq=zeros(3,1);end
  if mod(k,5)==0,ddq=zeros(3,1);end
  cargas=repmat(struct('elo',1,'ponto',zeros(3,1),'forca',zeros(3,1),'momento',zeros(3,1)),1,3);
  for i=1:3
   cargas(i).elo=i;cargas(i).ponto=.2*randn(3,1);cargas(i).forca=30*randn(3,1);cargas(i).momento=3*randn(3,1);
  end
  cargas(3).ponto=p.ferramenta(1:3,4);Qdis=-.2*sign(dq);
  s=dinamica_manipulador(r,q,dq,ddq,cargas,Qdis);
  ne=newton_euler_dh(r,q,dq,ddq);perto(s.M*ddq+s.h+s.G,ne);
  perto(s.tau+s.Qext+s.Qdis,ne+s.D);
  perto(dinamica_direta(s.M,s.h,s.G,s.D,s.tau,s.Qext,s.Qdis),ddq);
  assert(dq.'*s.D>=-1e-10&&dq.'*Qdis<=0);
  perto(s.K,dq.'*s.M*dq/2);perto(2*s.Rayleigh,dq.'*s.D);
  % Potencial gravitacional por diferencas finitas, independente de G.
  Gfd=zeros(3,1);e=1e-6;
  for j=1:3
   delta=zeros(3,1);delta(j)=e;cp0=cinematica_dh(r,q+delta);cm0=cinematica_dh(r,q-delta);
   Gfd(j)=-sum(r.massas.'.*(r.gravidade.'*(cp0.pos_cm-cm0.pos_cm)))/(2*e);
  end
  assert(norm(Gfd-s.G,inf)<1e-6*max(1,norm(s.G,inf)));
  % Referencia independente da potencia: Jacobiano de ponto por diferencas finitas.
  e=1e-6;cp=cinematica_dh(r,q+e*dq);cm=cinematica_dh(r,q-e*dq);potencia=0;
  for i=1:3
   Tp=cp.T(:,:,i);Tm=cm.T(:,:,i);T=s.cinematica.T(:,:,i);
   vp=Tp(1:3,4)+Tp(1:3,1:3)*cargas(i).ponto;vm=Tm(1:3,4)+Tm(1:3,1:3)*cargas(i).ponto;
   W=((Tp(1:3,1:3)-Tm(1:3,1:3))/(2*e))*T(1:3,1:3).';
   omega=[W(3,2);W(1,3);W(2,1)];
   potencia=potencia+((vp-vm)/(2*e)).'*cargas(i).forca+omega.'*cargas(i).momento;
  end
  assert(abs(dq.'*s.Qext-potencia)<1e-6*max(1,abs(potencia)));
 end
 fprintf('%s: 24 casos especiais, B acoplada, 3 cargas, referencias e direta/inversa: OK\n',nomes{familia});
end
% Elo massless fisicamente coerente e sistema ainda com inercia efetiva.
p=parametros_manipulador('antropomorfico');p.massas(1)=0;p.inercias(:,:,1)=zeros(3);
r=criar_manipulador('antropomorfico',p);q=[.1;.3;-.2];v=[.2;-.1;.4];a=[.1;.2;.3];
s=dinamica_manipulador(r,q,v,a);perto(s.tau,newton_euler_dh(r,q,v,a));
perto(dinamica_direta(s.M,s.h,s.G,s.D,s.tau,s.Qext),a);
p.inercias(:,:,1)=eye(3);falha(@()criar_manipulador('antropomorfico',p));
p.massas(1)=-1;falha(@()criar_manipulador('antropomorfico',p));
% Jacobiano de ferramenta singular nao implica matriz M singular.
r=criar_manipulador('scara');q=zeros(3,1);s=dinamica_manipulador(r,q,v,a);
assert(rank(s.cinematica.Jv(:,:,3))<3);perto(dinamica_direta(s.M,s.h,s.G,s.D,s.tau,s.Qext),a);
% Inercia singular: inversa definida, direta sem solucao unica deve rejeitar.
p=parametros_manipulador('scara');p.massas(3)=0;p.inercias(:,:,3)=zeros(3);
r=criar_manipulador('scara',p);s=dinamica_manipulador(r,q,v,a);
falha(@()dinamica_direta(s.M,s.h,s.G,s.D,s.tau,s.Qext));
fprintf('Elos sem massa, dados impossiveis e duas singularidades distintas: OK\n');
% Equilibrio estatico com Coulomb informado (nao escolher sign(0)).
[Q,info]=atrito_coulomb(zeros(3,1),1,2,[.5;-.3;0]);
assert(isequal(Q,[.5;-.3;0])&&info.potencia==0);
falha(@()atrito_coulomb(0,1,2,3));
fprintf('Atrito estatico em equilibrio e limite excedido: OK\n');
[m,c,I]=agregar_carga_rigida(1,zeros(3,1),zeros(3),3,[2;0;0],zeros(3));
perto(m,4);perto(c,[1.5;0;0]);perto(I,diag([0 3 3]));
% Energia dos dois corpos versus corpo composto com velocidade angular arbitraria.
v=[.3;-.2;.1];w=[.2;.1;-.3];
K1=(norm(v)^2+3*norm(v+cross(w,[2;0;0]))^2)/2;
K2=(m*norm(v+cross(w,c))^2+w.'*I*w)/2;perto(K1,K2);
I1=diag([.2 .3 .4]);I2=diag([.1 .1 .2]);
[m,c,I]=agregar_carga_rigida(1,zeros(3,1),I1,3,[2;0;0],I2);
K1=(norm(v)^2+w.'*I1*w+3*norm(v+cross(w,[2;0;0]))^2+w.'*I2*w)/2;
K2=(m*norm(v+cross(w,c))^2+w.'*I*w)/2;perto(K1,K2);
falha(@()agregar_carga_rigida(-1,zeros(3,1),I1,3,zeros(3,1),I2));
falha(@()agregar_carga_rigida(1,zeros(3,1),diag([1 1 4]),3,zeros(3,1),I2));
fprintf('Carga rigida: CM, eixos paralelos e equivalencia de energia: OK\n');
for k=1:20
 p=parametros_stewart();p.base=p.base+.02*randn(3,6);p.plataforma=p.plataforma+.02*randn(3,6);
 p.massa=2+20*rand;p.cm=.05*randn(3,1);p.b=rand(6,1);p.k=5*rand(6,1);p.l0=.6*ones(6,1);
 [U,~]=qr(randn(3));p.inercia=U*diag([.2 .25 .3])*U.';
 q=[.03*randn(2,1);.8+.05*randn;.15*randn(3,1)];v=.2*randn(6,1);a=.3*randn(6,1);
 carga=struct('forca',randn(3,1)*10,'momento',randn(3,1),'ponto',randn(3,1)*.1);
 geometria=nucleo_stewart(p,q);Qdis=-.2*sign(geometria.J*v);
 t=dinamica_stewart(p,q,v,a,carga,Qdis);
 perto(t.forcas,t.referencia);perto(dinamica_direta_stewart(p,q,v,t.forcas,carga,Qdis),a);
 assert(norm(t.residuo_restricao,inf)<1e-10);
end
fprintf('Stewart: 20 geometrias/parametros adicionais e cadeia fechada: OK\nCONDICOES_PROFESSOR_APROVADAS\n');
end
function perto(a,b)
assert(norm(a-b,inf)<=1e-8*max(1,norm(b,inf)),'Conferencia de condicao especial falhou.');
end
function falha(fun)
ok=false;
try
 fun();
catch
 ok=true;
end;assert(ok,'Esperava rejeicao.');
end
