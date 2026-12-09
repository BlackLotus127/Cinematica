function painel=painel_documentacao(destino,conteudo)
% PAPEL DESTE ARQUIVO: Apresenta explicacoes dentro da interface.
% SE O PROFESSOR PERGUNTAR: E exibicao de texto; nao deriva equacoes nem certifica resultados.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% PAINEL_DOCUMENTACAO Leitura por secoes usando somente componentes MATLAB.
% Criacao: painel=painel_documentacao(aba,'Equacoes').
% Atualizacao: painel_documentacao(painel,linhas). Preserva a secao selecionada.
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
    painel_documentacao(painel,{'Configure os dados e execute a simulacao para consultar os resultados.'});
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

function mostrarSecao(raiz,passo)
if ~objeto_grafico_ativo(raiz),return,end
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
