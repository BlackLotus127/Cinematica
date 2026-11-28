function [catalogo,caminho]=catalogo_trajetorias(entrada)
% CATALOGO_TRAJETORIAS Opcoes disjuntas de percurso planar e superficie.
% O segundo resultado normaliza identificadores de configuracoes antigas.
catalogo.plano.rotulos={'Reta','Parabola (Bezier)','Trechos: reta-parabola-reta',...
    'Varias retas (polilinha)','Curva variavel (spline C2)','Polilinha com paradas',...
    'Arco','Circulo','Elipse','Triangulo regular','Quadrado regular','Hexagono regular'};
catalogo.plano.valores={'reta','parabola','reta_parabola_reta','polilinha',...
    'curva_interpolada','polilinha_com_paradas','arco','circunferencia','elipse','triangulo','quadrado','hexagono'};
catalogo.superficie.rotulos={'Esfera','Calota','Superficie livre x(u,v), y(u,v), z(u,v)','Elipsoide','Toroide'};
catalogo.superficie.valores={'superficie_esfera','superficie_calota','superficie_livre','superficie_elipsoide','superficie_toroide'};
caminho='';if nargin<1,return,end
caminho=lower(strtrim(char(entrada)));
switch caminho
    case 'varias_retas',caminho='polilinha';
    case 'circulo',caminho='circunferencia';
    case 'rpr',caminho='reta_parabola_reta';
    case {'esfera','calota','livre','elipsoide','toroide'},caminho=['superficie_' caminho];
end
if ~ismember(caminho,[catalogo.plano.valores catalogo.superficie.valores])
    error('robotica:CaminhoInvalido','Tipo de percurso ou superficie desconhecido: %s.',caminho);
end
end
