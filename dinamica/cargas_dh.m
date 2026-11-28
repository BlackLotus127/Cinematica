function Q = cargas_dh(r,q,cargas,c)
% Cada carga: elo, ponto LOCAL desse elo, forca e momento no referencial FIXO.
% Momento e binario adicional, sem duplicar o momento da propria forca.
% Ex.: elo=n; ponto=r.ferramenta(1:3,4) aplica forca na ponta da ferramenta.
n=numel(r.tipo); Q=zeros(n,1);
if nargin<3 || isempty(cargas), return; end
if nargin<4, c=cinematica_dh(r,q); end
for k=1:numel(cargas)
 f=cargas(k); i=f.elo;
 assert(isscalar(i) && i==fix(i) && i>=1 && i<=n,'elo deve ser inteiro de 1 a n.');
 assert(numel(f.ponto)==3 && numel(f.forca)==3 && numel(f.momento)==3, ...
  'Ponto, forca e momento devem ter tres componentes.');
 valores=[f.ponto(:);f.forca(:);f.momento(:)];
 assert(isnumeric(valores) && isreal(valores) && all(isfinite(valores)),'Carga deve ser real finita.');
 T=c.T(:,:,i); p=T(1:3,4)+T(1:3,1:3)*f.ponto(:);
 Jv=zeros(3,n); Jw=zeros(3,n);
 for j=1:i
  z=r.sentido(j)*c.eixos(:,j);
  if r.tipo(j)=='R', Jv(:,j)=cross(z,p-c.origens(:,j)); Jw(:,j)=z;
  else, Jv(:,j)=z; end
 end
 Q=Q+Jv.'*f.forca(:)+Jw.'*f.momento(:);
end
end
