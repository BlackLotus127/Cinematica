function Q = resposta_livro(numero,s)
% Referencias independentes transcritas das respostas (nao usadas no solver).
m = sym('m','real');
m1 = sym('m1','real');
m2 = sym('m2','real');
k = sym('k','real');
l = sym('l','real');
l1 = sym('l1','real');
l2 = sym('l2','real');
g = sym('g','real');
q=s.q; v=s.dq; acc=s.ddq;
switch numero
 case 1
  Q=m*acc+k*q;
 case 2
  t=q(2);
  M=[m1+m2,m2*l*cos(t);m2*l*cos(t),m2*l^2];
  Q=M*acc+[-m2*l*sin(t)*v(2)^2+k*q(1);m2*g*l*sin(t)];
 case {3,4}
  t=q(1); u=q(2);
  if numero==3
   A=(m1+m2)*l1^2+m2*l2^2; B=m2*l1*l2; D=m2*l2^2;
   G=[(m1+m2)*g*l1*sin(t)+m2*g*l2*sin(t+u);m2*g*l2*sin(t+u)];
  else
   A=m1*l1^2/3+m2*l1^2+m2*l2^2/3; B=m2*l1*l2/2; D=m2*l2^2/3;
   G=[(m1/2+m2)*g*l1*cos(t)+m2*g*l2*cos(t+u)/2;m2*g*l2*cos(t+u)/2];
  end
  M=[A+2*B*cos(u),D+B*cos(u);D+B*cos(u),D];
  Q=M*acc+[-B*sin(u)*(2*v(1)*v(2)+v(2)^2);B*sin(u)*v(1)^2]+G;
 case 5
  t=q(1); r=q(2);
  Q=[(m1*l1^2/3+m2*l2^2/12+m2*r^2)*acc(1)+2*m2*r*v(1)*v(2)+(m1*g*l1/2+m2*g*r)*cos(t); ...
     m2*acc(2)-m2*r*v(1)^2+m2*g*sin(t)];
end
Q=simplify(Q);
end
