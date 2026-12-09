function aplicar_tema_escuro(fig)
% PAPEL DESTE ARQUIVO: Ajusta cores dos controles e graficos.
% SE O PROFESSOR PERGUNTAR: E somente apresentacao visual; nao altera juntas, pose nem
% resultados.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% APLICAR_TEMA_ESCURO Explicita o tema sem depender do tema do MATLAB/SO.
% Preserva cores funcionais dos botoes e cores explicitas dos graficos.
objetos=findall(fig);
for k=1:numel(objetos)
    o=objetos(k);nome=class(o);
    if startsWith(nome,'matlab.ui.container.')
        if isprop(o,'BackgroundColor'),o.BackgroundColor=[.12 .13 .16];end
    elseif startsWith(nome,'matlab.ui.control.')
        if isprop(o,'FontColor'),o.FontColor=[.90 .92 .95];end
        if isprop(o,'BackgroundColor')
            if isa(o,'matlab.ui.control.Button')
                cor=o.BackgroundColor;
                if max(cor)-min(cor)<.02,o.BackgroundColor=[.20 .24 .30];end
            else
                o.BackgroundColor=[.16 .18 .22];
            end
        end
    end
end
end
