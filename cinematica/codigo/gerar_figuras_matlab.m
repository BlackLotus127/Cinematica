function gerar_figuras_matlab(pasta,arq_resultados)
% GERAR_FIGURAS_MATLAB - repete no MATLAB os casos das figuras do relatorio.
%   gerar_figuras_matlab                 simula e salva as figuras
%   gerar_figuras_matlab(pasta)          salva as figuras em outra pasta
%   gerar_figuras_matlab(pasta,arq.mat)  so redesenha a partir de um .mat
% Os valores dos casos sao fixos e iguais aos do relatorio. As contas vem
% das funcoes do simulador (planejar_manipuladores_6gl, funcoes_stewart,
% fk_cadeia_aberta, referencias_bancada); aqui so ha configuracao e desenho.
% Cada figura recebe o nome da figura do relatorio com o sufixo -matlab.

aqui=fileparts(mfilename('fullpath'));addpath(aqui);
if nargin<1 || isempty(pasta)
    pasta=fullfile(aqui,'..','..','relatorio','Figuras');
end
if ~exist(pasta,'dir'),mkdir(pasta);end
if nargin>=2 && ~isempty(arq_resultados)
    dados=load(arq_resultados);r=dados.r;
    fprintf('Redesenhando a partir de %s\n',arq_resultados);
else
    r=simularCasos();
    arqMat=fullfile(tempdir,'resultados_figuras_matlab.mat');
    save(arqMat,'r');fprintf('Resultados salvos em %s\n',arqMat);
end
figuraArco(r,pasta);
figuraJuntas(r.bracos{5},{'q_1','q_2','q_3','q_4','q_5','q_6'},fullfile(pasta,'juntas_antropomorfico-matlab.png'));
figuraJuntas(r.bracos{4},{'q_1','q_2','q_3 (m)','q_4'},fullfile(pasta,'juntas_scara-matlab.png'));
figuraStewart(r,pasta);
figuraErros(r,pasta);
imprimirTabela(r);
end

%% ------------------------------------------------------------ simulacao
function r=simularCasos()
% Arco no plano horizontal z=0,10 m nos cinco bracos (Secao 4.3).
r.tipos={'Cartesiano PPP','Cilindrico RPP','Esferico RRP','SCARA RRP','Antropomorfico RRR'};
r.rotulos={'Cartesiano PPP (orientação manual)','Cilíndrico RPP','Esférico RRP','SCARA RRP','Antropomórfico RRR'};
r.bracos=cell(1,5);
for i=1:5
    fprintf('Arco: %s...\n',r.tipos{i});
    c=configuracaoBase(r.tipos{i});
    c.plano=struct('origem',[0;0;.10],'normal',[0;0;1],'x',[1;0;0]);
    c.piF=[.35;-.05;0];c.pfF=[.15;.20;0];c.cF=[.15;-.05;0];
    c.caminho='arco';c.orientacaoFerramenta='superficie';
    switch r.tipos{i}
        case 'Cartesiano PPP'
            c.orientacaoFerramenta='manual';c.eulerInicial=[0;0;0];c.eulerFinal=[0;0;1.57];
        case 'SCARA RRP'
            c.qPulsoMin=-2*pi;c.qPulsoMax=2*pi;
        otherwise
            c.qPulsoMin=[-pi;-pi;-2*pi];c.qPulsoMax=[pi;pi;2*pi];
    end
    r.bracos{i}=resumirBraco(planejar_manipuladores_6gl(c));
end

