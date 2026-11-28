function [Qdis,info] = atrito_coulomb(dq,Fc,Fs,Qestatico)
% Esforco de atrito aplicado AO mecanismo, separado de Rayleigh.
% Deslizamento: -Fc*sign(dq). Parado: Qdis pertence a [-Fs,Fs].
% No repouso, informe Qestatico exigido pelo equilibrio do sistema completo.
% Nao escolhe um valor arbitrario por sign(0), nem simula transicoes de modo.
dq=dq(:); n=numel(dq);
assert(n>0 && isnumeric(dq) && isreal(dq) && all(isfinite(dq)),'dq invalido.');
Fc=expandir(Fc,n); assert(all(Fc>=0),'Fc deve ser nao negativo.');
if nargin<3 || isempty(Fs), Fs=Fc; else, Fs=expandir(Fs,n); end
assert(all(Fs>=Fc),'Fs deve ser maior ou igual a Fc.');
parado=(dq==0);
Qdis=-Fc.*sign(dq);
if nargin<4 || isempty(Qestatico)
 assert(~any(parado & Fs>0), ...
  'No repouso o atrito e um intervalo: informe Qestatico do equilibrio.');
else
 Qestatico=expandir(Qestatico,n);
 assert(all(abs(Qestatico(parado))<=Fs(parado)+1e-12*max(1,max(Fs))), ...
  'Equilibrio estatico impossivel: esforco excede Fs; resolva o modo de deslizamento.');
 Qdis(parado)=Qestatico(parado);
end
info=struct('estatico',parado,'intervalo_estatico',[-Fs Fs], ...
 'potencia',dq.'*Qdis);
end
function x=expandir(x,n)
assert(isnumeric(x) && isreal(x) && all(isfinite(x(:))),'Parametro deve ser real finito.');
if isscalar(x), x=repmat(x,n,1); else, x=x(:); end
assert(numel(x)==n,'Parametro deve ser escalar ou ter n componentes.');
end
