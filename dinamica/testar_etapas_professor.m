function testar_etapas_professor()
% Confere as tres etapas do caderno, incluindo cargas com formulas analiticas.
% Etapa 1: livro; etapa 2: Rayleigh; etapa 3: forca/momento em um ponto.
% Requer Symbolic Math Toolbox ou Octave Symbolic.
b1 = sym('b1','real');
b2 = sym('b2','real');
Fx = sym('Fx','real');
Fy = sym('Fy','real');
Fz = sym('Fz','real');
Mx = sym('Mx','real');
My = sym('My','real');
Mz = sym('Mz','real');
l = sym('l','real');
l1 = sym('l1','real');
l2 = sym('l2','real');
for numero=1:5
 s=modelo_cap4(numero); q=s.q; v=s.dq; n=numel(q);
 B=diag([b1 b2]); B=B(1:n,1:n); R=v.'*B*v/2;
 carga=struct('ponto',s.ponto_carga,'Jangular',s.Jangular, ...
  'F',[Fx;Fy;Fz],'momento',[Mx;My;Mz]);
 switch numero
  case 1
   Qesperado=Fx;
  case 2
   Qesperado=[Fx;l*cos(q(2))*Fx+l*sin(q(2))*Fy+Mz];
  case 3
   Qesperado=sym(zeros(2,1));
   Qesperado(1)=(l1*cos(q(1))+l2*cos(sum(q)))*Fx + ...
       (l1*sin(q(1))+l2*sin(sum(q)))*Fy+Mz;
   Qesperado(2)=l2*cos(sum(q))*Fx+l2*sin(sum(q))*Fy+Mz;
  case 4
   Qesperado=sym(zeros(2,1));
   Qesperado(1)=(-l1*sin(q(1))-l2*sin(sum(q)))*Fx + ...
       (l1*cos(q(1))+l2*cos(sum(q)))*Fy+Mz;
   Qesperado(2)=-l2*sin(sum(q))*Fx+l2*cos(sum(q))*Fy+Mz;
  case 5
   rt=q(2)+l2/2;
   Qesperado=[rt*(-sin(q(1))*Fx+cos(q(1))*Fy)+Mz; ...
       cos(q(1))*Fx+sin(q(1))*Fy];
 end
 etapa1=complementar_dinamica(s);
 etapa2=complementar_dinamica(s,R);
 etapa3=complementar_dinamica(s,R,carga);
 verifica_zero(etapa3.Qext-Qesperado,'Carga nao coincide com formula analitica.');
 verifica_zero(etapa2.D-B*v,'Dissipacao nao coincide com Rayleigh.');
 verifica_zero(v.'*etapa2.D-v.'*B*v,'Potencia dissipada incorreta.');
 livro=resposta_livro(numero,s);
 conjuntos={etapa1,etapa2,etapa3}; esperados={livro,livro+B*v,livro+B*v-Qesperado};
 for passo=1:3
  tau=conjuntos{passo}.tau;
  if numero>=4, tau=subs(tau,s.inercias,s.barras); end
  verifica_zero(tau-esperados{passo},'Esforco da etapa diverge da referencia.');
 end
 % Zerar b e cargas deve recuperar exatamente o exemplo original.
 sem_adicionais=subs(etapa3.tau,[b1 b2 Fx Fy Fz Mx My Mz],zeros(1,8));
 verifica_zero(sem_adicionais-s.Q,'Limite sem atrito/cargas nao recupera original.');
 fprintf('Exemplo 4.%d: gabarito, atrito e carga analitica (3 etapas): OK\n',numero);
end
fprintf('TODAS_AS_15_ETAPAS_DO_PROFESSOR_APROVADAS\n');
end
