function robo = criar_manipulador(nome,p)
% CRIAR_MANIPULADOR Modelos de 3/4/6 GDL, sem equacoes prontas de torque.
% p vem de parametros_manipulador; edite todos os dados fisicos antes de criar.
% DH = [theta0 d0 a alpha]. R: theta=theta0+s*q. P: d=d0+s*q.
% Nao se ajustam centros de massa/inercia automaticamente ao mudar comprimentos.
if nargin<2, p=parametros_manipulador(nome); end
nome=lower(nome); base_familia=eye(4);
switch nome
 case 'scara'
  tipo='RRP'; dh=[0 p.h p.L(1) 0;0 0 p.L(2) 0;0 0 0 0];
  sentido=[1;1;-1]; % terceira coordenada positiva para baixo
 case 'esferico'
  d2=0; if isfield(p,'d2'), d2=p.d2; end
  tipo='RRP'; dh=[0 p.h 0 -pi/2;0 d2 0 pi/2;0 p.r0 0 0];
  sentido=ones(3,1); % q2 medido a partir da vertical
 case 'cilindrico'
  ordem='RPP'; if isfield(p,'ordem'), ordem=upper(p.ordem); end
  switch ordem
   case 'PRP'
    tipo='PRP'; dh=[0 p.h 0 0;-pi/2 0 0 -pi/2;0 p.r0 0 0];
    % Cap. 1, p. 10: q1 vertical, q2 azimute, q3 radial.
   case 'RPP'
    tipo='RPP'; dh=[0 p.h 0 0;-pi/2 0 0 -pi/2;0 p.r0 0 0];
    % Variante anterior: q1 azimute, q2 vertical, q3 radial.
   otherwise
    error('Ordem do cilindrico deve ser PRP ou RPP.');
  end
  sentido=ones(3,1);
 case 'antropomorfico'
  tipo='RRR'; dh=[0 p.h 0 pi/2;0 0 p.L(1) 0;0 0 p.L(2) 0];
  sentido=ones(3,1);
 case 'cartesiano'
  tipo='PPP'; dh=[0 0 0 -pi/2;-pi/2 0 0 -pi/2;0 0 0 0];
  % Reorienta o modelo DH para q=[x;y;z] no referencial da base do usuario.
  base_familia(1:3,1:3)=[0 0 1;0 1 0;-1 0 0];
  base_familia(3,4)=p.h; sentido=[1;1;-1];
 otherwise
  error('Familia desconhecida. Para outro arranjo forneca um robo DH proprio.');
end
gl=3;if isfield(p,'gl'),gl=p.gl;end
assert(isnumeric(gl)&&isreal(gl)&&isscalar(gl)&&isfinite(gl)&&any(gl==[3 4 6]),'GL deve ser 3, 4 ou 6.');
pre=repmat(eye(3),1,1,gl);ferramenta=p.ferramenta;punho='nenhum';
if gl==4
 tipo=[tipo 'R'];dh=[dh;0 0 0 0];sentido=[sentido;1];punho='Z';
elseif gl==6
 punho='ZYZ';if strcmp(nome,'antropomorfico'),punho='XYX';end
 if isfield(p,'punho'),punho=upper(p.punho);end
 assert(any(strcmp(punho,{'XYX','ZYZ'})),'Punho de 6 GDL deve ser XYX ou ZYZ.');
 tipo=[tipo 'RRR'];dh=[dh;0 0 0 -pi/2;0 0 0 pi/2;0 0 0 0];sentido=[sentido;ones(3,1)];
 if strcmp(punho,'XYX')
  S=[0 0 1;0 1 0;-1 0 0];pre(:,:,4)=S;
  T=eye(4);T(1:3,1:3)=S.';ferramenta=T*p.ferramenta;
 end
end
if isfield(p,'sentido'), sentido=p.sentido(:); end
robo=struct('nome',nome,'tipo',tipo,'dh',dh,'sentido',sentido, ...
 'massas',p.massas(:),'cm',p.cm,'inercias',p.inercias, ...
 'gravidade',p.gravidade(:),'base',p.base*base_familia, ...
 'ferramenta',ferramenta,'B',p.B,'pre_rotacoes',pre,'gl',gl,'punho',punho);
validar_robo_dh(robo);
end
