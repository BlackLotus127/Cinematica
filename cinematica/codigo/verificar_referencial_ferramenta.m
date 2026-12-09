function verificar_referencial_ferramenta
% PAPEL DESTE ARQUIVO: Verificacao de desenvolvimento: Ortonormalidade, normal/tangente, mudanca
% de base e orientacoes inviaveis.
% SE O PROFESSOR PERGUNTAR: Testes verificam casos especificos; passar neles nao certifica todas
% as trajetorias nem colisao.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% Verifica geometria, equivariancia e erros, sem interface.
t=[1;2;0];n=[0;0;1];R=referencial_ferramenta(t,n);
assert(norm(R.'*R-eye(3),'fro')<1e-12 && abs(det(R)-1)<1e-12);
assert(norm(R(:,1)+n)<1e-12);
assert(norm(R(:,3)-t/norm(t))<1e-12);
a=.37;Q=[cos(a) 0 sin(a);0 1 0;-sin(a) 0 cos(a)];
assert(norm(referencial_ferramenta(Q*t,Q*n)-Q*R,'fro')<1e-12);
assert(norm(referencial_ferramenta(zeros(3,1),n,R)-R,'fro')<1e-12);
for k=1:201
    u=2*pi*(k-1)/200;
    nk=[cos(u);sin(u);.5];tk=[-sin(u);cos(u);0];
    A=referencial_ferramenta(tk,nk);
    assert(norm(A(:,1)+nk/norm(nk))<1e-12 && abs(det(A)-1)<1e-12);
end
falhou=false;
try,referencial_ferramenta([0;0;0],n);catch ME,falhou=strcmp(ME.identifier,'robotica:TangenteIndefinida');end
assert(falhou,'Uma tangente indefinida nao pode gerar uma pose arbitraria.');
% Integracao: cilindrico segue reta vertical com ferramenta normal ao plano.
c=struct('tipo','Cilindrico RPP','l',[.3;0;0],...
    'qInicial',[0;.1;.3],'qmin',[-pi;-.5;.001],'qmax',[pi;.8;1],...
    'eTCP',zeros(3,1),'lPulso',.04,'lEfetuador',.06,...
    'plano',struct('origem',[.4;0;.4],'normal',[-1;0;0],'x',[0;0;1]),...
    'mundo',struct('origemBase',zeros(3,1),'eulerBaseZYX',zeros(3,1),...
    'min',[-2;-2;-2],'max',[2;2;2]),...
    'piF',zeros(3,1),'pfF',[.05;0;0],'cF',zeros(3,1),...
    'caminho','reta','perfil','quinta','tempo',5,'intervalos',100,...
    'orientacaoFerramenta','superficie');
o=planejar_manipuladores_6gl(c);
assert(isempty(o.indices_invalidos));
assert(max(o.erro_posicao)<1e-6 && max(o.erro_orientacao_rad)<1e-6);
assert(max(abs(diff(o.q(1,:))))<1e-6,'A base nao deve girar nesta reta vertical.');
% A mesma tarefa inclinada nao pode inventar inclinacao no pulso axial PPP.
c.tipo='Cartesiano PPP';c.qInicial=zeros(3,1);c.qmin=-ones(3,1);c.qmax=ones(3,1);
c.plano.normal=[-1;0;-1];c.plano.x=[0;1;0];
o=planejar_manipuladores_6gl(c);
assert(~isempty(o.indices_invalidos),'PPP axial aceitou orientacao espacial impossivel.');
fprintf('[OK] Referencial axial X: normal, tangente, rotacao de base e degeneracao.\n');
end
