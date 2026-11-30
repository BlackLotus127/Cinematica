function resultado=calcular_integracao(pacote,f,indices,continuar)
% Avalia a MESMA trajetoria; nao gera nova IK nem refaz geometria canonica.
if nargin<3 || isempty(indices),indices=1:numel(pacote.origem.t);end
if nargin<4,continuar=@()true;end
out=pacote.origem;N=numel(out.t);
assert(any(strcmp(pacote.familia,{'serial','stewart'})),'Familia integrada desconhecida.');
assert(isnumeric(indices)&&isreal(indices)&&isvector(indices)&&all(isfinite(indices))&&all(indices==fix(indices))&&all(indices>=1&indices<=N),'Indices de amostras invalidos.');
for campo={'gravidade','forcaW','momentoW'}
 v=f.(campo{1});assert(isnumeric(v)&&isreal(v)&&numel(v)==3&&all(isfinite(v(:))),'Vetor fisico deve ter tres valores reais finitos.');
end
nEstado=6;if strcmp(pacote.familia,'serial'),nEstado=size(out.q,1);end
assert(isnumeric(f.Qdis)&&isreal(f.Qdis)&&numel(f.Qdis)==nEstado&&all(isfinite(f.Qdis(:))),'Qdis deve ter um valor real finito por coordenada.');
L=numel(indices);esforcos=zeros(6,L);M=zeros(6,6,L);C=M;
termos=zeros(6,7,L);energia=zeros(2,L);erroGeometria=zeros(2,L);
estados=zeros(6,3,L);detalhes=cell(1,L);
rayleigh=zeros(1,L);potenciaDissipada=zeros(1,L);erroNE=zeros(1,L);erroTermos=zeros(1,L);erroDireta=nan(1,L);
if strcmp(pacote.familia,'serial')
 n=size(out.q,1);r=modelo_cinematica_dinamica(out.cfg,n,f);
 cargas=cargas_da_integracao(f,pacote,r);
else
 n=6;d=out.d;p=parametros_stewart();p.base=d.B;p.plataforma=d.P;
 assert(isscalar(f.massas)&&isequal(size(f.cm),[3 1])&&isequal(size(f.inercias),[3 3]),'Stewart requer massa, CM e tensor de uma plataforma.');
 p.massa=f.massas(1);p.cm=f.cm(:,1);p.inercia=f.inercias(:,:,1);
 p.gravidade=d.RW0.'*f.gravidade(:);p.b=diag(f.B);p.k=zeros(6,1);p.l0=zeros(6,1);
 if isfield(f,'pernas'),p.pernas=f.pernas;end
 if isfield(f,'molasK'),p.k=f.molasK(:);end
 if isfield(f,'molasRepouso'),p.l0=f.molasRepouso(:);end
 p.comprimento_min=d.L0(:)+d.qmin(:);p.comprimento_max=d.L0(:)+d.qmax(:);
 assert(isequal(size(f.B),[6 6]) && norm(f.B-diag(diag(f.B)),'fro')<1e-12,'Stewart integrada requer amortecimento diagonal nas pernas.');
 validar_stewart(p);r=p;
