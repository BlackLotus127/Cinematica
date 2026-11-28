function c = cinematica_dh(r,q)
% Cinematica numerica e jacobianos no referencial fixo.
% Aceita perturbacao complexa em q para diferenciar M sem subtracao.
q=q(:); n=numel(r.tipo); assert(numel(q)==n,'q deve ter n componentes.');
T=r.base; c.T=zeros(4,4,n); c.origens=zeros(3,n); c.eixos=zeros(3,n);
c.pos_cm=zeros(3,n); c.Jv=zeros(3,n,n); c.Jw=zeros(3,n,n);
for i=1:n
 if isfield(r,'pre_rotacoes'),T(1:3,1:3)=T(1:3,1:3)*r.pre_rotacoes(:,:,i);end
 c.origens(:,i)=T(1:3,4); c.eixos(:,i)=T(1:3,3);
 th=r.dh(i,1); d=r.dh(i,2);
 if r.tipo(i)=='R', th=th+r.sentido(i)*q(i); else, d=d+r.sentido(i)*q(i); end
 T=T*transformacao_dh(th,d,r.dh(i,3),r.dh(i,4));
 if isfield(r,'pos_transformacoes'),T=T*r.pos_transformacoes(:,:,i);end
 c.T(:,:,i)=T;
 c.pos_cm(:,i)=T(1:3,4)+T(1:3,1:3)*r.cm(:,i);
 for j=1:i
  z=r.sentido(j)*c.eixos(:,j);
  if r.tipo(j)=='R'
   c.Jv(:,j,i)=cross(z,c.pos_cm(:,i)-c.origens(:,j)); c.Jw(:,j,i)=z;
  else
   c.Jv(:,j,i)=z;
  end
 end
end
c.Tf=T*r.ferramenta;
end
