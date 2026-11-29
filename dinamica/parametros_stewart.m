function p = parametros_stewart()
% 6-UPS com plataforma rigida; pernas inerciais sao opcionais e explicitas.
% Dados ILUSTRATIVOS em SI, nao provenientes de um fabricante.
a=pi/180*[15 105 135 225 255 345];
b=pi/180*[45 75 165 195 285 315];
p.base=[.6*cos(a);.6*sin(a);zeros(1,6)];
p.plataforma=[.4*cos(b);.4*sin(b);zeros(1,6)];
p.massa=12; p.cm=[0;0;.05]; p.inercia=diag([.3 .3 .5]);
p.gravidade=[0;0;-9.81];
p.pernas=parametros_pernas_stewart();
p.b=zeros(6,1); p.k=zeros(6,1); p.l0=zeros(6,1);
p.comprimento_min=.1*ones(6,1); p.comprimento_max=2*ones(6,1);
end
