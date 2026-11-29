function out=rrr6_simbolico_parametrico(modo,origem,progresso)
% RRR 6 GL totalmente parametrico, fatorado em um grafo aciclico exato.
% Nenhuma massa/CM/tensor/geometria numerica e substituida nas equacoes.
% h e quadratico em dq: seus coeficientes fornecem C, H1 e H2 sem expandir M.
if nargin<1,modo='canonico';end
if nargin<2,origem=struct;end
if nargin<3,progresso=[];end
assert(exist('sym','file')~=0||exist('sym','class')~=0,'Requer Symbolic Math Toolbox.');
assert(any(strcmp(modo,{'canonico','integrado'})),'Modo simbolico RRR invalido.');
n=6;q=vetor('q',n);dq=vetor('dq',n);ddq=vetor('ddq',n);
parametros=cell(512,3);np=0;
numeroCargas=0;elos=[];
if strcmp(modo,'integrado') && isfield(origem,'fisica') && isfield(origem.fisica,'cargasAdicionais')
 elos=[origem.fisica.cargasAdicionais.elo];numeroCargas=numel(elos);
 assert(all(elos==fix(elos))&&all(elos>=1&elos<=6),'Elo de carga simbolica invalido.');
end
capacidade=10000+200*numeroCargas;
aux=sym('arrr',[capacidade 1],'real');exprAux=sym(zeros(capacidade,1));
descr=cell(capacidade,1);unidades=descr;grupos=cell(256+numeroCargas,1);na=0;ng=0;
pares=zeros(21,2);pares(1:6,:)=[(1:6).' (1:6).'];ind=6;
for j=1:6,for k=j+1:6,ind=ind+1;pares(ind,:)=[j k];end,end
h=parametro('h','Altura fixa do ombro','m');
L1=parametro('L1','Primeiro braco','m');L2=parametro('L2','Segundo braco','m');
g=vetorParam('g_',3,'Gravidade no frame fixo','m/s^2');
if strcmp(modo,'canonico')
 Rbase=sym(eye(3));obase=sym(zeros(3,1));
 p=parametros_manipulador('antropomorfico',6);p.h=0;p.L=[0 0];
 robo=criar_manipulador('antropomorfico',p);
 dh=sym(robo.dh,'r');dh(1,2)=h;dh(2,3)=L1;dh(3,3)=L2;
 Rrel=cell(1,6);tlocal=Rrel;eixo=Rrel;
 for i=1:6
  alpha=sym(round(robo.dh(i,4)/(pi/2)))*sym(pi)/2;
  theta=sym(round(robo.dh(i,1)/(pi/2)))*sym(pi)/2+q(i);
  A=transformacao_dh(theta,dh(i,2),dh(i,3),alpha);
  Rrel{i}=sym(robo.pre_rotacoes(:,:,i))*A(1:3,1:3);
  tlocal{i}=[dh(i,3);dh(i,2)*sin(alpha);dh(i,2)*cos(alpha)];
  eixo{i}=[sym(0);sin(alpha);cos(alpha)];
 end
 pe=vetorParam('pe_',3,'Ponto da carga no corpo final DH','m');
 nota='Familia canonica DH do RRR com pulso XYX. Parametros numericos personalizados do painel nao sao substituidos.';
