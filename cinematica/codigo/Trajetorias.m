classdef Trajetorias
% Planejamento compartilhado pelos cinco bracos e pela plataforma de Stewart.
methods (Static)
    %% Escolha do caminho
    function [catalogo,caminho]=catalogo(entrada)
        % Identificadores dos percursos e equivalencias para configuracoes antigas.
        catalogo.plano.rotulos={'Reta','Parabola (Bezier)','Trechos: reta-parabola-reta',...
            'Varias retas (polilinha)','Curva variavel (spline C2)','Polilinha com paradas',...
            'Arco','Circulo','Elipse','Triangulo regular','Quadrado regular','Hexagono regular'};
        catalogo.plano.valores={'reta','parabola','reta_parabola_reta','polilinha',...
            'curva_interpolada','polilinha_com_paradas','arco','circunferencia','elipse','triangulo','quadrado','hexagono'};
        catalogo.superficie.rotulos={'Esfera','Calota','Superficie livre x(u,v), y(u,v), z(u,v)','Elipsoide','Toroide'};
        catalogo.superficie.valores={'superficie_esfera','superficie_calota','superficie_livre','superficie_elipsoide','superficie_toroide'};
        caminho='';if nargin<1,return,end
        caminho=lower(strtrim(char(entrada)));
        switch caminho
            case 'varias_retas',caminho='polilinha';
            case 'circulo',caminho='circunferencia';
            case 'rpr',caminho='reta_parabola_reta';
            case {'esfera','calota','livre','elipsoide','toroide'},caminho=['superficie_' caminho];
        end
        if ~ismember(caminho,[catalogo.plano.valores catalogo.superficie.valores])
            error('robotica:CaminhoInvalido','Tipo de percurso ou superficie desconhecido: %s.',caminho);
        end
    end

    function R=garraSCARA()
        % Livro, Cap. 1 (Fig. 1.5) e Exercicio 2.31: no SCARA a garra fica
        % vertical, apontando para baixo, e o unico giro do punho e em torno
        % do eixo vertical. Ry(pi/2) leva o eixo x da ferramenta (eixo da
        % garra) para -z; o giro q4 continua em torno de z.
        R=[0 0 1;0 1 0;-1 0 0];
    end

    function [R,beta]=montagemTCP(caminho)
        % Indexacao MECANICA em torno do eixo longitudinal X da ferramenta.
        % Cada ensaio tem uma montagem constante; nenhuma junta extra e comandada.
        beta=pi/4;
        if startsWith(caminho,'superficie_') && ~strcmp(caminho,'superficie_livre'),beta=pi/2;end
        R=[1 0 0;0 cos(beta) -sin(beta);0 sin(beta) cos(beta)];
    end

    %% Lei de movimento s(t) e suas derivadas
    function [s,sd,sdd,jerk]=perfil(nome,t,T)
        % CAP. 5: percurso versus trajetoria (5.2); polinomios e LSPB (5.4).
        % Aqui o perfil e aplicado ao avanco s do caminho, nao diretamente a cada
        % junta: v=p_s*sd; a=p_ss*sd^2+p_s*sdd. A IK fornece q ao longo do caminho.
        % Com u=t/T e s(u)=sum a_i u^i, os coeficientes saem do sistema linear
        % das condicoes de contorno (s(0)=0, s(1)=1 e derivadas nulas nas pontas):
        %   cubica : s'=0             -> 3u^2-2u^3
        %   quinta : s'=s''=0         -> 10u^3-15u^4+6u^5   (padrao)
        %   setima : s'=s''=s'''=0    -> 35u^4-84u^5+70u^6-20u^7
        % Derivadas fisicas: sd=s'/T, sdd=s''/T^2, jerk=s'''/T^3.
        u=min(1,max(0,t/T));
        switch lower(nome)
        case 'cubica'
            s=3*u^2-2*u^3; sd=(6*u-6*u^2)/T; sdd=(6-12*u)/T^2;
            jerk=-12/T^3;
        case {'quinta','quintica'}
            s=10*u^3-15*u^4+6*u^5; sd=(30*u^2-60*u^3+30*u^4)/T;
            sdd=(60*u-180*u^2+120*u^3)/T^2;
            jerk=(60-360*u+360*u^2)/T^3;
        case {'setima','septima'}
            s=35*u^4-84*u^5+70*u^6-20*u^7;
            sd=(140*u^3-420*u^4+420*u^5-140*u^6)/T;
            sdd=(420*u^2-1680*u^3+2100*u^4-840*u^5)/T^2;
            jerk=(840*u-5040*u^2+8400*u^3-4200*u^4)/T^3;
        case {'reta_parabola_reta','rpr','lspb'}
            % LSPB: posicao parabolica nos extremos e linear no trecho central.
            % Nos dois instantes de troca, a aceleracao salta; o jerk tabelado
            % e o valor regular entre trocas, sem representar o impulso.
            tb=T/4; v=1/(T-tb);
            if t<=tb
                s=v*t^2/(2*tb); sd=v*t/tb; sdd=v/tb; jerk=0;
            elseif t<=T-tb
                s=v*(t-tb/2); sd=v; sdd=0; jerk=0;
            else
                tau=T-t; s=1-v*tau^2/(2*tb); sd=v*tau/tb; sdd=-v/tb; jerk=0;
            end
        otherwise, error('Perfil invalido: cubica, quinta, setima ou reta_parabola_reta.');
        end
    end

    %% Proposta de ajustes para uma tarefa
    function proposta=propor(cfg,avaliar,modo,continuar)
        % Testa alternativas com o mesmo planejador e os mesmos limites. A pessoa escolhe se aplica a proposta.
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

    %% Ajuste da duracao a limites de velocidade e aceleracao
    function [out,info]=retemporizar(out,op)
        % Cap. 5: dilatacao uniforme por k. Velocidades escalam com 1/k e aceleracoes com 1/k^2.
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

end
end

function x=limites(x,n)
if isempty(x),x=inf(n,1);return,end
x=x(:);if isscalar(x),x=repmat(x,n,1);end
if numel(x)~=n || ~isreal(x) || any(~isfinite(x)) || any(x<=0)
    error('Limites devem ser positivos finitos: um valor ou um por junta/atuador. Vazio desabilita.');
end
end

function ok=aceitavel(out)
ok=true;
for campo={'indices_invalidos','indices_fora_sala','indices_fora_celula','indices_singulares','indices_cruzamento_eixo'}
    if isfield(out,campo{1}),ok=ok && isempty(out.(campo{1}));end
end
end
