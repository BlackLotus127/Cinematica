function [p,pts]=fk_cadeia_aberta(tipo,q,l,eTCP)
% PAPEL DESTE ARQUIVO: Calcula a direta e pontos de desenho de PPP, RPP, RRP e SCARA.
% SE O PROFESSOR PERGUNTAR: Cap. 2: produto de transformacoes homogeneas elementares; eTCP e
% deslocamento no referencial terminal. Nao e uma tabela DH automatica.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% FK_CADEIA_ABERTA - ponta/TCP e pontos de desenho dos quatro modelos
% nao antropomorficos. Vetor eTCP e expresso no ultimo referencial.
if nargin<4,eTCP=[0;0;0];end
q=q(:);l=l(:);eTCP=eTCP(:);
Rz=@(a)[cos(a) -sin(a) 0 0;sin(a) cos(a) 0 0;0 0 1 0;0 0 0 1];
Ry=@(a)[cos(a) 0 sin(a) 0;0 1 0 0;-sin(a) 0 cos(a) 0;0 0 0 1];
Dx=@(d)[1 0 0 d;0 1 0 0;0 0 1 0;0 0 0 1];
Dy=@(d)[1 0 0 0;0 1 0 d;0 0 1 0;0 0 0 1];
Dz=@(d)[1 0 0 0;0 1 0 0;0 0 1 d;0 0 0 1];
switch char(tipo)
    case 'Cartesiano PPP',T01=Dx(q(1));T12=Dy(q(2));T23=Dz(q(3));
    case 'Cilindrico RPP',T01=Rz(q(1))*Dz(l(1));T12=Dz(q(2));T23=Dx(q(3));
    case 'Esferico RRP',T01=Rz(q(1))*Dz(l(1));T12=Ry(q(2))*Dx(l(2));T23=Dx(q(3));
    % l=[l0 l1 l2]: inclui a altura fixa l0 da base antes dos dois elos
    % planares, igual ao modelo usado pelo planejador e pela IK.
    case 'SCARA RRP',T01=Rz(q(1))*Dz(l(1))*Dx(l(2));T12=Rz(q(2))*Dx(l(3));T23=Dz(q(3));
    otherwise,error('Tipo de manipulador nao suportado por esta FK.');
end
T02=T01*T12;T03=T02*T23;TTCP=T03*Dx(0);TTCP(1:3,4)=T03(1:3,4)+T03(1:3,1:3)*eTCP;
p=TTCP(1:3,4);pts=[[0;0;0],T01(1:3,4),T02(1:3,4),T03(1:3,4),p];
end
