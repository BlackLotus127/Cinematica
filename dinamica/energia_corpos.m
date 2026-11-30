function [K,P,Mgeo] = energia_corpos(q,dq,corpos,gravidade,Pextra)
% Soma energias a partir de centros de massa e velocidades angulares.
% corpos(i): m, r (posicao 3x1 no referencial fixo), omega (3x1),
% I (tensor 3x3 NO MESMO REFERENCIAL de omega).
% Gravidade: vetor aceleracao no referencial fixo; Pgrav=-m*g'*r.
% Para planar: omega=[0;0;velocidade angular], I=diag([0 0 Icm]).
% Para 3D: usar tensor completo rotacionado R*Icorpo*R.'.
if nargin<5, Pextra=sym(0); end
q=q(:); dq=dq(:); gravidade=gravidade(:);
K=sym(0); P=Pextra; Mgeo=sym(zeros(numel(q),numel(q)));
for i=1:numel(corpos)
    b=corpos(i);
    assert(numel(b.r)==3 && numel(b.omega)==3 && isequal(size(b.I),[3 3]), ...
        'Cada corpo requer r 3x1, omega 3x1 e I 3x3.');
    verifica_zero(b.I-b.I.','Tensor de inercia deve ser simetrico.');
    assert(~any(any(has([b.r(:);b.I(:);b.m],dq.'))), ...
        'Posicoes, massas e inercias nao podem depender de dq.');
    JL=jacobian(b.r(:),q); v=JL*dq; w=b.omega(:);
    JA=jacobian(w,dq);
    verifica_zero(w-JA*dq,'omega deve ser linear homogenea em dq.');
    Mgeo=Mgeo+b.m*(JL.'*JL)+JA.'*b.I*JA;
    K=K+(b.m*(v.'*v)+w.'*b.I*w)/2;
    P=P-b.m*gravidade.'*b.r(:);
end
K=simplify(K); P=simplify(P); Mgeo=simplify(Mgeo);
end
