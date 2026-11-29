function numerico=avaliar_rrr6_parametrico(out,q,dq,ddq,valores)
% Avalia o grafo em ordem topologica, sem expandir as equacoes.
% valores: vetor na ordem out.parametros(:,1), todos em SI.
assert(isfield(out,'representacao')&&strcmp(out.representacao,'rrr6_dag_v1'),'Representacao RRR desconhecida.');
q=q(:);dq=dq(:);ddq=ddq(:);valores=valores(:);
assert(numel(q)==6&&numel(dq)==6&&numel(ddq)==6,'Estado deve ter seis componentes.');
assert(numel(valores)==size(out.parametros,1),'Quantidade de parametros incorreta.');
baseValores=[q;dq;ddq;valores];
validateattributes(baseValores,{'double'},{'real','finite','vector'});
% Apenas uma compilacao por grafo; estados e propriedades nunca entram no cache.
persistent ultimo compilado
if isempty(ultimo)||~isequal(ultimo,out)
 ps=sym(zeros(numel(valores),1));
 for k=1:numel(valores),ps(k)=sym(out.parametros{k,1},'real');end
 base=[out.s.q;out.s.dq;out.s.ddq;ps];au=out.auxiliares;
 novo=struct('blocos',{{}},'final',[],'campos',{{}},'tamanhos',{{}});
 for k=1:numel(au.grupos)
  novo.blocos{k}=matlabFunction(au.expressoes(au.grupos{k}),'Vars',{base,au.simbolos},'Optimize',false);
 end
 campos={'M','C','h','H1','H2','G','D','Qext','Qdis','Q','tau','K','P','Rayleigh','Jv','Jw','inercia','L'};
 expr=sym(zeros(0,1));
 for k=1:numel(campos)
  valor=out.s.(campos{k});novo.tamanhos{k}=size(valor);expr=[expr;valor(:)]; %#ok<AGROW>
 end
 novo.campos=campos;novo.final=matlabFunction(expr,'Vars',{base,au.simbolos},'Optimize',false);
 compilado=novo;ultimo=out;
end
auxValores=zeros(numel(out.auxiliares.simbolos),1);
for k=1:numel(out.auxiliares.grupos)
 ids=out.auxiliares.grupos{k};auxValores(ids)=compilado.blocos{k}(baseValores,auxValores);
end
vetor=compilado.final(baseValores,auxValores);numerico=struct;inicio=1;
for k=1:numel(compilado.campos)
 tam=compilado.tamanhos{k};quant=prod(tam);
 numerico.(compilado.campos{k})=reshape(vetor(inicio:inicio+quant-1),tam);inicio=inicio+quant;
end
assert(all(isfinite(vetor)),'Avaliacao simbolica produziu valor nao finito.');
end
