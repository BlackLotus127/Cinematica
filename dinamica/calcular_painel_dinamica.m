function out = calcular_painel_dinamica(cfg)
% Adaptador de dados da interface. Usa os motores existentes; nao avalia texto.
% Todos os resultados exportados sao numericos. As comparacoes excluem extras.
assert(isstruct(cfg) && isscalar(cfg) && cfg.versao==1,'Configuracao invalida.');
if strcmp(cfg.fonte,'manipulador')
 r=criar_manipulador(cfg.nome,cfg.parametros); tipo=r.tipo; n=numel(tipo);
else
 assert(strcmp(cfg.fonte,'livro'),'Fonte invalida.');
 padrao=configuracao_dinamica('livro',cfg.numero); tipo=padrao.tipo; n=numel(tipo);
end
campos={'q','dq','ddq','b','Qdis'};
for i=1:numel(campos)
 v=cfg.(campos{i});
 assert(isnumeric(v) && isreal(v) && numel(v)==n && all(isfinite(v(:))), ...
  'Estado, atrito e Qdis devem ser vetores numericos reais finitos.');
 cfg.(campos{i})=v(:);
end
assert(all(cfg.b>=0),'Coeficientes viscosos devem ser nao negativos.');
cargas=filtrar_cargas(cfg.cargas);
if strcmp(cfg.fonte,'manipulador')
 r.B=diag(cfg.b);
 d=dinamica_manipulador(r,cfg.q,cfg.dq,cfg.ddq,cargas,cfg.Qdis);
 ref=newton_euler_dh(r,cfg.q,cfg.dq,cfg.ddq);
 verificacao='Newton-Euler (sem atrito/cargas)'; nome=cfg.nome;
else
 [d,ref]=calcular_livro(cfg,cargas); verificacao='Gabarito do livro (sem acrescimos)';
 nome=sprintf('Exemplo 4.%d',cfg.numero);
end
base=d.M*cfg.ddq+d.h+d.G; erro=base-ref;
unidades=cell(n,1); unidades_q=cell(n,1);
for i=1:n
 if tipo(i)=='R', unidades{i}='N*m'; unidades_q{i}='rad';
 else, unidades{i}='N'; unidades_q{i}='m'; end
end
termos=[d.M*cfg.ddq,d.H1,d.H2,d.D,d.G,-d.Qext,-d.Qdis,d.tau];
out=struct('nome',nome,'fonte',cfg.fonte,'tipo',tipo,'dinamica',d, ...
 'configuracao',cfg,'unidades', {unidades},'unidades_q',{unidades_q}, ...
 'termos',termos,'base',base,'referencia',ref,'erro',erro, ...
 'verificacao',verificacao,'coincide',norm(erro,inf)<=1e-9*max(1,norm(ref,inf)));
end
function cargas=filtrar_cargas(entrada)
cargas=struct('elo',{},'ponto',{},'forca',{},'momento',{});
for i=1:numel(entrada)
 c=entrada(i);
 assert(isscalar(c.ativa) && (islogical(c.ativa) || isnumeric(c.ativa)) && ...
  isreal(c.ativa) && isfinite(c.ativa) && (c.ativa==0 || c.ativa==1), ...
  'Ativa deve ser verdadeiro ou falso.');
 if ~c.ativa, continue; end
 assert(isnumeric(c.elo) && isscalar(c.elo) && isfinite(c.elo) && c.elo==fix(c.elo),'Elo invalido.');
 valores=[c.ponto(:);c.forca(:);c.momento(:)];
 assert(numel(c.ponto)==3 && numel(c.forca)==3 && numel(c.momento)==3 && ...
  isnumeric(valores) && isreal(valores) && all(isfinite(valores)),'Carga invalida.');
 cargas(end+1)=struct('elo',c.elo,'ponto',c.ponto(:), ...
  'forca',c.forca(:),'momento',c.momento(:)); %#ok<AGROW>
end
end
function [d,ref]=calcular_livro(cfg,cargas)
persistent cache modelosCargas
if isempty(cache), cache=cell(1,5); modelosCargas=cell(1,5); end
assert(exist('sym','file')~=0 || exist('sym','class')~=0, ...
 'Os exemplos do livro exigem Symbolic Math Toolbox (no Octave, carregue symbolic).');
numero=cfg.numero; p=cfg.parametros;
padrao=configuracao_dinamica('livro',numero);
for i=1:numel(padrao.campos)
 nome=padrao.campos{i}; v=p.(nome);
 assert(isnumeric(v) && isreal(v) && isscalar(v) && isfinite(v),'Parametro do livro invalido.');
 if any(strcmp(nome,{'k','g'})), assert(v>=0,'k e g devem ser nao negativos.');
 else, assert(v>0,'Massas e comprimentos devem ser positivos.'); end
