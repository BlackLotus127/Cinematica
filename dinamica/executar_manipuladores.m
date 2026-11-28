% Cinco familias, todas com 3 GDL. Nao requer toolboxes.
clear; clc;
nomes={'scara','esferico','cilindrico','antropomorfico','cartesiano'};
for k=1:numel(nomes)
 p=parametros_manipulador(nomes{k}); % TROQUE pelos dados fisicos do seu robo
 r=criar_manipulador(nomes{k},p);
 q=[0.3;0.4;0.15]; dq=[0.2;-0.1;0.05]; ddq=[0.1;0.2;-0.1];
 s=dinamica_manipulador(r,q,dq,ddq);
 fprintf('\n%s — juntas %s\n',r.nome,r.tipo);
 disp('M:'); disp(s.M); disp('h:'); disp(s.h); disp('G:'); disp(s.G);
 disp('Esforcos: R em N*m; P em N, na ordem das juntas:'); disp(s.tau);
end
