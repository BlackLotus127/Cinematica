function [M,G,c] = massa_gravidade_dh(r,q)
% M = soma(m*Jv.'*Jv + Jw.'*I_fixo*Jw); G = -soma(m*Jv.'*g).
% Sem validacao repetida: usada internamente por dinamica_manipulador.
c=cinematica_dh(r,q); n=numel(r.tipo); M=zeros(n); G=zeros(n,1);
for i=1:n
 R=c.T(1:3,1:3,i); I=R*r.inercias(:,:,i)*R.';
 Jv=c.Jv(:,:,i); Jw=c.Jw(:,:,i);
 M=M+r.massas(i)*(Jv.'*Jv)+Jw.'*I*Jw;
 G=G-r.massas(i)*Jv.'*r.gravidade(:);
end
end
