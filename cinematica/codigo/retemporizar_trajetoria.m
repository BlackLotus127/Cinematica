function [out,info]=retemporizar_trajetoria(out,op)
% PAPEL DESTE ARQUIVO: Dilata o tempo mantendo caminho e configuracoes articulares.
% SE O PROFESSOR PERGUNTAR: Cap. 5: para fator k, velocidades dividem por k e aceleracoes por
% k^2. A mudanca de tempo nao remove uma singularidade geometrica.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% RETEMPORIZAR_TRAJETORIA Dilatacao uniforme; preserva geometria e juntas.
% Limites opcionais sao fornecidos pelo usuario, nao inferidos de fabricante.
if nargin<2,op=struct;end
if ~isfield(op,'ativo'),op.ativo=true;end
if ~isfield(op,'velocidadeMax'),op.velocidadeMax=[];end
if ~isfield(op,'aceleracaoMax'),op.aceleracaoMax=[];end
if ~isfield(op,'condReferencia'),op.condReferencia=100;end
validateattributes(op.ativo,{'logical'},{'scalar'});
validateattributes(op.condReferencia,{'numeric'},{'real','finite','scalar','positive'});
if isfield(out,'q'),q=out.q;dq=out.dq;ddq=out.ddq;else,q=out.Q;dq=out.dQ;ddq=out.ddQ;end
if size(q,2)~=numel(out.t) || ~isequal(size(q),size(dq),size(ddq)),error('Dimensoes temporais/articulares inconsistentes.');end
n=size(q,1);vlim=limites(op.velocidadeMax,n);alim=limites(op.aceleracaoMax,n);
t=out.t;validateattributes(t,{'numeric'},{'real','finite','vector','increasing'});
% Inclui deslocamento real amostrado: DLS pode nao reproduzir a derivada da IK.
v=zeros(size(q));a=v;
for j=1:n,v(j,:)=gradient(q(j,:),t);a(j,:)=gradient(v(j,:),t);end
vmax=max(max(abs(dq),[],2),max(abs(v),[],2));amax=max(max(abs(ddq),[],2),max(abs(a),[],2));
if any(~isfinite([q(:);dq(:);ddq(:)])),error('Retemporizacao requer dados cinematicos finitos.');end
condicao=out.condJ;if isfield(out,'condJNormalizada'),condicao=out.condJNormalizada;end
pior=max(condicao);if isnan(pior),error('Condicionamento indefinido.');end
% Politica conservadora de demonstracao, nao limite fisico ou prova de seguranca.
fCond=min(4,max(1,sqrt(pior/op.condReferencia)));
fLim=max([1;vmax./vlim;sqrt(amax./alim)]);fator=max(fCond,fLim);
valido=true;
if isfield(out,'indices_invalidos'),valido=isempty(out.indices_invalidos);end
if isfield(out,'indices_fora_celula'),valido=valido && isempty(out.indices_fora_celula);end
if ~op.ativo || ~valido,fator=1;end
if ~isfinite(fator) || fator>100,error('Ajuste exige duracao >100 vezes a original; revise caminho e limites.');end
info=struct('ativo',logical(op.ativo),'aplicado',fator>1+1e-12,'fator',fator,...
    'tempoOriginal',t(end)-t(1),'tempoNovo',(t(end)-t(1))*fator,...
    'velocidadeMax',vlim,'aceleracaoMax',alim,'limitesAtendidos',all(vmax/fator<=vlim*(1+1e-10)) && all(amax/fator^2<=alim*(1+1e-10)),...
    'condicaoMax',pior,'geometriaValida',valido);
% Todas as derivadas expostas pelos planejadores e adaptadores: ordem temporal.
ordem1={'dq','dQ','sd','v_desejada','v_linear','omega','omega_braco','JdotL','JdotA','v_frames_W','omega_frames_W','twist','twist_W'};
ordem2={'ddq','ddQ','sdd','a_desejada','a_linear','alpha','alpha_braco','a_frames_W','alpha_frames_W','a_cm_W','ddTwist','ddTwist_W'};
for k=1:numel(ordem1),nome=ordem1{k};if isfield(out,nome),out.(nome)=out.(nome)/fator;end,end
for k=1:numel(ordem2),nome=ordem2{k};if isfield(out,nome),out.(nome)=out.(nome)/fator^2;end,end
if isfield(out,'jerk'),out.jerk=out.jerk/fator^3;end
out.t=t(1)+(t-t(1))*fator;
if isfield(out,'cfg'),out.cfg.tempoSolicitado=info.tempoOriginal;out.cfg.tempo=info.tempoNovo;end
if isfield(out,'d'),out.d.T=info.tempoNovo;end
if isfield(out,'planejamento')
    out.planejamento.velocidadeAngularMax=max(abs(out.dq(:)));
    out.planejamento.aceleracaoAngularMax=max(abs(out.ddq(:)));
end
out.retemporizacao=info;
end
function x=limites(x,n)
if isempty(x),x=inf(n,1);return,end
x=x(:);if isscalar(x),x=repmat(x,n,1);end
if numel(x)~=n || ~isreal(x) || any(~isfinite(x)) || any(x<=0)
    error('Limites devem ser positivos finitos: um valor ou um por junta/atuador. Vazio desabilita.');
end
end
