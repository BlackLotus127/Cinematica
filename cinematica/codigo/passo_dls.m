function [x,mu,sigmaMin]=passo_dls(A,b,sigmaBaixo,sigmaAlto,muBaixo,muAlto)
% PAPEL DESTE ARQUIVO: passo por minimos quadrados amortecidos (DLS), unico para todo o programa.
% SE O PROFESSOR PERGUNTAR: relatorio, secao 6.2. Resolve min ||A x - b||^2 + mu^2 ||x||^2,
% isto e, (A'A + mu^2 I) x = A' b. Em A = U S V', cada direcao recebe o ganho
% sigma_i/(sigma_i^2 + mu^2): igual a 1/sigma_i longe da singularidade e no
% maximo 1/(2 mu) perto dela, valendo zero se sigma_i = 0.
% O amortecimento cresce suavemente com a proximidade da singularidade:
%   s = (sigmaAlto - sigmaMin)/(sigmaAlto - sigmaBaixo), limitado a [0,1],
%   mu = muBaixo + (muAlto - muBaixo)*(3 s^2 - 2 s^3).
% sigmaMin e o menor valor singular do posto esperado, min(linhas, colunas).
% As escalas Sx e Sq da secao 6.2 sao identidade: cada chamada ja usa
% componentes de mesma unidade (metros, ou metros e radianos no pulso).
% A SVD evita inverter A'A explicitamente perto do posto deficiente.
[U,S,V]=svd(A);
sigma=diag(S);
sigmaMin=sigma(end);
if sigmaAlto>sigmaBaixo
    s=min(1,max(0,(sigmaAlto-sigmaMin)/(sigmaAlto-sigmaBaixo)));
else
    s=double(sigmaMin<sigmaAlto);
end
mu=muBaixo+(muAlto-muBaixo)*(3*s^2-2*s^3);
ganho=sigma./(sigma.^2+mu^2);
ganho(sigma.^2+mu^2==0)=0;
r=numel(sigma);
x=V(:,1:r)*(ganho.*(U(:,1:r)'*b(:)));
end
