function A = transformacao_dh(theta,d,a,alpha)
% DH STANDARD: Rz(theta)*Tz(d)*Tx(a)*Rx(alpha).
% Transpostas de dinamica usam .', inclusive com complex-step.
if isa(theta,'sym') || isa(d,'sym') || isa(a,'sym') || isa(alpha,'sym')
 A=sym(eye(4));
else
 A=eye(4);
end
c=cos(theta); s=sin(theta); ca=cos(alpha); sa=sin(alpha);
A(1,1)=c; A(1,2)=-s*ca; A(1,3)=s*sa; A(1,4)=a*c;
A(2,1)=s; A(2,2)=c*ca; A(2,3)=-c*sa; A(2,4)=a*s;
A(3,1)=0; A(3,2)=sa; A(3,3)=ca; A(3,4)=d;
end
