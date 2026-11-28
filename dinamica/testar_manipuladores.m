function testar_manipuladores()
% Testes numericos dos arquivos .m; sem toolboxes.
rng(41);
nomes={'scara','esferico','cilindrico','antropomorfico','cartesiano'};
for familia=1:numel(nomes)
 nome=nomes{familia};
 for amostra=1:20
  p=parametros_manipulador(nome);
  p.L=0.1+rand(1,2); p.h=rand(); p.r0=0.1+rand();
  if strcmp(nome,'esferico'), p.d2=.2*randn(); end
  p.massas=0.2+5*rand(3,1); p.cm=0.1*randn(3,3);
  for i=1:3
   % Tensor fisicamente realizavel, com produtos de inercia nao nulos.
   [U,~]=qr(randn(3)); v=0.001+0.03*rand(3,1);
   p.inercias(:,:,i)=U*diag([v(2)+v(3),v(1)+v(3),v(1)+v(2)])*U.';
  end
  p.B=diag(rand(3,1));
  R=rotacao_aleatoria(); p.base(1:3,1:3)=R; p.base(1:3,4)=randn(3,1);
  p.gravidade=9.81*randn(3,1); % tambem gravidade obliqua
  r=criar_manipulador(nome,p);
  q=randn(3,1); dq=randn(3,1); ddq=randn(3,1);
  s=dinamica_manipulador(r,q,dq,ddq);
  ref=newton_euler_dh(r,q,dq,ddq);
  compara(s.tau-s.D,ref,1e-10,'Lagrange versus Newton-Euler');
  compara(s.M,s.M.',1e-12,'Simetria de M');
  assert(min(eig(s.M))>0,'M nao definida positiva com dados fisicos.');
  dMt=zeros(3);
  for j=1:3, dMt=dMt+s.dM(:,:,j)*dq(j); end
  S=dMt-2*s.C; compara(S+S.',zeros(3),1e-10,'Identidade de energia');
  compara(s.H1+s.H2,s.h,1e-12,'H1+H2');
  volta=dinamica_direta(s.M,s.h,s.G,s.D,s.tau,s.Qext);
  compara(volta,ddq,1e-9,'Dinamica direta/inversa');
  % Jacobiano do CM por complex-step e velocidade angular por Rdot*R^T.
  for j=1:3
   qc=complex(q); qc(j)=qc(j)+1i*1e-20; cc=cinematica_dh(r,qc);
   for i=1:3
    compara(imag(cc.pos_cm(:,i))/1e-20,s.cinematica.Jv(:,j,i),1e-10,'Jacobiano linear');
    RR=s.cinematica.T(1:3,1:3,i); DR=imag(cc.T(1:3,1:3,i))/1e-20;
    W=DR*RR.';
    compara([W(3,2);W(1,3);W(2,1)],s.cinematica.Jw(:,j,i),1e-10,'Jacobiano angular');
   end
  end
  % Carga num elo intermediario; potencia por derivada do ponto aplicado.
  carga=struct('elo',2,'ponto',randn(3,1),'forca',randn(3,1),'momento',randn(3,1));
  sc=dinamica_manipulador(r,q,dq,ddq,carga);
  qc=complex(q)+1i*1e-20*dq; cc=cinematica_dh(r,qc);
  T=cc.T(:,:,2); vel=imag(T(1:3,4)+T(1:3,1:3)*carga.ponto)/1e-20;
  W=(imag(T(1:3,1:3))/1e-20)*s.cinematica.T(1:3,1:3,2).';
  om=[W(3,2);W(1,3);W(2,1)];
  compara(dq.'*sc.Qext,vel.'*carga.forca+om.'*carga.momento,1e-10,'Potencia externa');
  compara(sc.tau,s.tau-sc.Qext,1e-10,'Sinal da carga');
  % Matriz por aceleracoes unitarias em Newton-Euler, sem derivar K.
  if amostra==1
   Mne=zeros(3); Gne=newton_euler_dh(r,q,zeros(3,1),zeros(3,1));
   for j=1:3
    e=zeros(3,1); e(j)=1;
    Mne(:,j)=newton_euler_dh(r,q,zeros(3,1),e)-Gne;
   end
   compara(s.M,Mne,1e-10,'M por aceleracoes unitarias'); compara(s.G,Gne,1e-10,'Gravidade');
  end
 end
 fprintf('%s: 20 conjuntos de parametros/estados, Newton-Euler, energia e cargas: OK\n',nome);
end
% Referencias analiticas simples, independentes da DH.
p=parametros_manipulador('cartesiano'); r=criar_manipulador('cartesiano',p);
s=dinamica_manipulador(r,[.2;.1;.3],[.5;-.2;.1],zeros(3,1));
compara(s.M,diag([sum(p.massas),sum(p.massas(2:3)),p.massas(3)]),1e-12,'Cartesiano M analitica');
compara(s.h,zeros(3,1),1e-12,'Cartesiano sem Coriolis');
compara(s.G,[0;0;p.massas(3)*9.81],1e-12,'Cartesiano G analitica');
for k=1:numel(nomes)
 p=parametros_manipulador(nomes{k}); r=criar_manipulador(nomes{k},p);
 q=[.3;.4;.15]; c=cinematica_dh(r,q);
 switch nomes{k}
  case 'scara'
   pos=[p.L(1)*cos(q(1))+p.L(2)*cos(q(1)+q(2));p.L(1)*sin(q(1))+p.L(2)*sin(q(1)+q(2));p.h-q(3)];
  case 'esferico'
   pos=[(p.r0+q(3))*sin(q(2))*cos(q(1))-p.d2*sin(q(1));(p.r0+q(3))*sin(q(2))*sin(q(1))+p.d2*cos(q(1));p.h+(p.r0+q(3))*cos(q(2))];
  case 'cilindrico'
   if strcmp(r.tipo,'PRP')
    pos=[(p.r0+q(3))*cos(q(2));(p.r0+q(3))*sin(q(2));p.h+q(1)];
   else
    pos=[(p.r0+q(3))*cos(q(1));(p.r0+q(3))*sin(q(1));p.h+q(2)];
   end
  case 'antropomorfico'
   rho=p.L(1)*cos(q(2))+p.L(2)*cos(q(2)+q(3));
   pos=[rho*cos(q(1));rho*sin(q(1));p.h+p.L(1)*sin(q(2))+p.L(2)*sin(q(2)+q(3))];
  case 'cartesiano', pos=[q(1);q(2);p.h+q(3)];
 end
 compara(c.Tf(1:3,4),pos,1e-12,'Geometria da familia');
end
fprintf('Referencias analiticas das cinco geometrias e dinamica cartesiana: OK\n');
% Modelo DH arbitrario: offsets, eixos e sinais diferentes dos templates.
p=parametros_manipulador('scara'); r=criar_manipulador('scara',p);
r.tipo='PRP'; r.dh=[.2 .3 .12 .4;-.6 .2 .3 -.7;.9 .15 -.2 .8]; r.sentido=[-1;1;-1];
q=[.2;-.3;.1]; v=[.4;.2;-.1]; a=[-.2;.1;.5]; s=dinamica_manipulador(r,q,v,a);
compara(s.tau,newton_euler_dh(r,q,v,a),1e-10,'DH arbitraria PRP');
espera_erro(@() criar_manipulador('inexistente',p));
r.massas(1)=-1; espera_erro(@() dinamica_manipulador(r,q,v,a));
fprintf('DH arbitraria com offsets/sinais e rejeicao de dados invalidos: OK\n');
fprintf('TODOS_OS_MANIPULADORES_APROVADOS\n');
end
function R=rotacao_aleatoria()
[U,~]=qr(randn(3)); if det(U)<0, U(:,1)=-U(:,1); end; R=U;
end
function compara(a,b,tol,nome)
erro=norm(a-b,'fro'); escala=max([1,norm(a,'fro'),norm(b,'fro')]);
assert(erro<=tol*escala,sprintf('%s: erro relativo %.3g',nome,erro/escala));
end
function espera_erro(f)
falhou=false; try, f(); catch, falhou=true; end
assert(falhou,'Entrada invalida aceita.');
end
