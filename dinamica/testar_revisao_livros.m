function testar_revisao_livros()
% Auditoria adicional contra os PDFs de Niku: caps. 1, 3 e 4.
% Motor DH contra as equacoes impressas dos exemplos 4.1 a 4.5.
% Molas de 4.1/4.2: somadas explicitamente; o motor DH e rigido sem molas.
rng(93);
for numero=1:5
 for amostra=1:10
  m1=0.3+3*rand(); m2=0.2+2*rand(); l1=.2+rand(); l2=.15+rand();
  g=9.81; k=12;
  q=.2+rand(2,1); v=randn(2,1); a=randn(2,1); mola=zeros(2,1);
  switch numero
   case 1
    r=montar('P',[0 0 0 0],m1,zeros(3,1),zeros(3), ...
      [0 0 1;0 1 0;-1 0 0],g);
    q=q(1); v=v(1); a=a(1); M=m1; h=0; G=k*q; mola=G;
   case 2
    r=montar('PR',[0 0 0 pi/2;0 0 l1 0],[m1;m2],zeros(3,2),zeros(3,3,2), ...
      [0 0 1;-1 0 0;0 -1 0],g);
    M=[m1+m2,m2*l1*cos(q(2));m2*l1*cos(q(2)),m2*l1^2];
    h=[-m2*l1*sin(q(2))*v(2)^2;0];
    G=[k*q(1);m2*g*l1*sin(q(2))]; mola=[k*q(1);0];
   case {3,4}
    I=zeros(3,3,2); cm=zeros(3,2); offset=0;
    if numero==3
     offset=-pi/2; B=m2*l1*l2; D=m2*l2^2;
     A=(m1+m2)*l1^2+m2*l2^2;
     G=[(m1+m2)*g*l1*sin(q(1))+m2*g*l2*sin(sum(q));m2*g*l2*sin(sum(q))];
    else
     cm(1,:)=-[l1 l2]/2;
     I(:,:,1)=diag([0 m1*l1^2/12 m1*l1^2/12]);
     I(:,:,2)=diag([0 m2*l2^2/12 m2*l2^2/12]);
     B=m2*l1*l2/2; D=m2*l2^2/3;
     A=m1*l1^2/3+m2*l1^2+D;
     G=[(m1/2+m2)*g*l1*cos(q(1))+m2*g*l2*cos(sum(q))/2;m2*g*l2*cos(sum(q))/2];
    end
    r=montar('RR',[offset 0 l1 0;0 0 l2 0],[m1;m2],cm,I,eye(3),g);
    M=[A+2*B*cos(q(2)),D+B*cos(q(2));D+B*cos(q(2)),D];
    h=[-B*sin(q(2))*(2*v(1)*v(2)+v(2)^2);B*sin(q(2))*v(1)^2];
   case 5
    I=zeros(3,3,2);
    I(:,:,1)=diag([m1*l1^2/12 m1*l1^2/12 0]);
    I(:,:,2)=diag([m2*l2^2/12 m2*l2^2/12 0]);
    cm=zeros(3,2); cm(3,1)=l1/2;
    r=montar('RP',[pi/2 0 0 pi/2;0 0 0 0],[m1;m2],cm,I,eye(3),g);
    M=diag([m1*l1^2/3+m2*l2^2/12+m2*q(2)^2,m2]);
    h=[2*m2*q(2)*v(1)*v(2);-m2*q(2)*v(1)^2];
    G=[(m1*g*l1/2+m2*g*q(2))*cos(q(1));m2*g*sin(q(1))];
  end
  s=dinamica_manipulador(r,q,v,a);
  perto(s.M,M,'M do exemplo'); perto(s.h,h,'h do exemplo');
  perto(s.G+mola,G,'G do exemplo (com mola explicita)');
  perto(s.tau+mola,M*a+h+G,'Esforcos completos do exemplo');
 end
 fprintf('Livro 4.%d: DH versus equacoes impressas, 10 conjuntos de valores: OK\n',numero);
end
% Cap. 4, introducao: gravidade nula nao elimina a inercia.
nomes={'scara','esferico','cilindrico','antropomorfico','cartesiano'};
for j=1:numel(nomes)
 p=parametros_manipulador(nomes{j}); p.gravidade=zeros(3,1);
 r=criar_manipulador(nomes{j},p); q=[.2;0;.1]; z=zeros(3,1);
 s=dinamica_manipulador(r,q,z,z); perto(s.tau,z,'Equilibrio sem gravidade');
 assert(min(eig(s.M))>0,'M deve conservar inercia sem gravidade.');
 a=[.3;-.1;.2]; s=dinamica_manipulador(r,q,z,a);
 perto(s.tau,newton_euler_dh(r,q,z,a),'Aceleracao sem gravidade');
