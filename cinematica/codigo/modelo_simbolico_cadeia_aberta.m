function modelo=modelo_simbolico_cadeia_aberta(tipo,q,l,cfg)
% PAPEL DESTE ARQUIVO: Fornece expressoes nominais em texto para consulta na interface.
% SE O PROFESSOR PERGUNTAR: As formulas sem offsets sao material didatico; nao substituem a
% direta e o Jacobiano completos com excentricidades.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% MODELO_SIMBOLICO_CADEIA_ABERTA Expressoes didaticas exportaveis.
% Nao exige Symbolic Math Toolbox: as expressoes sao textos que podem ser
% colocados no relatorio. Os planejadores usam Jacobianos geometricos
% exatos; diferencas finitas ficam como referencia de verificacao.

switch char(tipo)
    case 'Cartesiano PPP'
        modelo=struct('transformacoes','T=Tx(q1)*Ty(q2)*Tz(q3).',...
            'posicao','p=[q1 q2 q3]^T.','jacobiano','J_L=I_3.',...
            'determinante','det(J_L)=1.');
    case 'Cilindrico RPP'
        modelo=struct('transformacoes','T=Rz(q1)*Tz(l1+q2)*Tx(q3).',...
            'posicao','p=[q3*cos(q1), q3*sin(q1), l1+q2]^T.',...
            'jacobiano','J_L=[-q3*sin(q1) 0 cos(q1); q3*cos(q1) 0 sin(q1); 0 1 0].',...
            'determinante','det(J_L)=q3 (singular quando q3=0).');
    case 'Esferico RRP'
        modelo=struct('transformacoes','T=Rz(q1)*Tz(l1)*Ry(q2)*Tx(l2+q3).',...
            'posicao','r=l2+q3; p=[r*cos(q1)*cos(q2), r*sin(q1)*cos(q2), l1-r*sin(q2)]^T.',...
            'jacobiano','J_L=[-r*sin(q1)*cos(q2), -r*cos(q1)*sin(q2), cos(q1)*cos(q2); r*cos(q1)*cos(q2), -r*sin(q1)*sin(q2), sin(q1)*cos(q2); 0, -r*cos(q2), -sin(q2)].',...
            'determinante','det(J_L)=-r^2*cos(q2), para a ordem [q1 q2 q3] e Ry positivo adotados.');
    case 'SCARA RRP'
        modelo=struct('transformacoes','T=Rz(q1)*Tz(l0)*Tx(l1)*Rz(q2)*Tx(l2)*Tz(q3).',...
            'posicao','p=[l1*cos(q1)+l2*cos(q1+q2), l1*sin(q1)+l2*sin(q1+q2), l0+q3]^T.',...
            'jacobiano','J_L=[-l1*sin(q1)-l2*sin(q1+q2), -l2*sin(q1+q2), 0; l1*cos(q1)+l2*cos(q1+q2), l2*cos(q1+q2), 0; 0, 0, 1].',...
            'determinante','det(J_L)=l1*l2*sin(q2).');
    otherwise
        modelo=struct('transformacoes','T=Rz(q1)*Tz(l1)*Ry(q2)*Tx(l2)*Ry(q3)*Tx(l3), sem offsets.',...
            'posicao','p=[cos(q1)*(l2*cos(q2)+l3*cos(q2+q3)), sin(q1)*(l2*cos(q2)+l3*cos(q2+q3)), l1-l2*sin(q2)-l3*sin(q2+q3)]^T.',...
            'jacobiano','rho=l2*cos(q2)+l3*cos(q2+q3); v=l2*sin(q2)+l3*sin(q2+q3). J_L=[-sin(q1)*rho, -cos(q1)*v, -l3*cos(q1)*sin(q2+q3); cos(q1)*rho, -sin(q1)*v, -l3*sin(q1)*sin(q2+q3); 0, -rho, -l3*cos(q2+q3)].',...
            'determinante','det(J_L)=l2*l3*sin(q3)*(l2*cos(q2)+l3*cos(q2+q3)).');
