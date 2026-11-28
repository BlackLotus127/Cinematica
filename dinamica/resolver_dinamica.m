function s = resolver_dinamica(modelo)
% Interface unica: numero arbitrario de coordenadas e de corpos.
% Campos obrigatorios: q,dq,ddq,corpos,gravidade.
% Opcionais: Pextra, Rayleigh, cargas, Qdis e phi (restricoes holonomicas).
% r(q), omega(q,dq), I(q) de cada corpo definem sua cinematica.
Pe=sym(0); R=sym(0); cargas=struct([]);
if isfield(modelo,'Pextra'), Pe=modelo.Pextra; end
if isfield(modelo,'Rayleigh'), R=modelo.Rayleigh; end
if isfield(modelo,'cargas'), cargas=modelo.cargas; end
assert(numel(modelo.gravidade)==3,'gravidade deve ter 3 componentes.');
[K,P,Mgeo]=energia_corpos(modelo.q,modelo.dq,modelo.corpos,modelo.gravidade,Pe);
s=lagrange_geral(modelo.q,modelo.dq,modelo.ddq,K,P);
verifica_zero(s.M-Mgeo,'M por Jacobianos diverge da Hessiana de K.');
s.Mgeo=Mgeo;
Qdis=sym(zeros(numel(s.q),1));
if isfield(modelo,'Qdis'), Qdis=modelo.Qdis; end
s=complementar_dinamica(s,R,cargas,Qdis);
if isfield(modelo,'phi')
 s.restricoes=restricoes_holonomicas(s.q,s.dq,modelo.phi);
 m=numel(s.restricoes.phi);
 if m>0
  lambda=sym('lambda_restricao',[m 1]); assume(lambda,'real');
  s.lambda=lambda;
 else
  s.lambda=sym(zeros(0,1));
 end
 s.tau_com_restricoes=simplify(s.tau+s.restricoes.Jphi.'*s.lambda);
end
end
