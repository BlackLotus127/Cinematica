function testar_simbolico_seis_gdl()
% Caso espacial de 6 GL com M analitica: PPP + rotores isotropicos XYX.
p=parametros_manipulador('cartesiano',6);p.punho='XYX';p.cm=zeros(3,6);
for i=1:6,p.inercias(:,:,i)=eye(3)*.01*i;end
r=criar_manipulador('cartesiano',p);s=dinamica_simbolica_dh(r);
j4=sym(4)/100;j5=sym(5)/100;j6=sym(6)/100;
Mr=[j4+j5+j6 0 j6*cos(s.q(5));0 j5+j6 0;j6*cos(s.q(5)) 0 j6];
m=sym(p.massas,'r');ref=sym(zeros(6));
ref(1:3,1:3)=diag([sum(m);sum(m(2:end));sum(m(3:end))]);ref(4:6,4:6)=Mr;
verifica_zero(s.M-ref,'M simbolica 6 GL diverge da referencia analitica.');
v=[.1;-.2;.3;.2;-.4;.1];q=[.2;.3;.1;.4;-.2;.3];a=[.1;.2;.3;-.1;.2;-.3];
numerico=dinamica_manipulador(r,q,v,a);
val=double(subs(s.Q,[s.q;s.dq;s.ddq],sym([q;v;a],'f')));
assert(norm(val-numerico.tau,inf)<1e-9);
fprintf('6 GL simbolico: PPP+XYX, M analitica e esforcos versus motor numerico: OK\nSIMBOLICO_SEIS_GDL_APROVADO\n');
end