% Ensaios do plano inclinado, elipsoide e superficie livre (Secao 4.1).
ang=.12;
[B,P]=funcoes_stewart('geometria',.40,.32,pi/9,pi/12);
par=struct('B',B,'P',P,'L0',zeros(6,1));
d=par;d.OF=[0;0;.416];d.R0F=[[cos(ang);0;-sin(ang)] [0;1;0] [sin(ang);0;cos(ang)]];
d.PiF=[0;0;0];d.PfF=[.035;0;0];d.CF=[0;0;0];d.pontosF=[];d.orientacaoFerramenta='superficie';
c=configuracaoBase('Antropomorfico RRR');c.intervalos=40;c.orientacaoFerramenta='superficie';
c.plano.origem=[.38;0;.29];c.plano.normal=[sin(ang);0;cos(ang)];c.plano.x=[cos(ang);0;-sin(ang)];
c.piF=[0;0;0];c.pfF=[.035;0;0];c.cF=[0;0;0];c.pontosF=[];
r.ensaios={'reta','superficie_elipsoide','superficie_livre'};
r.rotEnsaios={'Plano inclinado','Elipsoide','Superfície livre'};
for i=1:3
    fprintf('Ensaio: %s...\n',r.ensaios{i});
    c.caminho=r.ensaios{i};d.caminho=r.ensaios{i};
    c.superficie=struct('centro',[0;0;0],'raios',[.05;.04;.03],'uvInicial',[0;.1],'uvFinal',[0;.2]);
    if i==3
        c.superficie.expressoes={'u','v','u^2+v^2'};c.superficie.dominio=[-.1 .1;-.1 .1];
        c.superficie.uvInicial=[0;0];c.superficie.uvFinal=[.035;0];
    end
    d.superficie=c.superficie;o=planejar_manipuladores_6gl(c);
    eS=zeros(1,numel(o.s));semente=[d.OF;0;0;0];
    for k=1:numel(o.s)
        Xk=funcoes_stewart('pose_caminho',o.s(k),d);q=funcoes_stewart('inversa',Xk,par);
        [re,~]=funcoes_stewart('resolver_pose',q,semente,par);
        eS(k)=norm(re(1:3)-Xk(1:3));semente=re;
    end
    r.erros(i)=struct('s',o.s,'rrr',o.erro_posicao,'rrrR',o.erro_orientacao_rad,'stewart',eS,...
        'invalidas',numel(o.indices_invalidos));
end

% Stewart no plano inclinado, reta de 0,035 m (Figura 3).
d.caminho='reta';d.superficie=struct('centro',[0;0;0],'raios',[.05;.04;.03],'uvInicial',[0;.1],'uvFinal',[0;.2]);
s=linspace(0,1,41);Q=zeros(6,41);X=zeros(6,41);
for k=1:41
    X(:,k)=funcoes_stewart('pose_caminho',s(k),d);Q(:,k)=funcoes_stewart('inversa',X(:,k),par);
end
r.stewart=struct('B',B,'P',P,'s',s,'Q',Q,'X',X,...
    'R1',funcoes_stewart('rotacao',X(4,1),X(5,1),X(6,1)));
end

function c=configuracaoBase(tipo)
% Mesmos valores das figuras do relatorio. O antropomorfico usa os elos
% [0,30 0,45 0,35] m; os demais usam referencias_bancada.
c=struct('tipo',tipo,'plano',struct('origem',[0;0;.30],'normal',[0;1;0],'x',[1;0;0]),...
    'mundo',struct('origemBase',[0;0;0],'eulerBaseZYX',[0;0;0],'min',[-1;-1;-.6],'max',[1;1;1.4]),...
    'piF',[.35;-.05;0],'pfF',[.15;.20;0],'cF',[.15;-.05;0],'pontosF',[],...
    'caminho','reta','perfil','quinta','tempo',5,'intervalos',100,'eTCP',[0;0;0],...
    'lPulso',.06,'lEfetuador',.08,'eulerInicial',[0;0;0],'eulerFinal',[0;0;0],...
    'limiarSingular',1e-5,'e1',[0;0;0],'e2',[0;0;0],'e3',[0;0;0]);
if strcmp(tipo,'Antropomorfico RRR')
    c.l=[.30;.45;.35];c.qInicial=[0;-1.012647;2.258702];
    c.qmin=-pi*ones(3,1);c.qmax=pi*ones(3,1);
    c.qPulso0=zeros(3,1);c.qPulsoMin=-pi*ones(3,1);c.qPulsoMax=pi*ones(3,1);
