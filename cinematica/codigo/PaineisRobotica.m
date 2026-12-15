classdef PaineisRobotica
% PAPEL DESTE ARQUIVO: Controles de superficie, assistencia ao planejamento e consulta ao guia.
methods (Static)
    function [V,F]=malha_elos(P,raio,n)
    % Prisma fechado entre origens da FK. A espessura serve apenas ao desenho.
    % Separadores NaN separam elos. Comprimento nulo nao gera faces espurias.
    if nargin<3,n=8;end
    k=(1:n).';prox=mod(k,n)+1;
    lado=[k prox prox+n;k prox+n k+n];
    faces=[lado;ones(n-2,1) (3:n).' (2:n-1).';(n+1)*ones(n-2,1) (n+2:2*n-1).' (n+3:2*n).'];
    ang=(0:n-1)'*(2*pi/n);V=zeros(0,3);F=zeros(0,3);
    for j=2:size(P,2)
        a=P(:,j-1);b=P(:,j);delta=b-a;L=norm(delta);
        if ~isfinite(L) || L<1e-10,continue,end
        u=delta/L;[~,i]=min(abs(u));e=zeros(3,1);e(i)=1;
        y=cross(u,e);y=y/norm(y);z=cross(u,y);
        anel=raio*(cos(ang)*y.'+sin(ang)*z.');
        F=[F;faces+size(V,1)];V=[V;anel+a.';anel+b.']; %#ok<AGROW>
    end
    end

    function cena=geometria_braco(tipo,l,T0,T1,T2,T3,curso)
    % No desenho, a origem de um elo pode ficar longe do eixo que o move.
    % Todos os pontos abaixo estao em W e derivam da mesma FK da simulacao.
    O=T0(1:3,4);A=T1(1:3,4);B=T2(1:3,4);C=T3(1:3,4);
    cena.juntas=[A B C];cena.suporte=nan(3,1);cena.guias=nan(3,1);
    switch char(tipo)
        case 'Cartesiano PPP'
            cena.braco=[O A nan(3,1) B C];cena.distal=[A B];
            % Portico esquematico sobre a excursao do ensaio: dois trilhos X
            % paralelos nas bordas do curso de Y sustentam a ponte (trilho Y),
            % que leva a coluna Z. Apenas desenho; a FK continua X, Y e Z.
            % Quando q=0 as extremidades do trecho de deslocamento coincidem.
            x=T0(1:3,1);y=T0(1:3,2);z=T0(1:3,3);
            for lado=curso(2,:)
                cena.guias=[cena.guias O+y*lado+x*curso(1,:) nan(3,1)]; %#ok<AGROW>
            end
            cena.guias=[cena.guias A+y*curso(2,:) nan(3,1) B+z*curso(3,:) nan(3,1)];
        case 'Cilindrico RPP'
            % Coluna inteira: cobre a altura l(1) mais o curso de subida,
            % para o carro B=A+q2*z nunca ficar acima do topo desenhado.
            z=T1(1:3,3);x=T3(1:3,1);
            cena.suporte=[O A+z*max(.04,curso(2,2)+.04)];
            cena.braco=[A B];cena.distal=[B C];
            % Braco radial: atravessa o carro e sobra so um toco de 4 cm
            % atras do eixo (a sobra do curso inteiro parecia uma peca solta).
            cena.guias=[B-x*.04 B];cena.juntas=[O B C];
        case 'Esferico RRP'
            cena.suporte=[O A];cena.braco=[A C];cena.distal=nan(3,1);
            % Lanca: atravessa o pivo A e sobra so um toco de 4 cm atras
            % dele, como contrapeso esquematico.
            x=T2(1:3,1);
            cena.guias=[A-x*.04 A];
            % B e a origem nominal do curso. Em retracao, B fica alem do
            % centro do pulso C. Desenhar A-B-C faria a haste voltar sobre si.
            cena.juntas=[O A C];
        case 'SCARA RRP'
            topo=T0*[0;0;l(1);1];topo=topo(1:3);
            cena.suporte=[O topo];cena.braco=[topo A];cena.distal=[A B];
            % Haste Z: sai do centro do pulso C=B+q3*z, atravessa a ponta B
            % do segundo elo e sobra so 3 cm acima dele. A haste de
            % comprimento fixo (curso inteiro) ficava como um poste solto.
            z=T0(1:3,3);
            cena.guias=[C B+z*(max(0,z.'*(C-B))+.03)];
            cena.juntas=[topo A C];
        otherwise
            cena.suporte=[O A];cena.braco=[A B];cena.distal=[B C];
            cena.juntas=[O A B];
    end
    end

    %% painel_assistencia
    function painel=painel_assistencia(pai,propor,restaurar)
    % PAPEL DESTE ARQUIVO: Le opcoes de proposta e ajuste de tempo.
    % SE O PROFESSOR PERGUNTAR: E um painel de parametros; Trajetorias.propor e
    % Trajetorias.retemporizar executam os procedimentos.
    % PAINEL_ASSISTENCIA Criacao sob demanda; calculo nao depende de controles.
    opcoes=struct('ativo',true,'velocidadeMax',[],'aceleracaoMax',[],'condReferencia',100,'interpolacaoOrientacao','rotacao_minima');
    modoAtual='ambos';auto=[];v=[];a=[];cond=[];modo=[];orientacao=[];texto=[];host=[];pronto=false;
    linhas={'Limites opcionais: [] desabilita; um valor ou um por junta.';...
        'Use rad/s e rad/s^2 nas rotativas, m/s e m/s^2 nas prismaticas (Stewart: seis pernas). Independem do seletor de graus.';...
        'Valores sao limites de projeto informados por voce; nao sao dados certificados do fabricante.';...
        'Ajuste temporal e global; nao elimina singularidades nem cria alcance.'};
    grupo=pai.Parent;anterior=grupo.SelectionChangedFcn;
    grupo.SelectionChangedFcn=@selecionar;
    painel.ler=@ler;painel.modo=@obterModo;painel.mensagem=@mensagem;painel.aplicar=@aplicar;painel.mostrar=@construir;
        function selecionar(src,evt)
            if isa(anterior,'function_handle'),anterior(src,evt);end
            if JanelasRobotica.objeto_grafico_ativo(pai) && isequal(src.SelectedTab,pai),construir();end
        end
        function construir()
            if pronto || ~JanelasRobotica.objeto_grafico_ativo(pai),return,end
            fig=ancestor(pai,'figure');
            if ~JanelasRobotica.objeto_grafico_ativo(fig) || isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
            try
                host=uigridlayout(pai,[1 1]);host.Padding=[0 0 0 0];
                canvas=JanelasRobotica.area_rolavel_responsiva(host,[365 615]);
                g=uigridlayout(canvas,[11 2]);g.ColumnWidth={125,'1x'};
                g.RowSpacing=5;g.RowHeight={40,52,32,32,32,32,32,32,32,96,'1x'};g.Padding=[8 8 8 8];
                nota=uilabel(g,'Text','Ajuste de tempo preserva o percurso. Alternativas so sao aplicadas depois da sua escolha.','WordWrap','on');nota.Layout.Column=[1 2];
                auto=uicheckbox(g,'Text','Ajustar duracao automaticamente','Value',opcoes.ativo);auto.Layout.Column=[1 2];
                uilabel(g,'Text','Velocidade maxima');v=uieditfield(g,'text','Value',mat2str(opcoes.velocidadeMax),'Tag','LimiteVelocidadeAssistencia');
                v.Tooltip='[] desabilita. Um valor ou um por junta. rad/s rotativa; m/s prismatica, independente de graus.';
                uilabel(g,'Text','Aceleracao maxima');a=uieditfield(g,'text','Value',mat2str(opcoes.aceleracaoMax));
                a.Tooltip='[] desabilita. Um valor ou um por junta. rad/s^2 rotativa; m/s^2 prismatica.';
                uilabel(g,'Text','Referencia cond(J)');cond=uieditfield(g,'numeric','Value',opcoes.condReferencia,'Limits',[1 inf]);
                uilabel(g,'Text','Interpolar orientacao');orientacao=uidropdown(g,'Items',{'Menor rotacao (SO3)','Euler ZYX (voltas explicitas)'},'ItemsData',{'rotacao_minima','euler_zyx'},'Value',opcoes.interpolacaoOrientacao);
                orientacao.Tooltip='Menor rotacao evita volta longa no corte +/-pi; Euler explicito permite voltas completas, sujeitas aos limites. 3 GL nao controla orientacao arbitraria.';
                uilabel(g,'Text','Buscar alternativa');modo=uidropdown(g,'Items',{'Percurso','Orientacao','Percurso ou orientacao'},'ItemsData',{'caminho','orientacao','ambos'},'Value',modoAtual);
                b=uibutton(g,'Text','Analisar e propor','ButtonPushedFcn',propor);b.Layout.Column=[1 2];
                b=uibutton(g,'Text','Restaurar tarefa original','ButtonPushedFcn',restaurar);b.Layout.Column=[1 2];
                texto=uitextarea(g,'Editable','off','Value',linhas);texto.Layout.Column=[1 2];
                JanelasRobotica.aplicar_tema_escuro(canvas);pronto=true;
            catch ME
                if isgraphics(host),delete(host);end
                auto=[];v=[];a=[];cond=[];modo=[];orientacao=[];texto=[];pronto=false;
                rethrow(ME);
            end
        end
        function op=ler()
            op=opcoes;if ~pronto,return,end
            op=struct('ativo',auto.Value,'velocidadeMax',numeros(v.Value),'aceleracaoMax',numeros(a.Value),'condReferencia',cond.Value,'interpolacaoOrientacao',orientacao.Value);
        end
        function m=obterModo()
            m=modoAtual;if pronto,m=modo.Value;end
        end
        function aplicar(op)
            for campo={'ativo','velocidadeMax','aceleracaoMax','condReferencia','interpolacaoOrientacao'}
                if isfield(op,campo{1}),opcoes.(campo{1})=op.(campo{1});end
            end
            if pronto
                auto.Value=opcoes.ativo;v.Value=mat2str(opcoes.velocidadeMax);a.Value=mat2str(opcoes.aceleracaoMax);cond.Value=opcoes.condReferencia;orientacao.Value=opcoes.interpolacaoOrientacao;
            end
        end
        function mensagem(novas)
            linhas=novas;if JanelasRobotica.objeto_grafico_ativo(texto),texto.Value=linhas;end
        end
    end

    %% painel_documentacao
    function painel=painel_documentacao(destino,conteudo)
    % PAPEL DESTE ARQUIVO: Apresenta explicacoes dentro da interface.
    % SE O PROFESSOR PERGUNTAR: E exibicao de texto; nao deriva equacoes nem certifica resultados.
    % PAINEL_DOCUMENTACAO Leitura por secoes usando somente componentes MATLAB.
    % Criacao: painel=PaineisRobotica.painel_documentacao(aba,'Equacoes').
    % Atualizacao: PaineisRobotica.painel_documentacao(painel,linhas). Preserva a secao selecionada.
    if ~isstruct(destino)
        painel.raiz=uigridlayout(destino,[4 1]);
        painel.raiz.RowHeight={28,34,26,'1x'};painel.raiz.Padding=[14 10 14 12];
        painel.raiz.RowSpacing=8;
        painel.titulo=uilabel(painel.raiz,'Text',char(conteudo),'FontSize',18,'FontWeight','bold');
        nav=uigridlayout(painel.raiz,[1 3]);nav.Padding=[0 0 0 0];nav.ColumnWidth={'1x',38,38};
        painel.seletor=uidropdown(nav,'Items',{'Visao geral'},'ItemsData',1,'Value',1);
        painel.anterior=uibutton(nav,'Text','<','Tooltip','Secao anterior');
        painel.proximo=uibutton(nav,'Text','>','Tooltip','Proxima secao');
        painel.indice=uilabel(painel.raiz,'Text','Escolha um assunto no seletor acima.','FontSize',11);
        fonte='Arial';if contains(lower(char(conteudo)),'equa'),fonte='Consolas';end
        painel.texto=uitextarea(painel.raiz,'Editable','off','FontName',fonte,'FontSize',13);
        painel.seletor.ValueChangedFcn=@(~,~)mostrarSecao(painel.raiz,[]);
        painel.anterior.ButtonPushedFcn=@(~,~)mostrarSecao(painel.raiz,-1);
        painel.proximo.ButtonPushedFcn=@(~,~)mostrarSecao(painel.raiz,1);
        PaineisRobotica.painel_documentacao(painel,{'Configure os dados e execute a simulacao para consultar os resultados.'});
        return
    end
    painel=destino;
    if ischar(conteudo),conteudo=cellstr(conteudo);elseif isstring(conteudo),conteudo=cellstr(conteudo);end
    linhas=conteudo(:);
    % A mesma ficha pode ser solicitada por varios ajustes encadeados. Nao
    % reconstrua secoes nem reenvie propriedades identicas ao cliente web.
    anterior=painel.raiz.UserData;
    if isstruct(anterior) && isfield(anterior,'conteudo') && isequal(anterior.conteudo,linhas)
        return
    end
    titulos={};blocos={};atual='Visao geral';bloco={};
    for k=1:numel(linhas)
        partes=regexp(char(linhas{k}),'\r\n|\n|\r','split');
        for j=1:numel(partes)
            linha=partes{j};t=strtrim(linha);letras=regexprep(t,'[^A-Za-z]','');
            cabecalho=startsWith(t,'## ') || (numel(letras)>=4 && numel(t)<=110 && ...
                strcmp(letras,upper(letras)) && ~contains(t,'='));
            if cabecalho
                if ~isempty(bloco)
                    titulos{end+1}=atual;blocos{end+1}=bloco; %#ok<AGROW>
                end
                atual=regexprep(t,'^##\s*','');bloco={};
            elseif ~isempty(t)
                bloco=[bloco;{linha;''}]; %#ok<AGROW>
            end
        end
    end
    if ~isempty(bloco),titulos{end+1}=atual;blocos{end+1}=bloco;end
    if isempty(titulos),titulos={'Visao geral'};blocos={{'Nenhuma informacao disponivel.'}};end
    % A visao completa preserva tambem titulos, textos e ordem originais.
    titulos{end+1}='Texto completo';blocos{end+1}=linhas;
    selecionado=1;
    anterior=painel.raiz.UserData;
    if isstruct(anterior) && isfield(anterior,'titulos')
        nome=anterior.titulos{painel.seletor.Value};idx=find(strcmp(titulos,nome),1);
        if ~isempty(idx),selecionado=idx;end
    end
    painel.raiz.UserData=struct('painel',painel,'titulos',{titulos},'blocos',{blocos},'conteudo',{linhas});
    painel.seletor.ItemsData=[];painel.seletor.Items=titulos;painel.seletor.ItemsData=1:numel(titulos);painel.seletor.Value=selecionado;
    mostrarSecao(painel.raiz,[]);
    end

    function exemplos=exemplos_superficie(centro,eixoFerramenta)
    % Trechos locais para a montagem de bancada. A normal e a tangente pedem
    % orientacoes diferentes ao longo de cada superficie; os cursos valem sempre.
    % Raios dobrados e meridiano mais longo (0,10 a 0,70 rad): com raios de
    % 5 cm o caminho tinha cerca de 2 cm e nao aparecia na animacao.
    c=struct('centro',centro(:),'raios',[.10;.08;.06],'abertura',pi/3,...
        'uvInicial',[0;.10],'uvFinal',[0;.70],'dominio',[-.1 .1;-.1 .1],...
        'expressoes',{{'u','v','u^2+v^2'}});
    exemplos=struct('superficie_esfera',c,'superficie_calota',c,'superficie_elipsoide',c);
    c.uvInicial=[0;1.55];c.uvFinal=[0;1.18];exemplos.superficie_toroide=c;
    if nargin<2 || strcmp(eixoFerramenta,'X')
        % Na celula serial padrao, -y_F coincide com +Z da base. A geratriz
        % u=0 deste cilindro parabolico permite contato ate com o pulso axial.
        c.expressoes={'u','v','u^2'};c.uvInicial=[0;.045];c.uvFinal=[0;-.045];
    else
        c.uvInicial=[0;0];c.uvFinal=[.04;0];
    end
    exemplos.superficie_livre=c;
    if nargin>=2 && strcmp(eixoFerramenta,'Z')
        % Stewart: superficies 3x maiores. Com raios de 5 cm o caminho tinha
        % so 1,8 cm e sumia sob o prato. Meridiano u=0 (sem giro em z) de
        % 6 cm; a inclinacao maxima (0,45 rad) respeita os cursos das pernas.
        c=struct('centro',centro(:),'raios',[.15;.12;.09],'abertura',pi/3,...
            'uvInicial',[0;.05],'uvFinal',[0;.45],'dominio',[-.1 .1;-.1 .1],...
            'expressoes',{{'u','v','u^2+v^2'}});
        exemplos.superficie_esfera=c;exemplos.superficie_calota=c;exemplos.superficie_elipsoide=c;
        c.uvInicial=[0;1.55];c.uvFinal=[0;1.18];exemplos.superficie_toroide=c;
        c.uvInicial=[-.06;0];c.uvFinal=[.06;0];exemplos.superficie_livre=c;
    end
    if nargin>=2 && strcmp(eixoFerramenta,'PPP')
        % No suporte vertical padrao, (x_F,y_F,z_F) corresponde a (X,-Z,Y).
        % u=0 corta as quadricas num plano horizontal. O pulso segue a normal.
        c.centro=[.08;0;.02];c.raios=[.075;.055;.045];
        c.uvInicial=[0;.95];c.uvFinal=[0;.20];
        exemplos.superficie_esfera=c;exemplos.superficie_calota=c;exemplos.superficie_elipsoide=c;
        c.uvInicial=[0;.25];c.uvFinal=[0;1.45];exemplos.superficie_toroide=c;
        % Cilindro vertical em {0}. dz/du=raio: tangente a 45 graus de +Z.
        % Su x Sv aponta para fora; as quatro coordenadas articulares variam.
        c.expressoes={'0.065*cos(u)','-v','0.065*sin(u)'};
        c.dominio=[0 2*pi;-.08 .10];c.uvInicial=[.3;-.045];c.uvFinal=[1.7;.046];
        exemplos.superficie_livre=c;
    end
    end

    %% painel_superficie
    function painel=painel_superficie(pai,centroInicial,aoAtivar,eixoFerramenta,aoEscolher)
    % PAPEL DESTE ARQUIVO: Le parametros UV, raios e expressoes da superficie.
    % SE O PROFESSOR PERGUNTAR: A parametrizacao e avaliada em caminho_superficie; o painel somente
    % organiza entradas.
    % PAINEL_SUPERFICIE Campos compartilhados, criados ao abrir a aba.
    % Ler/aplicar parametros nao exige criar controles de uma aba ainda oculta.
    if nargin<2,centroInicial=[.30;0;0];end
    if nargin<3,aoAtivar=[];end
    campos={'centro','raios','uvInicial','uvFinal','abertura','dominio','x','y','z'};
    rotulos={'Centro em F [m]','Raios / semieixos [m]','UV inicial [rad*]','UV final [rad*]','Abertura calota [rad]','Dominio livre UV','x(u,v) livre [m]','y(u,v) livre [m]','z(u,v) livre [m]'};
    valores={mat2str(centroInicial(:).',15),'[0.05 0.04 0.03]','[0 0.25]','[6.283185307179586 0.75]','1.047197551196598','[0 6.283185307179586 0 1]','0.05*cos(u)','0.05*sin(u)','0.02*v+0.01*sin(2*u)'};
    if nargin<4,eixoFerramenta='X';end
    % aoEscolher() devolve [TWF,nuvemW]: referencial {F} em {W} e pontos do
    % workspace ja calculado (ou []), usados no botao de clicar na superficie.
    if nargin<5,aoEscolher=[];end
    exemplos=PaineisRobotica.exemplos_superficie(centroInicial,eixoFerramenta);
    salvos=struct();porMontagem=struct();
    catalogo=Trajetorias.catalogo();tipoSelecionado='superficie_esfera';seletorTipo=[];
    pronto=false;controles=struct;grupo=pai.Parent;fig=ancestor(pai,'figure');anterior=grupo.SelectionChangedFcn;
    grupo.SelectionChangedFcn=@selecionar;
    if isfield(exemplos,tipoSelecionado),aplicar(exemplos.(tipoSelecionado));end
    painel.usarExemplos=@usarExemplos;
    painel.ler=@ler;painel.aplicar=@aplicar;painel.tipo=@obterTipo;painel.selecionar=@definirTipo;painel.mostrar=@construir;
        function usarExemplos(montagem)
            if strcmp(montagem,eixoFerramenta),return,end
            salvos.(tipoSelecionado)=lerTextos();porMontagem.(eixoFerramenta)=salvos;
            eixoFerramenta=montagem;exemplos=PaineisRobotica.exemplos_superficie(centroInicial,montagem);
            salvos=struct();
            if isfield(porMontagem,montagem),salvos=porMontagem.(montagem);end
            if isfield(salvos,tipoSelecionado)
                valores=salvos.(tipoSelecionado);
                for j=1:numel(campos)
                    if pronto,controles.(campos{j}).Value=valores{j};end
                end
            else
                aplicar(exemplos.(tipoSelecionado));
            end
        end
        function selecionar(src,evt)
            if ~JanelasRobotica.objeto_grafico_ativo(pai) || ~JanelasRobotica.objeto_grafico_ativo(fig) || isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
            if isa(anterior,'function_handle'),anterior(src,evt);end
            if isequal(src.SelectedTab,pai),construir();end
        end
        function construir()
            if ~JanelasRobotica.objeto_grafico_ativo(pai) || ~JanelasRobotica.objeto_grafico_ativo(fig) || isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
            if pronto,return,end
            host=[];
            try
            host=uigridlayout(pai,[1 1]);host.Padding=[0 0 0 0];
            canvas=JanelasRobotica.area_rolavel_responsiva(host,[365 660]);
            g=uigridlayout(canvas,[15 2]);g.ColumnWidth={135,'1x'};g.RowSpacing=5;g.RowHeight=[{32,64} repmat({30},1,9) {96,32,32} {'1x'}];g.Padding=[6 6 6 6];
            uilabel(g,'Text','Tipo de superficie');
            seletorTipo=uidropdown(g,'Items',catalogo.superficie.rotulos,'ItemsData',catalogo.superficie.valores,'Value',tipoSelecionado,'Tag','TipoSuperficie','ValueChangedFcn',@ativar);
            nota=uilabel(g,'Text','Escolha a superficie em Tipo de tarefa ou nesta aba. Clique em SIMULAR para recalcular. UV define a curva 3D; Pi/Pf/C do plano sao ignorados.','WordWrap','on');nota.Layout.Column=[1 2];
            for k=1:numel(campos)
                uilabel(g,'Text',rotulos{k},'WordWrap','on');controles.(campos{k})=uieditfield(g,'text','Value',valores{k});
            end
            controles.dominio.Tooltip='[umin umax vmin vmax]';
            texto=uilabel(g,'Text','* UV livre usa unidades do parametro. Esfera/calota: raio 1; elipsoide: 3 semieixos; toroide: R>r. A normal e a tangente definem a orientacao no modo Superficie.','WordWrap','on');texto.Layout.Column=[1 2];
            usar=uibutton(g,'Text','Usar esta superficie','Tag','AtivarSuperficie','ButtonPushedFcn',@ativar);usar.Layout.Column=[1 2];
            clicar=uibutton(g,'Text','Clicar INICIO e FIM na superficie','Tag','ClicarSuperficie','ButtonPushedFcn',@escolherClicando);clicar.Layout.Column=[1 2];
            clicar.Tooltip='Abre a superficie em 3D: 1o clique = inicio, 2o clique = fim. Preenche UV inicial e UV final. Verde = regiao alcancavel (mostre o espaco de trabalho antes).';
            JanelasRobotica.aplicar_tema_escuro(canvas);pronto=true;
            catch ME
                if isgraphics(host),delete(host);end
                controles=struct;seletorTipo=[];pronto=false;
                rethrow(ME);
            end
        end
        function ativar(~,~)
            if ~JanelasRobotica.objeto_grafico_ativo(fig) || isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
            definirTipo(obterTipo());
            if isa(aoAtivar,'function_handle'),aoAtivar();end
        end
        function escolherClicando(~,~)
            if ~JanelasRobotica.objeto_grafico_ativo(fig) || ~isa(aoEscolher,'function_handle'),return,end
            try
                [TWF,nuvem]=aoEscolher();c=ler();
                [uvI,uvF]=PaineisRobotica.escolher_extremos_superficie(obterTipo(),c,TWF,nuvem,'Clique o INICIO e o FIM na superficie');
                if isempty(uvI) || ~JanelasRobotica.objeto_grafico_ativo(fig),return,end
                c.uvInicial=uvI;c.uvFinal=uvF;aplicar(c);
                if isa(aoAtivar,'function_handle'),aoAtivar();end
            catch ME
                if JanelasRobotica.objeto_grafico_ativo(fig),uialert(fig,ME.message,'Clicar na superficie');end
            end
        end
        function textos=lerTextos()
            textos=valores;
            if isfield(controles,'centro')
                for k=1:numel(campos),textos{k}=controles.(campos{k}).Value;end
            end
        end
        function c=ler()
            textos=lerTextos();
            c=struct('tipo',obterTipo());
            for k=1:6
                n=campos{k};s=regexprep(textos{k},'[\[\],;]',' ');tokens=regexp(strtrim(s),'\s+','split');a=str2double(tokens);
                if isempty(a) || any(~isfinite(a)) || ~isreal(a),error('Superficie: campo %s deve ser numerico real finito.',n);end
                c.(n)=a(:);
            end
            if numel(c.dominio)~=4,error('Dominio UV deve conter quatro valores.');end
            c.dominio=reshape(c.dominio,2,2).';c.expressoes=textos(7:9);
        end
        function aplicar(c)
            if isfield(c,'tipo'),definirTipo(c.tipo);end
            for k=1:6
                n=campos{k};
                if isfield(c,n)
                    a=c.(n);if strcmp(n,'dominio'),a=reshape(a.',1,[]);end
                    valores{k}=mat2str(a(:).',15);
                end
            end
            if isfield(c,'expressoes')
                for j=1:3,valores{j+6}=char(c.expressoes{j});end
            end
            if isfield(controles,'centro')
                for k=1:numel(campos),controles.(campos{k}).Value=valores{k};end
            end
        end
        function tipo=obterTipo()
            tipo=tipoSelecionado;
            if JanelasRobotica.objeto_grafico_ativo(seletorTipo),tipo=seletorTipo.Value;end
        end
        function definirTipo(tipo)
            [~,tipo]=Trajetorias.catalogo(tipo);
            if ~ismember(tipo,catalogo.superficie.valores),error('Selecione um tipo de superficie.');end
            if ~strcmp(tipo,tipoSelecionado) && isfield(exemplos,tipo)
                salvos.(tipoSelecionado)=lerTextos();
                tipoSelecionado=tipo;
                if isfield(salvos,tipo)
                    valores=salvos.(tipo);
                    for j=1:numel(campos)
                        if pronto,controles.(campos{j}).Value=valores{j};end
                    end
                else
                    aplicar(exemplos.(tipo));
                end
            end
            tipoSelecionado=tipo;
            if JanelasRobotica.objeto_grafico_ativo(seletorTipo),seletorTipo.Value=tipo;end
        end

    end

    %% enquadrar_comparacao
    function enquadrar_comparacao(ax,desejada,realizada)
    % PAPEL DESTE ARQUIVO: Escolhe limites de camera para comparar trajetorias.
    % SE O PROFESSOR PERGUNTAR: O enquadramento nao desloca os pontos nem altera os erros
    % calculados.
    % LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
    % GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
    % demonstracao.
    % ENQUADRAR_COMPARACAO Escala metrica comum, inclusive em retas e pontos.
    % Limites cubicos evitam um eixo quase nulo esmagar a vista 3D.
    P=[desejada realizada];P=P(:,all(isfinite(P),1));
    if isempty(P),P=zeros(3,1);end
    lo=min(P,[],2);hi=max(P,[],2);centro=(lo+hi)/2;
    amplitude=max(.15,max(hi-lo));
    ax.CameraPositionMode='auto';ax.CameraTargetMode='auto';
    ax.CameraUpVectorMode='auto';ax.CameraViewAngleMode='auto';
    ax.PlotBoxAspectRatioMode='auto';
    axis(ax,'equal');
    xlim(ax,centro(1)+[-.7 .7]*amplitude);
    ylim(ax,centro(2)+[-.7 .7]*amplitude);
    zlim(ax,centro(3)+[-.7 .7]*amplitude);
    view(ax,[-38 22]);ax.Projection='orthographic';
    end

    %% referencial_percurso
    function g=referencial_percurso(P,normais,nGlifos)
    % REFERENCIAL_PERCURSO Triade do percurso em pontos igualmente espacados
    % pelo comprimento de arco, apenas para o desenho da animacao.
    % SE O PROFESSOR PERGUNTAR: t e a tangente do caminho (diferenca central
    % das amostras, projetada no plano tangente), n e a normal da superficie
    % ou do plano naquela amostra e b = n x t completa a base ortonormal.
    % As colunas [t b n] sao a matriz do percurso descrita no guia; a
    % ferramenta das cadeias abertas usa [-n b t] (rotacao fixa em Y).
    % Entradas: P (3xN) pontos em {W}; normais (3xN ou 3x1) em {W}.
    % Saida: indices das amostras e vetores unitarios p, t, n, b (3xM).
    if nargin<3,nGlifos=7;end
    N=size(P,2);
    if size(normais,2)==1,normais=repmat(normais,1,N);end
    g=struct('indices',zeros(1,0),'p',zeros(3,0),'t',zeros(3,0),'n',zeros(3,0),'b',zeros(3,0));
    if N<2 || size(normais,2)~=N,return,end
    valido=all(isfinite(P),1) & all(isfinite(normais),1);
    D=zeros(3,N);
    D(:,1)=P(:,2)-P(:,1);D(:,N)=P(:,N)-P(:,N-1);
    if N>2,D(:,2:N-1)=P(:,3:N)-P(:,1:N-2);end
    passo=sqrt(sum(diff(P,1,2).^2,1));passo(~isfinite(passo))=0;
    s=[0 cumsum(passo)];
    if s(end)<1e-9,return,end
    alvos=linspace(0,s(end),max(2,round(nGlifos)));
    idx=zeros(1,numel(alvos));
    for i=1:numel(alvos),[~,idx(i)]=min(abs(s-alvos(i)));end
    idx=unique(idx);idx=idx(valido(idx));
    for k=idx
        n=normais(:,k);nn=norm(n);
        if nn<1e-12,continue,end
        n=n/nn;
        t=D(:,k);t=t-n*(n.'*t);nt=norm(t);
        if ~isfinite(nt) || nt<1e-12,continue,end
        t=t/nt;b=cross(n,t);
        g.indices(end+1)=k;g.p(:,end+1)=P(:,k);
        g.t(:,end+1)=t;g.n(:,end+1)=n;g.b(:,end+1)=b;
    end
    end


    %% escolher_extremos_plano
    function [pI,pF]=escolher_extremos_plano(TWF,nuvemW,piAtual,pfAtual,titulo)
    % ESCOLHER_EXTREMOS_PLANO Dois cliques no plano da tarefa, desenhado em {F}:
    % o 1o clique e o INICIO Pi e o 2o e o FIM Pf (ambos com z_F=0).
    % Verde: amostras do workspace a poucos mm do plano (indicativo, pois o
    % workspace e calculado so pela geometria e pelos cursos).
    % Esc ou fechar a janela cancela e devolve vazio.
    pI=[];pF=[];cliques=zeros(2,0);
    janela=figure('Name',titulo,'NumberTitle','off','Color',[.10 .11 .13],...
        'Position',JanelasRobotica.posicao_janela_segura([860 660]));
    limpar=onCleanup(@()JanelasRobotica.fechar_janela_segura(janela));
    ax=axes(janela);estiloSeletor(ax);hold(ax,'on');
    xlabel(ax,'x_F [m]');ylabel(ax,'y_F [m]');
    enquadrar=[zeros(2,1) piAtual(1:2) pfAtual(1:2)];
    nota='Dica: mostre o ESPACO DE TRABALHO antes para ver onde o robo alcanca.';
    if ~isempty(nuvemW)
        PF=TWF(1:3,1:3).'*(nuvemW-TWF(1:3,4));
        tol=max(.005,.03*max(max(PF,[],2)-min(PF,[],2)));perto=abs(PF(3,:))<tol;
        if any(perto)
            scatter(ax,PF(1,perto),PF(2,perto),14,[.30 .75 .45],'filled','PickableParts','none',...
                'DisplayName',sprintf('Alcancavel (workspace a ate %.0f mm do plano)',1000*tol));
            enquadrar=[enquadrar PF(1:2,perto)];
            nota='Verde: onde o workspace toca o plano (indicativo). Clique dentro do verde.';
        else
            nota='Nenhum ponto do workspace toca este plano: confira altura e inclinacao.';
        end
    end
    plot(ax,0,0,'+','Color',[.85 .85 .85],'MarkerSize',12,'LineWidth',1.5,'PickableParts','none','DisplayName','Origem de {F}');
    plot(ax,[piAtual(1) pfAtual(1)],[piAtual(2) pfAtual(2)],'--','Color',[.55 .55 .55],'PickableParts','none','DisplayName','Pi e Pf atuais');
    lo=min(enquadrar,[],2);hi=max(enquadrar,[],2);m=max(.05,.15*max(hi-lo));
    axis(ax,'equal');xlim(ax,[lo(1)-m hi(1)+m]);ylim(ax,[lo(2)-m hi(2)+m]);
    lg=legend(ax,'show');set(lg,'Location','southoutside','TextColor',[.9 .9 .9],'Color',[.14 .15 .18],'AutoUpdate','off');
    title(ax,{'Clique 1: INICIO Pi   |   Clique 2: FIM Pf',nota,'Esc ou fechar a janela cancela.'},'Color',[.95 .95 .95]);
    try,disableDefaultInteractivity(ax);catch,end
    set(ax,'ButtonDownFcn',@clicar);set(janela,'KeyPressFcn',@tecla);
    uiwait(janela);
    if size(cliques,2)==2,pI=[cliques(:,1);0];pF=[cliques(:,2);0];end
        function clicar(~,~)
            r=get(ax,'CurrentPoint');c=r(1,1:2).';
            if ~isempty(cliques) && norm(c-cliques(:,1))<1e-9,return,end
            cliques(:,end+1)=c;n=size(cliques,2);
            cores={[.25 .85 .35],[.95 .30 .30]};nomes={' Pi (inicio)',' Pf (fim)'};
            plot(ax,c(1),c(2),'o','MarkerSize',11,'LineWidth',2,'Color',cores{n},'MarkerFaceColor',cores{n},'PickableParts','none');
            text(ax,c(1),c(2),nomes{n},'Color',cores{n},'FontWeight','bold','VerticalAlignment','bottom','PickableParts','none');
            if n==2
                plot(ax,cliques(1,:),cliques(2,:),'-','Color',[.95 .80 .25],'LineWidth',1.5,'PickableParts','none');
                drawnow;pause(.4);uiresume(janela);
            end
        end
        function tecla(~,evt)
            if strcmp(evt.Key,'escape'),cliques=zeros(2,0);uiresume(janela);end
        end
    end

    %% escolher_extremos_superficie
    function [uvI,uvF]=escolher_extremos_superficie(tipo,config,TWF,nuvemW,titulo)
    % ESCOLHER_EXTREMOS_SUPERFICIE Dois cliques sobre a superficie S(u,v):
    % 1o clique = INICIO e 2o clique = FIM. Cada clique e levado ao no mais
    % proximo de uma grade (u,v), que vira UV inicial/UV final do percurso.
    % Verde: nos da superficie a poucos mm de amostras do workspace.
    % Setas do teclado giram a vista; Esc ou fechar a janela cancela.
    uvI=[];uvF=[];escolhidos=zeros(1,0);
    g=caminho_superficie(tipo,config,'grade');
    P=TWF(1:3,1:3)*[g.X(:) g.Y(:) g.Z(:)].'+TWF(1:3,4);
    X=reshape(P(1,:),size(g.U));Y=reshape(P(2,:),size(g.U));Z=reshape(P(3,:),size(g.U));
    cor=repmat(reshape([.62 .66 .74],1,1,3),size(g.U,1),size(g.U,2));
    nota='Dica: mostre o ESPACO DE TRABALHO antes para colorir onde o robo alcanca.';
    if ~isempty(nuvemW)
        tol=max(.005,.03*max(max(nuvemW,[],2)-min(nuvemW,[],2)));perto=false(size(g.U));
        for k=1:numel(perto),perto(k)=min(sum((nuvemW-P(:,k)).^2,1))<tol^2;end
        [i,j]=find(perto);
        for k=1:numel(i),cor(i(k),j(k),:)=reshape([.30 .75 .45],1,1,3);end
        nota=sprintf('Verde: ate %.0f mm do workspace (indicativo). Clique dentro do verde.',1000*tol);
    end
    janela=figure('Name',titulo,'NumberTitle','off','Color',[.10 .11 .13],...
        'Position',JanelasRobotica.posicao_janela_segura([900 700]));
    limpar=onCleanup(@()JanelasRobotica.fechar_janela_segura(janela));
    ax=axes(janela);estiloSeletor(ax);hold(ax,'on');
    surf(ax,X,Y,Z,cor,'EdgeColor',[.25 .27 .30],'EdgeAlpha',.3,'ButtonDownFcn',@clicar);
    try
        s=linspace(0,1,41);C=zeros(3,numel(s));
        for k=1:numel(s),C(:,k)=caminho_superficie(tipo,config,s(k));end
        C=TWF(1:3,1:3)*C+TWF(1:3,4);
        plot3(ax,C(1,:),C(2,:),C(3,:),'--','Color',[.95 .80 .25],'LineWidth',1.2,'PickableParts','none');
    catch
        % UV atual invalido: mostra so a superficie.
    end
    axis(ax,'equal');view(ax,35,25);xlabel(ax,'X_W [m]');ylabel(ax,'Y_W [m]');zlabel(ax,'Z_W [m]');
    title(ax,{'Clique 1: INICIO   |   Clique 2: FIM   (sobre a superficie)',nota,...
        'Setas do teclado giram a vista. Esc ou fechar a janela cancela.'},'Color',[.95 .95 .95]);
    try,disableDefaultInteractivity(ax);catch,end
    set(janela,'KeyPressFcn',@tecla);
    uiwait(janela);
    if numel(escolhidos)==2
        uvI=[g.U(escolhidos(1));g.V(escolhidos(1))];uvF=[g.U(escolhidos(2));g.V(escolhidos(2))];
    end
        function clicar(~,evt)
            p=[];
            try,p=evt.IntersectionPoint(:);catch,end
            if numel(p)==3 && all(isfinite(p))
                [~,k]=min(sum((P-p).^2,1));
            else
                r=get(ax,'CurrentPoint');a=r(1,:).';d=r(2,:).'-a;d=d/norm(d);w=P-a;
                [~,k]=min(sum(w.^2,1)-(d.'*w).^2);
            end
            if ~isempty(escolhidos) && norm(P(:,k)-P(:,escolhidos(1)))<1e-9,return,end
            escolhidos(end+1)=k;n=numel(escolhidos);
            cores={[.25 .85 .35],[.95 .30 .30]};nomes={' INICIO',' FIM'};
            plot3(ax,P(1,k),P(2,k),P(3,k),'o','MarkerSize',11,'LineWidth',2,'Color',cores{n},'MarkerFaceColor',cores{n},'PickableParts','none');
            text(ax,P(1,k),P(2,k),P(3,k),nomes{n},'Color',cores{n},'FontWeight','bold','PickableParts','none');
            if n==2,drawnow;pause(.4);uiresume(janela);end
        end
        function tecla(~,evt)
            [az,el]=view(ax);
            switch evt.Key
                case 'escape',escolhidos=zeros(1,0);uiresume(janela);
                case 'leftarrow',view(ax,az-10,el);
                case 'rightarrow',view(ax,az+10,el);
                case 'uparrow',view(ax,az,min(90,el+10));
                case 'downarrow',view(ax,az,max(-90,el-10));
            end
        end
    end

end
end
function estiloSeletor(ax)
set(ax,'Color',[.14 .15 .18],'XColor',[.85 .85 .85],'YColor',[.85 .85 .85],'ZColor',[.85 .85 .85]);
grid(ax,'on');box(ax,'on');
end

function a=numeros(s)
s=strtrim(regexprep(char(s),'[\[\],;]',' '));
if isempty(s),a=[];return,end
a=str2double(regexp(s,'\s+','split'));
if any(~isfinite(a)) || any(a<=0),error('Limites devem conter numeros positivos ou [].');end
end

function mostrarSecao(raiz,passo)
if ~JanelasRobotica.objeto_grafico_ativo(raiz),return,end
dados=raiz.UserData;p=dados.painel;
if ~isgraphics(p.seletor) || ~isgraphics(p.texto),return,end
i=p.seletor.Value;
if ~isempty(passo),i=min(numel(dados.titulos),max(1,i+passo));p.seletor.Value=i;end
p.texto.Value=dados.blocos{i};
p.indice.Text=sprintf('Secao %d de %d  |  %s',i,numel(dados.titulos),dados.titulos{i});
p.indice.Tooltip=dados.titulos{i};
p.anterior.Enable='on';p.proximo.Enable='on';
if i==1,p.anterior.Enable='off';end
if i==numel(dados.titulos),p.proximo.Enable='off';end
end
