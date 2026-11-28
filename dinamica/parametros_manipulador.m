function p = parametros_manipulador(nome,gl)
% PARAMETROS_MANIPULADOR Dados ILUSTRATIVOS editaveis: 3, 4 ou 6 GDL.
if nargin<2,gl=3;end
assert(isnumeric(gl)&&isreal(gl)&&isscalar(gl)&&isfinite(gl)&&any(gl==[3 4 6]),'GL deve ser 3, 4 ou 6.');
% SI: m, kg, kg*m^2; angulos em rad. Nao sao dados de um robo real.
% cm(:,i) e inercias(:,:,i) sao relativos ao referencial DH do elo i.
nomes={'scara','esferico','cilindrico','antropomorfico','cartesiano'};
assert(any(strcmpi(nome,nomes)),'Familia desconhecida.');
p.L=[0.4 0.3]; p.h=0.2; p.r0=0.25; p.d2=0; % offset lateral do esferico
if strcmpi(nome,'cilindrico'), p.ordem='RPP'; end % padrao original; PRP tambem disponivel
p.massas=[2;1.5;0.8]; p.cm=zeros(3,3);
switch lower(nome)
 case {'scara','antropomorfico'}
  if strcmpi(nome,'scara')
   p.cm(:,1)=[-p.L(1)/2;0;0]; p.cm(:,2)=[-p.L(2)/2;0;0];
  else
   p.cm(:,2)=[-p.L(1)/2;0;0]; p.cm(:,3)=[-p.L(2)/2;0;0];
  end
 case 'esferico'
  p.cm(:,3)=[0;0;-0.08];
 case 'cilindrico'
  p.cm(:,3)=[0;0;-0.08];
end
p.inercias=zeros(3,3,3);
% Pequenos corpos rigidos com dimensoes fixas apenas para demonstracao.
for i=1:3
 p.inercias(:,:,i)=diag(p.massas(i)*[0.004 0.005 0.006]);
end
p.gravidade=[0;0;-9.81]; p.base=eye(4); p.ferramenta=eye(4);
p.gl=gl;p.punho='nenhum';
if gl>3
 if gl==4,p.punho='Z';else
  p.punho='ZYZ';if strcmpi(nome,'antropomorfico'),p.punho='XYX';end
 end
 p.massas=[p.massas;.25;.20;.15];p.massas=p.massas(1:gl);
 p.cm(:,4:gl)=repmat([0;0;.02],1,gl-3);
 for i=4:gl,p.inercias(:,:,i)=diag(p.massas(i)*[.0004 .0005 .0006]);end
end
p.B=zeros(gl); % amortecimento viscoso nas juntas, simetrico PSD
end
