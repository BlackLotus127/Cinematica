function [s,modelo] = dinamica_simbolica_dh(r)
% Converte QUALQUER modelo DH numerico para o nucleo simbolico existente.
% Requer Symbolic Math Toolbox. Parametros fisicos sao os do modelo r;
% q,dq,ddq ficam simbolicos. Pode demorar mais que a rotina numerica.
validar_robo_dh(r); n=numel(r.tipo);
q=sym('q',[n 1]); dq=sym('v',[n 1]); ddq=sym('ac',[n 1]);
assume(q,'real'); assume(dq,'real'); assume(ddq,'real');
T=sym(r.base,'r');
for i=1:n
 if isfield(r,'pre_rotacoes'),T(1:3,1:3)=T(1:3,1:3)*sym(r.pre_rotacoes(:,:,i),'r');end
 th=angulo_exato(r.dh(i,1)); d=sym(r.dh(i,2),'r');
 if r.tipo(i)=='R', th=th+r.sentido(i)*q(i); else, d=d+r.sentido(i)*q(i); end
 T=T*transformacao_dh(th,d,sym(r.dh(i,3),'r'),angulo_exato(r.dh(i,4)));
 if isfield(r,'pos_transformacoes'),T=T*sym(r.pos_transformacoes(:,:,i),'r');end
 R=T(1:3,1:3);
 % Velocidade angular a partir de Rdot*R.' (todos no referencial fixo).
 dR=sym(zeros(3));
 for j=1:n, dR=dR+diff(R,q(j))*dq(j); end
 W=simplify(dR*R.'); omega=[W(3,2);W(1,3);W(2,1)];
 corpos(i)=struct('m',sym(r.massas(i),'r'), ...
  'r',simplify(T(1:3,4)+R*sym(r.cm(:,i),'r')), ...
  'omega',omega,'I',simplify(R*sym(r.inercias(:,:,i),'r')*R.')); %#ok<AGROW>
end
modelo=struct('q',q,'dq',dq,'ddq',ddq,'corpos',corpos, ...
 'gravidade',sym(r.gravidade,'r'),'Pextra',sym(0), ...
 'Rayleigh',dq.'*sym(r.B,'r')*dq/2);
s=resolver_dinamica(modelo);
end
function a=angulo_exato(x)
k=round(x/(pi/2));
if abs(x-k*pi/2)<1e-14
 a=sym(k)*sym(pi)/2;
else
 a=sym(x,'r');
end
end