else
 assert(isfield(origem,'cfg')&&strcmp(origem.cfg.tipo,'Antropomorfico RRR'),'Origem deve descrever RRR.');
 seq=regexprep(upper(char(origem.cfg.sequenciaPulso)),'[^XYZ]','');
 assert(strcmp(seq,'XYX'),'RRR integrado requer pulso XYX.');
 beta=vetorParam('beta_',3,'Euler ZYX da base [roll pitch yaw]','rad');
 Rbase=fator(rz(beta(3))*ry(beta(2))*rx(beta(1)),'Rotacao da base em W','1');
 obase=vetorParam('O_',3,'Origem da base em W','m');
 offsets=cell(1,3);for i=1:3,offsets{i}=vetorParam(sprintf('e%d_',i),3,'Offset local do elo','m');end
 eixos='ZYYXYX';Rrel=cell(1,6);tlocal=Rrel;eixo=Rrel;
 for i=1:6
  switch eixos(i)
   case 'X',Rrel{i}=rx(q(i));eixo{i}=sym([1;0;0]);
   case 'Y',Rrel{i}=ry(q(i));eixo{i}=sym([0;1;0]);
   otherwise,Rrel{i}=rz(q(i));eixo{i}=sym([0;0;1]);
  end
  tlocal{i}=sym(zeros(3,1));
 end
 tlocal{1}=[0;0;h]+offsets{1};tlocal{2}=[L1;0;0]+offsets{2};tlocal{3}=[L2;0;0]+offsets{3};
 lp=parametro('lp','Centro do pulso ate flange','m');le=parametro('le','Flange ate ponta','m');
 et=vetorParam('et_',3,'Excentricidade local TCP','m');pe=[lp+le;0;0]+et;
 nota='Mesmo arranjo Rz-Ry-Ry + XYX da cinematica; offsets, base, ferramenta e propriedades livres. Numeros nao sao transplantados para as equacoes.';
