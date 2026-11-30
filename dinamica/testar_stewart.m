function testar_stewart()
% Verificacoes independentes do modelo reduzido e fechamento da cadeia.
p=parametros_stewart();q=[0;0;.8;0;0;0];z=zeros(6,1);
s=dinamica_stewart(p,q,z,z);
assert(norm(s.J.'*s.forcas-[0;0;p.massa*9.81;0;0;0],inf)<1e-10);
assert(norm(s.forcas-s.forcas(1),inf)<1e-10);
fesperada=p.massa*9.81/(6*s.direcoes(3,1));
assert(abs(s.forcas(1)-fesperada)<1e-10);
fprintf('Equilibrio estatico simetrico e forca analitica: OK\n');
% Geometria assimetrica, CM deslocado, tensor nao diagonal, todos os termos.
p.base(3,:)=[0 .01 -.02 .01 0 -.01];p.plataforma(3,:)=[.01 -.01 0 .02 0 -.01];
p.cm=[.04;-.03;.07];p.inercia=[.35 .02 -.01;.02 .4 .03;-.01 .03 .5];
p.b=(1:6)';p.k=(2:7)';p.l0=.7*ones(6,1);
q=[.03;-.04;.85;.15;-.2;.12];dq=[.1;-.05;.03;.2;-.1;.12];ddq=[.2;.1;-.08;-.15;.12;.1];
c=struct('forca',[3;-4;-8],'momento',[.3;.2;-.1],'ponto',[.1;.02;.08]);Qdis=-.5*ones(6,1);
s=dinamica_stewart(p,q,dq,ddq,c,Qdis);
assert(norm(s.M-s.M.','fro')<1e-12&&min(eig(s.M))>0);
assert(norm(s.erro,inf)<1e-10&&norm(sum(s.termos,2)-s.forcas,inf)<1e-10);
assert(norm(s.residuo_dinamica,inf)<1e-10&&norm(s.residuo_restricao,inf)<1e-10);
[a,~,lambda,info]=dinamica_direta_stewart(p,q,dq,s.forcas,c,Qdis);
assert(norm(a-ddq,inf)<1e-10&&norm(lambda-s.lambda,inf)<1e-10);
assert(norm(info.aceleracoes_atuadores-s.aceleracoes,inf)<1e-10);
assert(norm(info.residuo_dinamica,inf)<1e-10&&norm(info.residuo_restricao,inf)<1e-10);
assert(abs(info.potencia_reacao)<1e-10);
cfecho=restricoes_stewart(p,q,dq,s.comprimentos,s.velocidades);
assert(norm(cfecho.phi,inf)<1e-12&&norm(cfecho.velocidade,inf)<1e-12);
lmedido=s.comprimentos;lmedido(1)=lmedido(1)+.01;
cfecho=restricoes_stewart(p,q,dq,lmedido,s.velocidades);
assert(abs(cfecho.phi(1)+.01)<1e-12);
fprintf('M positiva, Newton-Euler, termos e KKT (18 x 18): OK\n');
% Diferencas finitas independentes: geometria, J, dJ e energia potencial.
e=1e-5;Jfd=zeros(6);Gfd=zeros(6,1);
for k=1:6
 v=z;v(k)=e;sp=nucleo_stewart(p,q+v);sm=nucleo_stewart(p,q-v);
 Jfd(:,k)=(sp.comprimentos-sm.comprimentos)/(2*e);
 Pp=-p.massa*p.gravidade.'*sp.posicao_cm+.5*sum(p.k.*(sp.comprimentos-p.l0).^2);
 Pm=-p.massa*p.gravidade.'*sm.posicao_cm+.5*sum(p.k.*(sm.comprimentos-p.l0).^2);
 Gfd(k)=(Pp-Pm)/(2*e);
end
sp=nucleo_stewart(p,q+e*dq);sm=nucleo_stewart(p,q-e*dq);
assert(norm(Jfd-s.J,'fro')<1e-8&&norm((sp.J-sm.J)/(2*e)-s.dJ,'fro')<1e-8);
assert(norm(Gfd-s.G,inf)<1e-7);
Md=zeros(6);for k=1:6,Md=Md+s.dM(:,:,k)*dq(k);end
assert(norm((Md-2*s.C)+(Md-2*s.C).','fro')<1e-10);
% Potencia: f'*dl + Qext'*dq + Qdis'*dl - dissipacao = d(K+P)/dt.
etadot=dq.'*(s.M*ddq+s.h+s.G);
assert(abs(s.forcas.'*s.velocidades+s.Qext.'*dq+Qdis.'*s.velocidades- ...
 sum(p.b.*s.velocidades.^2)-etadot)<1e-10);
fprintf('Jacobiano/derivada por diferencas finitas, gradiente P e potencia: OK\n');
% Amostras diferentes de estado e geometria, sem assumir simetria.
rng(42);
for k=1:20
 q=[.06*randn(2,1);.7+.2*rand;.25*randn(3,1)];dq=.2*randn(6,1);ddq=.2*randn(6,1);
 s=dinamica_stewart(p,q,dq,ddq,c,Qdis);a=dinamica_direta_stewart(p,q,dq,s.forcas,c,Qdis);
 assert(norm(s.erro,inf)<1e-9&&norm(a-ddq,inf)<1e-9);
end
fprintf('20 estados adicionais: dinamica direta/inversa e referencia: OK\n');
q=[0;0;.8;0;0;0];r=p;r.plataforma=r.base;falha(@()dinamica_stewart(r,q,z,z));
r=p;r.inercia=diag([1 1 4]);falha(@()dinamica_stewart(r,q,z,z));
r=p;r.b(1)=-1;falha(@()dinamica_stewart(r,q,z,z));
r=p;r.comprimento_max=.2*ones(6,1);falha(@()dinamica_stewart(r,q,z,z));
q(5)=pi/2;falha(@()dinamica_stewart(p,q,z,z));
fprintf('Entradas invalidas, cursos e singularidades: OK\nSTEWART_DINAMICA_APROVADA\n');
end
function falha(fun)
ok=false;
try
 fun();
catch
 ok=true;
end;assert(ok,'Esperava rejeicao da entrada.');
end
