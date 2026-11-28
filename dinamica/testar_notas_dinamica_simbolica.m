function testar_notas_dinamica_simbolica()
% Conferencia simbolica de Qdis e do Jacobiano das restricoes geometricas.
f1 = sym('f1','real');
f2 = sym('f2','real');
s=modelo_cap4(2); modelo=s.entrada; modelo.Qdis=[f1;f2];
c=resolver_dinamica(modelo);
verifica_zero(c.M-s.M); verifica_zero(c.tau-s.tau+[f1;f2]);
verifica_zero(c.Qdis-[f1;f2]);
modelo.Qdis=[-sign(s.dq(1));-2*sign(s.dq(2))];
c=resolver_dinamica(modelo); verifica_zero(c.tau-s.tau+modelo.Qdis);
fprintf('Qdis simbolico, inclusive sign(dq), sem alterar M: OK\n');
% Quatro-barras plano simplificado: geometria do quadro, angulos absolutos.
th = sym('th','real');
al = sym('al','real');
be = sym('be','real');
v1 = sym('v1','real');
v2 = sym('v2','real');
v3 = sym('v3','real');
a1 = sym('a1','real');
a2 = sym('a2','real');
a3 = sym('a3','real');
q=[th;al;be]; v=[v1;v2;v3]; a=[a1;a2;a3];
angulos=[th al be]; velocidade=[v1 v2 v3];
rcm1=[cos(th);sin(th);sym(0)]/2;
rcm2=[cos(th);sin(th);sym(0)]+[cos(al);sin(al);sym(0)]/2;
rcm3=[sym(1);sym(0);sym(0)]+[cos(be);sin(be);sym(0)]/2;
posicoes={rcm1,rcm2,rcm3};
for i=1:3
 t=angulos(i); R=sym(eye(3)); R(1:2,1:2)=[cos(t) -sin(t);sin(t) cos(t)];
 I=R*diag([sym(0) sym(1)/12 sym(1)/12])*R.';
 corpos(i)=struct('m',sym(1),'r',posicoes{i}, ...
  'omega',[sym(0);sym(0);velocidade(i)],'I',I); %#ok<AGROW>
end
phi=[cos(th)+cos(al)-cos(be)-1;sin(th)+sin(al)-sin(be)];
modelo=struct('q',q,'dq',v,'ddq',a,'corpos',corpos,'gravidade',sym(zeros(3,1)), ...
 'phi',phi);
s=resolver_dinamica(modelo); J=s.restricoes.Jphi;
Jref=[-sin(th) -sin(al) sin(be);cos(th) cos(al) -cos(be)];
verifica_zero(J-Jref);
verifica_zero(s.tau_com_restricoes-s.tau-J.'*s.lambda);
% Parale logramo: al=0, be=th; v=[w;0;w]. Um GDL efetivo.
% Inercia reduzida = 1/3 + 1 + 1/3 = 5/3; acel = tau/(5/3).
q0=[.7;0;.7]; v0=[.4;0;.4]; tau=[2;0;0];
variaveis=[q;v]; valores=sym([q0;v0],'f');
sn=struct('M',double(subs(s.M,variaveis,valores)), ...
 'h',double(subs(s.h,variaveis,valores)),'G',zeros(3,1),'D',zeros(3,1), ...
 'Qext',zeros(3,1),'Qdis',zeros(3,1));
Jn=double(subs(J,variaveis,valores)); dJn=double(subs(s.restricoes.dJphi,variaveis,valores));
phin=double(subs(phi,q,sym(q0,'f')));
[acc,~,info]=dinamica_com_restricoes(sn,tau,v0,Jn,dJn,phin);
assert(norm(acc-[1.2;0;1.2])<1e-9,'Dinamica do quatro-barras diverge da inercia reduzida.');
assert(norm(info.residuo_restricao)<1e-9 && abs(info.potencia_reacao)<1e-9);
fprintf('Restricoes geometricas, sinais de Jphi e quatro-barras versus modelo de 1 GDL: OK\n');
fprintf('NOTAS_DINAMICA_SIMBOLICAS_APROVADAS\n');
end
