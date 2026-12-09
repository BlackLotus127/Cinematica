function painel=painel_superficie(pai,centroInicial,aoAtivar)
% PAPEL DESTE ARQUIVO: Le parametros UV, raios e expressoes da superficie.
% SE O PROFESSOR PERGUNTAR: A parametrizacao e avaliada em caminho_superficie; o painel somente
% organiza entradas.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% PAINEL_SUPERFICIE Campos compartilhados, criados ao abrir a aba.
% Ler/aplicar parametros nao exige criar controles de uma aba ainda oculta.
if nargin<2,centroInicial=[.30;0;0];end
if nargin<3,aoAtivar=[];end
campos={'centro','raios','uvInicial','uvFinal','abertura','dominio','x','y','z'};
rotulos={'Centro em F [m]','Raios / semieixos [m]','UV inicial [rad*]','UV final [rad*]','Abertura calota [rad]','Dominio livre UV','x(u,v) livre [m]','y(u,v) livre [m]','z(u,v) livre [m]'};
valores={mat2str(centroInicial(:).',15),'[0.05 0.04 0.03]','[0 0.25]','[6.283185307179586 0.75]','1.047197551196598','[0 6.283185307179586 0 1]','0.05*cos(u)','0.05*sin(u)','0.02*v+0.01*sin(2*u)'};
catalogo=catalogo_trajetorias();tipoSelecionado='superficie_esfera';seletorTipo=[];
pronto=false;controles=struct;grupo=pai.Parent;fig=ancestor(pai,'figure');anterior=grupo.SelectionChangedFcn;
grupo.SelectionChangedFcn=@selecionar;
painel.ler=@ler;painel.aplicar=@aplicar;painel.tipo=@obterTipo;painel.selecionar=@definirTipo;painel.mostrar=@construir;
    function selecionar(src,evt)
        if ~objeto_grafico_ativo(pai) || ~objeto_grafico_ativo(fig) || isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
        if isa(anterior,'function_handle'),anterior(src,evt);end
        if isequal(src.SelectedTab,pai),construir();end
    end
    function construir()
        if ~objeto_grafico_ativo(pai) || ~objeto_grafico_ativo(fig) || isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
        if pronto,return,end
        host=[];
        try
        host=uigridlayout(pai,[1 1]);host.Padding=[0 0 0 0];
        canvas=area_rolavel_responsiva(host,[300 540]);
        g=uigridlayout(canvas,[14 2]);g.ColumnWidth={135,'1x'};g.RowHeight=[{32,64} repmat({30},1,9) {96,32} {'1x'}];g.Padding=[6 6 6 6];
        uilabel(g,'Text','Tipo de superficie');
        seletorTipo=uidropdown(g,'Items',catalogo.superficie.rotulos,'ItemsData',catalogo.superficie.valores,'Value',tipoSelecionado,'Tag','TipoSuperficie','ValueChangedFcn',@ativar);
        nota=uilabel(g,'Text','Escolher o tipo ativa Sobre superficie. Clique em SIMULAR para recalcular. UV define a curva 3D; Pi/Pf/C do plano sao ignorados.','WordWrap','on');nota.Layout.Column=[1 2];
        for k=1:numel(campos)
            uilabel(g,'Text',rotulos{k},'WordWrap','on');controles.(campos{k})=uieditfield(g,'text','Value',valores{k});
        end
        controles.dominio.Tooltip='[umin umax vmin vmax]';
        texto=uilabel(g,'Text','* UV livre usa unidades do parametro. Esfera/calota: raio 1; elipsoide: 3 semieixos; toroide: R>r. Orientacao do TCP permanece nos campos Euler.','WordWrap','on');texto.Layout.Column=[1 2];
        usar=uibutton(g,'Text','Usar esta superficie','Tag','AtivarSuperficie','ButtonPushedFcn',@ativar);usar.Layout.Column=[1 2];
        aplicar_tema_escuro(canvas);pronto=true;
        catch ME
            if isgraphics(host),delete(host);end
            controles=struct;seletorTipo=[];pronto=false;
            rethrow(ME);
        end
    end
    function ativar(~,~)
        if ~objeto_grafico_ativo(fig) || isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
        tipoSelecionado=obterTipo();
        if isa(aoAtivar,'function_handle'),aoAtivar();end
    end
    function c=ler()
        textos=valores;
        if isfield(controles,'centro')
            for k=1:numel(campos),textos{k}=controles.(campos{k}).Value;end
        end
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
        if objeto_grafico_ativo(seletorTipo),tipo=seletorTipo.Value;end
    end
    function definirTipo(tipo)
        [~,tipo]=catalogo_trajetorias(tipo);
        if ~ismember(tipo,catalogo.superficie.valores),error('Selecione um tipo de superficie.');end
        tipoSelecionado=tipo;
        if objeto_grafico_ativo(seletorTipo),seletorTipo.Value=tipo;end
    end

end
