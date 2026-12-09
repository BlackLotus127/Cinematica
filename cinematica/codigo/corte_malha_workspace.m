function linhas=corte_malha_workspace(V,F,eixo,nivel)
% PAPEL DESTE ARQUIVO: Intersecciona a malha 3D com um plano coordenado.
% SE O PROFESSOR PERGUNTAR: E uma secao dos triangulos, diferente da projecao de todos os pontos
% sobre o plano.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% CORTE_MALHA_WORKSPACE Interseccao de triangulos com plano coordenado.
% Devolve segmentos 3D separados por NaN. A secao e da malha discretizada,
% nao de uma superficie analitica continua nem de uma faixa de amostras.
linhas=zeros(3,0);
if isempty(F),return,end
tol=1e-10*max(1,max(max(V)-min(V)));arestas=[1 2;2 3;3 1];
segmentos=nan(3,3*size(F,1));n=0;
for k=1:size(F,1)
    T=V(F(k,:),:).';P=zeros(3,0);
    for j=1:3
        A=T(:,arestas(j,1));B=T(:,arestas(j,2));da=A(eixo)-nivel;db=B(eixo)-nivel;
        if abs(da)<=tol,P(:,end+1)=A;end %#ok<AGROW>
        if da*db<0 && abs(da)>tol && abs(db)>tol
            P(:,end+1)=A+(B-A)*da/(da-db); %#ok<AGROW>
        end
    end
    if size(P,2)<2,continue,end
    melhor=0;a=1;b=1;
    for i=1:size(P,2)
        for j=i+1:size(P,2)
            d=sum((P(:,i)-P(:,j)).^2);
            if d>melhor,melhor=d;a=i;b=j;end
        end
    end
    if melhor>tol^2
        segmentos(:,n+(1:3))=[P(:,a),P(:,b),nan(3,1)];n=n+3;
    end
end
linhas=segmentos(:,1:n);
end
