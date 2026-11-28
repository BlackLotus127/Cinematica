function testar_cilindricos(incluir_simbolico)
% Mesma rotina para RPP e PRP; verdadeiro inclui conferencia simbolica.
if nargin<1, incluir_simbolico=false; end
rng(123); ordens={'RPP','PRP'};
p0=parametros_manipulador('cilindrico');
assert(strcmp(p0.ordem,'RPP'),'Padrao de parametros deve ser RPP.');
r=criar_manipulador('cilindrico'); assert(strcmp(r.tipo,'RPP'));
p=rmfield(p0,'ordem'); r=criar_manipulador('cilindrico',p);
assert(strcmp(r.tipo,'RPP'),'Parametros antigos sem ordem devem manter RPP.');
for k=1:2
 for j=1:25
  p=parametros_manipulador('cilindrico'); p.ordem=ordens{k};
  p.h=rand(); p.r0=.1+rand(); p.massas=.2+3*rand(3,1);
  p.cm=.1*randn(3,3); p.B=diag(rand(3,1));
  for i=1:3
   [U,~]=qr(randn(3)); d=.001+.02*rand(3,1);
   p.inercias(:,:,i)=U*diag([d(2)+d(3),d(1)+d(3),d(1)+d(2)])*U.';
  end
  r=criar_manipulador('cilindrico',p); q=randn(3,1);v=randn(3,1);a=randn(3,1);
  carga=struct('elo',3,'ponto',[.1;-.05;.02],'forca',[3;-2;1],'momento',[.2;-.1;.3]);
  s=dinamica_manipulador(r,q,v,a,carga);
  perto(s.tau-s.D+s.Qext,newton_euler_dh(r,q,v,a));
  perto(dinamica_direta(s.M,s.h,s.G,s.D,s.tau,s.Qext),a);
  assert(min(eig(s.M))>0,'M deve ser positiva com parametros fisicos.');
 end
 fprintf('Cilindrico %s: 25 casos, Newton-Euler, atrito, cargas e direta/inversa: OK\n',ordens{k});
 if incluir_simbolico
  p=parametros_manipulador('cilindrico'); p.ordem=ordens{k};
  r=criar_manipulador('cilindrico',p); [s,m]=dinamica_simbolica_dh(r);
  q=[.3;.4;.2];v=[.2;-.1;.05];a=[.1;.2;-.1];
  numerico=dinamica_manipulador(r,q,v,a);
  vars=[m.q;m.dq;m.ddq]; vals=sym([q;v;a],'f');
  perto(double(subs(s.M,vars,vals)),numerico.M);
  perto(double(subs(s.tau,vars,vals)),numerico.tau);
  fprintf('Cilindrico %s: derivacao simbolica e numerica: OK\n',ordens{k});
 end
end
% Mesma ponta nao implica mesma distribuicao de massas transportadas.
p=parametros_manipulador('cilindrico'); p.ordem='RPP'; rR=criar_manipulador('cilindrico',p);
p.ordem='PRP'; rP=criar_manipulador('cilindrico',p);
cR=cinematica_dh(rR,[.3;.4;.2]); cP=cinematica_dh(rP,[.4;.3;.2]);
perto(cR.Tf(1:3,4),cP.Tf(1:3,4)); z=zeros(3,1);
sR=dinamica_manipulador(rR,[.3;.4;.2],z,z); sP=dinamica_manipulador(rP,[.4;.3;.2],z,z);
perto(sR.G,[0;sum(p.massas(2:3))*9.81;0]);
perto(sP.G,[sum(p.massas)*9.81;0;0]);
fprintf('Ordens de coordenadas e massas transportadas conferidas; padrao RPP restaurado.\n');
fprintf('CILINDRICOS_APROVADOS\n');
end
function perto(a,b)
e=norm(a-b,'fro'); escala=max([1,norm(a,'fro'),norm(b,'fro')]);
assert(e<1e-9*escala,sprintf('Diferenca relativa %g',e/escala));
end
