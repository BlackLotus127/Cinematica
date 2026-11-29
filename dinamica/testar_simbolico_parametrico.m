function testar_simbolico_parametrico(incluir_seis)
if nargin<1,incluir_seis=true;end
for numero=1:5
 cfg=configuracao_dinamica('livro',numero);out=calcular_simbolico_dinamica(cfg);
 s=modelo_cap4(numero);Q=s.Q;if numero>=4,Q=subs(Q,s.inercias,s.barras);end
 verifica_zero(out.s.Q-Q);assert(any(strcmp(out.parametros(:,1),'b_1')));
 if numero==1
  verifica_zero(out.s.Q-sym('m','real')*sym('ax','real')-sym('k','real')*sym('x','real'));
  assert(has(out.s.Q,sym('m','real'))&&has(out.s.Q,sym('k','real')));
 end
 fprintf('Livro 4.%d: equacao simbolica sem substituir parametros: OK\n',numero);
end
nomes={'cartesiano','scara','esferico','cilindrico','antropomorfico'};
for j=1:5
 conferir(nomes{j},3,'RPP');
end
if incluir_seis,conferir('cartesiano',6,'RPP');conferir('antropomorfico',6,'RPP');end
fprintf('SIMBOLICO_PARAMETRICO_APROVADO\n');
end
function conferir(nome,gl,ordem)
cfg=configuracao_dinamica('manipulador',nome,ordem,gl);out=calcular_simbolico_dinamica(cfg);s=out.s;
p=cfg.parametros;r=criar_manipulador(nome,p);n=gl;
r.cm=[.03*(1:n);-.02*(1:n);.01*(1:n)];r.massas=.7+.2*(1:n)';
% Dados nao diagonais e CM nao nulos exercitam todos os parametros do tensor.
for j=1:n,r.inercias(:,:,j)=[.02 .001 -.002;.001 .025 .001;-.002 .001 .03];end
cfg.q=(1:n)'*.12;cfg.dq=(1:n)'*.03;cfg.ddq=(1:n)'*-.02;
F=[2;-3;1];mom=[.1;.2;-.3];pe=[.02;-.03;.04];
B=(1:n)'*.1;Qd=-(1:n)'*.02;r.B=diag(B);
carga=struct('elo',n,'ponto',pe,'forca',F,'momento',mom);
d=dinamica_manipulador(r,cfg.q,cfg.dq,cfg.ddq,carga,Qd);
vars=[s.q;s.dq;s.ddq];val=[cfg.q;cfg.dq;cfg.ddq];
for k=1:size(out.parametros,1)
 nomep=out.parametros{k,1};x=NaN;
 switch nomep
  case 'h',x=p.h;
  case 'L1',x=p.L(1);
  case 'L2',x=p.L(2);
  case 'r0',x=p.r0;
  case 'd2',x=p.d2;
  otherwise
   tok=regexp(nomep,'^m_(\d+)$','tokens','once');if ~isempty(tok),x=r.massas(str2double(tok{1}));end
   tok=regexp(nomep,'^c(\d+)_(\d+)$','tokens','once');if ~isempty(tok),x=r.cm(str2double(tok{2}),str2double(tok{1}));end
   tok=regexp(nomep,'^I(\d+)_(xx|yy|zz|xy|xz|yz)$','tokens','once');
   if ~isempty(tok)
    pares={'xx','yy','zz','xy','xz','yz'};lin=[1 2 3 1 1 2];col=[1 2 3 2 3 3];i=find(strcmp(tok{2},pares));x=r.inercias(lin(i),col(i),str2double(tok{1}));
   end
   prefixos={'g_','b_','Qdis_','Fext_','Mext_','pe_'};vetores={r.gravidade,B,Qd,F,mom,pe};
   for i=1:numel(prefixos)
    if strncmp(nomep,prefixos{i},numel(prefixos{i})),idx=str2double(nomep(numel(prefixos{i})+1:end));x=vetores{i}(idx);end
   end
 end
 assert(isfinite(x),['Parametro de teste ausente: ' nomep]);
 vars=[vars;sym(nomep,'real')];val=[val;x]; %#ok<AGROW>
end
expr=[s.M(:);s.C(:);s.h;s.G;s.D;s.Qext;s.Qdis;s.tau;s.K;s.P];
if isfield(out,'representacao')&&strcmp(out.representacao,'rrr6_dag_v1')
 v=avaliar_rrr6_parametrico(out,cfg.q,cfg.dq,cfg.ddq,val(3*n+1:end));
 a=[v.M(:);v.C(:);v.h;v.G;v.D;v.Qext;v.Qdis;v.tau;v.K;v.P];
else
 favaliar=matlabFunction(expr,'Vars',vars.');entradas=num2cell(val);a=favaliar(entradas{:});
end
b=[d.M(:);d.C(:);d.h;d.G;d.D;d.Qext;d.Qdis;d.tau;d.K;d.P];
assert(norm(a-b,inf)<1e-8*max(1,norm(b,inf)),'Simbolico parametrico diverge do motor numerico.');
fprintf('%s %d GL: M, h, G, cargas, atrito, esforcos e energias apos substituicao: OK\n',nome,gl);
end
