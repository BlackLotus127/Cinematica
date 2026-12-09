function conteudo=area_rolavel_responsiva(pai,tamanhoMinimo)
% PAPEL DESTE ARQUIVO: Cria area com rolagem para telas menores.
% SE O PROFESSOR PERGUNTAR: Nao representa espaco fisico: o tamanho aqui e de controles em
% pixels.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% AREA_ROLAVEL_RESPONSIVA Mantem controles acessiveis em janelas pequenas.
% Em telas maiores o conteudo acompanha a area disponivel. Abaixo do
% tamanho util minimo, habilita rolagem em vez de comprimir/recortar campos.
wrap=uigridlayout(pai,[1 1]);wrap.Padding=[0 0 0 0];
viewport=uipanel(wrap,'BorderType','none','Scrollable','on',...
    'AutoResizeChildren','off','Tag','ViewportResponsivo');
conteudo=uipanel(viewport,'BorderType','none','Units','pixels',...
    'Position',[1 1 tamanhoMinimo(1) tamanhoMinimo(2)],'Tag','CanvasResponsivo');
setappdata(viewport,'LayoutEmAtualizacao',false);fig=ancestor(viewport,'figure');
viewport.SizeChangedFcn=@redimensionar;
redimensionar(viewport,[]);

    function redimensionar(src,~)
        if ~objeto_grafico_ativo(src) || ~objeto_grafico_ativo(conteudo) || ~objeto_grafico_ativo(fig),return,end
        if isequal(getappdata(src,'LayoutEmAtualizacao'),true),return,end
        if isequal(getappdata(fig,'EncerrandoSimulador'),true),return,end
        area=src.InnerPosition;
        if numel(area)~=4 || any(~isfinite(area)) || any(area(3:4)<=0),return,end
        setappdata(src,'LayoutEmAtualizacao',true);
        liberar=onCleanup(@()liberarAtualizacao(src));
        % Reserva espaco para as barras sem depender da escala do SO.
        largura=max(tamanhoMinimo(1),area(3)-20);
        altura=max(tamanhoMinimo(2),area(4)-20);
        nova=[1 1 largura altura];
        if any(abs(conteudo.Position-nova)>.5),conteudo.Position=nova;end
    end
end

function liberarAtualizacao(src)
% Funcao local sem workspace partilhado com o callback de redimensionar.
if objeto_grafico_ativo(src)
    setappdata(src,'LayoutEmAtualizacao',false);
end
end
