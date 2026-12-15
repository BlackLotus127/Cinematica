function [JL,JA]=jacobiano_pontos_cadeia(tipo,q,l,eTCP,cfg)
% PAPEL DESTE ARQUIVO: Jacobianos geometricos dos cinco pontos desenhados do braco.
% SE O PROFESSOR PERGUNTAR: Cap. 3 e secao 2.1 do relatorio. Para cada ponto p,
% a coluna da junta j e [a_j x (p - o_j); a_j] se R e [a_j; 0] se P, onde a_j
% e o eixo da junta j em {0} e o_j um ponto desse eixo. Assim v_p = J_p*dq e
% a_p = J_p*ddq + dJ_p*dq, o mesmo metodo usado para o ponto terminal.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% Pontos (mesma ordem de fk_cadeia_aberta): 1 base {0}, 2 origem {1},
% 3 origem {2}, 4 origem {3} (centro do pulso) e 5 ponto terminal.
% Em fk_cadeia_aberta cada T_(j-1,j) comeca pelo movimento da junta j,
% R_z/R_y(q_j) ou D_x/D_y/D_z(q_j), seguido de partes fixas. Logo a junta j
% atua na origem o_(j-1) com eixo R_0,(j-1)*eixo_local, e so move os pontos
% posteriores a ela. Isso vale tambem com as excentricidades e1, e2, e3.
% JL e JA tem dimensao 3 x 3 x 5: (componente, junta, ponto).
if nargin<4 || isempty(eTCP),eTCP=zeros(3,1);end
if nargin<5,cfg=struct();end
[~,pts,T01,T12]=fk_cadeia_aberta(tipo,q,l,eTCP,cfg);
switch char(tipo)
    case 'Cartesiano PPP',locais=eye(3);rot=[false false false];
    case 'Cilindrico RPP',locais=[0 0 1;0 0 1;1 0 0].';rot=[true false false];
    case 'Esferico RRP',locais=[0 0 1;0 1 0;1 0 0].';rot=[true true false];
    case 'SCARA RRP',locais=[0 0 1;0 0 1;0 0 1].';rot=[true true false];
    case 'Antropomorfico RRR',locais=[0 0 1;0 1 0;0 1 0].';rot=[true true true];
    otherwise,error('Tipo de manipulador nao suportado.');
end
% Rotacao e origem do referencial anterior a cada junta.
Rantes=cat(3,eye(3),T01(1:3,1:3),T01(1:3,1:3)*T12(1:3,1:3));
origem=pts(:,1:3);
JL=zeros(3,3,5);JA=zeros(3,3,5);
for r=2:5
    for j=1:min(3,r-1)
        a=Rantes(:,:,j)*locais(:,j);
        if rot(j)
            JL(:,j,r)=cross(a,pts(:,r)-origem(:,j));JA(:,j,r)=a;
        else
            JL(:,j,r)=a;
        end
    end
end
end
