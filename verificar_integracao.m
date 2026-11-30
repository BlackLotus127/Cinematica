function verificar_integracao(executarSuites)
% Testa a ponte e, opcionalmente, as suites numericas anteriores sem GUI.
% Nao executa consultas simbolicas; RRR 6 GL tem teste proprio.
if nargin<1,executarSuites=false;end
raiz=fileparts(mfilename('fullpath'));anterior=pwd;pathAnterior=path;
limpar=onCleanup(@()restaurar(anterior,pathAnterior));
addpath(fullfile(raiz,'dinamica'),'-end');addpath(fullfile(raiz,'cinematica'),'-begin');
addpath(fullfile(raiz,'integracao'),'-begin');cd(raiz);
rngAnterior=rng;limparRng=onCleanup(@()rng(rngAnterior));
tipos={'Cartesiano PPP','Cilindrico RPP','Esferico RRP','SCARA RRP','Antropomorfico RRR'};
for i=1:5
 for pulso=[false true]
  c=configuracao(tipos{i});
  if pulso
   o=planejar_manipuladores_6gl(c);
  elseif i==5
   o=planejar_antropomorfico_plano(c);
  else
   o=planejar_cadeia_aberta_plano(c);
  end
  pacote=preparar_integracao(o);n=size(o.q,1);f=fisica(n);
  r=calcular_integracao(pacote,f,[1 ceil(numel(o.t)/2) numel(o.t)]);
  assert(max(r.erroGeometria(:))<1e-8,'Geometria nao coincide.');
  for k=1:numel(r.t)
   s=r.detalhes{k};v=r.estados(:,2,k);a=r.estados(:,3,k);
   assert(norm(s.M-s.M.','fro')<1e-9 && min(eig(s.M))>-1e-9,'M nao e simetrica/semidefinida.');
   assert(norm(s.tau-(s.M*a+s.H1+s.H2+s.D+s.G-s.Qext-s.Qdis))<1e-8,'Identidade dinamica violada.');
   assert(abs(s.K-.5*v.'*s.M*v)<1e-9,'Energia incoerente.');
   ne=newton_euler_dh(r.modelo,r.estados(:,1,k),v,a);
   assert(norm(ne-(s.tau+s.Qext+s.Qdis-s.D))<1e-6,'Referencia independente Newton-Euler divergente.');
   dM=zeros(n);for j=1:n,dM=dM+s.dM(:,:,j)*v(j);end
   assert(abs(v.'*(dM-2*s.C)*v)<1e-8,'Identidade de potencia violada.');
  end
  fExtra=f;fExtra.B=.008*eye(n)+.002*ones(n);
  fExtra.cargasAdicionais=struct('elo',{1,n},'ponto',{[.01;0;0],[0;.02;.01]},...
   'forca',{[.3;-.1;-.5],[.2;.4;-.6]},'momento',{zeros(3,1),[.01;-.02;.03]});
  meio=ceil(numel(o.t)/2);extra=calcular_integracao(pacote,fExtra,meio);
  se=extra.detalhes{1};previsto=cargas_dh(extra.modelo,o.q(:,meio),fExtra.cargasAdicionais);
  assert(norm(se.Qext-r.detalhes{2}.Qext-previsto)<1e-8,'Cargas nos elos foram duplicadas ou ignoradas.');
  assert(abs(2*extra.verificacoes.Rayleigh-extra.verificacoes.potenciaDissipada)<1e-9,...
   'Rayleigh/dissipacao com B acoplada incoerentes.');
  assert(max(extra.verificacoes.erroNewtonEuler)<1e-6&&max(extra.verificacoes.erroDiretaSerial)<1e-6,...
   'Conferencia dinamica da ponte falhou.');
  recuperada=validar_fisica_salva(pacote,extra);assert(isequal(recuperada.B,fExtra.B),'Recarga perdeu B.');
  arquivoRuim=extra;arquivoRuim.modelo.base(1,4)=arquivoRuim.modelo.base(1,4)+.02;
  exigirErro(@()validar_fisica_salva(pacote,arquivoRuim));
  % Congelar snapshot: mudar um elo depois nao pode reproduzir a mesma FK.
  adulterado=pacote;adulterado.origem.cfg.l(1)=c.l(1)+.03;
  if i~=1,exigirErro(@()calcular_integracao(adulterado,f,1));end
  invalido=o;invalido.indices_invalidos=1;exigirErro(@()preparar_integracao(invalido));
  f.cm(1)=NaN;exigirErro(@()calcular_integracao(pacote,f,1));
  fprintf('[OK] Integracao %s: %d GL, FK/frames, energia, termos e rejeicoes.\n',tipos{i},n);
 end
end
% Tres sequencias editaveis nos pulsos genericos.
for i=[2 3]
 for seq={'Z-Y-X','X-Y-X','Z-Y-Z'}
  c=configuracao(tipos{i});c.sequenciaPulso=seq{1};o=planejar_manipuladores_6gl(c);
  r=calcular_integracao(preparar_integracao(o),fisica(6),[1 numel(o.t)]);
  assert(max(r.erroGeometria(:))<1e-8,'Sequencia de pulso mudou geometria.');
 end
end
conferirStewart();
testar_pernas_stewart();
if executarSuites
 cd(fullfile(raiz,'cinematica'));
 diagnosticar_compatibilidade;verificar_codigo_simulador;verificar_simulador_robotica;
 cd(fullfile(raiz,'dinamica'));addpath(pwd,'-begin');
 relatorio=auditar_programa(false,false);assert(relatorio.aprovado,'Suite numerica de dinamica falhou.');
end
fprintf('INTEGRACAO_APROVADA_NO_ESCOPO_EXECUTADO\n');
end
function c=configuracao(tipo)
c=struct('tipo',tipo,'l',[.30;.45;.35],'m',ones(3,1),...
 'plano',struct('origem',[0;0;.30],'normal',[0;1;0],'x',[1;0;0]),...
 'mundo',struct('origemBase',[.1;-.1;.05],'eulerBaseZYX',[.1;-.2;.3],'min',-2*ones(3,1),'max',2*ones(3,1)),...
 'piF',[.35;-.05;0],'pfF',[.34;-.04;0],'cF',[.345;-.045;0],'pontosF',[],...
 'caminho','reta','perfil','quinta','tempo',2,'intervalos',20,'eTCP',[.012;-.006;.008],...
 'lPulso',.06,'lEfetuador',.08,'eulerInicial',[.2;.3;-.1],'eulerFinal',[.21;.28;-.07],...
 'limiarSingular',1e-5,'lambdaDLS',.02,'e1',zeros(3,1),'e2',zeros(3,1),'e3',zeros(3,1),...
 'qInicial',[0;-1;2],'qmin',-pi*ones(3,1),'qmax',pi*ones(3,1),...
 'qPulso0',zeros(3,1),'qPulsoMin',-pi*ones(3,1),'qPulsoMax',pi*ones(3,1),...
 'sequenciaPulso','Z-Y-X','ombro','automatico','cotovelo','automatico');
switch tipo
 case 'Cartesiano PPP'
  c.l=zeros(3,1);c.qInicial=[.35;0;.35];c.qmin=-ones(3,1);c.qmax=ones(3,1);
 case 'Cilindrico RPP'
  c.l=[.3;0;0];c.qInicial=[0;0;.35];c.qmin=[-pi;-.5;.001];c.qmax=[pi;.8;1];
 case 'Esferico RRP'
  c.l=[.3;.35;0];c.qInicial=[0;0;.15];c.qmin=[-pi;-pi;-.34];c.qmax=[pi;pi;1.2];
 case 'SCARA RRP'
  c.qInicial=[0;0;0];c.qmin=[-pi;-pi;-.2];c.qmax=[pi;pi;.8];c.lPulso=.02;c.lEfetuador=.02;
 otherwise
  c.sequenciaPulso='X-Y-X';c.e1=[0;.003;0];c.e2=[0;.005;0];c.e3=[.004;0;.003];
end
if any(strcmp(tipo,{'Cartesiano PPP','SCARA RRP'}))
 c.qPulso0=0;c.qPulsoMin=-pi;c.qPulsoMax=pi;c.sequenciaPulso='Z';c.eulerInicial=zeros(3,1);c.eulerFinal=[0;0;.03];
end
end
function f=fisica(n)
f=struct('massas',ones(n,1),'cm',repmat([.01;-.02;.015],1,n),...
 'inercias',repmat(diag([.002 .003 .004]),1,1,n),'gravidade',[0;0;-9.81],...
 'B',diag(.01*ones(n,1)),'forcaW',[1;-.5;-2],'momentoW',[.1;.2;-.1],'Qdis',.02*ones(n,1));
end
function conferirStewart()
p=parametros_stewart();d=struct('B',p.base,'P',p.plataforma,'L0',.1*ones(6,1),...
 'qmin',zeros(6,1),'qmax',2*ones(6,1),'mPlataforma',4,'RW0',rotacao_integrada([.2;-.1;.3]),...
 'OW0',[.1;-.2;.3],'e',[.03;-.01;.02]);
t=[0 .1 .2];q0=[0;0;.8;.1;-.15;.2];v=[.02;-.01;.03;.04;-.03;.02];a=[.01;.02;-.01;.02;.01;-.03];
o=struct('d',d,'t',t,'Xplat',zeros(6,3),'Q',zeros(6,3),'twist',zeros(6,3),...
 'ddTwist',zeros(6,3),'Tbp',zeros(4,4,3),'Tbtcp',zeros(4,4,3),...
 'B_W',bsxfun(@plus,d.RW0*d.B,d.OW0),'indices_fora_celula',[]);
for k=1:3
 q=q0+v*t(k)+.5*a*t(k)^2;dq=v+a*t(k);[R,E]=rotacao_integrada(q(4:6));
 dE=zeros(3);for j=1:3,z=complex(q(4:6));z(j)=z(j)+1i*1e-20;[~,Ez]=rotacao_integrada(z);dE=dE+imag(Ez)/1e-20*dq(j+3);end
 w=E*dq(4:6);alpha=E*a(4:6)+dE*dq(4:6);re=R*d.e;
 o.Xplat(:,k)=q;o.Q(:,k)=funcoes_stewart('inversa',q,d);
 o.twist(:,k)=[dq(1:3)+cross(w,re);w];
 o.ddTwist(:,k)=[a(1:3)+cross(alpha,re)+cross(w,cross(w,re));alpha];
 [qExportada,o.Tbp(:,:,k),o.Tbtcp(:,:,k)]=pose_plataforma_stewart([q(1:3)+re;q(4:6)],d.e);
 assert(norm(qExportada-q)<1e-12,'Helper da interface nao preservou a pose da plataforma.');
end
f=fisica(1);f.B=.01*eye(6);f.Qdis=zeros(6,1);
r=calcular_integracao(preparar_integracao(o),f);
for k=1:3
 assert(norm(r.estados(:,2,k)-(v+a*t(k)))<1e-9 && norm(r.estados(:,3,k)-a)<1e-8,'Twist/Euler ou offset de plataforma incorreto.');
 assert(norm(r.detalhes{k}.erro)<1e-7,'Referencia Newton-Euler Stewart divergente.');
end
assert(max(r.erroGeometria(:))<1e-8,'Geometria Stewart incompativel.');
fExtra=f;fExtra.molasK=10*ones(6,1);fExtra.molasRepouso=.7*ones(6,1);
fExtra.cargasAdicionais=struct('elo',{1,1},'ponto',{[.02;0;0],[0;-.03;.01]},...
 'forca',{[.3;-.1;-.5],[.2;.4;-.6]},'momento',{zeros(3,1),[.01;-.02;.03]});
extra=calcular_integracao(preparar_integracao(o),fExtra,2);
R=extra.detalhes{1}.R;E=extra.detalhes{1}.E;
F=d.RW0.'*f.forcaW;mom=d.RW0.'*f.momentoW+cross(R*d.e,F);
for iCarga=1:numel(fExtra.cargasAdicionais)
 c=fExtra.cargasAdicionais(iCarga);fc=d.RW0.'*c.forca;
 F=F+fc;mom=mom+d.RW0.'*c.momento+cross(R*c.ponto,fc);
end
assert(norm(extra.detalhes{1}.Qext-[F;E.'*mom])<1e-9,'Reducao das cargas Stewart duplicou momento.');
energiaMolas=.5*sum(fExtra.molasK.*(extra.detalhes{1}.comprimentos-fExtra.molasRepouso).^2);
assert(abs(extra.energias(2)-r.energias(2,2)-energiaMolas)<1e-9,'Potencial elastico nao foi transferido.');
assert(max(extra.verificacoes.erroNewtonEuler)<1e-6,'Newton-Euler com molas/cargas divergente.');
recuperada=validar_fisica_salva(preparar_integracao(o),extra);
assert(isequal(recuperada.molasK,fExtra.molasK),'Recarga perdeu molas.');
fPernas=fExtra;fPernas.pernas=exemplo_pernas_stewart(d.L0+o.Q(:,1));
comPernas=calcular_integracao(preparar_integracao(o),fPernas);
assert(norm(comPernas.esforcos(:,2)-extra.esforcos,inf)>1e-5,'Massas das pernas foram ignoradas.');
assert(all(comPernas.verificacoes.erroNewtonEuler<1e-6),'Pernas da ponte divergem da referencia.');
assert(isequal(comPernas.modelo.pernas,fPernas.pernas),'Ponte mudou as propriedades das pernas.');
recuperada=validar_fisica_salva(preparar_integracao(o),comPernas);
assert(isequal(recuperada.pernas,fPernas.pernas),'Recarga perdeu as propriedades das pernas.');
for j=1:numel(comPernas.t)
 s=comPernas.detalhes{j};
 aRec=dinamica_direta_stewart(comPernas.modelo,comPernas.estados(:,1,j),comPernas.estados(:,2,j),...
  s.forcas,struct('forca',zeros(3,1),'momento',zeros(3,1),'ponto',zeros(3,1)));
 % Conferencia direta com todas as cargas usando seus esforcos generalizados.
 diferenca=s.M*(aRec-comPernas.estados(:,3,j))+s.Qext+s.Qdis;
 assert(norm(diferenca,inf)<1e-7,'Direta reduzida com pernas nao preserva as cargas.');
end

pacote=preparar_integracao(o);adulterado=pacote;adulterado.origem.d.e(1)=d.e(1)+.02;
exigirErro(@()calcular_integracao(adulterado,f,1));
adulterado=pacote;adulterado.origem.Tbp(1,4,1)=o.Tbp(1,4,1)+.02;
exigirErro(@()calcular_integracao(adulterado,f,1));
adulterado=pacote;adulterado.origem.d.OW0(1)=d.OW0(1)+.02;
exigirErro(@()calcular_integracao(adulterado,f,1));
fRuim=f;fRuim.Qdis(1)=NaN;exigirErro(@()calcular_integracao(pacote,fRuim,1));
f.inercias(:)=NaN;exigirErro(@()calcular_integracao(preparar_integracao(o),f));
fprintf('[OK] Integracao Stewart: mesmas fixacoes/cursos, TCP excentrico, base rotacionada e twist/Euler.\n');
end
function exigirErro(funcao)
falhou=false;
try
 funcao();
catch
 falhou=true;
end
assert(falhou,'Entrada inconsistente deveria ser rejeitada.');
end
function restaurar(pasta,caminho)
cd(pasta);path(caminho);
end
