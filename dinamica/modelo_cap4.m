function s = modelo_cap4(numero)
% MODELO_CAP4 Modelos dos exemplos 4.1 a 4.5, pp. 120-127.
% Os centros de massa e as velocidades geram as energias, sem inserir Q.
x = sym('x','real');
th = sym('th','real');
t1 = sym('t1','real');
t2 = sym('t2','real');
r = sym('r','real');
vx = sym('vx','real');
w = sym('w','real');
w1 = sym('w1','real');
w2 = sym('w2','real');
vr = sym('vr','real');
ax = sym('ax','real');
a = sym('a','real');
a1 = sym('a1','real');
a2 = sym('a2','real');
ar = sym('ar','real');
m = sym('m','real');
m1 = sym('m1','real');
m2 = sym('m2','real');
k = sym('k','real');
l = sym('l','real');
l1 = sym('l1','real');
l2 = sym('l2','real');
g = sym('g','real');
I1 = sym('I1','real');
I2 = sym('I2','real');
z=sym(0); metade=sym(1)/2;
grav=[z;-g;z];
switch numero
 case 1
  q=x; dq=vx; ddq=ax;
  b=corpo(m,[x;z;z],z,z); Pe=k*x^2/2;
  nomes={'F'};
 case 2
  q=[x;th]; dq=[vx;w]; ddq=[ax;a];
  b(1)=corpo(m1,[x;z;z],z,z);
  b(2)=corpo(m2,[x+l*sin(th);-l*cos(th);z],w,z);
  Pe=k*x^2/2; nomes={'F','T'};
 case 3
  q=[t1;t2]; dq=[w1;w2]; ddq=[a1;a2];
  p1=[l1*sin(t1);-l1*cos(t1);z];
  p2=p1+[l2*sin(t1+t2);-l2*cos(t1+t2);z];
  b(1)=corpo(m1,p1,w1,z); b(2)=corpo(m2,p2,w1+w2,z);
  Pe=z; nomes={'T1','T2'};
 case 4
  q=[t1;t2]; dq=[w1;w2]; ddq=[a1;a2];
  p1=[l1*cos(t1);l1*sin(t1);z];
  p2=p1+metade*[l2*cos(t1+t2);l2*sin(t1+t2);z];
  b(1)=corpo(m1,p1/2,w1,I1); b(2)=corpo(m2,p2,w1+w2,I2);
  Pe=z; nomes={'T1','T2'};
 case 5
  q=[th;r]; dq=[w;vr]; ddq=[a;ar];
  b(1)=corpo(m1,metade*[l1*cos(th);l1*sin(th);z],w,I1);
  b(2)=corpo(m2,[r*cos(th);r*sin(th);z],w,I2);
  Pe=z; nomes={'T','F'};
 otherwise
  error('Escolha um exemplo entre 1 e 5.');
end
if numero==2, Pe=Pe+m2*g*l; end % mesmo zero de energia do livro
entrada=struct('q',q,'dq',dq,'ddq',ddq,'corpos',b, ...
    'gravidade',grav,'Pextra',Pe);
s=resolver_dinamica(entrada);
s.entrada=entrada;
s.numero=numero; s.esforcos=nomes;
% Ponto padrao para a etapa 3: carrinho (1), massa pendular (2),
% ponta do segundo elo (3,4), ponta exterior r+l2/2 (5).
switch numero
 case 1
  ponto=[x;z;z]; angulo=z;
 case 2
  ponto=[x+l*sin(th);-l*cos(th);z]; angulo=th;
 case 3
  ponto=p2; angulo=t1+t2;
 case 4
  ponto=p1+[l2*cos(t1+t2);l2*sin(t1+t2);z]; angulo=t1+t2;
 case 5
  ponto=(r+l2/2)*[cos(th);sin(th);z]; angulo=th;
end
s.ponto_carga=ponto;
s.Jangular=[sym(zeros(2,numel(q)));jacobian(angulo,q)];
if numero>=4
 % I1 e I2 sao em torno dos centros de massa.
 s.inercias=[I1 I2]; s.barras=[m1*l1^2/12 m2*l2^2/12];
else
 s.inercias=sym([]); s.barras=sym([]);
end
end
function b=corpo(m,r,w,Icm)
b=struct('m',m,'r',r,'omega',[sym(0);sym(0);w], ...
    'I',diag([sym(0) sym(0) Icm]));
end
