function testar_pernas_stewart()
% Dinamica com 12 corpos e transmissao: energia, Newton-Euler e KKT.
p=parametros_stewart();q=[.03;-.04;.82;.12;-.16;.11];dq=[.08;-.03;.02;.16;-.08;.09];ddq=[-.12;.09;.03;-.08;.13;.1];
z=zeros(6,1);ideal=dinamica_stewart(p,q,dq,ddq);
p.pernas=exemplo_pernas_stewart(ideal.comprimentos);
% Propriedades nao identicas, CM fora do eixo e tensor nao diagonal.
for i=1:6
 p.pernas.cm(1:2,i,1)=[.002;-.003]*i;p.pernas.cm(1:2,i,2)=[-.001;.002]*i;
 a=.04*i;R=[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];
 for j=1:2,I=p.pernas.inercias(:,:,i,j);p.pernas.inercias(:,:,i,j)=R*I*R.';end
 p.pernas.referenciasU(:,:,i)=[cos(a) -sin(a) 0;sin(a) cos(a) 0;0 0 1];
end
p.b=(1:6)'*.3;p.k=(1:6)'*.7;p.l0=.6*ones(6,1);
c=struct('forca',[2;-3;-5],'momento',[.2;-.1;.3],'ponto',[.04;-.02;.03]);Qd=-(1:6)'*.02;
for caso=1:8
 qc=q+sin((1:6)'*caso)*.015;
 s=dinamica_stewart(p,qc,dq,ddq,c,Qd);
 assert(strcmp(s.modeloPernas,'dois_corpos_UPS')&&numel(s.pernas.corpos)==12,'Corpos das pernas ausentes.');
 assert(min(eig(s.M))>0&&norm(s.M-s.M.','fro')<1e-10);
 assert(norm(s.erro,inf)<1e-7,'Newton-Euler dos corpos diverge de Christoffel.');
 assert(norm(sum(s.termos,2)-s.forcas,inf)<1e-8);
 assert(norm(s.residuo_dinamica,inf)<1e-8&&norm(s.residuo_restricao,inf)<1e-8);
 [a,~,~,info]=dinamica_direta_stewart(p,qc,dq,s.forcas,c,Qd);
 assert(norm(a-ddq,inf)<1e-7&&abs(info.potencia_reacao)<1e-8,'Direta/inversa KKT divergem.');
 h=1e-5;grad=zeros(6,1);
 for k=1:6
  e=z;e(k)=h;mais=nucleo_stewart(p,qc+e);menos=nucleo_stewart(p,qc-e);grad(k)=(mais.P-menos.P)/(2*h);
 end
 assert(norm(grad-s.G,inf)<1e-6,'G nao e gradiente do potencial total.');
 Mdot=zeros(6);for k=1:6,Mdot=Mdot+s.dM(:,:,k)*dq(k);end
 assert(norm((Mdot-2*s.C)+(Mdot-2*s.C).','fro')<1e-8);
 K=0;
 for k=1:numel(s.pernas.corpos)
  b=s.pernas.corpos(k);v=b.Jv*dq;w=b.W*dq;K=K+.5*b.massa*(v.'*v)+.5*w.'*b.Iglobal*w;
 end
 K=K+.5*sum(p.pernas.massaRefletida.*s.velocidades.^2);
 p0=p;p0.pernas=parametros_pernas_stewart();sem=nucleo_stewart(p0,qc);
 assert(abs(s.K-(.5*dq.'*sem.M*dq+K))<1e-9,'Energia cinetica dos corpos nao fecha.');
 potencia=s.forcas.'*s.velocidades+s.Qext.'*dq+Qd.'*s.velocidades-sum(p.b.*s.velocidades.^2);
 assert(abs(potencia-dq.'*(s.M*ddq+s.h+s.G))<1e-8,'Balanco de potencia total falhou.');
end
% Limite exatamente ideal e compatibilidade com MATs antigos sem campo pernas.
p0=parametros_stewart();antigo=rmfield(p0,'pernas');p0.pernas.ativo=true;
a=dinamica_stewart(antigo,q,dq,ddq);b=dinamica_stewart(p0,q,dq,ddq);
assert(norm(a.forcas-b.forcas,inf)<1e-12&&norm(a.M-b.M,'fro')<1e-12,'Limite ideal mudou.');
% Rotor refletido isolado: acrescenta apenas J''*mu*ddl aos esforcos generalizados.
p0=parametros_stewart();base=dinamica_stewart(p0,q,dq,ddq);p0.pernas.ativo=true;p0.pernas.massaRefletida=(1:6)'*.2;
s=dinamica_stewart(p0,q,dq,ddq);
assert(norm((s.M*ddq+s.h+s.G)-(base.M*ddq+base.h+base.G)-s.J.'*(p0.pernas.massaRefletida.*s.aceleracoes),inf)<1e-8);
r=p;r.pernas.massas(1)=-1;falha(@()validar_stewart(r));
r=p;r.pernas.inercias(:,:,1,1)=diag([1 1 4]);falha(@()validar_stewart(r));
r=p;r.pernas.massaRefletida(2)=NaN;falha(@()validar_stewart(r));
r=p;r.pernas.referenciasU(:,:,1)=ones(3);falha(@()validar_stewart(r));
r=p;r.pernas.ativo=false;falha(@()validar_stewart(r));
% Referencia U com primeiro eixo alinhado com a perna: chart singular, rejeitar.
t=nucleo_stewart(p,q);u=t.direcoes(:,1);v=cross(u,[1;0;0]);v=v/norm(v);r=p;
r.pernas.referenciasU(:,:,1)=[u v cross(u,v)];falha(@()dinamica_stewart(r,q,dq,ddq));
fprintf('STEWART_PERNAS_INERCIA_APROVADA_NO_ESCOPO_EXECUTADO\n');
end
function falha(fun)
errou=false;
try
 fun();
catch
 errou=true;
end
assert(errou,'Entrada invalida deveria ser rejeitada.');
end
