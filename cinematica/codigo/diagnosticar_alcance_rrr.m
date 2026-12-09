function d=diagnosticar_alcance_rrr(cfg,centros)
% PAPEL DESTE ARQUIVO: Verifica o alcance radial nominal do RRR antes da busca de IK.
% SE O PROFESSOR PERGUNTAR: Cap. 2: lei triangular |a-b|<=distancia<=a+b. Estar nessa casca nao
% garante limites articulares nem orientacao viavel.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% DIAGNOSTICAR_ALCANCE_RRR Casca posicional nominal do braco Rz-Ry-Ry.
% centros sao alvos da junta 3, apos recuar pulso/ferramenta em 6 GL.
% Estar na casca e necessario, mas nao garante limites, orientacao ou
% continuidade. Com offsets nos elos nao se afirma uma casca nominal.
N=size(centros,2);
d=struct('aplicavel',false,'raioInterno',NaN,'raioExterno',NaN,...
    'distancia',nan(1,N),'margem',nan(1,N),'indices_fora',[],...
    'indices_fronteira',[]);
% Atribui a cell depois: usa-la no construtor expandiria d para 1xN.
d.mensagens=repmat({''},1,N);
if isfield(cfg,'tipo') && ~strcmp(char(cfg.tipo),'Antropomorfico RRR'),return,end
for nome={'e1','e2','e3'}
    if isfield(cfg,nome{1}) && norm(cfg.(nome{1}))>1e-12,return,end
end
l=cfg.l(:);if numel(l)~=3 || any(~isfinite(l)) || any(l<=0),return,end
d.aplicavel=true;d.raioInterno=abs(l(2)-l(3));d.raioExterno=l(2)+l(3);
d.distancia=sqrt(sum((centros-[0;0;l(1)]).^2,1));
d.margem=min(d.distancia-d.raioInterno,d.raioExterno-d.distancia);
tol=1e-10*max(1,d.raioExterno);
d.indices_fora=find(d.margem < -tol);
d.indices_fronteira=find(abs(d.margem)<=tol);
for k=d.indices_fora
    if d.distancia(k)<d.raioInterno,zona='vazio interno';else,zona='alem do alcance externo';end
    d.mensagens{k}=sprintf('centro do braco no %s: raio %.5g m; permitido [%.5g, %.5g] m. Ajuste caminho, geometria ou orientacao; DLS nao cria alcance',...
        zona,d.distancia(k),d.raioInterno,d.raioExterno);
end
end
