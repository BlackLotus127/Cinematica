function testar_capitulo2()
% Referencias diretas do Cap. 2 enviado (paginas impressas 51-71).
rng(202);
for j=1:20
 th=randn(); d=randn(); a=randn(); al=randn();
 Rz=eye(4); Rz(1:2,1:2)=[cos(th) -sin(th);sin(th) cos(th)];
 Tz=eye(4); Tz(3,4)=d; Tx=eye(4); Tx(1,4)=a;
 Rx=eye(4); Rx(2:3,2:3)=[cos(al) -sin(al);sin(al) cos(al)];
 A=transformacao_dh(th,d,a,al);
 perto(A,Rz*Tz*Tx*Rx,'Equacoes 2.52-2.53');
 % Geradores de derivacao constantes do cap. 4, eqs. 4.23-4.27.
 Qr=zeros(4); Qr(1,2)=-1; Qr(2,1)=1;
 Qp=zeros(4); Qp(3,4)=1;
 perto(imag(transformacao_dh(th+1i*1e-20,d,a,al))/1e-20,Qr*A,'Derivada rotativa');
 perto(imag(transformacao_dh(th,d+1i*1e-20,a,al))/1e-20,Qp*A,'Derivada prismatica');
end
fprintf('Cap. 2, eqs. 2.52-2.53, e derivadas do cap. 4: 20 casos OK\n');
% Exemplo 2.16: p=[3;4;7].
p=parametros_manipulador('cartesiano'); p.h=0;
r=criar_manipulador('cartesiano',p); c=cinematica_dh(r,[3;4;7]);
perto(c.Tf(1:3,4),[3;4;7],'Exemplo 2.16');
% Exemplo 2.17: l=7, alpha=atan2(4,3), r=5. Nossa ordem PRP=[l;alpha;r].
p=parametros_manipulador('cilindrico'); p.ordem='PRP'; p.h=0; p.r0=0;
r=criar_manipulador('cilindrico',p);
c=cinematica_dh(r,[7;atan2(4,3);5]); perto(c.Tf(1:3,4),[3;4;7],'Exemplo 2.17');
% Exemplo 2.19: gamma=atan2(4,3), beta=atan2(5,7), r=sqrt(74).
p=parametros_manipulador('esferico'); p.h=0; p.r0=0;
r=criar_manipulador('esferico',p);
c=cinematica_dh(r,[atan2(4,3);atan2(5,7);sqrt(74)]);
perto(c.Tf(1:3,4),[3;4;7],'Exemplo 2.19');
fprintf('Cap. 2, exemplos 2.16, 2.17 e 2.19: OK\n');
% Eq. 2.60: posicionamento do Stanford, primeiras tres juntas, com offset d2.
for j=1:20
 p=parametros_manipulador('esferico'); p.h=0; p.r0=0; p.d2=.1+rand();
 r=criar_manipulador('esferico',p); q=[randn();randn();.3+rand()];
 c=cinematica_dh(r,q);
 pos=[cos(q(1))*sin(q(2))*q(3)-sin(q(1))*p.d2; ...
      sin(q(1))*sin(q(2))*q(3)+cos(q(1))*p.d2;cos(q(2))*q(3)];
 perto(c.Tf(1:3,4),pos,'Posicao da eq. 2.60 com d2');
 v=randn(3,1); a=randn(3,1); s=dinamica_manipulador(r,q,v,a);
 perto(s.tau,newton_euler_dh(r,q,v,a),'Dinamica com offset d2');
end
fprintf('Cap. 2, eq. 2.60: offset d2 e dinamica independente, 20 casos OK\n');
% Tabela 2.3, exemplo 2.24: outra cadeia RRR, diferente do template antropomorfico.
r=criar_manipulador('antropomorfico'); A=.5; D=.7;
r.dh=[0 0 A 0;pi/2 0 0 pi/2;0 D 0 0];
c=cinematica_dh(r,zeros(3,1)); T=[0 0 1 A+D;1 0 0 0;0 1 0 0;0 0 0 1];
perto(c.Tf,T,'Tabela 2.3 em repouso');
c=cinematica_dh(r,[pi/2;0;0]);
T=[-1 0 0 0;0 0 1 A+D;0 1 0 0;0 0 0 1]; perto(c.Tf,T,'Tabela 2.3, theta1=90 graus');
q=[.2;.4;-.1];v=[.3;-.2;.1];a=[.1;.2;-.3];s=dinamica_manipulador(r,q,v,a);
perto(s.tau,newton_euler_dh(r,q,v,a),'Dinamica da tabela 2.3');
fprintf('Cap. 2, tabela 2.3: posicoes/orientacoes do exemplo 2.24 e dinamica: OK\n');
fprintf('CAPITULO_2_APROVADO\n');
end
function perto(a,b,nome)
e=norm(a-b,'fro');escala=max([1,norm(a,'fro'),norm(b,'fro')]);
assert(e<1e-10*escala,sprintf('%s: erro relativo %g',nome,e/escala));
end
