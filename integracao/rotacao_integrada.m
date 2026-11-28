function [R,E]=rotacao_integrada(e)
% e=[roll pitch yaw]; E mapeia derivadas Euler para omega no frame fixo.
a=e(1);b=e(2);c=e(3);
Rx=[1 0 0;0 cos(a) -sin(a);0 sin(a) cos(a)];
Ry=[cos(b) 0 sin(b);0 1 0;-sin(b) 0 cos(b)];
Rz=[cos(c) -sin(c) 0;sin(c) cos(c) 0;0 0 1];
R=Rz*Ry*Rx;E=[Rz*Ry*[1;0;0] Rz*[0;1;0] [0;0;1]];
end
