function fig=abrir_dinamica_integrada(out,mostrarJanela)
% Tela propria com snapshot do robo/estado cinematico e propriedades explicitas.
if nargin<2,mostrarJanela=true;end
validateattributes(mostrarJanela,{'logical'},{'scalar'});
pacote=preparar_integracao(out);f= pacote.fisica;nb=numel(f.massas);
if strcmp(pacote.familia,'serial'),n=size(out.q,1);nome=char(out.cfg.tipo);else,n=6;nome='Stewart 6-UPS (pernas ideais sem massa)';end
resultado=[];
fig=uifigure('Visible','off','Name',['Dinamica do mesmo robo: ' nome],'Position',posicao_janela_segura([1050 740]));
setappdata(fig,'InicializacaoIntegradaConcluida',false);
limparInicializacao=onCleanup(@()fecharInicializacaoIncompleta(fig));
fig.CloseRequestFcn=@(~,~)fechar_janela_segura(fig);
canvas=area_rolavel_responsiva(fig,[940 700]);g=uigridlayout(canvas,[10 4]);
g.RowHeight={66,180,30,30,30,34,30,'1x',36,44};g.ColumnWidth={'1x','1x','1x','1x'};
nota=uilabel(g,'Text',{'Snapshot da ultima simulacao. Geometria e q/dq/ddq em SI; nao usa os padroes de outro robo.';...
 'CM e tensores no frame LOCAL de cada corpo, tensor no CM (kg.m^2). Preencha NaN. Massas importadas podem ser didaticas.';...
 'Stewart: CM no frame da plataforma, pernas sem massa. Cargas/gravidade em W. Resultado numerico, sem simbolico 6 GL.'},'WordWrap','on');nota.Layout.Column=[1 4];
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
bTudo=uibutton(g,'Text','Calcular trajetoria inteira','ButtonPushedFcn',@(~,~)calcular(true));
info=uilabel(g,'Text','Primeiro informe as propriedades fisicas. Nenhum tensor ausente foi copiado de outro robo.','WordWrap','on');info.Layout.Column=[1 4];
ax=uiaxes(g);ax.Layout.Column=[1 4];
bSalvar=uibutton(g,'Text','Exportar robo + trajetoria + dinamica .mat','ButtonPushedFcn',@salvar);bSalvar.Layout.Column=[1 2];
bVer=uibutton(g,'Text','Ver M/C/termos da ultima consulta','ButtonPushedFcn',@ver);bVer.Layout.Column=[3 4];
status=uitextarea(g,'Editable','off','Value','Preencha os dados ou aceite explicitamente a hipotese didatica.');status.Layout.Column=[1 4];
camposFisicos={grav,viscoso,forca,momento,qd};
tabela.CellEditCallback=@invalidarResultado;
for iCampo=1:numel(camposFisicos),camposFisicos{iCampo}.ValueChangedFcn=@invalidarResultado;end
setappdata(fig,'PacoteCinematicaDinamica',pacote);
setappdata(fig,'DinamicaCalculando',false);
setappdata(fig,'InicializacaoIntegradaConcluida',true);
if mostrarJanela,fig.Visible='on';end
    function demonstrar(~,~)
        if ~isgraphics(fig) || isequal(getappdata(fig,'DinamicaCalculando'),true),return,end
        escolha=uiconfirm(fig,['Hipotese de corpos esfericos de raio 2 cm, CM na origem local. ' ...
         'Preserva massas importadas; corpos sem massa informada recebem 0.1 kg. ' ...
         'Nao sao parametros de fabricante nem inferidos dos comprimentos. Usar somente como demonstracao?'],...
         'Propriedades didaticas','Options',{'Aplicar hipotese','Cancelar'},'DefaultOption',2,'CancelOption',2);
        if ~isgraphics(fig) || ~strcmp(escolha,'Aplicar hipotese'),return,end
        ff=f;ff.massas(~isfinite(ff.massas))=.1;ff.cm=zeros(3,nb);
        for b=1:nb,ff.inercias(:,:,b)=eye(3)*(.4*ff.massas(b)*.02^2);end
        tabela.Data=dadosTabela(ff);invalidarResultado([],[]);
        info.Text='Hipotese didatica aceita: esferas r=0.02 m nos frames locais; nao e uma identificacao fisica do robo.';
    end
    function invalidarResultado(~,~)
        if ~isgraphics(fig) || isequal(getappdata(fig,'DinamicaCalculando'),true),return,end
        resultado=[];setappdata(fig,'ResultadoDinamicaIntegrada',[]);cla(ax);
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
        ff.descricaoFisica=char(info.Text);
    end
    function calcular(todos)
        if ~isgraphics(fig) || isequal(getappdata(fig,'DinamicaCalculando'),true),return,end
        setappdata(fig,'DinamicaCalculando',true);bCal.Enable='off';bTudo.Enable='off';
        resultado=[];setappdata(fig,'ResultadoDinamicaIntegrada',[]);
        limpar=onCleanup(@()liberarCalculoIntegrado(fig,bCal,bTudo,tabela,camposFisicos,bDemo));
        tabela.ColumnEditable=false(1,10);bDemo.Enable='off';
        for iCampo=1:numel(camposFisicos),camposFisicos{iCampo}.Enable='off';end
        cla(ax);
        try
            ff=ler();ids=round(indice.Value);if todos,ids=1:numel(out.t);end
            status.Value='Calculando e conferindo a geometria antes de cada estado...';drawnow;
            novo=calcular_integracao(pacote,ff,ids,@continuar);
            if ~isgraphics(fig),return,end
            resultado=novo;setappdata(fig,'ResultadoDinamicaIntegrada',resultado);
            if numel(ids)==1
                plot(ax,resultado.t,resultado.esforcos.','o');
            else
                plot(ax,resultado.t,resultado.esforcos.','LineWidth',1.3);
            end
            grid(ax,'on');xlabel(ax,'tempo [s]');
            ylabel(ax,'N.m (R) / N (P); Stewart: N');title(ax,'Esforcos para a trajetoria cinematica recebida');
            status.Value=sprintf('%d estado(s) calculados. Maior diferenca geometrica: %.3g. Geometria conferida; propriedades fisicas conforme tabela.',numel(ids),max(resultado.erroGeometria(:)));
        catch ME
            if isgraphics(fig),status.Value=['Calculo nao concluido: ' ME.message];end
        end
    end
    function ok=continuar()
        drawnow limitrate;ok=isgraphics(fig);
    end
    function salvar(~,~)
        if isempty(resultado)||isequal(getappdata(fig,'DinamicaCalculando'),true),status.Value='Calcule primeiro um resultado completo.';return,end
        [nomeArq,pasta]=uiputfile('*.mat','Exportar pacote integrado','robo_cinematica_dinamica.mat');
        if isequal(nomeArq,0),return,end
        dadosIntegrados=resultado;save(fullfile(pasta,nomeArq),'dadosIntegrados');
    end
    function ver(~,~)
        if isempty(resultado)||isequal(getappdata(fig,'DinamicaCalculando'),true),status.Value='Calcule primeiro.';return,end
        j=find(resultado.indices==round(indice.Value),1);if isempty(j),j=1;end
        texto=sprintf('t=%.6g s\nM=\n%s\nC=\n%s\n[M ddq H1 H2 D G -Qext -Qdis]=\n%s',...
         resultado.t(j),mat2str(resultado.M(:,:,j),6),mat2str(resultado.C(:,:,j),6),mat2str(resultado.termos(:,:,j),6));
        janela=uifigure('Name','Matrizes do mesmo robo','Position',posicao_janela_segura([800 600]));
        grade=uigridlayout(janela,[1 1]);uitextarea(grade,'Value',splitlines(string(texto)),'Editable','off');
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

function liberarCalculoIntegrado(fig,bCal,bTudo,tabela,campos,bDemo)
if isgraphics(fig),setappdata(fig,'DinamicaCalculando',false);end
if isgraphics(bCal),bCal.Enable='on';end
if isgraphics(bTudo),bTudo.Enable='on';end
if isgraphics(tabela),tabela.ColumnEditable=true(1,10);end
if isgraphics(bDemo),bDemo.Enable='on';end
for k=1:numel(campos),if isgraphics(campos{k}),campos{k}.Enable='on';end,end
end

function fecharInicializacaoIncompleta(fig)
if isgraphics(fig) && ~isequal(getappdata(fig,'InicializacaoIntegradaConcluida'),true)
    fechar_janela_segura(fig);
end
end
