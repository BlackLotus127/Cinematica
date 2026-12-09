function Q=amostrar_juntas_workspace(qmin,qmax,quantidade)
% PAPEL DESTE ARQUIVO: Distribui amostras entre limites para estimar o workspace.
% SE O PROFESSOR PERGUNTAR: Amostragem deterministica de baixa discrepancia nao prova a
% fronteira exata.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% AMOSTRAR_JUNTAS_WORKSPACE Amostragem deterministica sem toolbox ou RNG.
% Sequencias de baixa discrepancia distribuem o interior sem os raios de
% uma grade angular regular. Inclui limites e pontos medios explicitamente.
qmin=qmin(:);qmax=qmax(:);
if ~isnumeric(qmin) || ~isnumeric(qmax) || numel(qmin)~=3 || numel(qmax)~=3 || ~isreal(qmin) || ~isreal(qmax) || ...
        any(~isfinite([qmin;qmax])) || any(qmin>qmax)
    error('Informe tres limites articulares reais finitos com minimo <= maximo.');
end
if ~isnumeric(quantidade) || ~isscalar(quantidade) || ~isreal(quantidade) || ~isfinite(quantidade) || ...
        quantidade<1 || quantidade~=round(quantidade)
    error('Quantidade de amostras deve ser um inteiro positivo.');
end
bases=[2 3 5];U=zeros(3,quantidade);
for j=1:3
    indices=1:quantidade;peso=1/bases(j);
    while any(indices>0)
        U(j,:)=U(j,:)+peso*mod(indices,bases(j));
        indices=floor(indices/bases(j));peso=peso/bases(j);
    end
end
[a,b,c]=ndgrid([0 .5 1],[0 .5 1],[0 .5 1]);
U=[U,[a(:).';b(:).';c(:).']];
Q=qmin+(qmax-qmin).*U;
end
