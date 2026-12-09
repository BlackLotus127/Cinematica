function posicao=posicao_janela_segura(tamanho,area)
% PAPEL DESTE ARQUIVO: Le monitor e limita o tamanho da janela em pixels.
% SE O PROFESSOR PERGUNTAR: Resolucao de tela e geometria do robo sao grandezas diferentes; esta
% funcao afeta apenas a interface.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% POSICAO_JANELA_SEGURA Limita e centraliza uma janela em pixels.
% Area opcional [x y largura altura] permite testes sem criar janelas.
% Preserva a origem do monitor, inclusive coordenadas negativas.
% Usa pixels logicos reportados pelo MATLAB, nao polegadas.
% Reserva margens para moldura/barras e nao maximiza automaticamente.
if nargin<2
    raiz=groot;unidade=raiz.Units;
    restaurar=onCleanup(@()set(raiz,'Units',unidade));
    raiz.Units='pixels';
    monitores=raiz.MonitorPositions;ponteiro=raiz.PointerLocation;
    if isempty(monitores) || size(monitores,2)~=4 || any(~isfinite(monitores(:))) || any(any(monitores(:,3:4)<=0))
        monitores=raiz.ScreenSize;
    end
    idx=find(ponteiro(1)>=monitores(:,1) & ponteiro(1)<monitores(:,1)+monitores(:,3) & ...
        ponteiro(2)>=monitores(:,2) & ponteiro(2)<monitores(:,2)+monitores(:,4),1);
    if isempty(idx),idx=1;end
    area=monitores(idx,:);
end
if ~isnumeric(tamanho) || ~isreal(tamanho) || numel(tamanho)~=2 || any(~isfinite(tamanho)) || any(tamanho<=0) || ...
        ~isnumeric(area) || ~isreal(area) || numel(area)~=4 || any(~isfinite(area)) || any(area(3:4)<=0)
    error('Informe tamanho positivo [largura altura] e area finita [x y largura altura].');
end
mx=min(20,max(0,(area(3)-1)/4));my=min(60,max(0,(area(4)-1)/4));
largura=min(tamanho(1),.92*(area(3)-2*mx));altura=min(tamanho(2),.92*(area(4)-2*my));
posicao=[area(1)+(area(3)-largura)/2 area(2)+(area(4)-altura)/2 largura altura];
end
