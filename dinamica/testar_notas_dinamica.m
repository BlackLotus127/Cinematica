function testar_notas_dinamica()
% Qdis separado de Rayleigh, atrito estatico e dinamica com restricoes.
rng(77); nomes={'scara','esferico','cilindrico','antropomorfico','cartesiano'};
for k=1:numel(nomes)
 r=criar_manipulador(nomes{k}); r.B=diag([.02 .03 .04]);
 for j=1:10
  q=rand(3,1); v=randn(3,1); a=randn(3,1);
  [Qdis,info]=atrito_coulomb(v,[.3;.2;.1],[.4;.3;.2]);
  assert(info.potencia<=0,'Atrito em movimento nao pode produzir potencia.');
  carga=struct('elo',3,'ponto',[.1;0;0],'forca',[1;2;-3],'momento',[0;0;.2]);
  base=dinamica_manipulador(r,q,v,a,carga);
  s=dinamica_manipulador(r,q,v,a,carga,Qdis);
  perto(s.M,base.M); perto(s.h,base.h); perto(s.G,base.G);
  perto(s.tau,base.tau-Qdis);
  perto(s.tau-s.D+s.Qext+s.Qdis,newton_euler_dh(r,q,v,a));
  perto(dinamica_direta(s.M,s.h,s.G,s.D,s.tau,s.Qext,s.Qdis),a);
  perto(dinamica_direta(s.M,s.h,s.G,s.D,base.tau,s.Qext),a);
 end
 fprintf('%s: Qdis, potencia dissipada, Newton-Euler e direta/inversa (10 casos): OK\n',nomes{k});
end
% No repouso, o atrito nao e obrigatoriamente zero: cancela o esforco aplicado.
[Q,info]=atrito_coulomb(0,.5,2,-1.5);
perto(Q,-1.5); assert(info.estatico && info.potencia==0);
perto(dinamica_direta(2,0,0,0,1.5,0,Q),0);
M=[2 1;1 2]; G=[3;4]; tau=[2;3];
Q=atrito_coulomb([0;0],.5,1.5,G-tau);
perto(dinamica_direta(M,zeros(2,1),G,zeros(2,1),tau,zeros(2,1),Q),zeros(2,1));
espera_erro(@() atrito_coulomb(0,.5,2));
espera_erro(@() atrito_coulomb(0,.5,1,-2));
perto(atrito_coulomb(1e-14,.5,1),-.5); % pequeno movimento ainda e deslizamento
perto(atrito_coulomb(0,0,0),0);
fprintf('Atrito estatico: equilibrio nao nulo, limite Fs e ausencia de escolha arbitraria: OK\n');
% Massa sobre uma circunferencia, sem gravidade: aceleracao centripeta exata.
massa=2; raio=.7;
s=struct('M',massa*eye(2),'h',zeros(2,1),'G',zeros(2,1),'D',zeros(2,1), ...
 'Qext',zeros(2,1),'Qdis',zeros(2,1));
for k=1:10
 th=.1*k; rapidez=.2+.1*k;
 p=raio*[cos(th);sin(th)]; v=rapidez*[-sin(th);cos(th)];
 J=2*p.'; dJ=2*v.'; phi=p.'*p-raio^2;
 [acc,lambda,info]=dinamica_com_restricoes(s,zeros(2,1),v,J,dJ,phi);
 perto(acc,-rapidez^2*p/raio^2); perto(lambda,massa*rapidez^2/(2*raio^2));
 perto(info.residuo_dinamica,zeros(2,1)); perto(info.residuo_restricao,0);
 perto(info.potencia_reacao,0);
end
% Restricao elimina somente o componente normal; Qdis tangencial permanece.
s.Qdis=[0;-.4];
[acc,~,~]=dinamica_com_restricoes(s,[0;1],zeros(2,1),[2*raio 0],[0 0],0);
perto(acc,[0;.3]);
[a0,lambda]=dinamica_com_restricoes(s,[1;2],[.1;.2],zeros(0,2),zeros(0,2));
assert(isempty(lambda)); perto(a0,dinamica_direta(s.M,s.h,s.G,s.D,[1;2],s.Qext,s.Qdis));
espera_erro(@() dinamica_com_restricoes(s,[0;0],[1;0],[1 0],[0 0],0));
espera_erro(@() dinamica_com_restricoes(s,[0;0],[0;0],[1 0],[0 0],.1));
espera_erro(@() dinamica_com_restricoes(s,[0;0],[0;0],[1 0;2 0],zeros(2),[0;0]));
fprintf('Restricoes: 10 casos centripetos, reacao ideal, Qdis e estados inconsistentes: OK\n');
fprintf('NOTAS_DINAMICA_NUMERICAS_APROVADAS\n');
end
function perto(a,b)
e=norm(a-b,'fro');esc=max([1,norm(a,'fro'),norm(b,'fro')]);
assert(e<1e-9*esc,sprintf('Diferenca relativa %g',e/esc));
end
function espera_erro(f)
falhou=false;
try
 f();
catch
 falhou=true;
end
assert(falhou,'Entrada invalida foi aceita.');
end
