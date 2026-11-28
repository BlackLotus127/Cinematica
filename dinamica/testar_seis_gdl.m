function testar_seis_gdl()
% Modelos completos de corpos rigidos: DH, punhos e dinamica 3/4/6 GDL.
rng(6125);nomes={'scara','esferico','cilindrico','antropomorfico','cartesiano'};
for gl=[4 6]
 for j=1:5
  nome=nomes{j};p=parametros_manipulador(nome,gl);r=criar_manipulador(nome,p);
  q=[.3;.4;.2;.2;-.3;.15];q=q(1:gl);z=zeros(gl,1);
  % Orientacao/posicao da ferramenta por uma construcao independente do punho.
  p3=parametros_manipulador(nome);r3=criar_manipulador(nome,p3);c3=cinematica_dh(r3,q(1:3));
  c=cinematica_dh(r,q);Ra=c3.T(:,:,3);R=Ra(1:3,1:3);
  if gl==4,W=rz(q(4));elseif strcmp(nome,'antropomorfico'),W=rx(q(4))*ry(q(5))*rx(q(6));
  else,W=rz(q(4))*ry(q(5))*rz(q(6));end
  perto(c.Tf(1:3,1:3),R*W);
  perto(c.Tf(1:3,4),c3.Tf(1:3,4));
  % Compensacao do referencial final tambem vale com TCP deslocado/girado.
  p.ferramenta(1:3,4)=[.12;-.03;.04];p.ferramenta(1:3,1:3)=ry(.25);
  rt=criar_manipulador(nome,p);ct=cinematica_dh(rt,q);
  perto(ct.Tf(1:3,4),c3.Tf(1:3,4)+R*W*p.ferramenta(1:3,4));
  perto(ct.Tf(1:3,1:3),R*W*p.ferramenta(1:3,1:3));
  for k=1:12
   p=parametros_manipulador(nome,gl);p.massas=.1+3*rand(gl,1);p.cm=.1*randn(3,gl);
   for i=1:gl
    [U,~]=qr(randn(3));v=.001+.03*rand(3,1);
    p.inercias(:,:,i)=U*diag([v(2)+v(3) v(1)+v(3) v(1)+v(2)])*U.';
   end
   A=randn(gl);p.B=A.'*A;
   p.gravidade=randn(3,1)*9.81;if mod(k,4)==0,p.gravidade=zeros(3,1);end
   [R,~]=qr(randn(3));if det(R)<0,R(:,1)=-R(:,1);end
   p.base(1:3,1:3)=R;p.base(1:3,4)=randn(3,1);p.ferramenta(1:3,4)=[.1;.03;-.02];
   if strcmp(nome,'cilindrico')&&mod(k,2)==0,p.ordem='PRP';end
   r=criar_manipulador(nome,p);q=randn(gl,1);v=randn(gl,1);a=randn(gl,1);
   if k==1,q(:)=0;end % inclui singularidade de orientacao sem confundir com M
   if k==2,v(:)=0;end
   carga=struct('elo',gl,'ponto',r.ferramenta(1:3,4),'forca',randn(3,1)*10,'momento',randn(3,1));
   carga(2)=struct('elo',4,'ponto',[.02;.03;-.01],'forca',randn(3,1),'momento',randn(3,1));
   Qdis=-.2*sign(v);s=dinamica_manipulador(r,q,v,a,carga,Qdis);
   assert(isequal(size(s.M),[gl gl])&&min(eig(s.M))>0);
   perto(s.M,s.M.');perto(s.tau+s.Qext+s.Qdis-s.D,newton_euler_dh(r,q,v,a));
   perto(dinamica_direta(s.M,s.h,s.G,s.D,s.tau,s.Qext,s.Qdis),a);
   Md=zeros(gl);for i=1:gl,Md=Md+s.dM(:,:,i)*v(i);end
   S=Md-2*s.C;perto(S+S.',zeros(gl));perto(s.h,s.H1+s.H2);
   perto(s.K,v.'*s.M*v/2);assert(v.'*s.D>=-1e-10);
   % Potencia externa por derivada direta da transformacao (nao do Jacobiano).
   cc=cinematica_dh(r,q+1i*1e-20*v);pot=0;
   for i=1:2
    elo=carga(i).elo;T=s.cinematica.T(:,:,elo);Tc=cc.T(:,:,elo);
    vel=imag(Tc(1:3,4)+Tc(1:3,1:3)*carga(i).ponto)/1e-20;
    W=imag(Tc(1:3,1:3))/1e-20*T(1:3,1:3).';om=[W(3,2);W(1,3);W(2,1)];
    pot=pot+vel.'*carga(i).forca+om.'*carga(i).momento;
   end
   perto(v.'*s.Qext,pot);
  end
  fprintf('%s %d GL: orientacao, 12 casos fisicos, Newton-Euler, energia, cargas e direta/inversa: OK\n',nome,gl);
 end
end
% Alterar GL nao pode modificar os modelos padrao antigos.
for j=1:5
 p=parametros_manipulador(nomes{j});assert(numel(p.massas)==3&&p.gl==3);
 r=criar_manipulador(nomes{j},p);sem=rmfield(r,{'pre_rotacoes','gl','punho'});
 q=[.2;.3;.1];v=[.1;-.2;.3];a=[.2;.1;-.2];
 s=dinamica_manipulador(r,q,v,a);t=dinamica_manipulador(sem,q,v,a);perto(s.tau,t.tau);perto(s.M,t.M);
end
% Configuracao da interface e adaptador com 6 componentes e cargas no punho.
for j=1:5
 cfg=configuracao_dinamica('manipulador',nomes{j},'RPP',6);
 cfg.cargas(1).ativa=true;cfg.cargas(1).elo=6;cfg.cargas(1).forca=[1;2;-3];
 out=calcular_painel_dinamica(cfg);assert(out.coincide&&numel(out.dinamica.tau)==6);
 assert(isequal(size(out.dinamica.M),[6 6])&&all(strcmp(out.unidades(4:6),'N*m')));
end
for j=1:5
 p=parametros_manipulador(nomes{j},6);p.massas(4:6)=0;p.inercias(:,:,4:6)=0;
 r=criar_manipulador(nomes{j},p);q=[.2;.3;.1;.4;-.2;.3];v=[.1;.2;.3;-.2;.3;.1];a=[.2;.3;.1;.1;-.2;.3];
 s6=dinamica_manipulador(r,q,v,a);r3=criar_manipulador(nomes{j});
 s3=dinamica_manipulador(r3,q(1:3),v(1:3),a(1:3));
 perto(s6.M(1:3,1:3),s3.M);perto(s6.tau(1:3),s3.tau);perto(s6.tau(4:6),zeros(3,1));
end
fprintf('Regressao 3 GL, limite de punho sem massa e adaptador 6 GL: OK\nSEIS_GDL_APROVADOS\n');
end
function perto(a,b)
assert(norm(a-b,'fro')<2e-9*max([1 norm(a,'fro') norm(b,'fro')]),'Conferencia de 4/6 GL falhou.');
end
function R=rx(a),R=[1 0 0;0 cos(a) -sin(a);0 sin(a) cos(a)];end
function R=ry(a),R=[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];end
function R=rz(a),R=[cos(a) -sin(a) 0;sin(a) cos(a) 0;0 0 1];end
