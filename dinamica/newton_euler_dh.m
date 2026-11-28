function tau = newton_euler_dh(r,q,dq,ddq)
% Referencia independente: aceleracoes de corpos rigidos e balanco de esforcos.
% Sem derivadas de M, C ou energia. Nao inclui atrito/cargas externas.
validar_robo_dh(r); q=q(:); dq=dq(:); ddq=ddq(:); n=numel(r.tipo);
assert(numel(q)==n && numel(dq)==n && numel(ddq)==n,'Estado deve ter n componentes.');
c=cinematica_dh(r,q); w=zeros(3,1); al=zeros(3,1); ao=zeros(3,1);
F=zeros(3,n); N=zeros(3,n); pos_anterior=r.base(1:3,4);
for i=1:n
 z=c.eixos(:,i); T=c.T(:,:,i); desloc=T(1:3,4)-pos_anterior;
 if r.tipo(i)=='R'
  al=al+r.sentido(i)*ddq(i)*z+cross(w,r.sentido(i)*dq(i)*z);
  w=w+r.sentido(i)*dq(i)*z;
  ao=ao+cross(al,desloc)+cross(w,cross(w,desloc));
 else
  ao=ao+cross(al,desloc)+cross(w,cross(w,desloc)) ...
      +2*cross(w,r.sentido(i)*dq(i)*z)+r.sentido(i)*ddq(i)*z;
 end
 R=T(1:3,1:3); rc=R*r.cm(:,i);
 ac=ao+cross(al,rc)+cross(w,cross(w,rc));
 I=R*r.inercias(:,:,i)*R.';
 F(:,i)=r.massas(i)*(ac-r.gravidade(:));
 N(:,i)=I*al+cross(w,I*w);
 pos_anterior=T(1:3,4);
end
tau=zeros(n,1);
for j=1:n
 z=r.sentido(j)*c.eixos(:,j);
 for i=j:n
  if r.tipo(j)=='R'
   tau(j)=tau(j)+z.'*(N(:,i)+cross(c.pos_cm(:,i)-c.origens(:,j),F(:,i)));
  else
   tau(j)=tau(j)+z.'*F(:,i);
  end
 end
end
end