end
modelo.referencia='Cap. 2, secoes 2.5, 2.9-2.12; Cap. 3, secao 3.10 dos PDFs enviados.';
modelo.convencao='Vetores coluna; T_AB leva B para A; Ry(q2)>0 leva x para -z; juntas em [q1 q2 q3].';
modelo.dhColunas={'theta','d','a','alpha'};
modelo.dhRegra='A_i=Rz(theta_i)*Tz(d_i)*Tx(a_i)*Rx(alpha_i), DH classica. T_B=B_DH*A1*A2*A3*C_DH.';
if nargin<4,cfg=struct();end
[modelo.dhTabela,modelo.dhBase,modelo.dhTerminal,modelo.dhPulso]=tabelaDH(tipo);
modelo.explicacaoDH={'## FUNDAMENTACAO NO LIVRO';modelo.referencia;modelo.convencao;...
    '## TABELA D-H NOMINAL DO MODELO DIDATICO';modelo.dhRegra;...
    ['B_DH=' modelo.dhBase '; C_DH=' modelo.dhTerminal '.'];...
    'Colunas: theta [rad] | d [m] | a [m] | alpha [rad]'};
for i=1:3
    modelo.explicacaoDH{end+1}=sprintf('Elo %d: %s | %s | %s | %s',i,modelo.dhTabela{i,:});
end
modelo.explicacaoDH=[modelo.explicacaoDH;{'## LINHAS D-H DO PULSO (versao com pulso)'};modelo.dhPulso(:)];
modelo.explicacaoDH=[modelo.explicacaoDH;{...
    'K=Ry(pi/2): o z do referencial D-H coincide com o x fisico do antebraco/raio.';...
    'Antropomorfico com excentricidades (casos A/B/C): (q1,l1,dr,-pi/2), (q2-delta,0,L*,0), (q3+delta+pi/2,0,0,pi/2), L*=hypot(l2,dv), delta=atan2(dv,l2).';...
    'B/C sao mudancas fixas de frame, nao juntas extras.';...
    'As equacoes e sinais devem seguir os eixos declarados; o eixo de junta nao e sempre z do frame visual.';...
    'Cap. 3, secao 3.10: Jv_R=a x (p-o), Jw_R=a; Jv_P=a, Jw_P=0.';...
    'Este J geometrico relaciona dq a [v;omega], nao a derivadas diretas de Euler.'}];
if nargin>=3
    [modelo.TnominalDH,modelo.parametrosDH]=avaliarDH(tipo,q,l,cfg);
end
modelo.aviso='Tabelas da secao 3.4 do relatorio. Com e1=[dr 0 0] e e2=[0 0 dv] (casos A/B/C) a tabela continua exata; outros offsets so entram na FK e no Jacobiano geometrico.';
end

function [tab,B,C,pulso]=tabelaDH(tipo)
% Tabelas da secao 3.4/8.3/8.4 do relatorio (ordem theta, d, a, alpha).
% K=Ry(pi/2) relaciona o ultimo referencial D-H aos eixos fisicos.
B='I';C='I';
pulsoXYX={'Pulso X-Y-X: B=Ry(pi/2)*A4*A5*A6*Ry(pi/2)^T = Rx(q4)*Ry(q5)*Rx(q6).';...
    'Linha 4: q4 | 0 | 0 | -pi/2';'Linha 5: q5 | 0 | 0 | pi/2';'Linha 6: q6 | 0 | 0 | 0'};
switch char(tipo)
    case 'Cartesiano PPP'
        tab={'pi/2','q1','0','pi/2';'pi/2','q2','0','pi/2';'0','q3','0','0'};
        B='base auxiliar S=[e_y e_z e_x]';
        pulso={'Pulso Z (PPPR): linha 4: q4 | 0 | 0 | 0 (gira em torno do eixo vertical).'};
    case 'Cilindrico RPP'
        tab={'q1','l1','0','0';'pi/2','q2','0','pi/2';'-pi/2','q3','0','0'};
        C='H(Ry(pi/2)^T, 0)';pulso=pulsoXYX;
    case 'Esferico RRP'
        tab={'q1','l1','0','-pi/2';'q2+pi/2','0','0','pi/2';'0','l2+q3','0','0'};
        C='H(Ry(pi/2)^T, 0)';pulso=pulsoXYX;
    case 'SCARA RRP'
        tab={'q1','l0','l1','0';'q2','0','l2','0';'0','q3','0','0'};
        pulso={'Pulso Z (RRPR): linha 4: q4 | 0 | 0 | 0; depois a garra vertical fixa G.'};
    case 'Antropomorfico RRR'
        tab={'q1','l1','0','-pi/2';'q2','0','l2','0';'q3+pi/2','0','0','pi/2'};
        C='H(Ry(pi/2)^T, l3*e_z)';
        pulso={'Com pulso, l3 vira d4 e C sai: linha 4: q4 | l3 | 0 | -pi/2';...
            'Linha 5: q5 | 0 | 0 | pi/2';'Linha 6: q6 | 0 | 0 | 0';'Depois de A6: H(Ry(pi/2)^T, 0).'};
    otherwise,error('robotica:TipoInvalido','Tipo de manipulador desconhecido.');