end
if numero==5, assert(cfg.q(2)>=0,'r e distancia ate o CM: informe valor nao negativo.'); end
if isempty(cache{numero})
 s=modelo_cap4(numero); s.referencia_livro=resposta_livro(numero,s); cache{numero}=s;
 modelosCargas{numero}=struct();
end
s=cache{numero}; n=numel(s.q); chave='padrao';
for i=1:numel(cargas)
 assert(cargas(i).elo>=1 && cargas(i).elo<=numel(s.entrada.corpos),'Corpo da carga nao existe neste exemplo.');
 chave=[chave sprintf('_%d',cargas(i).elo)]; %#ok<AGROW>
end
% Cache depende de exemplo e corpos das cargas; parametros/estados ficam livres.
if ~isfield(modelosCargas{numero},chave)
 modelosCargas{numero}.(chave)=preparar_cargas_livro(s,numero,cargas);
end
spec=modelosCargas{numero}.(chave); s=spec.s;
cval=zeros(9,numel(cargas));
for i=1:numel(cargas),cval(:,i)=[cargas(i).ponto(:);cargas(i).forca(:);cargas(i).momento(:)];end
m = sym('m','real');
m1 = sym('m1','real');
m2 = sym('m2','real');
k = sym('k','real');
l = sym('l','real');
l1 = sym('l1','real');
l2 = sym('l2','real');
g = sym('g','real');
param=[m;m1;m2;k;l;l1;l2;g]; vals=[p.m;p.m1;p.m2;p.k;p.l;p.l1;p.l2;p.g];
vars=[s.q;s.dq;s.ddq;param;spec.bvars;spec.qvars;spec.cvars(:)];
valores=sym([cfg.q;cfg.dq;cfg.ddq;vals;cfg.b;cfg.Qdis;cval(:)],'f');
nomes={'M','C','H1','H2','h','D','G','Qext','Qdis','tau','K','P'};
% Uma unica substituicao para todas as saidas evita trafego repetido ao CAS.
vetor=sym(zeros(0,1)); tamanhos=cell(size(nomes));
for i=1:numel(nomes)
 expr=s.(nomes{i}); tamanhos{i}=size(expr); vetor=[vetor;expr(:)]; %#ok<AGROW>
end
vetor=[vetor;s.referencia_livro];
if numero>=4, vetor=subs(vetor,s.inercias,s.barras); end
numeros=double(subs(vetor,vars,valores)); d=struct(); inicio=1;
for i=1:numel(nomes)
 total=prod(tamanhos{i}); d.(nomes{i})=reshape(numeros(inicio:inicio+total-1),tamanhos{i}); inicio=inicio+total;
end
ref=numeros(inicio:end);
assert(isequal(size(d.M),[n n]),'Dimensao inesperada do modelo.');
end
function spec=preparar_cargas_livro(s,numero,cargas)
n=numel(s.q); bvars=sym('b_painel',[n 1]); qvars=sym('qdis_painel',[n 1]);
assume(bvars,'real'); assume(qvars,'real');
if isempty(cargas),cvars=sym(zeros(9,0));
else,cvars=sym('carga_painel',[9 numel(cargas)]);assume(cvars,'real');end
cs=struct('ponto',{},'Jangular',{},'F',{},'momento',{});
for i=1:numel(cargas)
 elo=cargas(i).elo; ang=sym(0);
 switch numero
  case 2
   if elo==2,ang=s.q(2)-sym(pi)/2;end
  case 3
   ang=s.q(1)-sym(pi)/2;if elo==2,ang=sum(s.q)-sym(pi)/2;end
  case 4
   ang=s.q(1);if elo==2,ang=sum(s.q);end
  case 5,ang=s.q(1);
 end
 T=transformacao_dh(ang,sym(0),sym(0),sym(0)); b=s.entrada.corpos(elo);
 cs(end+1)=struct('ponto',b.r+T(1:3,1:3)*cvars(1:3,i), ...
  'Jangular',jacobian(b.omega,s.dq),'F',cvars(4:6,i),'momento',cvars(7:9,i)); %#ok<AGROW>
end
R=s.dq.'*diag(bvars)*s.dq/2;
s=complementar_dinamica(s,R,cs,qvars);
spec=struct('s',s,'bvars',bvars,'qvars',qvars,'cvars',cvars);
end
