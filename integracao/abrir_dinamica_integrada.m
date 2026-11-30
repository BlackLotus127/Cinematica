function fig=abrir_dinamica_integrada(out,mostrarJanela)
% Tela propria com snapshot do robo/estado cinematico e propriedades explicitas.
if nargin<2,mostrarJanela=true;end
validateattributes(mostrarJanela,{'logical'},{'scalar'});
pacote=preparar_integracao(out);f= pacote.fisica;nb=numel(f.massas);
if strcmp(pacote.familia,'serial'),n=size(out.q,1);nome=char(out.cfg.tipo);else,n=6;nome='Stewart 6-UPS';end
resultado=[];resultadoAmostra=[];resultadoTrajetoria=[];ultimoModo='amostra';
fig=uifigure('Visible','off','Name',['Dinamica do mesmo robo: ' nome],'Position',posicao_janela_segura([1050 740]));
setappdata(fig,'InicializacaoIntegradaConcluida',false);
limparInicializacao=onCleanup(@()fecharInicializacaoIncompleta(fig));
fig.CloseRequestFcn=@(~,~)fechar_janela_segura(fig);
root=uigridlayout(fig,[2 1]);root.RowHeight={'1x',98};root.Padding=[8 8 8 8];
guias=uitabgroup(root,'Tag','AbasDinamicaIntegrada');
tabDados=uitab(guias,'Title','Dados fisicos');
tabAmostra=uitab(guias,'Title','Esforcos por amostra','Tag','AbaEsforcosAmostra');
tabTrajetoria=uitab(guias,'Title','Esforcos da trajetoria','Tag','AbaEsforcosTrajetoria');
canvas=area_rolavel_responsiva(tabDados,[940 540]);g=uigridlayout(canvas,[8 4]);
g.RowHeight={66,'1x',30,30,30,34,42,34};g.ColumnWidth={'1x','1x','1x','1x'};
nota=uilabel(g,'Text',{'Snapshot da ultima simulacao. Geometria e q/dq/ddq em SI; nao usa os padroes de outro robo.';...
 'CM e tensores no frame LOCAL de cada corpo, tensor no CM (kg.m^2). Preencha NaN. Massas importadas podem ser didaticas.';...
 'Stewart: CM local da plataforma. Inercia das pernas e transmissao na aba propria. Cargas/gravidade em W.'},'WordWrap','on');nota.Layout.Column=[1 4];
tabela=uitable(g,'Data',dadosTabela(f),'ColumnName',{'m [kg]','CMx [m]','CMy','CMz','Ixx','Iyy','Izz','Ixy','Ixz','Iyz'},...
 'ColumnEditable',true(1,10),'Tag','FisicaMesmoRobo');tabela.Layout.Column=[1 4];
uilabel(g,'Text','g em W [m/s²]');grav=uieditfield(g,'text','Value','[0 0 -9.81]');
uilabel(g,'Text','b por junta [SI]');viscoso=uieditfield(g,'text','Value',mat2str(zeros(1,n)));
uilabel(g,'Text','Forca no TCP em W [N]');forca=uieditfield(g,'text','Value','[0 0 0]');
uilabel(g,'Text','Binario no TCP em W [N.m]');momento=uieditfield(g,'text','Value','[0 0 0]');
uilabel(g,'Text','Qdis por junta [N ou N.m]');qd=uieditfield(g,'text','Value',mat2str(zeros(1,n)));
uilabel(g,'Text','Amostra para consulta');indice=uieditfield(g,'numeric','Value',1,'Limits',[1 numel(out.t)],'RoundFractionalValues','on');
bDemo=uibutton(g,'Text','Hipotese didatica explicita','ButtonPushedFcn',@demonstrar);bDemo.Layout.Column=[1 2];
bCal=uibutton(g,'Text','Calcular esta amostra','Tag','CalcularDinamicaIntegrada','ButtonPushedFcn',@(~,~)calcular(false));
bTudo=uibutton(g,'Text','Calcular trajetoria inteira','Tag','CalcularTrajetoriaIntegrada','ButtonPushedFcn',@(~,~)calcular(true));
info=uilabel(g,'Text','Primeiro informe as propriedades fisicas. Nenhum tensor ausente foi copiado de outro robo.','WordWrap','on');info.Layout.Column=[1 4];
bCarregar=uibutton(g,'Text','Carregar propriedades de um resultado integrado .mat','ButtonPushedFcn',@carregarFisica);bCarregar.Layout.Column=[1 4];
if strcmp(pacote.familia,'serial')&&n==6&&strcmp(char(out.cfg.tipo),'Antropomorfico RRR') ...
 &&strcmp(regexprep(upper(char(out.cfg.sequenciaPulso)),'[^XYZ]',''),'XYX')
 g.RowHeight{9}=34;
 bs=uibutton(g,'Text','Equacoes RRR 6 GL com parametros livres','Tag','SimbolicoRRR6Integrado','ButtonPushedFcn',@abrirSimbolico);
 bs.Layout.Row=9;bs.Layout.Column=[1 4];
