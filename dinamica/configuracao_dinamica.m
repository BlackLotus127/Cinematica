function cfg = configuracao_dinamica(fonte,opcao,ordem,gl)
% Dados iniciais da interface; somente numeros/estruturas, sem equacoes de torque.
if nargin<1, fonte='manipulador'; end
if nargin<2, opcao='scara'; end
if nargin<3, ordem='RPP'; end
if nargin<4,gl=3;end
cfg=struct('versao',1,'fonte',fonte);
if strcmp(fonte,'manipulador')
 cfg.nome=lower(opcao); cfg.parametros=parametros_manipulador(cfg.nome,gl);
 if strcmp(cfg.nome,'cilindrico'), cfg.parametros.ordem=ordem; end
 r=criar_manipulador(cfg.nome,cfg.parametros); cfg.tipo=r.tipo;
 cfg.q=[.3;.4;.15;.2;-.3;.15];cfg.q=cfg.q(1:gl);
 cfg.dq=[.2;-.1;.05;.1;-.2;.15];cfg.dq=cfg.dq(1:gl);
 cfg.ddq=[.1;.2;-.1;.2;.1;-.15];cfg.ddq=cfg.ddq(1:gl);
 switch cfg.nome
  case {'scara','antropomorfico'}, campos={'L1','L2','h'};
  case 'esferico', campos={'h','r0','d2'};
  case 'cilindrico', campos={'h','r0'};
  case 'cartesiano', campos={'h'};
 end
 cfg.campos=[campos {'gx','gy','gz'}];
 cfg.unidades_param=repmat({'m'},size(campos));
 cfg.unidades_param=[cfg.unidades_param {'m/s^2','m/s^2','m/s^2'}];
 ponto=r.ferramenta(1:3,4);
else
 assert(strcmp(fonte,'livro') && isnumeric(opcao) && isscalar(opcao) && ...
  opcao==fix(opcao) && opcao>=1 && opcao<=5,'Exemplo deve ser de 1 a 5.');
 cfg.numero=opcao; cfg.nome=sprintf('Exemplo 4.%d',opcao);
 cfg.parametros=struct('m',2,'m1',2,'m2',1,'k',12,'l',.8,'l1',.8,'l2',.6,'g',9.81);
 switch opcao
  case 1
   cfg.tipo='P'; cfg.campos={'m','k'}; cfg.unidades_param={'kg','N/m'};
   cfg.q=.1; cfg.dq=.2; cfg.ddq=.3; ponto=zeros(3,1);
  case 2
   cfg.tipo='PR'; cfg.campos={'m1','m2','k','l','g'};
   cfg.unidades_param={'kg','kg','N/m','m','m/s^2'};
   cfg.q=[.1;pi/6]; cfg.dq=[.2;.3]; cfg.ddq=[.1;-.2]; ponto=zeros(3,1);
  case {3,4,5}
   cfg.tipo='RR'; if opcao==5, cfg.tipo='RP'; end
   cfg.campos={'m1','m2','l1','l2','g'};
   cfg.unidades_param={'kg','kg','m','m','m/s^2'};
   cfg.q=[pi/6;pi/4]; cfg.dq=[.2;.3]; cfg.ddq=[.1;-.2];
   if opcao==5, cfg.q=[pi/6;1.1]; end
   ponto=zeros(3,1); if opcao>=4, ponto(1)=cfg.parametros.l2/2; end
 end
end
n=numel(cfg.tipo); cfg.b=zeros(n,1); cfg.Qdis=zeros(n,1);
c=struct('ativa',false,'elo',n,'ponto',ponto,'forca',zeros(3,1),'momento',zeros(3,1));
cfg.cargas=repmat(c,1,3);
end
