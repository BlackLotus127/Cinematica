function s=nucleo_pernas_stewart(p,plataforma)
% Cinematica analitica dos dois corpos de cada perna, apta a complex-step.
% U = Rref*Rx(alpha)*Ry(beta); P nao permite giro relativo cilindro/haste.
% S superior e ideal. Inclui o spin imposto pela U; nao usa apenas u x du.
leg=p.pernas;M=zeros(6);G=zeros(6,1);P=0;
corpos=struct('massa',{},'Jv',{},'W',{},'Iglobal',{},'posicao',{});
for i=1:6
 if ~any(leg.massas(i,:)),continue,end
 u=plataforma.direcoes(:,i);l=plataforma.comprimentos(i);
 rp=plataforma.R*p.plataforma(:,i);Jp=[eye(3) -cruz(rp)*plataforma.E];
 Ju=(eye(3)-u*u.')*Jp/l;ref=leg.referenciasU(:,:,i);v=ref.'*u;Jlocal=ref.'*Ju;
 cb=sqrt(v(2)^2+v(3)^2);
 assert(abs(cb)>1e-7,'stewart:UniversalSingular','Junta universal da perna %d singular: reveja pose ou montagem U.',i);
 sa=-v(2)/cb;ca=v(3)/cb;sb=v(1);
 R=ref*[cb 0 sb;sa*sb ca -sa*cb;-ca*sb sa ca*cb];
 Ja=(-v(3)*Jlocal(2,:)+v(2)*Jlocal(3,:))/(cb^2);Jb=Jlocal(1,:)/cb;
 W=ref(:,1)*Ja+(ref*[0;ca;sa])*Jb;
 for j=1:2
  m=leg.massas(i,j);if m==0,continue,end
  rc=R*leg.cm(:,i,j);Jv=-cruz(rc)*W;
  pos=p.base(:,i)+rc;
  if j==2,Jv=Jp+Jv;pos=plataforma.pontos(:,i)+rc;end
  I=R*leg.inercias(:,:,i,j)*R.';
  M=M+m*(Jv.'*Jv)+W.'*I*W;G=G-Jv.'*(m*p.gravidade);P=P-m*p.gravidade.'*pos;
  corpos(end+1)=struct('massa',m,'Jv',Jv,'W',W,'Iglobal',I,'posicao',pos); %#ok<AGROW>
 end
end
mu=leg.massaRefletida;
M=M+plataforma.J.'*diag(mu)*plataforma.J;
s=struct('M',M,'G',G,'P',P,'corpos',corpos,'massaRefletida',mu);
end
function A=cruz(v),A=[0 -v(3) v(2);v(3) 0 -v(1);-v(2) v(1) 0];end
