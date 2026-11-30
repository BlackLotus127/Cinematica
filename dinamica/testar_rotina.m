function testar_rotina()
% Testes dos arquivos .m: derivacao, referencias e ida/volta numerica.
m = sym('m','real');
m1 = sym('m1','real');
m2 = sym('m2','real');
l = sym('l','real');
l1 = sym('l1','real');
l2 = sym('l2','real');
k = sym('k','real');
g = sym('g','real');
rng(17);
for numero=1:5
    s=modelo_cap4(numero);
    verifica_zero(s.M-s.Mgeo);
    verifica_zero(s.Q-s.M*s.ddq-s.H1-s.H2-s.G);
    Q=s.Q;
    if numero>=4, Q=subs(Q,s.inercias,s.barras); end
    verifica_zero(Q-resposta_livro(numero,s),'Resposta divergente do livro.');
    verifica_zero(s.M-s.M.');
    dM=sym(zeros(size(s.M)));
    for j=1:numel(s.q), dM=dM+diff(s.M,s.q(j))*s.dq(j); end
    T=simplify(dM-2*s.C); verifica_zero(T+T.');
    M=s.M; h=s.h; G=s.G;
    if numero>=4
        M=subs(M,s.inercias,s.barras); h=subs(h,s.inercias,s.barras);
    end
    par=[m m1 m2 l l1 l2 k g];
    for amostra=1:3
        n=numel(s.q); qv=rand(n,1); vv=randn(n,1); av=randn(n,1);
        pv=[2 1.7 0.9 0.8 0.7 0.6 12 9.81];
        vars=[s.q;s.dq;par.']; vals=sym([qv;vv;pv.'],'f');
        Mn=double(subs(M,vars,vals)); hn=double(subs(h,vars,vals));
        Gn=double(subs(G,vars,vals));
        assert(min(eig((Mn+Mn.')/2))>0,'M nao positiva com parametros fisicos.');
        Dn=0.2*vv; Qn=randn(n,1);
        taun=Mn*av+hn+Gn+Dn-Qn;
        volta=dinamica_direta(Mn,hn,Gn,Dn,taun,Qn);
        assert(norm(volta-av)<1e-10,'Falha na dinamica direta/inversa.');
    end
    fprintf('4.%d: tres matrizes M coincidem; livro, energia e 3 estados numericos: OK\n',numero);
end
% Modelo adicional: corpo com duas translacoes e rotacao em torno de y.
x = sym('x','real');
y = sym('y','real');
t = sym('t','real');
vx = sym('vx','real');
vy = sym('vy','real');
w = sym('w','real');
ax = sym('ax','real');
ay = sym('ay','real');
a = sym('a','real');
mass = sym('mass','real');
c = sym('c','real');
Jx = sym('Jx','real');
Jy = sym('Jy','real');
Jz = sym('Jz','real');
grav = sym('grav','real');
q=[x;y;t]; dq=[vx;vy;w]; ddq=[ax;ay;a];
R=sym(eye(3)); R([1 3],[1 3])=[cos(t) sin(t);-sin(t) cos(t)];
b=struct('m',mass,'r',[x+c*cos(t);y;-c*sin(t)], ...
    'omega',[sym(0);w;sym(0)],'I',R*diag([Jx Jy Jz])*R.');
modelo=struct('q',q,'dq',dq,'ddq',ddq,'corpos',b,'gravidade',[0;0;-grav]);
s=resolver_dinamica(modelo);
ref=diag([mass mass Jy+mass*c^2]);
ref(1,3)=-mass*c*sin(t); ref(3,1)=ref(1,3);
verifica_zero(s.M-ref);
verifica_zero(s.Q-s.M*ddq-s.h-s.G);
fprintf('Modelo novo espacial com 3 GDL: M analitica e reconstrucao: OK\n');
% Entradas fora das hipoteses devem falhar em vez de gerar resultados silenciosos.
espera_erro(@() lagrange_geral(x,vx,ax,mass*vx^3,grav*x));
espera_erro(@() lagrange_geral(x,vx,ax,mass*vx^2/2,grav*vx));
espera_erro(@() dinamica_direta(0,0,0,0,1,0));
fprintf('Rejeicao de K nao quadratica, P com velocidade e M singular: OK\n');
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