end
complementos=painel_complementos_integracao(guias,pacote,@invalidarResultado);
gradeAmostra=uigridlayout(tabAmostra,[1 1]);gradeAmostra.Padding=[12 12 12 12];
axAmostra=uiaxes(gradeAmostra,'Tag','GraficoEsforcosAmostra');
gradeTrajetoria=uigridlayout(tabTrajetoria,[1 1]);gradeTrajetoria.Padding=[12 12 12 12];
axTrajetoria=uiaxes(gradeTrajetoria,'Tag','GraficoEsforcosTrajetoria');
rodape=uigridlayout(root,[2 4]);rodape.RowHeight={36,'1x'};rodape.Padding=[0 0 0 0];
bSalvar=uibutton(rodape,'Text','Exportar resultado selecionado .mat','ButtonPushedFcn',@salvar);bSalvar.Layout.Column=[1 2];
bVer=uibutton(rodape,'Text','Ver M/C/termos do resultado selecionado','ButtonPushedFcn',@ver);bVer.Layout.Column=[3 4];
status=uitextarea(rodape,'Editable','off','Value','Preencha os dados ou aceite explicitamente a hipotese didatica.');status.Layout.Row=2;status.Layout.Column=[1 4];
camposFisicos={grav,viscoso,forca,momento,qd};
tabela.CellEditCallback=@invalidarResultado;
for indiceInicial=1:numel(camposFisicos),camposFisicos{indiceInicial}.ValueChangedFcn=@invalidarResultado;end
guias.SelectionChangedFcn=@selecionarResultado;
setappdata(fig,'PacoteCinematicaDinamica',pacote);
setappdata(fig,'DinamicaCalculando',false);
setappdata(fig,'InicializacaoIntegradaConcluida',true);
if mostrarJanela,fig.Visible='on';end
    function abrirSimbolico(~,~)
        if ~isgraphics(fig)||isequal(getappdata(fig,'DinamicaCalculando'),true),return,end
        try
            extraSimbolico=complementos.ler();
            fisicaSimbolica=struct('cargasAdicionais',extraSimbolico.cargasAdicionais);
            origemSimbolica=struct('cfg',out.cfg,'fisica',fisicaSimbolica);
            app_equacoes_dinamica(struct('fonte','rrr6_integrado','origem',origemSimbolica));
        catch err
            if isgraphics(fig),uialert(fig,err.message,'Equacoes parametricas');end
        end
    end
    function demonstrar(~,~)
        if ~isgraphics(fig) || isequal(getappdata(fig,'DinamicaCalculando'),true),return,end
        hipotese='Hipotese de corpos esfericos de raio 2 cm, CM na origem local. ';
        if strcmp(pacote.familia,'stewart')
            hipotese='Hipotese de plataforma disco fino uniforme, CM na origem, raio igual ao maior raio das fixacoes locais. Pernas sao configuradas na aba propria. ';
        end
        escolha=uiconfirm(fig,[hipotese ...
         'Preserva massas importadas; corpos sem massa informada recebem 0.1 kg. ' ...
         'Sao modelos geometricos idealizados, sem identificacao de fabricante. Usar somente como demonstracao?'],...
         'Propriedades didaticas','Options',{'Aplicar hipotese','Cancelar'},'DefaultOption',2,'CancelOption',2);
        if ~isgraphics(fig) || ~strcmp(escolha,'Aplicar hipotese'),return,end
        ff=f;ff.massas(~isfinite(ff.massas))=.1;ff.cm=zeros(3,nb);
        for b=1:nb,ff.inercias(:,:,b)=eye(3)*(.4*ff.massas(b)*.02^2);end
        if strcmp(pacote.familia,'stewart')
            raio=max(sqrt(sum(out.d.P.^2,1)));
            ff.inercias(:,:,1)=diag([1/4 1/4 1/2])*ff.massas(1)*raio^2;
        end
        tabela.Data=dadosTabela(ff);invalidarResultado([],[]);
        info.Text=['HIPOTESE DIDATICA aceita: ' hipotese 'Nao e uma identificacao fisica do robo.'];
    end
    function carregarFisica(~,~)
        if ~isgraphics(fig)||isequal(getappdata(fig,'DinamicaCalculando'),true),return,end
        [arq,pasta]=uigetfile('*.mat','Propriedades do mesmo robo');
        if isequal(arq,0)||~isgraphics(fig),return,end
        try
            S=load(fullfile(pasta,arq),'dadosIntegrados');
            assert(isfield(S,'dadosIntegrados'),'MAT nao possui dadosIntegrados.');
            ff=validar_fisica_salva(pacote,S.dadosIntegrados);
            if ~isgraphics(fig),return,end
            tabela.Data=dadosTabela(ff);grav.Value=mat2str(ff.gravidade(:).');
            viscoso.Value=mat2str(diag(ff.B).');forca.Value=mat2str(ff.forcaW(:).');
            momento.Value=mat2str(ff.momentoW(:).');qd.Value=mat2str(ff.Qdis(:).');
            complementos.aplicar(ff);invalidarResultado([],[]);
            info.Text='Propriedades salvas aplicadas apos conferir a mesma geometria. Recalcule para esta trajetoria.';
        catch ME
            if isgraphics(fig),status.Value=['Propriedades nao aplicadas: ' ME.message];end
        end
    end
    function invalidarResultado(~,~)
        if ~isgraphics(fig) || isequal(getappdata(fig,'DinamicaCalculando'),true),return,end
        resultado=[];resultadoAmostra=[];resultadoTrajetoria=[];
        setappdata(fig,'ResultadoDinamicaIntegrada',[]);cla(axAmostra);cla(axTrajetoria);
        status.Value='Dados fisicos alterados. Recalcule antes de consultar/exportar.';
    end
    function ff=ler()
        a=tabela.Data;assert(isnumeric(a)&&isequal(size(a),[nb 10])&&all(isfinite(a(:))),'Preencha massa, CM e todos os tensores; NaN nao pode entrar no calculo.');
        ff=f;ff.massas=a(:,1);ff.cm=a(:,2:4).';
        for b=1:nb
            v=a(b,5:10);ff.inercias(:,:,b)=[v(1) v(4) v(5);v(4) v(2) v(6);v(5) v(6) v(3)];
        end
        ff.gravidade=vetor(grav.Value,3);ff.B=diag(vetor(viscoso.Value,n));
        ff.forcaW=vetor(forca.Value,3);ff.momentoW=vetor(momento.Value,3);ff.Qdis=vetor(qd.Value,n);
        extra=complementos.ler();ff.cargasAdicionais=extra.cargasAdicionais;
        ff.molasK=extra.molasK;ff.molasRepouso=extra.molasRepouso;ff.pernas=extra.pernas;
        if extra.usarB,ff.B=extra.B;end
        ff.descricaoFisica=char(info.Text);
    end
    function calcular(todos)
        if ~isgraphics(fig) || isequal(getappdata(fig,'DinamicaCalculando'),true),return,end
        setappdata(fig,'DinamicaCalculando',true);bCal.Enable='off';bTudo.Enable='off';
        resultado=[];setappdata(fig,'ResultadoDinamicaIntegrada',[]);
        limpar=onCleanup(@()liberarCalculoIntegrado(fig,bCal,bTudo,tabela,camposFisicos,bDemo,bCarregar,complementos));
        tabela.ColumnEditable=false(1,10);bDemo.Enable='off';bCarregar.Enable='off';complementos.habilitar(false);
        for iCampo=1:numel(camposFisicos),camposFisicos{iCampo}.Enable='off';end
        if todos
            resultadoTrajetoria=[];ultimoModo='trajetoria';cla(axTrajetoria);
        else
            resultadoAmostra=[];ultimoModo='amostra';cla(axAmostra);
        end
        try
            ff=ler();ids=round(indice.Value);if todos,ids=1:numel(out.t);end
            status.Value='Calculando e conferindo a geometria antes de cada estado...';drawnow;
            novo=calcular_integracao(pacote,ff,ids,@continuar);
            if ~isgraphics(fig),return,end
            resultado=novo;setappdata(fig,'ResultadoDinamicaIntegrada',resultado);
            if todos
                resultadoTrajetoria=novo;
                plot(axTrajetoria,novo.t,novo.esforcos.','LineWidth',1.3);
                grid(axTrajetoria,'on');xlabel(axTrajetoria,'tempo [s]');
                ylabel(axTrajetoria,'N.m (R) / N (P); Stewart: N');
                title(axTrajetoria,'Esforcos para a trajetoria cinematica recebida');
                legend(axTrajetoria,rotulosEsforcos(novo),'Location','best');
                guias.SelectedTab=tabTrajetoria;
            else
                resultadoAmostra=novo;
                barras=bar(axAmostra,1:n,novo.esforcos(:,1),'FaceColor','flat');
                barras.CData=lines(n);axAmostra.XTick=1:n;
                axAmostra.XTickLabel=rotulosEsforcos(novo);
                grid(axAmostra,'on');ylabel(axAmostra,'esforco [N ou N.m]');
                title(axAmostra,sprintf('Amostra %d — t=%.6g s',ids(1),novo.t(1)));
                guias.SelectedTab=tabAmostra;
            end
            status.Value=sprintf('%d estado(s) calculados. Maior diferenca geometrica: %.3g. Geometria conferida; propriedades fisicas conforme tabela.',numel(ids),max(resultado.erroGeometria(:)));
            if strcmp(pacote.familia,'stewart')
                modeloTexto='Pernas ideais sem massa.';
                if ff.pernas.ativo,modeloTexto=['Pernas com massa/inercia. ' ff.pernas.descricao];end
                status.Value=[string(status.Value);string(modeloTexto)];
            end
        catch ME
            if isgraphics(fig),status.Value=['Calculo nao concluido: ' ME.message];end
        end
    end
    function selecionarResultado(~,~)
        if ~isgraphics(fig) || isequal(getappdata(fig,'DinamicaCalculando'),true),return,end
        if isequal(guias.SelectedTab,tabTrajetoria) || ...
                (~isequal(guias.SelectedTab,tabAmostra)&&strcmp(ultimoModo,'trajetoria'))
            resultado=resultadoTrajetoria;
        else
            resultado=resultadoAmostra;
        end
        setappdata(fig,'ResultadoDinamicaIntegrada',resultado);
        if ~isempty(resultado)
            status.Value=sprintf('Resultado selecionado: %d estado(s). Diferenca geometrica maxima %.3g.',numel(resultado.indices),max(resultado.erroGeometria(:)));
        end
    end
    function ok=continuar()
        drawnow limitrate;ok=isgraphics(fig);
    end
    function salvar(~,~)
        selecionarResultado([],[]);
        if isempty(resultado)||isequal(getappdata(fig,'DinamicaCalculando'),true),status.Value='Calcule primeiro um resultado nesta aba.';return,end
        [nomeArq,pasta]=uiputfile('*.mat','Exportar pacote integrado','robo_cinematica_dinamica.mat');
        if isequal(nomeArq,0),return,end
        dadosIntegrados=resultado;save(fullfile(pasta,nomeArq),'dadosIntegrados');
    end
    function ver(~,~)
        selecionarResultado([],[]);
        if isempty(resultado)||isequal(getappdata(fig,'DinamicaCalculando'),true),status.Value='Calcule primeiro.';return,end
        j=find(resultado.indices==round(indice.Value),1);if isempty(j),j=1;end
        abrir_matrizes_integradas(resultado,j);
    end
end
function a=dadosTabela(f)
n=numel(f.massas);a=nan(n,10);a(:,1)=f.massas;a(:,2:4)=f.cm.';
for b=1:n
 I=f.inercias(:,:,b);a(b,5:10)=[I(1,1) I(2,2) I(3,3) I(1,2) I(1,3) I(2,3)];
end
end
function v=vetor(texto,n)
s=regexprep(char(texto),'[\[\],;]',' ');v=str2double(regexp(strtrim(s),'\s+','split')).';
assert(numel(v)==n&&isreal(v)&&all(isfinite(v)),'Informe %d numeros reais finitos em SI.',n);
end

function liberarCalculoIntegrado(fig,bCal,bTudo,tabela,campos,bDemo,bCarregar,complementos)
if isgraphics(fig),setappdata(fig,'DinamicaCalculando',false);end
if isgraphics(bCal),bCal.Enable='on';end
if isgraphics(bTudo),bTudo.Enable='on';end
if isgraphics(tabela),tabela.ColumnEditable=true(1,10);end
if isgraphics(bDemo),bDemo.Enable='on';end
if isgraphics(bCarregar),bCarregar.Enable='on';end
complementos.habilitar(true);
for k=1:numel(campos),if isgraphics(campos{k}),campos{k}.Enable='on';end,end
end

function fecharInicializacaoIncompleta(fig)
if isgraphics(fig) && ~isequal(getappdata(fig,'InicializacaoIntegradaConcluida'),true)
    fechar_janela_segura(fig);
end
end

function nomes=rotulosEsforcos(r)
n=size(r.esforcos,1);nomes=cell(1,n);
for k=1:n
 if strcmp(r.pacote.familia,'stewart')
  nomes{k}=sprintf('Perna %d [N]',k);
 else
  unidade='N.m';if r.modelo.tipo(k)=='P',unidade='N';end
  nomes{k}=sprintf('Junta %d [%s]',k,unidade);
 end
end
end
