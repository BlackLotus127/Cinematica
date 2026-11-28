function [m,c,I] = agregar_carga_rigida(m1,c1,I1,m2,c2,I2)
% Une dois corpos rigidamente conectados por centro de massa/eixos paralelos.
% c1,c2: CM medidos da MESMA origem local. I1,I2: tensores nos respectivos
% CM, ambos expressos nos MESMOS eixos locais. Se necessario, rotacione antes.
% O resultado I e relativo ao CM conjunto c, expresso nesses mesmos eixos.
for v={m1,m2}
 a=v{1};assert(isnumeric(a)&&isreal(a)&&isscalar(a)&&isfinite(a)&&a>=0,'Massas devem ser escalares reais finitos nao negativos.');
end
assert(m1+m2>0,'Massa total deve ser positiva.');
for v={c1,c2}
 a=v{1};assert(isnumeric(a)&&isreal(a)&&numel(a)==3&&all(isfinite(a(:))),'CM deve ter tres valores reais finitos.');
end
matrizes={I1,I2};massas=[m1 m2];
for k=1:2
 A=matrizes{k};assert(isnumeric(A)&&isreal(A)&&isequal(size(A),[3 3])&&all(isfinite(A(:))),'Tensor deve ser 3 x 3 real finito.');
 tol=1e-10*max(norm(A,'fro'),eps);v=sort(eig((A+A.')/2));
 assert(norm(A-A.','fro')<tol&&min(v)>=-tol&&v(3)<=v(1)+v(2)+tol,'Tensor invalido.');
 if massas(k)==0,assert(all(A(:)==0),'Corpo sem massa deve ter inercia nula.');end
end
c1=c1(:);c2=c2(:);m=m1+m2;c=(m1*c1+m2*c2)/m;
d1=c1-c;d2=c2-c;
I=I1+I2+m1*((d1.'*d1)*eye(3)-d1*d1.')+m2*((d2.'*d2)*eye(3)-d2*d2.');
end
