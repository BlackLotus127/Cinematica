function casca=envoltoria_esferica_rrr(cfg,Rpulso)
% PAPEL DESTE ARQUIVO: Fornece casca esferica somente quando o modelo nominal permite.
% SE O PROFESSOR PERGUNTAR: Cap. 2: alcance interno/externo do 2R; offsets laterais e limites
% parciais impedem generalizar a esfera.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% ENVOLTORIA_ESFERICA_RRR Casca exata do corte posicional nominal, se valida.
% Com pulso fixo, a extensao terminal integra o vetor distal. Uma componente
% lateral y ou limites parciais impedem afirmar que o volume e esferico.
casca=struct('valida',false,'centro',zeros(3,1),'raioInterno',NaN,'raioExterno',NaN);
if ~strcmp(cfg.tipo,'Antropomorfico RRR'),return,end
if any(cfg.qmax(:)-cfg.qmin(:)<2*pi-1e-8) || ...
        norm([cfg.e1(:);cfg.e2(:);cfg.e3(:)])>1e-10 || any(cfg.l(2:3)<=0)
    return
end
if ~isequal(size(Rpulso),[3 3]) || any(~isfinite(Rpulso(:))) || ...
        norm(Rpulso'*Rpulso-eye(3),'fro')>1e-8 || det(Rpulso)<0
    return
end
d=Rpulso*([cfg.lPulso+cfg.lEfetuador;0;0]+cfg.eTCP(:));
v=[cfg.l(3);0;0]+d;
if abs(v(2))>1e-10,return,end
lDistal=norm(v([1 3]));
e=cfg.mundo.eulerBaseZYX(:);
Rx=[1 0 0;0 cos(e(1)) -sin(e(1));0 sin(e(1)) cos(e(1))];
Ry=[cos(e(2)) 0 sin(e(2));0 1 0;-sin(e(2)) 0 cos(e(2))];
Rz=[cos(e(3)) -sin(e(3)) 0;sin(e(3)) cos(e(3)) 0;0 0 1];
casca.centro=cfg.mundo.origemBase(:)+Rz*Ry*Rx*[0;0;cfg.l(1)];
casca.raioInterno=abs(cfg.l(2)-lDistal);casca.raioExterno=cfg.l(2)+lDistal;
casca.valida=true;
end
