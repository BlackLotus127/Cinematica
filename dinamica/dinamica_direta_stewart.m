function [ddq,s,lambda,info] = dinamica_direta_stewart(p,q,dq,forcas,carga,Qdis)
% Solucao pelo sistema aumentado de cadeia fechada mostrado no quadro.
if nargin<5,carga=[];end
if nargin<6,Qdis=zeros(6,1);end
assert(isnumeric(forcas)&&isreal(forcas)&&numel(forcas)==6&&all(isfinite(forcas(:))),'Forcas devem ter seis numeros reais finitos.');
s=dinamica_stewart(p,q,dq,zeros(6,1),carga,Qdis);
r=struct('M',blkdiag(s.M,zeros(6)),'h',[s.h;zeros(6,1)], ...
 'G',[s.G;zeros(6,1)],'D',[zeros(6,1);p.b.*s.velocidades], ...
 'Qext',[s.Qext;zeros(6,1)],'Qdis',[zeros(6,1);Qdis(:)]);
% M da plataforma contem apenas energia cinetica; mola e potencial agem em q.
[a,lambda,info]=dinamica_com_restricoes(r,[zeros(6,1);forcas(:)], ...
 [dq(:);s.velocidades],s.Jphi,s.dJphi,s.phi);
ddq=a(1:6);s=dinamica_stewart(p,q,dq,ddq,carga,Qdis);
info.aceleracoes_atuadores=a(7:12);
end
