function proposta=propor_trajetoria(cfg,avaliar,modo,continuar)
% PAPEL DESTE ARQUIVO: Busca uma alternativa de percurso/orientacao com verificacao limitada.
% SE O PROFESSOR PERGUNTAR: A proposta precisa ser avaliada e identificada como alternativa; nao
% e prova de solucao global nem autoriza relaxar limites.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% PROPOR_TRAJETORIA Busca limitada; nao altera cfg, nao relaxa limites.
% avaliar e funcao pura: configura -> saida com indices de rejeicao.
if nargin<3,modo='caminho';end
if nargin<4,continuar=@()true;end
relogio=tic;
if ~ismember(modo,{'caminho','orientacao','ambos'}),error('Modo de proposta invalido.');end
proposta=struct('encontrada',false,'cfg',cfg,'original',cfg,'descricao','Nenhuma alternativa validada na busca limitada.',...
    'tentativas',0,'erros',{{}},'saida',[]);
candidatos=cell(1,12);nomes=cell(1,12);numeroCandidatos=0;
if isfield(cfg,'piF'),serial=true;piF=cfg.piF;pfF=cfg.pfF;else,serial=false;piF=cfg.PiF;pfF=cfg.PfF;end
if serial,escala=max(.05,sum(abs(cfg.l(2:3)))*.2);else,escala=max(.03,cfg.rb*.2);end
superficie=startsWith(char(cfg.caminho),'superficie_');
if ismember(modo,{'caminho','ambos'})
    % Para reta: primeiro tenta desviar conservando os dois extremos.
    if strcmp(cfg.caminho,'reta')
        d=pfF(:)-piF(:);perp=[-d(2);d(1);0];if norm(perp)<1e-12,perp=[1;0;0];end
        perp=perp/norm(perp);
        for sinal=[1 -1]
            c=cfg;c.caminho='parabola';controle=(piF(:)+pfF(:))/2+sinal*2*escala*perp;
            if serial,c.cF=controle;else,c.CF=controle;end
            numeroCandidatos=numeroCandidatos+1;candidatos{numeroCandidatos}=c;nomes{numeroCandidatos}=sprintf('Desvio Bezier, mesmos extremos; C em F = %s m',mat2str(controle.',4));
        end
    end
    deslocamentos=escala*[1 -1 0 0 2 -2;0 0 1 -1 0 0;0 0 0 0 0 0];
    for j=1:size(deslocamentos,2)
        c=cfg;delta=deslocamentos(:,j);
        if superficie
            c.superficie.centro=c.superficie.centro(:)+delta;
        elseif serial
            c.piF=c.piF(:)+delta;c.pfF=c.pfF(:)+delta;c.cF=c.cF(:)+delta;
            if ~isempty(c.pontosF),c.pontosF=bsxfun(@plus,c.pontosF,delta);end
        else
            c.PiF=c.PiF(:)+delta;c.PfF=c.PfF(:)+delta;c.CF=c.CF(:)+delta;
            if ~isempty(c.pontosF),c.pontosF=bsxfun(@plus,c.pontosF,delta);end
        end
        numeroCandidatos=numeroCandidatos+1;candidatos{numeroCandidatos}=c;nomes{numeroCandidatos}=sprintf('Reposicionar percurso em F por %s m; extremos mudam',mat2str(delta.',4));
    end
end
podeOrientar=~serial;
if serial,podeOrientar=isfield(cfg,'modoGL') && strcmp(cfg.modoGL,'Com pulso (4/6 GL)');end
if ~podeOrientar && strcmp(modo,'orientacao')
    proposta.descricao='Modo 3 GL controla posicao; escolha Percurso para buscar alternativa.';return
end
if podeOrientar && ismember(modo,{'orientacao','ambos'})
    for ang=[pi/4 -pi/4 pi/2 -pi/2]
        c=cfg;
        if serial,c.eulerInicial=c.eulerInicial(:)+[0;0;ang];c.eulerFinal=c.eulerFinal(:)+[0;0;ang];
        else,c.eulerI=c.eulerI(:)+[0;0;ang];c.eulerF=c.eulerF(:)+[0;0;ang];c.Xi(4:6)=c.eulerI;c.Xf(4:6)=c.eulerF;end
        numeroCandidatos=numeroCandidatos+1;candidatos{numeroCandidatos}=c;nomes{numeroCandidatos}=sprintf('Orientacao: somar %.1f graus ao yaw inicial/final; posicoes preservadas',ang*180/pi);
    end
end
for j=1:numeroCandidatos
    if ~continuar(),proposta.descricao='Busca cancelada.';return,end
    if toc(relogio)>20,proposta.descricao='Busca limitada a 20 s entre candidatos; nenhuma alternativa validada.';return,end
    proposta.tentativas=proposta.tentativas+1;
    try
        % Uma avaliacao na malha solicitada; sem criar GUI ou refinar escondido.
        teste=candidatos{j};
        if isfield(teste,'intervalos'),teste.intervalos=min(teste.intervalos,50);else,teste.N=min(teste.N,51);end
        out=avaliar(teste);ok=aceitavel(out);
        if ok && ~isequal(teste,candidatos{j}),out=avaliar(candidatos{j});ok=aceitavel(out);end
        if ok
            proposta.encontrada=true;proposta.cfg=candidatos{j};proposta.descricao=nomes{j};proposta.saida=out;return
        end
    catch ME
        proposta.erros{end+1}=ME.message;
    end
end
end

function ok=aceitavel(out)
ok=true;
for campo={'indices_invalidos','indices_fora_sala','indices_fora_celula','indices_singulares','indices_cruzamento_eixo'}
    if isfield(out,campo{1}),ok=ok && isempty(out.(campo{1}));end
end
end
