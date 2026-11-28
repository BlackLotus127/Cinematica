function c = restricoes_stewart(p,q,dq,l,dl)
% Restricoes em y=[q;l]: phi=l_geometrico(q)-l, Jphi=[J -I].
% Permite conferir comprimentos/velocidades informados independentemente.
s=dinamica_stewart(p,q,dq,zeros(6,1));
for a={l,dl}
 v=a{1};assert(isnumeric(v)&&isreal(v)&&numel(v)==6&&all(isfinite(v(:))), ...
  'Comprimentos/velocidades devem ter seis valores reais finitos.');
end
assert(all(l(:)>0),'Comprimentos devem ser positivos.');
c=struct('phi',s.comprimentos-l(:),'Jphi',s.Jphi,'dJphi',s.dJphi, ...
 'velocidade',s.J*dq(:)-dl(:),'gamma',-s.dJ*dq(:));
end
