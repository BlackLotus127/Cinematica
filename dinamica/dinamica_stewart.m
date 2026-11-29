function s = dinamica_stewart(p,q,dq,ddq,carga,Qdis)
% Dinamica inversa Stewart 6-UPS: plataforma e pernas inerciais opcionais.
% f positivo empurra a plataforma da base para a fixacao superior.
% carga: forca/momento globais; ponto local na plataforma (momento livre).
% Qdis: esforco aplicado em cada atuador, separado do viscoso.
if nargin<5||isempty(carga),carga=struct('forca',zeros(3,1),'momento',zeros(3,1),'ponto',zeros(3,1));end
if nargin<6,Qdis=zeros(6,1);end
validar_stewart(p);
for v={q,dq,ddq,Qdis}
 a=v{1}; assert(isnumeric(a)&&isreal(a)&&numel(a)==6&&all(isfinite(a(:))),'Estado/Qdis deve ter seis numeros reais finitos.');
end
q=q(:);dq=dq(:);ddq=ddq(:);Qdis=Qdis(:);
for campo={'forca','momento','ponto'}
 a=carga.(campo{1});assert(isnumeric(a)&&isreal(a)&&isequal(size(a),[3 1])&&all(isfinite(a)),'Carga requer vetores coluna 3 x 1 reais finitos.');
end
assert(abs(cos(q(5)))>1e-7,'Singularidade dos angulos de Euler: pitch proximo de +/- pi/2.');
s=nucleo_stewart(p,q); l=s.comprimentos;
assert(all(l>1e-10),'Perna com comprimento nulo.');
assert(all(l>=p.comprimento_min & l<=p.comprimento_max),'Comprimento fora do curso configurado.');
assert(rcond(s.J)>1e-9,'Geometria singular ou proxima de singularidade (J).');
% Derivadas precisas por complex-step: nucleo usa operacoes analiticas.
nc=numel(s.pernas.corpos);dJpernas=zeros(3,6,nc);dWpernas=dJpernas;
dM=zeros(6,6,6); dJ=zeros(6); dJc=zeros(3,6); dE=zeros(3);
for k=1:6
 z=q;z(k)=z(k)+1i*1e-20; t=nucleo_stewart(p,z);
 dM(:,:,k)=imag(t.M)/1e-20; dJ=dJ+imag(t.J)/1e-20*dq(k);
 dJc=dJc+imag(t.Jcm)/1e-20*dq(k); dE=dE+imag(t.E)/1e-20*dq(k);
 for j=1:nc
  dJpernas(:,:,j)=dJpernas(:,:,j)+imag(t.pernas.corpos(j).Jv)/1e-20*dq(k);
  dWpernas(:,:,j)=dWpernas(:,:,j)+imag(t.pernas.corpos(j).W)/1e-20*dq(k);
 end
end
C=zeros(6); H1=zeros(6,1);
for i=1:6
 for j=1:6
  for k=1:6
   gamma=(dM(i,j,k)+dM(i,k,j)-dM(j,k,i))/2;
   C(i,j)=C(i,j)+gamma*dq(k);
   if j==k,H1(i)=H1(i)+gamma*dq(j)^2;end
  end
 end
end
h=C*dq; H2=h-H1; dl=s.J*dq; ddl=s.J*ddq+dJ*dq;
rp=s.R*carga.ponto;
Qext=[carga.forca;s.E.'*(cross(rp,carga.forca)+carga.momento)];
D=s.J.'*(p.b.*dl); Qdisq=s.J.'*Qdis;
base=s.M*ddq+h+s.G;
f=s.J.'\(base-Qext)+p.b.*dl-Qdis;
% Conferencia independente: Newton-Euler de cada corpo (sem Christoffel).
aCM=s.Jcm*ddq+dJc*dq; w=s.E*dq(4:6); alpha=s.E*ddq(4:6)+dE*dq(4:6);
Qne=s.Jcm.'*(p.massa*(aCM-p.gravidade))+s.W.'*(s.Iglobal*alpha+cross(w,s.Iglobal*w));
for j=1:nc
 corpo=s.pernas.corpos(j);ac=corpo.Jv*ddq+dJpernas(:,:,j)*dq;
 wl=corpo.W*dq;al=corpo.W*ddq+dWpernas(:,:,j)*dq;
 Qne=Qne+corpo.Jv.'*(corpo.massa*(ac-p.gravidade))+ ...
  corpo.W.'*(corpo.Iglobal*al+cross(wl,corpo.Iglobal*wl));
end
Qne=Qne+s.J.'*(p.k.*(l-p.l0)+s.pernas.massaRefletida.*ddl);
fne=s.J.'\(Qne-Qext)+p.b.*dl-Qdis;
s.q=q;s.dq=dq;s.ddq=ddq;s.C=C;s.h=h;s.H1=H1;s.H2=H2;s.D=D;s.Qext=Qext;s.Qdis=Qdisq;
s.forcas=f;s.velocidades=dl;s.aceleracoes=ddl;s.dJ=dJ;s.Qdis_atuador=Qdis;
s.K=.5*dq.'*s.M*dq; % P total (plataforma, pernas e molas) vem do nucleo.
s.modeloPernas='ideal';if isfield(p,'pernas')&&p.pernas.ativo,s.modeloPernas='dois_corpos_UPS';end
s.referencia=fne;s.erro=f-fne;s.rcondJ=rcond(s.J);s.dM=dM;
s.termos=[s.J.'\(s.M*ddq) s.J.'\H1 s.J.'\H2 p.b.*dl s.J.'\s.G -s.J.'\Qext -Qdis];
% Coordenadas redundantes y=[q;l], phi=l_geometrico(q)-l=0.
s.Jphi=[s.J -eye(6)];s.dJphi=[dJ zeros(6)];s.phi=zeros(6,1);
s.lambda=-f+p.b.*dl-Qdis; % reacoes da restricao; atuacao liquida nas pernas
s.residuo_dinamica=base+D-Qext-Qdisq-s.J.'*f;
s.residuo_restricao=s.Jphi*[ddq;ddl]+s.dJphi*[dq;dl];
end
