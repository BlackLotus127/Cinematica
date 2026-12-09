function entrada=ler_mat_professor(arquivo)
% PAPEL DESTE ARQUIVO: Adapta campos usuais de um arquivo MAT recebido.
% SE O PROFESSOR PERGUNTAR: E leitura de dados, nao uma prova de que o arquivo tem todos os
% parametros fisicos; confira os campos retornados antes de usar.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% LER_MAT_PROFESSOR - prepara a leitura do .mat que sera fornecido.
% Aceita campos usuais; os nomes reais poderao ser ajustados no dia.
S=load(arquivo);
if isfield(S,'dados')
    S=S.dados;
end
entrada.robo=campo(S,{'robo','nome','manipulador'});
entrada.parametros=campo(S,{'parametros','l','comprimentos'});
entrada.Pi=campo(S,{'Pi','p_inicial','p0'});
entrada.Pf=campo(S,{'Pf','p_final','pf'});
entrada.T=campo(S,{'T','tempo','tempo_total'});
entrada.N=campo(S,{'N','amostras','numero_amostras'});
entrada.qmin=campo(S,{'qmin','q_min','limite_inferior'});
entrada.qmax=campo(S,{'qmax','q_max','limite_superior'});
end
function v=campo(S,nomes)
v=[];
for k=1:numel(nomes)
    if isfield(S,nomes{k})
        v=S.(nomes{k});
        return
    end
end
end
