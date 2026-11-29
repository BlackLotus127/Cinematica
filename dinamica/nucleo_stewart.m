function s = nucleo_stewart(p,q)
% Algebra analitica interna: admite complex-step, usa transpostas sem conjugacao.
% q=[x;y;z;roll;pitch;yaw], R=Rz(yaw)*Ry(pitch)*Rx(roll).
a=q(4); b=q(5); c=q(6);
Rx=[1 0 0;0 cos(a) -sin(a);0 sin(a) cos(a)];
Ry=[cos(b) 0 sin(b);0 1 0;-sin(b) 0 cos(b)];
Rz=[cos(c) -sin(c) 0;sin(c) cos(c) 0;0 0 1];
R=Rz*Ry*Rx; E=[Rz*Ry*[1;0;0] Rz*[0;1;0] [0;0;1]];
rc=R*p.cm; Jc=[eye(3) -cruz(rc)*E]; W=[zeros(3) E];
I=R*p.inercia*R.'; M=p.massa*(Jc.'*Jc)+W.'*I*W;
l=zeros(6,1); J=zeros(6); U=zeros(3,6); rp=R*p.plataforma;
for i=1:6
 v=q(1:3)+rp(:,i)-p.base(:,i); l(i)=sqrt(sum(v.^2)); U(:,i)=v/l(i);
 J(i,:)=[U(:,i).' cross(rp(:,i),U(:,i)).'*E];
end
G=-Jc.'*(p.massa*p.gravidade)+J.'*(p.k.*(l-p.l0));
s=struct('R',R,'E',E,'Jcm',Jc,'W',W,'Iglobal',I,'M',M,'J',J,'comprimentos',l, ...
 'direcoes',U,'pontos',q(1:3)+rp,'G',G,'posicao_cm',q(1:3)+rc);
s.P=-p.massa*p.gravidade.'*s.posicao_cm+.5*sum(p.k.*(l-p.l0).^2);
s.pernas=struct('corpos',struct([]),'M',zeros(6),'G',zeros(6,1),'P',0,'massaRefletida',zeros(6,1));
if isfield(p,'pernas')&&p.pernas.ativo
 s.pernas=nucleo_pernas_stewart(p,s);s.M=s.M+s.pernas.M;s.G=s.G+s.pernas.G;s.P=s.P+s.pernas.P;
end
end
function A=cruz(v)
A=[0 -v(3) v(2);v(3) 0 -v(1);-v(2) v(1) 0];
end