end
R=Rbase;o=obase;W=sym(zeros(3,6));Jo=W;
Acoef=sym(zeros(3,21));Ocoef=Acoef;
M=sym(zeros(6));H=sym(zeros(6,21));G=sym(zeros(6,1));P=sym(0);
Rcorpos=cell(1,6);Jcorpos=Rcorpos;Wcorpos=Rcorpos;
for i=1:6
 informar(sprintf('RRR 6 GL: corpo %d/6, definicoes locais fatoradas...',i));
 Rt=fator(Rrel{i},sprintf('Rotacao relativa do corpo %d',i),'1');tl=tlocal{i};
 tp=fator(Rt*tl,sprintf('Translacao relativa %d',i),'m');
 o=fator(o+R*tp,sprintf('Origem global %d',i),'m');
 R=fator(R*Rt,sprintf('Orientacao global %d',i),'1');
 Wpre=fator(Rt.'*W,sprintf('Jac angular anterior no corpo %d',i),'1');
 S=sym(zeros(3,6));S(:,i)=eixo{i};
 Jo=fator(Rt.'*Jo-cruz(tl)*Wpre+[sym(zeros(3,i-1)) cross(eixo{i},tl) sym(zeros(3,6-i))],...
  sprintf('Jac da origem do corpo %d',i),'m');
 W=fator(Wpre+S,sprintf('Jac angular do corpo %d',i),'1');
 c=vetorParam(sprintf('c%d_',i),3,sprintf('CM local do corpo %d',i),'m');
 massa=parametro(sprintf('m_%d',i),sprintf('Massa do corpo %d',i),'kg');I=tensor(i);
 Jc=fator(Jo-cruz(c)*W,sprintf('Jac CM local %d',i),'m');
 Acoef=fator(Rt.'*Acoef+produtoQuadratico(Wpre,S),sprintf('Coeficientes alpha bias %d',i),'1');
 Ocoef=fator(Rt.'*Ocoef-cruz(tl)*Acoef+produtoQuadratico(W,-cruz(tl)*W),sprintf('Coeficientes aceleracao origem %d',i),'m');
 Ac=fator(Ocoef-cruz(c)*Acoef+produtoQuadratico(W,-cruz(c)*W),sprintf('Coeficientes aceleracao CM %d',i),'m');
 F=fator(massa*Ac,sprintf('Coeficientes forca inercial %d',i),'kg*m');
 N=fator(I*Acoef+produtoQuadratico(W,I*W),sprintf('Coeficientes momento inercial %d',i),'kg*m^2');
 H=H+fator(Jc.'*F+W.'*N,sprintf('Coeficientes bias generalizado %d',i),'kg*m^2');
 M=M+fator(massa*(Jc.'*Jc)+W.'*I*W,sprintf('Massa do corpo %d',i),'kg*m^2',true);
 G=G+fator(-Jc.'*(massa*(R.'*g)),sprintf('Gravidade corpo %d',i),'N*m');
 P=P+fator(-massa*g.'*(o+R*c),sprintf('Potencial corpo %d',i),'J');
 Rcorpos{i}=R;Jcorpos{i}=Jo;Wcorpos{i}=W;
end
M=fator(M,'Matriz M total','kg*m^2',true);H=fator(H,'Coeficientes quadraticos totais','kg*m^2');
G=fator(G,'Gravidade total','N*m');
C=sym(zeros(6));H1=sym(zeros(6,1));H2=H1;
for k=1:21
 j=pares(k,1);l=pares(k,2);
 if j==l
  H1=H1+H(:,k)*dq(j)^2;C(:,j)=C(:,j)+H(:,k)*dq(j);
 else
  H2=H2+H(:,k)*dq(j)*dq(l);
  C(:,j)=C(:,j)+H(:,k)*dq(l)/2;C(:,l)=C(:,l)+H(:,k)*dq(j)/2;
 end
end
if strcmp(modo,'canonico')
 b=vetorParam('b_',6,'Viscoso diagonal (nao negativo)','N*m*s/rad');B=diag(b);
else
 B=sym(zeros(6));
 for j=1:6,for k=j:6,vb=parametro(sprintf('B%d_%d',j,k),'Rayleigh: B simetrica PSD','N*m*s/rad');B(j,k)=vb;B(k,j)=vb;end,end
end
Qdis=vetorParam('Qdis_',6,'Esforco aplicado adicional, fora de Rayleigh','N*m');
Fext=vetorParam('Fext_',3,'Forca aplicada ao TCP no frame fixo','N');
Mext=vetorParam('Mext_',3,'Binario aplicado no frame fixo','N*m');
Jv=fator(R*(Jo-cruz(pe)*W),'Jac linear do ponto de carga','m');
Jw=fator(R*W,'Jac angular da carga','1');Qext=Jv.'*Fext+Jw.'*Mext;
for k=1:numeroCargas
 i=elos(k);ponto=vetorParam(sprintf('pc%d_',k),3,sprintf('Ponto local da carga %d, corpo %d',k,i),'m');
 forca=vetorParam(sprintf('Fc%d_',k),3,'Forca adicional em W','N');momento=vetorParam(sprintf('Mc%d_',k),3,'Binario adicional em W','N*m');
 Jp=fator(Rcorpos{i}*(Jcorpos{i}-cruz(ponto)*Wcorpos{i}),sprintf('Jac ponto carga %d',k),'m');
 Jang=fator(Rcorpos{i}*Wcorpos{i},sprintf('Jac angular carga %d',k),'1');
 Qext=Qext+Jp.'*forca+Jang.'*momento;
end
hBias=H1+H2;D=B*dq;Q=M*ddq+hBias+G;K=dq.'*M*dq/2;
s=struct('q',q,'dq',dq,'ddq',ddq,'M',M,'C',C,'h',hBias,'H1',H1,'H2',H2,'G',G,...
 'Q',Q,'tau',Q+D-Qext-Qdis,'D',D,'Qext',Qext,'Qdis',Qdis,'K',K,'P',P,...
 'L',K-P,'Rayleigh',dq.'*B*dq/2,'Jv',Jv,'Jw',Jw,'inercia',M*ddq,...
 'coeficientes_h',H,'pares_velocidades',pares);
out=struct('nome',['RRR 6 GL XYX parametrico — ' modo],'fonte','manipulador','tipo','RRRRRR','s',s,...
 'parametros',{parametros(1:np,:)},'referencia',sym([]),'nota',[nota ' M deriva das energias; bias por Newton-Euler local equivalente. Auxiliares dependem de q e parametros, nao sao variaveis fisicas independentes.'],...
 'aviso','Forma simbolica fatorada exata. Nao expandir tudo para avaliar ou consultar componentes.',...
 'representacao','rrr6_dag_v1','modoRRR',modo,'elosCargas',elos,...
 'auxiliares',struct('simbolos',aux(1:na),'expressoes',exprAux(1:na),'descricao',{descr(1:na)},...
 'unidade',{unidades(1:na)},'grupos',{grupos(1:ng)}));
informar(sprintf('RRR simbolico pronto: %d definicoes em %d blocos; parametros livres %d.',na,ng,np));
    function par_v=parametro(par_nome,par_descricao,par_unidade)
        par_v=sym(par_nome,'real');np=np+1;parametros(np,:)={par_nome,par_descricao,par_unidade};
    end
    function vec_v=vetorParam(vec_prefixo,vec_tam,vec_descricao,vec_unidade)
        vec_v=sym(zeros(vec_tam,1));for vec_z=1:vec_tam,vec_v(vec_z)=parametro(sprintf('%s%d',vec_prefixo,vec_z),vec_descricao,vec_unidade);end
    end
    function ten_I=tensor(ten_i)
        ten_sufixos={'xx','yy','zz','xy','xz','yz'};ten_v=sym(zeros(6,1));
        for ten_z=1:6,ten_v(ten_z)=parametro(sprintf('I%d_%s',ten_i,ten_sufixos{ten_z}),'Tensor no CM, eixos locais','kg*m^2');end
        ten_I=[ten_v(1) ten_v(4) ten_v(5);ten_v(4) ten_v(2) ten_v(6);ten_v(5) ten_v(6) ten_v(3)];
    end
    function fat_B=fator(fat_A,fat_descricao,fat_unidade,fat_simetrica)
        if nargin<4,fat_simetrica=false;end
        fat_B=sym(zeros(size(fat_A)));fat_idx=zeros(numel(fat_A),1);fat_quant=0;
        for fat_z=1:numel(fat_A)
            [fat_li,fat_co]=ind2sub(size(fat_A),fat_z);
            if fat_simetrica&&fat_li>fat_co,continue,end
            if isequal(fat_A(fat_z),sym(0)),continue,end
            if isequal(fat_A(fat_z),sym(1))||isequal(fat_A(fat_z),sym(-1)),fat_B(fat_z)=fat_A(fat_z);continue,end
            fat_quant=fat_quant+1;fat_idx(fat_quant)=fat_z;
        end
        fat_idx=fat_idx(1:fat_quant);
        if fat_quant>0
            assert(na+fat_quant<=capacidade,'Limite interno de auxiliares excedido.');
            fat_ids=na+(1:fat_quant);fat_B(fat_idx)=aux(fat_ids);exprAux(fat_ids)=fat_A(fat_idx);
            for fat_z=1:fat_quant
                [fat_li,fat_co]=ind2sub(size(fat_A),fat_idx(fat_z));descr{fat_ids(fat_z)}=sprintf('%s (%d,%d)',fat_descricao,fat_li,fat_co);unidades{fat_ids(fat_z)}=fat_unidade;
            end
            na=na+fat_quant;ng=ng+1;grupos{ng}=fat_ids;
        end
        if fat_simetrica,fat_B=fat_B+triu(fat_B,1).';end
    end
    function qua_Q=produtoQuadratico(qua_A,qua_B)
        qua_Q=sym(zeros(3,21));
        for qua_z=1:21
            qua_j=pares(qua_z,1);qua_k=pares(qua_z,2);qua_Q(:,qua_z)=cross(qua_A(:,qua_j),qua_B(:,qua_k));
            if qua_j~=qua_k,qua_Q(:,qua_z)=qua_Q(:,qua_z)+cross(qua_A(:,qua_k),qua_B(:,qua_j));end
        end
    end
    function informar(texto)
        if ~isempty(progresso),progresso(texto);end
    end
end
function v=vetor(prefixo,n)
v=sym(zeros(n,1));for k=1:n,v(k)=sym(sprintf('%s%d',prefixo,k),'real');end
end
function A=cruz(v),z=sym(0);A=[z -v(3) v(2);v(3) z -v(1);-v(2) v(1) z];end
function R=rx(a),z=sym(0);u=sym(1);R=[u z z;z cos(a) -sin(a);z sin(a) cos(a)];end
function R=ry(a),z=sym(0);u=sym(1);R=[cos(a) z sin(a);z u z;-sin(a) z cos(a)];end
function R=rz(a),z=sym(0);u=sym(1);R=[cos(a) -sin(a) z;sin(a) cos(a) z;z z u];end
