function testar_simbolico_manipuladores()
% Confere o motor numerico contra Euler-Lagrange simbolico em cada familia.
% Requer Symbolic Math Toolbox (ou Octave Symbolic); pode levar alguns minutos.
nomes={'scara','esferico','cilindrico','antropomorfico','cartesiano'};
for k=1:numel(nomes)
 p=parametros_manipulador(nomes{k});
 if strcmp(nomes{k},'esferico'), p.d2=.1; end % offset da eq. (2.60)
 r=criar_manipulador(nomes{k},p);
 [s,modelo]=dinamica_simbolica_dh(r);
 verifica_zero(s.residuo); verifica_zero(s.M-s.Mgeo);
 estados={[.2;.4;.12],[.7;-.3;.25]};
 for j=1:numel(estados)
  q=estados{j}; dq=[.3;-.2;.1]; ddq=[-.15;.2;.08];
  d=dinamica_manipulador(r,q,dq,ddq);
  variaveis=[modelo.q;modelo.dq;modelo.ddq];
  valores=sym([q;dq;ddq],'f');
  Mn=double(subs(s.M,variaveis,valores));
  hn=double(subs(s.h,variaveis,valores)); Gn=double(subs(s.G,variaveis,valores));
  taun=double(subs(s.tau,variaveis,valores));
  assert(norm(Mn-d.M,'fro')<1e-9,'M numerica diverge de Lagrange simbolico.');
  assert(norm(hn-d.h)<1e-9,'h numerico diverge de Lagrange simbolico.');
  assert(norm(Gn-d.G)<1e-9,'G numerico diverge de Lagrange simbolico.');
  assert(norm(taun-d.tau)<1e-9,'tau numerico diverge de Lagrange simbolico.');
 end
 fprintf('%s: M, h, G e tau versus Euler-Lagrange simbolico, 2 estados: OK\n',nomes{k});
end
fprintf('TODOS_OS_MANIPULADORES_SIMBOLICOS_APROVADOS\n');
end
