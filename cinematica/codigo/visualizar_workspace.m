function fig=visualizar_workspace(d,mostrarJanela)
% PAPEL DESTE ARQUIVO: Mostra casca, amostras, cortes e projecoes do workspace.
% SE O PROFESSOR PERGUNTAR: Corte e interseccao com um plano; projecao reune pontos de
% profundidades diferentes. A casca amostrada nao e fronteira analitica exata.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% VISUALIZAR_WORKSPACE Janela comum: casca 3D e cortes/projecoes 2D.
% Recebe dados em W. Nao altera cinematica, limites ou classificacoes.
if verLessThan('matlab','9.7'),error('robotica:VersaoNaoSuportada','Requer MATLAB R2019b ou posterior.');end
if nargin<2,mostrarJanela=true;end
validateattributes(mostrarJanela,{'logical'},{'scalar'});
fig=[];
try
P=d.P;M=d.malha;
if ~M.valida
    S=P;if isfield(d,'cascaP'),S=d.cascaP;end
    try
        F=boundary(S(1,:).',S(2,:).',S(3,:).',.8);
        % Enviar ao patch apenas vertices usados pelas faces da fronteira.
        [vertices,~,indices]=unique(F(:));
        M.V=S(:,vertices).';M.F=reshape(indices,size(F));M.valida=true;
    catch
        M.V=zeros(0,3);M.F=zeros(0,3);
    end
end
vis=[P M.V.'];
for j=1:numel(d.linhas),vis=[vis d.linhas(j).P];end %#ok<AGROW>
vis=vis(:,all(isfinite(vis),1));lo=min(vis,[],2);hi=max(vis,[],2);
margem=max(.05,.06*max(hi-lo));lim=[lo-margem hi+margem];centro=M.centro;
if isempty(centro) || any(~isfinite(centro)),centro=(lo+hi)/2;end
fig=uifigure('Visible','off','Resize','on','Name',d.titulo,'Position',JanelasRobotica.posicao_janela_segura([1050 700]));
fig.CloseRequestFcn=@(~,~)JanelasRobotica.fechar_janela_segura(fig);
canvas=JanelasRobotica.area_rolavel_responsiva(fig,[1040 740]);
g=uigridlayout(canvas,[4 1]);g.RowHeight={54,86,'1x',96};g.Padding=[12 8 12 8];
uilabel(g,'Text',{d.titulo;d.subtitulo},'FontSize',14,'FontWeight','bold','WordWrap','on');
barra=uigridlayout(g,[2 1]);barra.RowHeight={36,38};barra.RowSpacing=6;barra.Padding=[0 0 0 0];
nav=uigridlayout(barra,[1 6]);nav.Padding=[0 0 0 0];nav.RowHeight={'1x'};nav.ColumnWidth={65,155,'1x',120,100,75};
uilabel(nav,'Text','Plano 2D');
plano=uidropdown(nav,'Items',{'XY — superior','XZ — frontal','YZ — lateral'},'ItemsData',1:3,'Value',1);
modo=uidropdown(nav,'Items',{'Corte por plano','Projecao 2D'},'ItemsData',{'corte','projecao'},'Value','corte');
uilabel(nav,'Text','Nivel do corte [m]');nivel=uieditfield(nav,'numeric','Value',centro(3));
bCentro=uibutton(nav,'Text','Centro','ButtonPushedFcn',@centralizarCorte);
ctrl=uigridlayout(barra,[1 4]);ctrl.Padding=[0 0 0 0];ctrl.RowHeight={'1x'};ctrl.ColumnWidth={'1x','1x','1x',100};
casca=uicheckbox(ctrl,'Text','Mostrar casca','Value',M.valida);
amostras=uicheckbox(ctrl,'Text','Mostrar amostras','Value',~M.valida);
robo=uicheckbox(ctrl,'Text','Mostrar robo / trajetoria','Value',true);
enquadrar=uibutton(ctrl,'Text','Enquadrar');
if ~M.valida,casca.Enable='off';end
area=uigridlayout(g,[1 2]);area.ColumnWidth={'6x','5x'};area.Padding=[0 0 0 0];area.ColumnSpacing=12;
a3=uiaxes(area);a2=uiaxes(area);hold(a3,'on');hold(a2,'on');
hCasca=gobjects(0);hProjecao=gobjects(0);
if M.valida
    hCasca=patch(a3,'Faces',M.F,'Vertices',M.V,'FaceColor',[.12 .55 .95],'FaceAlpha',.15,'EdgeColor','none');
    hProjecao=patch(a2,'Faces',M.F,'Vertices',M.V(:,1:2),'FaceColor',[.12 .55 .95],'FaceAlpha',.04,'EdgeColor','none');
end
hCorte=plot(a2,NaN,NaN,'Color',[.15 .65 1],'LineWidth',1.6);
hCorte3=plot3(a3,NaN,NaN,NaN,'Color',[.95 .67 .15],'LineWidth',2);
cores=[.10 .70 .72;1 .55 .05;.90 .15 .15];h3=gobjects(3,1);h2=h3;
for j=1:3
    idx=d.classes==j;
    h3(j)=scatter3(a3,P(1,idx),P(2,idx),P(3,idx),7,cores(j,:),'filled');
    h2(j)=scatter(a2,P(1,idx),P(2,idx),7,cores(j,:),'filled');
end
r3=gobjects(numel(d.linhas),1);r2=r3;
marcador='none';if isfield(d,'marcadores') && d.marcadores,marcador='o';end
for j=1:numel(d.linhas)
    R=d.linhas(j).P;
    r3(j)=plot3(a3,R(1,:),R(2,:),R(3,:),'Color',d.linhas(j).cor,'LineWidth',2,'Marker',marcador,'MarkerSize',4);
    r2(j)=plot(a2,R(1,:),R(2,:),'Color',d.linhas(j).cor,'LineWidth',2,'Marker',marcador,'MarkerSize',4);
end
rodape=uigridlayout(g,[2 1]);rodape.RowHeight={44,42};rodape.RowSpacing=4;rodape.Padding=[0 0 0 0];
leg=uigridlayout(rodape,[1 3]);leg.ColumnWidth={'1x','1x','1x'};leg.RowHeight={'1x'};leg.Padding=[0 0 0 0];L=gobjects(3,1);
for j=1:3,L(j)=uilabel(leg,'Text',sprintf('● %s (%d)',d.legendas{j},sum(d.classes==j)),'FontSize',11,'WordWrap','on');end
nota=uilabel(rodape,'Text',M.descricao,'WordWrap','on','FontSize',11);
JanelasRobotica.aplicar_tema_escuro(fig);
for j=1:3,L(j).FontColor=cores(j,:);end
for a=[a3 a2]
    a.Color=[.055 .065 .085];a.XColor=[.88 .90 .94];a.YColor=[.88 .90 .94];a.ZColor=[.88 .90 .94];
    a.GridColor=[.55 .58 .64];a.GridAlpha=.30;a.Title.Color=[.92 .94 .97];
    a.XLabel.Color=[.88 .90 .94];a.YLabel.Color=[.88 .90 .94];a.ZLabel.Color=[.88 .90 .94];
    axis(a,'equal');grid(a,'on');
end
xlabel(a3,'x_W [m]');ylabel(a3,'y_W [m]');zlabel(a3,'z_W [m]');title(a3,'Casca / envoltoria 3D');
pares=[1 2;1 3;2 3];ultimoPlano=0;ultimoNivel=NaN;C=zeros(3,0);
plano.ValueChangedFcn=@centralizarCorte;nivel.ValueChangedFcn=@atualizar;modo.ValueChangedFcn=@atualizar;
casca.ValueChangedFcn=@atualizar;amostras.ValueChangedFcn=@atualizar;robo.ValueChangedFcn=@atualizar;
enquadrar.ButtonPushedFcn=@enquadrarVista;
% Duas vistas lado a lado; o canvas rolavel preserva o tamanho em telas pequenas.
a3.Layout.Row=1;a3.Layout.Column=1;a2.Layout.Row=1;a2.Layout.Column=2;
enquadrarVista([],[]);

if mostrarJanela
    fig.Visible='on';
end
catch ME
    JanelasRobotica.registrar_erro_simulador(ME,'Inicializacao: visualizar_workspace.m');
    if isgraphics(fig),JanelasRobotica.fechar_janela_segura(fig);end
    rethrow(ME);
end

    function centralizarCorte(~,~)
        omitido=6-sum(pares(plano.Value,:));nivel.Value=centro(omitido);atualizar([],[]);
    end
    function atualizar(~,~)
        if ~isgraphics(fig),return,end
        ij=pares(plano.Value,:);omitido=6-sum(ij);corte=strcmp(modo.Value,'corte');
        faixa=true(1,size(P,2));esp=max(1e-4,.015*(hi(omitido)-lo(omitido)));
        nivel.Enable='off';bCentro.Enable='off';
        if corte
            nivel.Enable='on';bCentro.Enable='on';
            faixa=abs(P(omitido,:)-nivel.Value)<=esp;
        end
        for k=1:3
            idx=d.classes==k & faixa;set(h2(k),'XData',P(ij(1),idx),'YData',P(ij(2),idx));
        end
        if M.valida
            set(hProjecao,'Vertices',M.V(:,ij));
            if corte && (ultimoPlano~=plano.Value || ultimoNivel~=nivel.Value)
                C=GeometriaWorkspace.corte_malha_workspace(M.V,M.F,omitido,nivel.Value);
                ultimoPlano=plano.Value;ultimoNivel=nivel.Value;
                set(hCorte3,'XData',C(1,:),'YData',C(2,:),'ZData',C(3,:));
            end
            set(hCorte,'XData',C(ij(1),:),'YData',C(ij(2),:));
        end
        for k=1:numel(d.linhas)
            R=d.linhas(k).P;set(r2(k),'XData',R(ij(1),:),'YData',R(ij(2),:));
        end
        nuvem='off';cascaVis='off';modelo='off';modelo2='off';
        if amostras.Value,nuvem='on';end
        if casca.Value,cascaVis='on';end
        if robo.Value,modelo='on';if ~corte,modelo2='on';end,end
        set(h3,'Visible',nuvem);set(h2,'Visible',nuvem);set(r3,'Visible',modelo);set(r2,'Visible',modelo2);
        if M.valida
            set(hCasca,'Visible',cascaVis);set(hProjecao,'Visible','off');set([hCorte hCorte3],'Visible','off');
            if casca.Value
                if corte,set([hCorte hCorte3],'Visible','on');else,set(hProjecao,'Visible','on');end
            end
        end
        eixos={'x_W [m]','y_W [m]','z_W [m]'};nomes={'XY','XZ','YZ'};
        xlabel(a2,eixos{ij(1)});ylabel(a2,eixos{ij(2)});view(a2,2);
        if corte
            title(a2,sprintf('Corte %s em %s = %.3f',nomes{plano.Value},eixos{omitido},nivel.Value));
            nota.Text=sprintf('%s. Corte da malha discretizada; pontos opcionais numa faixa +/-%.3f m. %s',M.descricao,esp,d.nota);
            if M.valida && isempty(C),nota.Text=['Sem interseccao de comprimento positivo neste nivel. ' nota.Text];end
        else
            title(a2,['Projecao ' nomes{plano.Value}]);nota.Text=[M.descricao '. Projecao da superficie, sem inventar envoltoria convexa. ' d.nota];
        end
        xlim(a2,lim(ij(1),:));ylim(a2,lim(ij(2),:));
    end
    function enquadrarVista(~,~)
        if ~isgraphics(fig),return,end
        xlim(a3,lim(1,:));ylim(a3,lim(2,:));zlim(a3,lim(3,:));view(a3,[-38 22]);
        atualizar([],[]);
    end
end
