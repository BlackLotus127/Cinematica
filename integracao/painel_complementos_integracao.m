function painel=painel_complementos_integracao(guias,pacote,aoEditar)
% Recursos existentes no motor, acessiveis sem misturar geometria e fisica.
serial=strcmp(pacote.familia,'serial');n=6;if serial,n=size(pacote.origem.q,1);end
aba=uitab(guias,'Title','Cargas nos corpos');g=uigridlayout(aba,[3 1]);g.RowHeight={70,34,'1x'};
uilabel(g,'Text',{'Ponto em metros no frame LOCAL do elo; forca [N] e binario [N.m] aplicados AO robo, no frame W.';...
 'A carga simples do TCP, em Dados fisicos, continua ativa e se soma a estas cargas. Nao repetir o peso ja incluido em G.';...
 'Stewart: elo 1 = plataforma. Cada braco de alavanca e contado uma unica vez.'},'WordWrap','on');
barra=uigridlayout(g,[1 2]);barra.Padding=[0 0 0 0];
bAdd=uibutton(barra,'Text','Adicionar carga','Tag','AdicionarCargaIntegrada','ButtonPushedFcn',@adicionar);
bRem=uibutton(barra,'Text','Remover ultima carga','ButtonPushedFcn',@remover);
tC=uitable(g,'Data',cell(0,11),'ColumnName',{'Usar','Elo','px [m]','py','pz','Fx [N]','Fy','Fz','Mx [N.m]','My','Mz'},...
 'ColumnEditable',true(1,11),'ColumnFormat',{'logical','numeric','numeric','numeric','numeric','numeric','numeric','numeric','numeric','numeric','numeric'},...
 'CellEditCallback',@avisar,'Tag','CargasAdicionaisIntegradas');
abaA=uitab(guias,'Title','Atrito e molas');ga=uigridlayout(abaA,[3 1]);ga.RowHeight={80,34,'1x'};
if serial
 descricao='B simetrica semidefinida positiva: D=B*dq, Rayleigh=dq''*B*dq/2. B acoplada permite amortecimento por velocidades relativas. Desmarcado usa b diagonal de Dados fisicos.';
else
 descricao='Stewart: coeficientes k [N/m] e comprimentos de repouso [m] das molas nas pernas. Repouso da mola NAO e L0 (zero do atuador). Amortecimento b continua em Dados fisicos. Massas/inercia ficam na aba Pernas e atuadores.';
end
uilabel(ga,'Text',descricao,'WordWrap','on');
usarB=uicheckbox(ga,'Text','Usar matriz B acoplada (serial)','Value',false,'ValueChangedFcn',@alterarB,'Tag','UsarBAcopladaIntegrada');
if serial
 tB=uitable(ga,'Data',zeros(n),'ColumnEditable',false(1,n),'CellEditCallback',@avisar,'Tag','MatrizBAcopladaIntegrada');tM=[];
else
 usarB.Visible='off';tB=[];
 tM=uitable(ga,'Data',zeros(6,2),'ColumnName',{'k [N/m]','Repouso [m]'},'RowName',{'Perna 1','Perna 2','Perna 3','Perna 4','Perna 5','Perna 6'},...
  'ColumnEditable',[true true],'CellEditCallback',@avisar,'Tag','MolasStewartIntegradas');
end
editorPernas=[];
if ~serial
 abaP=uitab(guias,'Title','Pernas e atuadores');
 o=pacote.origem;comprimentos=o.d.L0(:)+o.Q(:,1);
 inicial=parametros_pernas_stewart();if isfield(pacote.fisica,'pernas'),inicial=pacote.fisica.pernas;end
 editorPernas=painel_pernas_stewart(abaP,inicial,comprimentos,aoEditar);
end
painel.ler=@ler;painel.aplicar=@aplicar;painel.habilitar=@habilitar;
    function avisar(~,~)
        if isgraphics(guias),aoEditar([],[]);end
    end
    function alterarB(~,~)
        if serial,tB.ColumnEditable=repmat(usarB.Value,1,n);end
        avisar([],[]);
    end
    function adicionar(~,~)
        tC.Data=[tC.Data;{true,1,0,0,0,0,0,0,0,0,0}];avisar([],[]);
    end
    function remover(~,~)
        if ~isempty(tC.Data),tC.Data(end,:)=[];avisar([],[]);end
    end
    function p=ler()
        a=tC.Data;extras=repmat(struct('elo',1,'ponto',zeros(3,1),'forca',zeros(3,1),'momento',zeros(3,1)),1,size(a,1));quantidade=0;
        for k=1:size(a,1)
            ativo=a{k,1};assert(isscalar(ativo)&&(islogical(ativo)||isnumeric(ativo))&&any(ativo==[0 1]),'Usar carga deve ser verdadeiro/falso.');
            if ~ativo,continue,end
            valores=cell2mat(a(k,2:11));assert(isnumeric(valores)&&isreal(valores)&&numel(valores)==10&&all(isfinite(valores)),'Carga deve conter numeros reais finitos.');
            quantidade=quantidade+1;extras(quantidade)=struct('elo',valores(1),'ponto',valores(2:4).','forca',valores(5:7).','momento',valores(8:10).');
        end
        extras=extras(1:quantidade);
        p=struct('cargasAdicionais',extras,'usarB',serial&&usarB.Value,'B',zeros(n),'molasK',zeros(6,1),'molasRepouso',zeros(6,1));
        p.pernas=parametros_pernas_stewart();
        if serial,p.B=tB.Data;else,p.molasK=tM.Data(:,1);p.molasRepouso=tM.Data(:,2);p.pernas=editorPernas.ler();end
    end
    function aplicar(p)
        a=cell(0,11);
        if isfield(p,'cargasAdicionais')
            a=cell(numel(p.cargasAdicionais),11);
            for k=1:numel(p.cargasAdicionais)
                c=p.cargasAdicionais(k);a(k,:)=[{true,c.elo},num2cell([c.ponto(:);c.forca(:);c.momento(:)].')];
            end
        end
        tC.Data=a;
        if serial
            tB.Data=p.B;usarB.Value=any(any(p.B-diag(diag(p.B))~=0));alterarEdicaoB();
        else
            a=zeros(6,2);
            if isfield(p,'molasK'),a(:,1)=p.molasK(:);end
            if isfield(p,'molasRepouso'),a(:,2)=p.molasRepouso(:);end
            tM.Data=a;
            pernas=parametros_pernas_stewart();if isfield(p,'pernas'),pernas=p.pernas;end
            editorPernas.aplicar(pernas);
        end
    end
    function alterarEdicaoB()
        tB.ColumnEditable=repmat(usarB.Value,1,n);
    end
    function habilitar(ativo)
        if ~isgraphics(guias),return,end
        estado='off';if ativo,estado='on';end
        bAdd.Enable=estado;bRem.Enable=estado;usarB.Enable=estado;
        tC.ColumnEditable=repmat(ativo,1,11);
        if serial,tB.ColumnEditable=repmat(ativo&&usarB.Value,1,n);else,tM.ColumnEditable=repmat(ativo,1,2);editorPernas.habilitar(ativo);end
    end
end