end
r=criar_manipulador('cartesiano'); z=zeros(3,1);
s=dinamica_manipulador(r,z,z,z);
perto(dinamica_direta(s.M,s.h,s.G,s.D,z,z),[0;0;-9.81],'Queda livre cartesiana');
fprintf('Inercia com gravidade nula e queda livre cartesiana: OK\n');
% Cap. 1, p. 10: PRP explicito; padrao RPP preservado sem confundir coordenadas.
for j=1:20
 p=parametros_manipulador('cilindrico'); p.ordem='RPP';
 p.massas=.2+rand(3,1); p.cm=.05*randn(3,3);
 r=criar_manipulador('cilindrico',p); assert(strcmp(r.tipo,'RPP'));
 q=rand(3,1); v=randn(3,1); a=randn(3,1); s=dinamica_manipulador(r,q,v,a);
 perto(s.tau,newton_euler_dh(r,q,v,a),'Variante cilindrica RPP');
 perto(s.cinematica.Tf(1:3,4),[(p.r0+q(3))*cos(q(1));(p.r0+q(3))*sin(q(1));p.h+q(2)],'Posicao RPP');
end
r=criar_manipulador('cilindrico'); assert(strcmp(r.tipo,'RPP'));
p=parametros_manipulador('cilindrico'); p.ordem='PRP';
r=criar_manipulador('cilindrico',p); assert(strcmp(r.tipo,'PRP'));
fprintf('Cilindrico RPP padrao e PRP explicito do cap. 1 (20 estados adicionais): OK\n');
% Cap. 4, exemplo 4.10, pp. 140-141: transformar ponto e momento.
R=[0 1 0;0 0 1;1 0 0]; p=[3;5;8]; f=[0;10;0]; m=[0;0;20];
fB=R.'*f; mB=R.'*(m-cross(p,f));
perto(fB,[0;0;10],'Forca equivalente do exemplo 4.10');
perto(mB,[-10;80;0],'Momento equivalente do exemplo 4.10');
r=criar_manipulador('antropomorfico'); q=[.3;.4;-.2];
c=cinematica_dh(r,q); B=eye(4); B(1:3,1:3)=R; B(1:3,4)=p;
r.base=B/c.T(:,:,3); % faz o ultimo referencial coincidir com B neste estado
c=cinematica_dh(r,q);
c1=struct('elo',3,'ponto',R.'*(-p),'forca',f,'momento',m);
c2=struct('elo',3,'ponto',zeros(3,1),'forca',R*fB,'momento',R*mB);
perto(cargas_dh(r,q,c1,c),cargas_dh(r,q,c2,c),'Wrenches equivalentes via cargas_dh');
perto(cargas_dh(r,q,[c1 c2],c),2*cargas_dh(r,q,c1,c),'Superposicao de cargas');
fprintf('Livro 4.10: forca/momento equivalentes, ponto e superposicao: OK\n');
% Cap. 4, p. 137: sinais finais de 4.8 contradizem D122 e D112 impressos.
% A referencia correta de T1 vem de 4.11 (p. 126) e dos D da propria p. 137.
B=1; t2=.7; v1=.4; v2=.3;
h_correto=-B*sin(t2)*(2*v1*v2+v2^2);
h_impresso=+B*sin(t2)*(2*v1*v2+v2^2);
assert(abs(h_correto-h_impresso)>1e-3,'Teste deve evidenciar sinais opostos.');
fprintf('Inconsistencia impressa do exemplo 4.8 documentada; referencia 4.11 preservada.\n');
fprintf('REVISAO_NUMERICA_DOS_LIVROS_APROVADA\n');
end
function r=montar(tipo,dh,m,cm,I,R,g)
n=numel(tipo); T=eye(4); T(1:3,1:3)=R;
r=struct('nome','cap4','tipo',tipo,'dh',dh,'sentido',ones(n,1), ...
 'massas',m(:),'cm',cm,'inercias',I,'gravidade',[0;-g;0], ...
 'base',T,'ferramenta',eye(4),'B',zeros(n));
end
function perto(a,b,nome)
erro=norm(a-b,'fro'); escala=max([1,norm(a,'fro'),norm(b,'fro')]);
assert(erro<1e-10*escala,sprintf('%s: erro relativo %g',nome,erro/escala));
end