else
    ref=referencias_bancada(tipo);
    c.l=ref.l;c.qInicial=ref.qInicial;c.qmin=ref.qmin;c.qmax=ref.qmax;
    c.lPulso=ref.lPulso;c.lEfetuador=ref.lEfetuador;
    if any(strcmp(tipo,{'Cartesiano PPP','SCARA RRP'}))
        c.qPulso0=0;c.qPulsoMin=-pi;c.qPulsoMax=pi;
    else
        c.qPulso0=zeros(3,1);c.qPulsoMin=-pi*ones(3,1);c.qPulsoMax=pi*ones(3,1);
    end
end
end

function b=resumirBraco(o)
% Guarda o necessario para desenhar, inclusive as transformacoes da direta.
N=numel(o.t);T01=zeros(4,4,N);T12=T01;T03=T01;
for k=1:N
    [~,~,A1,A2,A3]=fk_cadeia_aberta(o.cfg.tipo,o.q(1:3,k),o.cfg.l,zeros(3,1),o.cfg);
    T01(:,:,k)=A1;T12(:,:,k)=A2;T03(:,:,k)=A1*A2*A3;
end
b=struct('tipo',o.cfg.tipo,'l',o.cfg.l,'qmin',o.cfg.qmin,'qmax',o.cfg.qmax,'t',o.t,...
    'q',o.q,'dq',o.dq,'ddq',o.ddq,'TW0',o.TW0,'T01',T01,'T12',T12,'T03',T03,...
    'Pontos',o.Pontos,'P_desejada_W',o.P_desejada_W,'P_TCP_W',o.P_TCP_W,'R_TCP',o.R_TCP,...
    'erro_posicao',o.erro_posicao,'erro_orientacao_rad',o.erro_orientacao_rad,...
    'invalidas',numel(o.indices_invalidos));
end

%% ------------------------------------------------------------- figuras
function f=novaFigura(largura,altura)
f=figure('Visible','off','Color','w','Units','pixels','Position',[50 50 largura altura]);
try, theme(f,'light'); catch, end   % MATLAB Online em modo escuro
end

function salvarFigura(f,arq)
try, exportgraphics(f,arq,'Resolution',150); catch, print(f,arq,'-dpng','-r150'); end
d=dir(arq);
if isempty(d) || d.bytes==0, print(f,arq,'-dpng','-r150'); d=dir(arq); end
close(f);fprintf('figura %s (%.0f kB)\n',arq,d.bytes/1024);
end

function figuraArco(r,pasta)
f=novaFigura(1000,680);
for i=1:5
    b=r.bracos{i};RW0=b.TW0(1:3,1:3);oW=b.TW0(1:3,4);N=numel(b.t);
    curso=[b.qmin(1:3) b.qmax(1:3)];
    ax=subplot(2,3,i);hold(ax,'on');grid(ax,'on');set(ax,'FontSize',8);
    idx=round(linspace(1,N,3));tons=[.78 .55 .2];
    for m=1:3
        k=idx(m);T1=b.TW0*b.T01(:,:,k);T2=T1*b.T12(:,:,k);T3=b.TW0*b.T03(:,:,k);
        c=PaineisRobotica.geometria_braco(b.tipo,b.l,b.TW0,T1,T2,T3,curso);
        cor=tons(m)*[1 1 1];
        if m==3,plot3(ax,c.guias(1,:),c.guias(2,:),c.guias(3,:),'-','Color',[.65 .72 .8],'LineWidth',3);end
        plot3(ax,c.suporte(1,:),c.suporte(2,:),c.suporte(3,:),'-','Color',cor,'LineWidth',4);
        plot3(ax,c.braco(1,:),c.braco(2,:),c.braco(3,:),'-','Color',cor,'LineWidth',3);
        plot3(ax,c.distal(1,:),c.distal(2,:),c.distal(3,:),'-','Color',cor,'LineWidth',2.2);
        pw=[T3(1:3,4) RW0*b.Pontos(:,4:end,k)+oW];
        corPulso=cor;if m==3,corPulso=[.95 .55 .1];end
        plot3(ax,pw(1,:),pw(2,:),pw(3,:),'-','Color',corPulso,'LineWidth',1.8);
        plot3(ax,c.juntas(1,:),c.juntas(2,:),c.juntas(3,:),'o','Color',cor,'MarkerFaceColor',cor,'MarkerSize',3);
    end
    Pd=b.P_desejada_W;Pr=b.P_TCP_W;
    plot3(ax,Pd(1,:),Pd(2,:),Pd(3,:),'-','Color',[.93 .69 .13],'LineWidth',3.5);
    plot3(ax,Pr(1,:),Pr(2,:),Pr(3,:),':','Color',[0 .5 0],'LineWidth',1.5);
    esc=.05;
    for k=round(linspace(1,N,7))
        pt=Pr(:,k);R=RW0*b.R_TCP(:,:,k);
        plot3(ax,pt(1)+[0 esc*R(1,1)],pt(2)+[0 esc*R(2,1)],pt(3)+[0 esc*R(3,1)],'r-','LineWidth',1.6);
        plot3(ax,pt(1)+[0 esc*R(1,3)],pt(2)+[0 esc*R(2,3)],pt(3)+[0 esc*R(3,3)],'b-','LineWidth',1.6);
    end
    axis(ax,'equal');view(ax,-35,28);xlabel(ax,'x (m)');ylabel(ax,'y (m)');zlabel(ax,'z (m)');
    title(ax,r.rotulos{i},'FontSize',10);
    set(ax,'XTick',-1:.2:1,'YTick',-1:.2:1,'ZTick',-1:.2:1);
