function painel=painel_assistencia(pai,propor,restaurar)
% PAPEL DESTE ARQUIVO: Le opcoes de proposta e ajuste de tempo.
% SE O PROFESSOR PERGUNTAR: E um painel de parametros; propor_trajetoria e
% retemporizar_trajetoria executam os procedimentos.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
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
        if objeto_grafico_ativo(pai) && isequal(src.SelectedTab,pai),construir();end
    end
    function construir()
        if pronto || ~objeto_grafico_ativo(pai),return,end
        fig=ancestor(pai,'figure');
        if ~objeto_grafico_ativo(fig) || isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
        try
            host=uigridlayout(pai,[1 1]);host.Padding=[0 0 0 0];
            canvas=area_rolavel_responsiva(host,[300 550]);
            g=uigridlayout(canvas,[11 2]);g.ColumnWidth={125,'1x'};
            g.RowHeight={40,52,32,32,32,32,32,32,32,96,'1x'};g.Padding=[8 8 8 8];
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
            aplicar_tema_escuro(canvas);pronto=true;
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
        linhas=novas;if objeto_grafico_ativo(texto),texto.Value=linhas;end
    end
end
function a=numeros(s)
s=strtrim(regexprep(char(s),'[\[\],;]',' '));
if isempty(s),a=[];return,end
a=str2double(regexp(s,'\s+','split'));
if any(~isfinite(a)) || any(a<=0),error('Limites devem conter numeros positivos ou [].');end
end