end
for j=1:L
 assert(continuar(),'integracao:Cancelada','Calculo cancelado; nenhum resultado parcial aprovado.');
 k=indices(j);
 if strcmp(pacote.familia,'serial')
  q=out.q(:,k);dq=out.dq(:,k);ddq=out.ddq(:,k);
  geom=cinematica_dh(r,q);RW0=out.TW0(1:3,1:3);pW=out.TW0(1:3,4)+RW0*out.P_TCP(:,k);
  if isfield(out,'R_TCP'),R0=out.R_TCP(:,:,k);else,R0=out.TTCP(1:3,1:3,k);end
  erroGeometria(:,j)=[norm(geom.Tf(1:3,4)-pW);norm(geom.Tf(1:3,1:3)-RW0*R0,'fro')];
  assert(all(erroGeometria(:,j)<1e-8),'integracao:Geometria','FK dinamica diverge do robo cinematico.');
  if isfield(out,'T01') && isfield(out,'T12') && isfield(out,'T23')
   T=out.TW0;
   campos={'T01','T12','T23'};
   for b=1:3
    T=T*out.(campos{b})(:,:,k);
    assert(norm(geom.T(:,:,b)-T,'fro')<1e-8,'integracao:Geometria','Frame de elo diverge da cinematica.');
   end
  end

  s=dinamica_manipulador(r,q,dq,ddq,cargas,f.Qdis);
  tau=s.tau;partes=[s.M*ddq s.H1 s.H2 s.D s.G -s.Qext -s.Qdis];
  ne=newton_euler_dh(r,q,dq,ddq);erroNE(j)=norm(tau-(ne+s.D-s.Qext-s.Qdis),inf);
  rayleigh(j)=s.Rayleigh;
  if rcond(s.M)>1e-12
   recuperada=dinamica_direta(s.M,s.h,s.G,s.D,tau,s.Qext,s.Qdis);erroDireta(j)=norm(recuperada-ddq,inf);
  end
 else
  q=out.Xplat(:,k);[R,E]=rotacao_integrada(q(4:6));
  assert(rcond(E)>1e-8,'integracao:Euler','Euler singular; nao converter twist em derivadas Euler nesta pose.');
  w=out.twist(4:6,k);alpha=out.ddTwist(4:6,k);re=R*d.e(:);
  dq=[out.twist(1:3,k)-cross(w,re);E\w];
  dE=zeros(3);h=1e-20;
  for a=1:3
   z=complex(q(4:6));z(a)=z(a)+1i*h;[~,Ez]=rotacao_integrada(z);dE=dE+imag(Ez)/h*dq(a+3);
  end
  ddq=[out.ddTwist(1:3,k)-cross(alpha,re)-cross(w,cross(w,re));E\(alpha-dE*dq(4:6))];
  geom=nucleo_stewart(p,q);
  erroGeometria(1,j)=max([max(abs(geom.comprimentos-(d.L0(:)+out.Q(:,k)))),...
   norm(q(1:3)-out.Tbp(1:3,4,k)),norm(q(1:3)+re-out.Tbtcp(1:3,4,k))]);
  erroGeometria(2,j)=max(norm(R-out.Tbp(1:3,1:3,k),'fro'),norm(R-out.Tbtcp(1:3,1:3,k),'fro'));
  if isfield(out,'B_W')
   baseW=bsxfun(@plus,d.RW0*d.B,d.OW0(:));
   erroGeometria(1,j)=max(erroGeometria(1,j),max(abs(baseW(:)-out.B_W(:))));
  end
  assert(all(erroGeometria(:,j)<1e-8),'integracao:Geometria','Geometria Stewart diverge em t=%.6g s: posicao %.3g m, rotacao %.3g.',out.t(k),erroGeometria(1,j),erroGeometria(2,j));
  cargas=cargas_da_integracao(f,pacote,p,R);
  s=dinamica_stewart(p,q,dq,ddq,cargas,f.Qdis);tau=s.forcas;partes=s.termos;
  erroNE(j)=norm(s.erro,inf);rayleigh(j)=.5*sum(p.b.*s.velocidades.^2);
 end
 esforcos(1:n,j)=tau;M(1:n,1:n,j)=s.M;C(1:n,1:n,j)=s.C;
 termos(1:n,:,j)=partes;energia(:,j)=[s.K;s.P];estados(1:n,:,j)=[q dq ddq];
 detalhes{j}=s;potenciaDissipada(j)=dq.'*s.D;erroTermos(j)=norm(sum(partes,2)-tau,inf);
end
resultado=struct('versao',1,'pacote',pacote,'fisica',f,'modelo',r,'indices',indices,...
 't',out.t(indices),'esforcos',esforcos(1:n,:),'M',M(1:n,1:n,:),...
 'C',C(1:n,1:n,:),'termos',termos(1:n,:,:),'energias',energia,...
 'estados',estados(1:n,:,:),'erroGeometria',erroGeometria,'detalhes',{detalhes},...
 'rotulosTermos',{{'M ddq','H1','H2','D','G','-Qext','-Qdis'}});
resultado.verificacoes=struct('Rayleigh',rayleigh,'potenciaDissipada',potenciaDissipada,...
 'erroNewtonEuler',erroNE,'erroSomaTermos',erroTermos,'erroDiretaSerial',erroDireta);
baseEtapa=reshape(sum(termos(1:n,[1 2 3 5],:),2),n,L);
viscosa=baseEtapa+reshape(termos(1:n,4,:),n,L);
resultado.etapas=struct('semAtritoCargas',baseEtapa,'comViscoso',viscosa,'comCargasQdis',esforcos(1:n,:));
end
