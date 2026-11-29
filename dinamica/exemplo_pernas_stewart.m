function p=exemplo_pernas_stewart(comprimentos)
% HIPOTESE DIDATICA: tubos/hastes uniformes, nao parametros de fabricante.
% Dimensoes sao escolhidas explicitamente em funcao da pose de referencia.
validateattributes(comprimentos,{'numeric'},{'real','finite','positive','numel',6});
p=parametros_pernas_stewart();p.ativo=true;
for i=1:6
 L=.55*comprimentos(i); % dois corpos telescopicos com sobreposicao de 10% na referencia
 raios=[.018 .010];massas=[.45 .25];
 for j=1:2
  m=massas(j);r=raios(j);p.massas(i,j)=m;
  sinal=1;if j==2,sinal=-1;end
  p.cm(:,i,j)=[0;0;sinal*L/2];
  p.inercias(:,:,i,j)=diag([m*(3*r^2+L^2)/12 m*(3*r^2+L^2)/12 m*r^2/2]);
 end
end
% Jmotor=2e-6 kg*m^2 e avanco de fuso 0.01 m/volta: mu=J*(2*pi/passo)^2.
p.massaRefletida(:)=2e-6*(2*pi/.01)^2;
p.descricao=['HIPOTESE DIDATICA: cilindros macicos uniformes 0.45/0.25 kg, raios 18/10 mm; ' ...
 'comprimentos 0.55*l na pose inicial. Motor ideal J=2e-6 kg.m^2, fuso 10 mm/volta. Nao e identificacao fisica.'];
validar_pernas_stewart(p);
end
