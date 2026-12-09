function out=planejar_rrr_robusto(cfg)
% PAPEL DESTE ARQUIVO: Tenta ramos permitidos e refinamento limitado de amostras para o RRR.
% SE O PROFESSOR PERGUNTAR: Escolhe solucao continua dentro dos limites; nao aumenta alcance,
% nao elimina singularidades nem muda a geometria pedida.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% PLANEJAR_RRR_ROBUSTO Planeja a mesma tarefa RRR 6 GL com busca limitada.
% Tenta ramos permitidos e refina amostragem em falhas de continuidade.
% Nao move waypoints, nao muda orientacao/tempo e nao relaxa limites.
if ~strcmp(cfg.tipo,'Antropomorfico RRR')
    error('Este planejador atende somente o antropomorfico com pulso.');
end
if ~isfield(cfg,'ombro'),cfg.ombro='automatico';end
if ~isfield(cfg,'cotovelo'),cfg.cotovelo='automatico';end
if ~isscalar(cfg.intervalos) || ~isfinite(cfg.intervalos) || cfg.intervalos<2
    error('Intervalos deve ser escalar finito e >= 2.');
end
pedido=round(cfg.intervalos);limite=max(pedido,min(3200,8*pedido));
if isfield(cfg,'maxIntervalosAutomaticos'),limite=cfg.maxIntervalosAutomaticos;end
if ~isscalar(limite) || ~isfinite(limite) || limite<pedido || limite>3200 || limite~=round(limite)
    error('maxIntervalosAutomaticos deve ser inteiro, >= Intervalos e <=3200 (limite de recursos).');
end
ramos=cell(5,2);ramos(1,:)={cfg.ombro,cfg.cotovelo};numeroRamos=1;
ombros={cfg.ombro};cotovelos={cfg.cotovelo};
if strcmp(cfg.ombro,'automatico'),ombros={'direito','esquerdo'};end
if strcmp(cfg.cotovelo,'automatico'),cotovelos={'acima','abaixo'};end
for i=1:numel(ombros)
    for j=1:numel(cotovelos)
        if ~strcmp(ombros{i},cfg.ombro) || ~strcmp(cotovelos{j},cfg.cotovelo)
            numeroRamos=numeroRamos+1;ramos(numeroRamos,:)={ombros{i},cotovelos{j}};
        end
    end
end
maxTentativas=5*(1+ceil(log2(max(1,limite/pedido))));
historico=repmat(struct('ombro','','cotovelo','','intervalos',0,'invalidas',0,'margem',0),1,maxTentativas);
numeroTentativas=0;
escolhida=[];melhorMargem=-inf;melhorPercurso=inf;menorFracao=inf;viavel=false;
for ramo=1:numeroRamos
    tentativa=cfg;tentativa.ombro=ramos{ramo,1};tentativa.cotovelo=ramos{ramo,2};
    tentativa.intervalos=pedido;
    while true
        candidato=planejar_manipuladores_6gl(tentativa);
        [margem,condicao]=margemNormalizada(candidato);
        candidato.sigmaMinNormalizada=margem;candidato.condJNormalizada=condicao;
        pior=min(margem);percurso=sum(sum(abs(diff(candidato.q,1,2))));
        valido=isempty(candidato.indices_invalidos);
        numeroTentativas=numeroTentativas+1;
        historico(numeroTentativas)=struct('ombro',tentativa.ombro,'cotovelo',tentativa.cotovelo,...
            'intervalos',tentativa.intervalos,'invalidas',numel(candidato.indices_invalidos),'margem',pior);
        fracao=numel(candidato.indices_invalidos)/numel(candidato.t);
        if (valido && (~viavel || pior>melhorMargem+1e-8 || ...
                (abs(pior-melhorMargem)<=1e-8 && percurso<melhorPercurso))) || ...
                (~viavel && fracao<menorFracao)
            escolhida=candidato;melhorMargem=pior;melhorPercurso=percurso;menorFracao=fracao;
        end
        viavel=viavel || valido;
        % A casca nominal fornece um motivo geometrico independente da IK.
        if candidato.diagnostico_alcance.aplicavel && ~isempty(candidato.diagnostico_alcance.indices_fora)
            break
        end
        % Refinar somente quando TODAS as rejeicoes sao de continuidade.
        % Nao insistir em alvos geometricamente impossiveis ou burlar cursos.
        somentePasso=~valido && all(ismember(candidato.indices_invalidos,candidato.indices_descontinuos));
        if ~somentePasso || tentativa.intervalos>=limite,break,end
        tentativa.intervalos=min(limite,2*tentativa.intervalos);
    end
    if ramo==1 && escolhida.diagnostico_alcance.aplicavel && ...
            ~isempty(escolhida.diagnostico_alcance.indices_fora),break,end
end
out=escolhida;out.indices_mal_condicionados=find(out.sigmaMinNormalizada<.01);
if viavel
    situacao='pose e continuidade verificadas nas amostras';
    if melhorMargem<.01,situacao='pose verificada com alerta de condicionamento';end
else
    situacao='nenhuma solucao continua encontrada na busca limitada; revisar diagnostico e tarefa';
end
out.planejamento=struct('intervalosPedidos',pedido,'intervalosUsados',out.cfg.intervalos,...
    'limiteIntervalos',limite,'ombroSolicitado',cfg.ombro,'cotoveloSolicitado',cfg.cotovelo,...
    'ombroUsado',out.cfg.ombro,'cotoveloUsado',out.cfg.cotovelo,'situacao',situacao,...
    'velocidadeAngularMax',max(abs(out.dq(:))),'aceleracaoAngularMax',max(abs(out.ddq(:))));
out.planejamento.tentativas=historico(1:numeroTentativas);
% Mantem separadas escolhas do usuario e o ramo efetivamente utilizado.
out.cfg.ombro=cfg.ombro;out.cfg.cotovelo=cfg.cotovelo;
end

function [margem,condicao]=margemNormalizada(out)
% J mistura m/rad e rad/rad. Escala de comprimento permite comparar
% condicionamento sem somar diretamente metros com angulos.
c=out.cfg;escala=sum(abs(c.l(2:3)))+c.lPulso+c.lEfetuador+norm(c.eTCP);
for nome={'e1','e2','e3'}
    if isfield(c,nome{1}),escala=escala+norm(c.(nome{1}));end
end
escala=max(escala,1e-6);N=numel(out.t);margem=zeros(1,N);condicao=margem;
for k=1:N
    J=out.J(:,:,k);J(1:3,:)=J(1:3,:)/escala;sv=svd(J);
    margem(k)=sv(end);condicao(k)=sv(1)/max(sv(end),eps);
end
end
