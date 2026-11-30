function fig=abrir_matrizes_integradas(r,j,mostrarJanela)
% Consulta tabular, somente leitura, de um snapshot ja calculado.
if nargin<2,j=1;end
if nargin<3,mostrarJanela=true;end
validateattributes(mostrarJanela,{'logical'},{'scalar'});
L=numel(r.t);n=size(r.M,1);
validateattributes(j,{'numeric'},{'real','finite','scalar','integer','>=',1,'<=',L});
serial=strcmp(r.pacote.familia,'serial');
coordenadas=cell(1,n);generalizados=cell(1,n);linhasEsforco=cell(1,n);
if serial
 for indiceCoordenada=1:n
  unidade='rad';esforco='N.m';if r.modelo.tipo(indiceCoordenada)=='P',unidade='m';esforco='N';end
  coordenadas{indiceCoordenada}=sprintf('q%d [%s]',indiceCoordenada,unidade);
  generalizados{indiceCoordenada}=sprintf('Q%d [%s]',indiceCoordenada,esforco);linhasEsforco{indiceCoordenada}=generalizados{indiceCoordenada};
 end
 nome=char(r.pacote.origem.cfg.tipo);
 notaM='M*ddq e C*dq produzem esforcos generalizados. As unidades de cada entrada dependem da linha e da coluna.';
 notaTermos='Esforcos por junta. A soma das sete parcelas deve reproduzir o total calculado; negativos indicam o sentido oposto ao eixo positivo.';
else
 coordenadas={'x_0 [m]','y_0 [m]','z_0 [m]','roll [rad]','pitch [rad]','yaw [rad]'};
 generalizados={'Fx_0 [N]','Fy_0 [N]','Fz_0 [N]','Q_roll [N.m]','Q_pitch [N.m]','Q_yaw [N.m]'};
 for indiceCoordenada=1:n,linhasEsforco{indiceCoordenada}=sprintf('Perna %d [N]',indiceCoordenada);end
 nome='Stewart 6-UPS';
 notaM='M e C usam as coordenadas da PLATAFORMA em {0}: posicao + Euler. As linhas angulares sao esforcos generalizados de Euler, nao momentos cartesianos diretos.';
 notaTermos='Aqui as parcelas ja foram convertidas em FORCAS NAS PERNAS [N]. Portanto nao sao as componentes generalizadas da plataforma exibidas em M/C. Negativo indica tracao na convencao do modelo.';
end
fig=uifigure('Visible','off','Name',['Matrizes do mesmo robo — ' nome],...
 'Position',posicao_janela_segura([1050 700]),'Tag','ConsultaMatrizesIntegradas');
setappdata(fig,'MatrizesProntas',false);
limpar=onCleanup(@()fecharSeIncompleta(fig));
fig.CloseRequestFcn=@(~,~)fechar_janela_segura(fig);
g=uigridlayout(fig,[4 1]);g.RowHeight={48,36,'1x',54};g.Padding=[10 8 10 8];
cabecalho=uilabel(g,'Text','','WordWrap','on','FontWeight','bold','FontSize',13,'Tag','ResumoAmostraMatrizes');
nav=uigridlayout(g,[1 3]);nav.ColumnWidth={100,'1x',100};nav.Padding=[0 0 0 0];
anterior=uibutton(nav,'Text','Anterior','ButtonPushedFcn',@(~,~)mover(-1));
rotulos=arrayfun(@(k)sprintf('Amostra %d — t=%.6g s',r.indices(k),r.t(k)),1:L,'UniformOutput',false);
seletor=uidropdown(nav,'Items',rotulos,'ItemsData',1:L,'Value',j,...
 'ValueChangedFcn',@atualizar,'Tag','AmostraMatrizesIntegradas');
proximo=uibutton(nav,'Text','Proxima','ButtonPushedFcn',@(~,~)mover(1));
guias=uitabgroup(g);
[tM,~]=tabelaEmAba(guias,'M — massa',generalizados,coordenadas,notaM,'TabelaMIntegrada');
[tC,~]=tabelaEmAba(guias,'C — velocidades',generalizados,coordenadas,...
 [notaM ' C multiplica dq; M multiplica ddq.'],'TabelaCIntegrada');
colunas={'Inercia','H1 centrifugo','H2 Coriolis','D viscoso','G potencial','-Qext','-Qdis','Total'};
[tTermos,~]=tabelaEmAba(guias,'Parcelas dos esforcos',linhasEsforco,colunas,notaTermos,'TabelaTermosIntegrada');
[tEtapas,~]=tabelaEmAba(guias,'Etapas do professor',linhasEsforco,...
 {'1: sem atrito/cargas','2: com viscoso','3: com cargas/Qdis'},...
 'Comparacao no MESMO estado: etapa 1 inclui inercia e potenciais; etapa 2 acrescenta D viscoso; etapa 3 acrescenta forcas/momentos externos e Qdis. Nao recalcula outra trajetoria.','TabelaEtapasIntegrada');
[tEstado,~]=tabelaEmAba(guias,'Estado',coordenadas,{'q','dq','ddq'},...
 'q esta em m/rad conforme a linha; dq em m/s ou rad/s; ddq em m/s^2 ou rad/s^2. Stewart: estado da plataforma, nao comprimentos das pernas.','TabelaEstadoIntegrada');