end
ax=subplot(2,3,6);axis(ax,'off');hold(ax,'on');h=[];
h(end+1)=plot(ax,nan,nan,'-','Color',[.93 .69 .13],'LineWidth',3.5);
h(end+1)=plot(ax,nan,nan,':','Color',[0 .5 0],'LineWidth',1.5);
h(end+1)=plot(ax,nan,nan,'-','Color',[.95 .55 .1],'LineWidth',1.8);
h(end+1)=plot(ax,nan,nan,'-','Color',[.2 .2 .2],'LineWidth',3);
h(end+1)=plot(ax,nan,nan,'r-','LineWidth',1.6);
h(end+1)=plot(ax,nan,nan,'b-','LineWidth',1.6);
legend(ax,h,{'percurso pedido','TCP obtido pela direta','pulso e ferramenta (pose final)',...
    'braço no início, meio e fim (claro → escuro)','eixo x da ferramenta','eixo z da ferramenta'},...
    'Location','west','Box','off');
salvarFigura(f,fullfile(pasta,'arco_cinco_bracos-matlab.png'));
end

function figuraJuntas(b,nomes,arq)
cores=coresPadrao();f=novaFigura(950,300);
dados={b.q,b.dq,b.ddq};tt={'Posição','Velocidade','Aceleração'};
un={'rad ou m','rad/s ou m/s','rad/s^2 ou m/s^2'};
for j=1:3
    ax=subplot(1,3,j);hold(ax,'on');grid(ax,'on');
    for k=1:size(b.q,1),plot(ax,b.t,dados{j}(k,:),'Color',cores(k,:),'LineWidth',1.4);end
    xlabel(ax,'t (s)');ylabel(ax,un{j});title(ax,tt{j});
    if j==1,legend(ax,nomes,'Location','southwest','Box','off');end
end
salvarFigura(f,arq);
end

