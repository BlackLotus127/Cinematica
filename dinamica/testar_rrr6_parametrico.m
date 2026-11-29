function testar_rrr6_parametrico()
% Requer Symbolic Math Toolbox. Nao e chamado pelas verificacoes numericas.
% Canonico: inclui a substituicao RRR 6 GL versus o motor DH.
% Tambem funciona a partir da pasta dinamica, sem inicializar a interface.
pathAnterior=path;limparPath=onCleanup(@()path(pathAnterior)); %#ok<NASGU>
raiz=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz,'integracao'),'-begin');
testar_simbolico_parametrico(true);
c=struct('tipo','Antropomorfico RRR','sequenciaPulso','X-Y-X','l',[.18 .31 .27],...
 'e1',[.01 -.02 .015],'e2',[-.012 .01 .02],'e3',[.005 .008 -.01],...
 'lPulso',.045,'lEfetuador',.03,'eTCP',[.01 -.015 .02],...
 'mundo',struct('eulerBaseZYX',[.2 -.3 .4],'origemBase',[.1 -.2 .05]));
f=struct('massas',(.7:.2:1.7).','cm',[.01:.01:.06;-.02*ones(1,6);.03*ones(1,6)],...
 'inercias',repmat([.02 .001 -.002;.001 .025 .001;-.002 .001 .03],1,1,6),...
 'gravidade',[1;-2;-9],'B',diag(.1:.1:.6)+.01*ones(6),...
 'Qdis',(-.01:-.01:-.06).','forcaW',[2;-3;1],'momentoW',[.1;.2;-.3],...
 'cargasAdicionais',struct('elo',{2,5},'ponto',{[.02;-.01;.03],[-.01;.02;.01]},...
 'forca',{[1;2;-1],[-2;1;3]},'momento',{[.1;0;.2],[0;-.1;.3]}));
origem=struct('cfg',c,'fisica',f);
out=calcular_simbolico_dinamica(struct('fonte','rrr6_integrado','origem',origem));
s=out.s;verifica_zero(s.C*s.dq-s.h);verifica_zero(s.H1+s.H2-s.h);verifica_zero(s.M-s.M.');
assert(numel(unique(out.parametros(:,1)))==size(out.parametros,1),'Parametros repetidos.');
valores=parametros_rrr6_integrados(out,origem);r=modelo_cinematica_dinamica(c,6,f);
pacote=struct('familia','serial');cargas=cargas_da_integracao(f,pacote,r);
campos={'M','C','H1','H2','h','G','D','Qext','Qdis','tau','K','P','Rayleigh'};
for caso=1:4
 q=(1:6)'*(.1+.13*caso);dq=(-1).^(1:6)'*.09*caso;ddq=(1:6)'*-.025;
 if caso==4,q=zeros(6,1);end % pulso alinhado: sem inversao de Jacobiano
 a=avaliar_rrr6_parametrico(out,q,dq,ddq,valores);b=dinamica_manipulador(r,q,dq,ddq,cargas,f.Qdis);
 for k=1:numel(campos)
  nome=campos{k};erro=norm(a.(nome)-b.(nome),inf);
  assert(erro<1e-8*max(1,norm(b.(nome),inf)),['RRR integrado simbolico diverge: ' nome]);
 end
 ne=newton_euler_dh(r,q,dq,ddq);
 assert(norm(a.tau-(ne+a.D-a.Qext-a.Qdis),inf)<1e-8,'Divergencia Newton-Euler.');
 assert(abs(dq.'*a.D-2*a.Rayleigh)<1e-10,'Divergencia Rayleigh.');
end
% Diferencas finitas independentes sobre M avaliada pelo grafo.
passo=1e-5;dM=zeros(6,6,6);
for k=1:6
 e=zeros(6,1);e(k)=passo;
 mais=avaliar_rrr6_parametrico(out,q+e,dq,ddq,valores);
 menos=avaliar_rrr6_parametrico(out,q-e,dq,ddq,valores);
 dM(:,:,k)=(mais.M-menos.M)/(2*passo);
end
C=zeros(6);
for i=1:6,for j=1:6,for k=1:6,C(i,j)=C(i,j)+(dM(i,j,k)+dM(i,k,j)-dM(j,k,i))*dq(k)/2;end,end,end
assert(norm(C-a.C,inf)<1e-7,'C diverge das diferencas finitas de M.');
Mdot=zeros(6);for k=1:6,Mdot=Mdot+dM(:,:,k)*dq(k);end
assert(norm((Mdot-2*a.C)+(Mdot-2*a.C).',inf)<1e-7,'Identidade energetica de C falhou.');
% Mesmo grafo, segunda geometria/propriedades: nenhum numero ficou embutido.
origem.cfg.l=[.23 .29 .34];origem.cfg.mundo.eulerBaseZYX=[-.1 .2 -.3];
origem.fisica.massas=f.massas*1.3;origem.fisica.gravidade=[0;0;-9.81];
v2=parametros_rrr6_integrados(out,origem);r2=modelo_cinematica_dinamica(origem.cfg,6,origem.fisica);
b=dinamica_manipulador(r2,q,dq,ddq,cargas,origem.fisica.Qdis);
a=avaliar_rrr6_parametrico(out,q,dq,ddq,v2);
assert(norm(a.tau-b.tau,inf)<1e-8,'Segunda substituicao parametrica diverge.');
fprintf('RRR6_PARAMETRICO_APROVADO_NO_ESCOPO_EXECUTADO\n');
end
