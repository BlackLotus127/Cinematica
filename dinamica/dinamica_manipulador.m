function s = dinamica_manipulador(r,q,dq,ddq,cargas,Qdis)
% Uma rotina para todas as familias, sem Symbolic/Robotics Toolbox.
% Modelo rigido serial, base fixa, juntas R/P. Dados SI.
% tau = M*ddq + H1 + H2 + D + G - Qext - Qdis.
% Qdis e esforco aplicado ao robo, fora de Rayleigh; nao duplicar em B.
if nargin<5, cargas=struct([]); end
validar_robo_dh(r); n=numel(r.tipo); q=q(:); dq=dq(:); ddq=ddq(:);
if nargin<6, Qdis=zeros(n,1); end
Qdis=Qdis(:);
assert(isnumeric(Qdis) && isreal(Qdis) && numel(Qdis)==n && ...
 all(isfinite(Qdis)),'Qdis deve ser um vetor real finito de n componentes.');
estado=[q;dq;ddq];
assert(numel(q)==n && numel(dq)==n && numel(ddq)==n && ...
 isnumeric(estado) && isreal(estado) && all(isfinite(estado)),'Estado invalido.');
[M,G,c]=massa_gravidade_dh(r,q);
% As funcoes DH sao analiticas; complex-step evita cancelamento subtrativo.
% Nao usar transpostas conjugadas, abs ou norm no calculo de M perturbada.
dM=zeros(n,n,n); passo=1e-20;
for k=1:n
 qc=complex(q); qc(k)=qc(k)+1i*passo;
 Mc=massa_gravidade_dh(r,qc); dM(:,:,k)=imag(Mc)/passo;
end
C=zeros(n); H1=zeros(n,1);
for i=1:n
 for j=1:n
  H1(i)=H1(i)+(dM(i,j,j)-dM(j,j,i)/2)*dq(j)^2;
  for k=1:n
   C(i,j)=C(i,j)+(dM(i,j,k)+dM(i,k,j)-dM(j,k,i))*dq(k)/2;
  end
 end
end
h=C*dq; D=r.B*dq; Qext=cargas_dh(r,q,cargas,c);
K=dq.'*M*dq/2; P=0;
for i=1:n,P=P-r.massas(i)*r.gravidade(:).'*c.pos_cm(:,i);end
Rayleigh=dq.'*r.B*dq/2;
s=struct('M',M,'C',C,'H1',H1,'H2',h-H1,'h',h,'G',G, ...
 'D',D,'Qext',Qext,'Qdis',Qdis,'tau',M*ddq+h+D+G-Qext-Qdis,'dM',dM,'cinematica',c,'K',K,'P',P,'Rayleigh',Rayleigh);
end
