function R=referencial_ferramenta(tangente,normal,anterior)
% PAPEL DESTE ARQUIVO: Forma uma base ortonormal a partir de normal e tangente.
% SE O PROFESSOR PERGUNTAR: Cap. 2/3: matriz de rotacao propria. Aqui o eixo axial e X; a
% Stewart remapeia para Z. Os produtos vetoriais preservam a orientacao destrogira.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% TEORIA - base ortonormal e matriz de rotacao (Cap. 2), associadas
% a tangente diferencial (Cap. 3). Aplica a orientacao normal/tangente
% exigida no plano v2, p. 3; nao e o triedro de Frenet por curvatura.
% Como a extensao fisica esta em X, x=-normal e z=tangente projetada.
% Produto vetorial completa a base destrógira; o TCP real vem da direta.
% REFERENCIAL_FERRAMENTA Orientacao em {0}, para ferramenta axial X.
% x_TCP=-normal (aproximacao); z_TCP=tangente projetada; y=z cross x.
% Nomes do livro (Cap. 2, n-o-a): x=a (abordagem), z=o (orientacao),
% y=n=o cross a. Troca ciclica [x y z]=[a n o], continua destrogira.
% A derivada geometrica e usada mesmo com velocidade temporal nula.
if nargin<3,anterior=[];end
validateattributes(normal,{'numeric'},{'real','finite','numel',3});
validateattributes(tangente,{'numeric'},{'real','finite','numel',3});
if norm(normal)<1e-12,error('robotica:NormalIndefinida','Normal da superficie nula.');end
x=-normal(:)/norm(normal);z=tangente(:)-x*(x.'*tangente(:));
if norm(z)<1e-12 && ~isempty(anterior)
    z=anterior(:,3)-x*(x.'*anterior(:,3));
end
if norm(z)<1e-12
    error('robotica:TangenteIndefinida','Sem tangente valida; use orientacao manual para um ponto estacionario.');
end
z=z/norm(z);y=cross(z,x);y=y/norm(y);z=cross(x,y);
R=[x y z];
end