end
end

function [T,DH]=avaliarDH(tipo,q,l,cfg)
% Produto D-H das tres primeiras juntas ate o referencial fisico B do braco.
% Com pulso (numel(q)>3), acrescenta as linhas do pulso da secao 8.4.
validateattributes(q,{'numeric'},{'real','finite'});
validateattributes(l,{'numeric'},{'real','finite','numel',3});
q=q(:);l=l(:);B=eye(4);C=eye(4);K=rotacaoDH('y',pi/2);
switch char(tipo)
    case 'Cartesiano PPP'
        DH=[pi/2 q(1) 0 pi/2;pi/2 q(2) 0 pi/2;0 q(3) 0 0];
        B(1:3,1:3)=[0 0 1;1 0 0;0 1 0];
    case 'Cilindrico RPP'
        DH=[q(1) l(1) 0 0;pi/2 q(2) 0 pi/2;-pi/2 q(3) 0 0];C=K.';
    case 'Esferico RRP'
        DH=[q(1) l(1) 0 -pi/2;q(2)+pi/2 0 0 pi/2;0 l(2)+q(3) 0 0];C=K.';
    case 'SCARA RRP'
        DH=[q(1) l(1) l(2) 0;q(2) 0 l(3) 0;0 q(3) 0 0];
    case 'Antropomorfico RRR'
        [dr,dv]=excentricidadesDH(cfg);
        Ls=hypot(l(2),dv);delta=atan2(dv,l(2));
        DH=[q(1) l(1) dr -pi/2;q(2)-delta 0 Ls 0;q(3)+delta+pi/2 0 0 pi/2];
        C=K.';C(3,4)=l(3);
    otherwise,error('robotica:TipoInvalido','Tipo de manipulador desconhecido.');
end
nP=numel(q)-3;
if nP==1
    DH=[DH;q(4) 0 0 0];
elseif nP==3
    if strcmp(char(tipo),'Antropomorfico RRR')
        DH=[DH;q(4) l(3) 0 -pi/2;q(5) 0 0 pi/2;q(6) 0 0 0];C=K.';
    else
        DH=[DH(1:3,:);q(4) 0 0 -pi/2;q(5) 0 0 pi/2;q(6) 0 0 0];
    end
end
T=B;
% Cilindrico/esferico com pulso: A1*A2*A3=T_B*K e o pulso acaba em K^T,
% logo T=T_B*Rx(q4)*Ry(q5)*Rx(q6) (secao 8.4).
for i=1:size(DH,1)
    T=T*matrizDH(DH(i,:));
end
T=T*C;
end

function [dr,dv]=excentricidadesDH(cfg)
dr=0;dv=0;
if isfield(cfg,'e1'),e=cfg.e1(:);dr=e(1);end
if isfield(cfg,'e2'),e=cfg.e2(:);dv=e(3);end
end

function A=matrizDH(linha)
% Matriz DH classica da secao 2.12: rotacao e translacao de um elo.
th=linha(1);d=linha(2);a=linha(3);al=linha(4);
A=[cos(th) -sin(th)*cos(al) sin(th)*sin(al) a*cos(th);...
   sin(th) cos(th)*cos(al) -cos(th)*sin(al) a*sin(th);...
   0 sin(al) cos(al) d;0 0 0 1];
end

function T=rotacaoDH(eixo,a)
c=cos(a);s=sin(a);T=eye(4);
switch eixo
    case 'x',T(1:3,1:3)=[1 0 0;0 c -s;0 s c];
    case 'y',T(1:3,1:3)=[c 0 s;0 1 0;-s 0 c];
    case 'z',T(1:3,1:3)=[c -s 0;s c 0;0 0 1];
end
end
