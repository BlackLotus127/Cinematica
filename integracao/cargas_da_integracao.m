function cargas=cargas_da_integracao(f,pacote,modelo,R)
% Forcas/binarios em W, pontos locais; reduz cargas da Stewart sem duplicar bracos.
if nargin<4,R=eye(3);end
extras=struct([]);if isfield(f,'cargasAdicionais'),extras=f.cargasAdicionais;end
assert(isstruct(extras),'Cargas adicionais devem ser estruturas.');
serial=strcmp(pacote.familia,'serial');n=1;if serial,n=numel(modelo.tipo);end
cargas=repmat(struct('elo',n,'ponto',zeros(3,1),'forca',zeros(3,1),'momento',zeros(3,1)),1,numel(extras)+1);
if serial,cargas(1).ponto=modelo.ferramenta(1:3,4);else,cargas(1).ponto=pacote.origem.d.e(:);end
cargas(1).forca=f.forcaW(:);cargas(1).momento=f.momentoW(:);
for k=1:numel(extras)
 c=extras(k);
 assert(isfield(c,'elo')&&isnumeric(c.elo)&&isreal(c.elo)&&isscalar(c.elo)&&isfinite(c.elo)&&c.elo==fix(c.elo)&&c.elo>=1&&c.elo<=n,...
  'Elo da carga invalido; na Stewart use 1 para a plataforma.');
 for campo={'ponto','forca','momento'}
  v=c.(campo{1});assert(isnumeric(v)&&isreal(v)&&numel(v)==3&&all(isfinite(v(:))),'Carga requer ponto, forca e momento de tres valores reais finitos.');
 end
 cargas(k+1)=struct('elo',c.elo,'ponto',c.ponto(:),'forca',c.forca(:),'momento',c.momento(:));
end
if ~serial
 RW0=pacote.origem.d.RW0;F=zeros(3,1);M=F;
 for k=1:numel(cargas)
  f0=RW0.'*cargas(k).forca;m0=RW0.'*cargas(k).momento;
  F=F+f0;M=M+m0+cross(R*cargas(k).ponto,f0);
 end
 cargas=struct('forca',F,'momento',M,'ponto',zeros(3,1));
end
end
