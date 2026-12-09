function PW=poligono_plano_celula(TWF,pontosF,minimo,maximo)
% PAPEL DESTE ARQUIVO: Recorta visualmente um poligono do plano pela celula W.
% SE O PROFESSOR PERGUNTAR: Transformacoes rigidas levam F a W; o recorte e grafico, nao um
% ajuste da trajetoria.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% POLIGONO_PLANO_CELULA Retangulo de contexto recortado pela celula W.
% Recorta somente o desenho do plano; nao move a trajetoria nem a aprova.
if size(pontosF,1)~=3 || isempty(pontosF) || any(~isfinite(pontosF(:)))
    error('Os pontos do caminho devem ser uma matriz 3xN finita.');
end
lo=min(pontosF(1:2,:),[],2);hi=max(pontosF(1:2,:),[],2);
margem=max(.10,.20*max(hi-lo));lo=lo-margem;hi=hi+margem;
P=TWF*[lo(1) hi(1) hi(1) lo(1);lo(2) lo(2) hi(2) hi(2);zeros(1,4);ones(1,4)];
PW=P(1:3,:);minimo=minimo(:);maximo=maximo(:);
for eixo=1:3
    for lado=1:2
        if lado==1,limite=minimo(eixo);sinal=-1;else,limite=maximo(eixo);sinal=1;end
        entrada=PW;PW=zeros(3,0);
        if isempty(entrada),return,end
        for k=1:size(entrada,2)
            A=entrada(:,k);B=entrada(:,mod(k,size(entrada,2))+1);
            da=sinal*(A(eixo)-limite);db=sinal*(B(eixo)-limite);
            dentroA=da<=1e-12;dentroB=db<=1e-12;
            if dentroA,PW(:,end+1)=A;end %#ok<AGROW>
            if dentroA~=dentroB
                PW(:,end+1)=A+(B-A)*da/(da-db); %#ok<AGROW>
            end
        end
    end
end
end
