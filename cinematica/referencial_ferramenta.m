function R=referencial_ferramenta(tangente,normal,anterior)
% REFERENCIAL_FERRAMENTA Orientacao em {0}, para ferramenta axial X.
% x_TCP=-normal (aproximacao); z_TCP=tangente projetada; y=z cross x.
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
