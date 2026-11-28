function c = restricoes_holonomicas(q,dq,phi)
% phi(q)=0: restricoes geometricas, sem dependencia explicita do tempo.
% Apenas deriva a geometria fornecida; nao inventa um mecanismo fechado.
q=q(:); dq=dq(:); phi=sym(phi(:)); n=numel(q); m=numel(phi);
assert(numel(dq)==n && m<=n,'Dimensoes das coordenadas/restricoes invalidas.');
assert(~any(any(has(phi,dq.'))),'Restricao holonomica nao pode depender de dq.');
if m==0
 J=sym(zeros(0,n)); dJ=J;
else
 J=jacobian(phi,q); dJ=sym(zeros(m,n));
 for k=1:n, dJ=dJ+diff(J,q(k))*dq(k); end
end
c=struct('phi',phi,'Jphi',simplify(J),'dJphi',simplify(dJ), ...
 'velocidade',simplify(J*dq),'gamma',simplify(-dJ*dq));
end
