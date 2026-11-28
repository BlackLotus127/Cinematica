function [s,modelo] = exemplo_modelo_generico()
% Modelo novo, sem alterar o solver: duas translacoes e uma rotacao em y.
% Corpo com tensor no seu referencial, rotacionado para o referencial fixo.
x = sym('x','real');
y = sym('y','real');
theta = sym('theta','real');
vx = sym('vx','real');
vy = sym('vy','real');
w = sym('w','real');
ax = sym('ax','real');
ay = sym('ay','real');
a = sym('a','real');
m = sym('m','real');
c = sym('c','real');
Ixx = sym('Ixx','real');
Iyy = sym('Iyy','real');
Izz = sym('Izz','real');
g = sym('g','real');
q=[x;y;theta]; dq=[vx;vy;w]; ddq=[ax;ay;a];
R=sym(eye(3));
R([1 3],[1 3])=[cos(theta) sin(theta);-sin(theta) cos(theta)];
corpo=struct('m',m,'r',[x+c*cos(theta);y;-c*sin(theta)], ...
    'omega',[sym(0);w;sym(0)],'I',R*diag([Ixx Iyy Izz])*R.');
modelo=struct('q',q,'dq',dq,'ddq',ddq,'corpos',corpo, ...
    'gravidade',[0;0;-g],'Pextra',sym(0));
% Opcionais: modelo.Rayleigh e modelo.cargas.
s=resolver_dinamica(modelo);
disp('M do novo mecanismo:'); disp(s.M);
disp('Esforcos necessarios:'); disp(s.tau);
end
