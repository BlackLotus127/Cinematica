function fechar_janela_segura(fig)
% PAPEL DESTE ARQUIVO: Fecha janelas e limpa recursos associados.
% SE O PROFESSOR PERGUNTAR: E suporte de interface, sem modelo cinematico.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% FECHAR_JANELA_SEGURA Fecha somente uma figura, sem inspecionar suas primitivas.
% DeleteFcn do app continua ativo para encerrar seus proprios timers.
if ~objeto_grafico_ativo(fig) || ~isgraphics(fig,'figure'),return,end
setappdata(fig,'EncerrandoSimulador',true);
try
    fig.CloseRequestFcn=[];
    fig.SizeChangedFcn=[];
    % Somente a classe publica Panel possui callbacks de tamanho usados
    % pelo projeto. Nao percorra AnnotationPane, eixos ou primitivas internas.
    paineis=findall(fig,'Type','uipanel');
    for k=1:numel(paineis)
        if objeto_grafico_ativo(paineis(k)),paineis(k).SizeChangedFcn=[];end
    end
catch ME
    if isgraphics(fig,'figure'),delete(fig);end
    rethrow(ME);
end
if isgraphics(fig,'figure'),delete(fig);end
end