abaEnergia=uitab(guias,'Title','Energias e conferencia');ge=uigridlayout(abaEnergia,[2 1]);ge.RowHeight={62,'1x'};
uilabel(ge,'Text','K e P em J; Rayleigh em W (potencia dissipada = 2*Rayleigh). Residuos proximos da precisao numerica indicam consistencia do caso, nao capacidade de atuadores reais.','WordWrap','on');
tEnergia=uitable(ge,'Data',cell(7,2),'ColumnName',{'Valor','Significado'},'ColumnEditable',[false false],...
 'RowName',{'K [J]','P [J]','Rayleigh [W]','Dissipacao [W]','Erro Newton-Euler','Erro soma parcelas','Erro direta serial'},'FontSize',13,'Tag','TabelaEnergiaIntegrada');
abaTexto=uitab(guias,'Title','Texto copiavel');gradeTexto=uigridlayout(abaTexto,[1 1]);
texto=uitextarea(gradeTexto,'Editable','off','FontName','Consolas','FontSize',12,'Tag','TextoMatrizesIntegradas');
resumo=uilabel(g,'Text','','WordWrap','on','Tag','ResiduoTermosIntegrados');
atualizar([],[]);setappdata(fig,'MatrizesProntas',true);
if mostrarJanela,fig.Visible='on';end
    function mover(delta)
        if ~isgraphics(fig),return,end
        seletor.Value=max(1,min(L,seletor.Value+delta));atualizar([],[]);
    end
    function atualizar(~,~)
        if ~isgraphics(fig),return,end
        k=seletor.Value;
        tM.Data=r.M(:,:,k);tC.Data=r.C(:,:,k);
        tTermos.Data=[r.termos(:,:,k) r.esforcos(:,k)];
        semAtrito=sum(r.termos(:,[1 2 3 5],k),2);
        tEtapas.Data=[semAtrito semAtrito+r.termos(:,4,k) r.esforcos(:,k)];
        tEstado.Data=r.estados(:,:,k);
        valores=[r.energias(1,k);r.energias(2,k);nan(5,1)];
        if isfield(r,'verificacoes')
            v=r.verificacoes;valores(3:7)=[v.Rayleigh(k);v.potenciaDissipada(k);v.erroNewtonEuler(k);v.erroSomaTermos(k);v.erroDiretaSerial(k)];
        end
        tEnergia.Data=[num2cell(valores),{'Energia cinetica';'Potencial gravitacional + molas configuradas';...
         'Funcao de Rayleigh';'dq transposto * D';'Diferenca para referencia independente';...
         'Soma dos termos menos esforco total';'Recuperacao de ddq; NaN quando nao aplicavel'}];

        erro=max(abs(sum(r.termos(:,:,k),2)-r.esforcos(:,k)));
        cabecalho.Text=sprintf('%s | amostra de origem %d | t=%.6g s | consulta %d de %d. Dados do resultado calculado, sem recalculo.',...
         nome,r.indices(k),r.t(k),k,L);
        resumo.Text=sprintf('Maior diferenca entre soma das parcelas e total: %.3g. Geometria: erro posicional %.3g m; rotacional %.3g (norma de matriz).',...
         erro,r.erroGeometria(1,k),r.erroGeometria(2,k));
        texto.Value=[{sprintf('%% %s | amostra %d | t=%.17g s',nome,r.indices(k),r.t(k))};...
         linhasMatriz('M',r.M(:,:,k));linhasMatriz('C',r.C(:,:,k));...
         {'% parcelas: inercia, H1, H2, D, G, -Qext, -Qdis'};...
         linhasMatriz('parcelas',r.termos(:,:,k));linhasMatriz('total',r.esforcos(:,k));...
         linhasMatriz('estado_q_dq_ddq',r.estados(:,:,k))];
        anterior.Enable='on';proximo.Enable='on';
        if k==1,anterior.Enable='off';end
        if k==L,proximo.Enable='off';end
        setappdata(fig,'AmostraMatrizesIntegradas',r.indices(k));
    end
end
function [t,aba]=tabelaEmAba(guias,nome,linhas,colunas,descricao,tag)
aba=uitab(guias,'Title',nome);g=uigridlayout(aba,[2 1]);g.RowHeight={66,'1x'};g.Padding=[8 8 8 8];
uilabel(g,'Text',descricao,'WordWrap','on');
t=uitable(g,'Data',zeros(numel(linhas),numel(colunas)),'RowName',linhas,...
 'ColumnName',colunas,'ColumnEditable',false(1,numel(colunas)),'FontSize',13,'Tag',tag);
end
function linhas=linhasMatriz(nome,A)
linhas=cell(size(A,1)+2,1);linhas{1}=[nome ' = ['];
for k=1:size(A,1),linhas{k+1}=[sprintf(' %.17g',A(k,:)) ';'];end
linhas{end}='];';
end
function fecharSeIncompleta(fig)
if isgraphics(fig) && ~isequal(getappdata(fig,'MatrizesProntas'),true),fechar_janela_segura(fig);end
end