function figuraStewart(r,pasta)
cores=coresPadrao();st=r.stewart;B=st.B;X=st.X;R=st.R1;A=X(1:3,1)+R*st.P;
f=novaFigura(950,380);
ax=subplot(1,2,1);hold(ax,'on');grid(ax,'on');
fill3(ax,B(1,[1:6 1]),B(2,[1:6 1]),B(3,[1:6 1]),[.8 .8 .8]);
fill3(ax,A(1,[1:6 1]),A(2,[1:6 1]),A(3,[1:6 1]),[.6 .75 .95]);
for i=1:6,plot3(ax,[B(1,i) A(1,i)],[B(2,i) A(2,i)],[B(3,i) A(3,i)],'-','Color',cores(i,:),'LineWidth',3);end
plot3(ax,X(1,:),X(2,:),X(3,:),'r-','LineWidth',2);
plot3(ax,X(1,1)+[0 .1*R(1,3)],X(2,1)+[0 .1*R(2,3)],X(3,1)+[0 .1*R(3,3)],'b-','LineWidth',2);
axis(ax,'equal');view(ax,-35,22);xlabel(ax,'x (m)');ylabel(ax,'y (m)');zlabel(ax,'z (m)');
title(ax,'Pose inicial e normal do plano (azul)');
ax=subplot(1,2,2);hold(ax,'on');grid(ax,'on');est={'-','--'};
for i=1:6,plot(ax,st.s,st.Q(i,:),est{2-mod(i,2)},'Color',cores(i,:),'LineWidth',2);end
xlabel(ax,'s (avanço normalizado)');ylabel(ax,'comprimento (m)');title(ax,'Comprimentos L_i ao longo da reta');
legend(ax,{'L_1','L_2','L_3','L_4','L_5','L_6'},'Location','eastoutside','Box','off');
salvarFigura(f,fullfile(pasta,'stewart_plano-matlab.png'));
end

function figuraErros(r,pasta)
cores=coresPadrao();f=novaFigura(950,370);
a1=subplot(1,2,1);a2=subplot(1,2,2);
for i=1:3
    e=r.erros(i);
    y=e.rrr;y(y<1e-18)=NaN;semilogy(a1,e.s,y,'-o','Color',cores(i,:),'MarkerSize',3);hold(a1,'on');
    y=e.stewart;y(y<1e-18)=NaN;semilogy(a2,e.s,y,'-o','Color',cores(i,:),'MarkerSize',3);hold(a2,'on');
end
grid(a1,'on');grid(a2,'on');ylim(a1,[1e-18 1e-14]);
xlabel(a1,'s');ylabel(a1,'e_p (m)');title(a1,'Antropomórfico: erro de posição');
xlabel(a2,'s');ylabel(a2,'e_p (m)');title(a2,'Stewart: erro de posição');
legend(a2,r.rotEnsaios,'Location','southeast','Box','off');
salvarFigura(f,fullfile(pasta,'erros_ensaios-matlab.png'));
end

function cores=coresPadrao()
cores=[0 .447 .741;.85 .325 .098;.929 .694 .125;.494 .184 .556;.466 .674 .188;.301 .745 .933];
end

%% -------------------------------------------------------------- tabela
function imprimirTabela(r)
fprintf('\n===== TABELA PARA O RELATORIO (MATLAB x relatorio) =====\n');
fprintf('Arco no plano horizontal (relatorio: 0 invalidas, e_p < 2e-16 m, e_R < 3e-13 rad)\n');
fprintf('%-20s %9s %12s %12s   %s\n','Braco','invalidas','e_p max (m)','e_R max (rad)','faixa do ultimo eixo do pulso (rad)');
for i=1:5
    b=r.bracos{i};
    fprintf('%-20s %9d %12.2e %12.2e   %.2f a %.2f\n',b.tipo,b.invalidas,max(b.erro_posicao),...
        max(b.erro_orientacao_rad),b.q(end,1),b.q(end,end));
end
fprintf('(relatorio: SCARA q4 de 3,23 a -1,18; antropomorfico q6 de -3,96 a 0,25)\n\n');
fprintf('Ensaios: maior erro de posicao (relatorio, Tabela 5)\n');
ref=[1.57e-16 9.20e-9;1.76e-16 7.40e-9;1.76e-16 2.12e-9];
fprintf('%-22s %14s %14s %14s %14s\n','Tarefa','RRR MATLAB','RRR relatorio','Stewart MATLAB','Stewart relat.');
for i=1:3
    e=r.erros(i);
    fprintf('%-22s %14.2e %14.2e %14.2e %14.2e\n',r.ensaios{i},max(e.rrr),ref(i,1),max(e.stewart),ref(i,2));
end
fprintf('\nStewart no plano inclinado: L de %.3f a %.3f m (relatorio: 0,412 a 0,485 m)\n',...
    min(r.stewart.Q(:)),max(r.stewart.Q(:)));
fprintf('=========================================================\n');
end
