function testar_painel_dinamica(incluir_livro)
% Adaptador da interface contra os motores originais, sem criar janelas.
if nargin<1,incluir_livro=true;end
nomes={'scara','esferico','cilindrico','antropomorfico','cartesiano'};
for k=1:numel(nomes)
 cfg=configuracao_dinamica('manipulador',nomes{k});
 cfg.b=[.1;.2;.3];cfg.Qdis=[-.2;.1;-.05];
 cfg.cargas(1).ativa=true;cfg.cargas(1).forca=[1;2;-3];cfg.cargas(1).momento=[.2;-.1;.3];
 cfg.cargas(1).ponto=[.1;-.02;.03];
 out=calcular_painel_dinamica(cfg);r=criar_manipulador(cfg.nome,cfg.parametros);r.B=diag(cfg.b);
 carga=rmfield(cfg.cargas(1),'ativa');
 ref=dinamica_manipulador(r,cfg.q,cfg.dq,cfg.ddq,carga,cfg.Qdis);
 perto(out.dinamica.tau,ref.tau);perto(out.dinamica.M,ref.M);
 perto(sum(out.termos(:,1:7),2),out.dinamica.tau);assert(out.coincide);
 assert(numel(out.unidades)==3 && isstruct(out.configuracao));
 fprintf('Painel %s: adaptador versus motor e referencia independente: OK\n',nomes{k});
end
for ordem={'RPP','PRP'}
 cfg=configuracao_dinamica('manipulador','cilindrico',ordem{1});
 out=calcular_painel_dinamica(cfg);assert(strcmp(out.tipo,ordem{1}) && out.coincide);
end
% Invalidos devem gerar mensagem, nunca avaliacao de texto ou dados silenciosos.
cfg=configuracao_dinamica();cfg.q(1)=NaN;espera_erro(@()calcular_painel_dinamica(cfg));
cfg=configuracao_dinamica();cfg.b(1)=-1;espera_erro(@()calcular_painel_dinamica(cfg));
cfg=configuracao_dinamica();cfg.parametros.massas(1)=-1;espera_erro(@()calcular_painel_dinamica(cfg));
cfg=configuracao_dinamica();cfg.cargas(1).ativa=true;cfg.cargas(1).elo=8;espera_erro(@()calcular_painel_dinamica(cfg));
% Exportacao dos mesmos dados numericos que a janela salva.
cfg=configuracao_dinamica();resultado=calcular_painel_dinamica(cfg);configuracao=resultado.configuracao; %#ok<NASGU>
arquivo=[tempname '.mat'];limpeza=onCleanup(@()remover(arquivo)); %#ok<NASGU>
save(arquivo,'resultado','configuracao','-v7'); rec=load(arquivo);
perto(rec.resultado.dinamica.tau,resultado.dinamica.tau);
recalculado=calcular_painel_dinamica(rec.configuracao);
perto(recalculado.dinamica.M,resultado.dinamica.M);
fprintf('RPP/PRP, validacao de entradas e exportacao MAT numerica: OK\n');
% Elo ideal sem massa e energias tambem chegam ao adaptador da interface.
cfg=configuracao_dinamica('manipulador','antropomorfico');
cfg.parametros.massas(1)=0;cfg.parametros.inercias(:,:,1)=zeros(3);
out=calcular_painel_dinamica(cfg);assert(out.coincide&&isfinite(out.dinamica.K)&&isfinite(out.dinamica.P));
if incluir_livro
 for numero=1:5
  cfg=configuracao_dinamica('livro',numero);base=calcular_painel_dinamica(cfg);
  assert(base.coincide && numel(base.dinamica.tau)==numel(cfg.tipo));
  cfg.b=.15*ones(numel(cfg.tipo),1);cfg.Qdis=.1*ones(numel(cfg.tipo),1);
  cfg.cargas(1).ativa=true;cfg.cargas(1).forca=[2;-3;1];cfg.cargas(1).momento=[.2;.1;.4];
  out=calcular_painel_dinamica(cfg);assert(out.coincide);
  perto(out.dinamica.tau,base.dinamica.tau+out.dinamica.D-out.dinamica.Qext-out.dinamica.Qdis);
  perto(out.base,base.base); % cargas nao podem falsear a aba de gabarito
  s=modelo_cap4(numero);
  m = sym('m','real');
  m1 = sym('m1','real');
  m2 = sym('m2','real');
  k = sym('k','real');
  l = sym('l','real');
  l1 = sym('l1','real');
  l2 = sym('l2','real');
  g = sym('g','real');
  p=cfg.parametros; vars=[s.q;s.dq;s.ddq;m;m1;m2;k;l;l1;l2;g];
  vals=sym([cfg.q;cfg.dq;cfg.ddq;p.m;p.m1;p.m2;p.k;p.l;p.l1;p.l2;p.g],'f');
  J=jacobian(s.ponto_carga,s.q); F=sym(cfg.cargas(1).forca,'f');mom=sym(cfg.cargas(1).momento,'f');
  qext=double(subs(J.'*F+s.Jangular.'*mom,vars,vals));
  perto(out.dinamica.Qext,qext); % default da interface aplica na ponta padrao
  % Carga fora da ponta, no PRIMEIRO corpo: referencia analitica independente.
  cfg.cargas(1).elo=1;cfg.cargas(1).ponto=[.07;-.03;.02];
  fora=calcular_painel_dinamica(cfg);F=cfg.cargas(1).forca;mom=cfg.cargas(1).momento;
  esperado=zeros(numel(cfg.tipo),1);
  if numero<=2
   esperado(1)=F(1);
  else
   ang=cfg.q(1);compr=p.l1/2;
   if numero==3,ang=ang-pi/2;compr=p.l1;end
   R=[cos(ang) -sin(ang);sin(ang) cos(ang)];
   vel=R*[-cfg.cargas(1).ponto(2);compr+cfg.cargas(1).ponto(1)];
   esperado(1)=vel.'*F(1:2)+mom(3);
  end
  perto(fora.dinamica.Qext,esperado);assert(fora.coincide);
  fprintf('Painel livro 4.%d: gabarito, atrito, Qdis e cargas na ponta/primeiro corpo: OK\n',numero);
 end
end
fprintf('ADAPTADOR_DA_INTERFACE_APROVADO\n');
end
function perto(a,b)
assert(norm(a-b,'fro')<=1e-9*max([1,norm(a,'fro'),norm(b,'fro')]),'Adaptador diverge do motor.');
end
function espera_erro(f)
falhou=false;try,f();catch,falhou=true;end;assert(falhou,'Entrada invalida aceita.');
end
function remover(p)
if exist(p,'file'),delete(p);end
end
