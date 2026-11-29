function p=parametros_pernas_stewart()
% Modelo opcional de dois corpos por perna UPS; padrao ideal sem massa.
% indice (:,i,1): cilindro a partir da base; (:,i,2): haste a partir do topo.
% Eixos locais z apontam da base ao topo; CM/tensor locais, tensor no CM.
p=struct('ativo',false,'massas',zeros(6,2),'cm',zeros(3,6,2),...
 'inercias',zeros(3,3,6,2),'referenciasU',repmat(eye(3),1,1,6),...
 'massaRefletida',zeros(6,1),'descricao','Pernas ideais sem massa; transmissao ideal sem inercia refletida.');
end
