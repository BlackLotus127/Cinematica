function resultados = conferir_rrr()
% CONFERIR_RRR Referencia reproduzivel para o antropomorfico padrao de 3 GL.
% Nao altera arquivos, configuracoes da interface ou propriedades globais.
p=parametros_manipulador('antropomorfico',3);
r=criar_manipulador('antropomorfico',p);z=zeros(3,1);
estatico=dinamica_manipulador(r,z,z,z);
acelerado=dinamica_manipulador(r,z,z,ones(3,1));
Mref=[.3235 0 0;0 .3158 .0708;0 .0708 .0228];
Gref=[0;7.2594;1.1772];Tref=[.3235;7.6460;1.2708];
assert(norm(estatico.M-Mref,inf)<1e-10,'M diverge da referencia RRR.');
assert(norm(estatico.tau-Gref,inf)<1e-10,'Equilibrio RRR diverge da referencia.');
assert(norm(acelerado.tau-Tref,inf)<1e-10,'Aceleracao RRR diverge da referencia.');
assert(norm(acelerado.h,inf)<1e-10,'Termos de velocidade devem zerar.');
assert(norm(dinamica_direta(acelerado.M,acelerado.h,acelerado.G, ...
 acelerado.D,acelerado.tau,acelerado.Qext,acelerado.Qdis)-ones(3,1),inf)<1e-10);
% Forca vertical de -2 N na ponta: bracos horizontais de .7 e .3 m.
carga=struct('elo',3,'ponto',zeros(3,1),'forca',[0;0;-2],'momento',zeros(3,1));
carregado=dinamica_manipulador(r,z,z,z,carga);
assert(norm(carregado.tau-[0;8.6594;1.7772],inf)<1e-10,'Carga na ponta diverge dos bracos de alavanca.');
fprintf('RRR padrao: L1=.4, L2=.3, h=.2; massas=[2;1.5;.8]; g=[0;0;-9.81].\n');
fprintf('Manter CM e tensores padrao. Todas as juntas em q=0 e dq=0.\n');
fprintf('M de referencia:\n');disp(Mref);
fprintf('Torques estaticos [N*m]:\n');disp(estatico.tau);
fprintf('Com ddq=[1;1;1], torques [N*m]:\n');disp(acelerado.tau);
fprintf('Estatico, forca [0;0;-2] N na ponta, torques [N*m]:\n');disp(carregado.tau);
fprintf('RRR_REFERENCIA_APROVADA\n');
resultados=struct('parametros',p,'estatico',estatico,'acelerado',acelerado,'carregado',carregado);
end
