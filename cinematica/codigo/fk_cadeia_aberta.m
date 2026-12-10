function [p,pts,T01,T12,T23,TTCP]=fk_cadeia_aberta(tipo,q,l,eTCP,cfg)
% PAPEL DESTE ARQUIVO: direta comum das tres primeiras juntas dos cinco bracos.
% SE O PROFESSOR PERGUNTAR: T12 leva coordenadas de {2} a {1}. A ultima
% coluna de T01*T12*T23 fornece a origem de {3} expressa na base {0}.
% eTCP e a translacao no ultimo referencial. Com pulso ativo, o planejador
% pede eTCP zero aqui e acrescenta a rotacao do pulso antes da ferramenta.
if nargin<4 || isempty(eTCP),eTCP=[0;0;0];end
q=q(:);l=l(:);eTCP=eTCP(:);
Rz=@(a)[cos(a) -sin(a) 0 0;sin(a) cos(a) 0 0;0 0 1 0;0 0 0 1];
Ry=@(a)[cos(a) 0 sin(a) 0;0 1 0 0;-sin(a) 0 cos(a) 0;0 0 0 1];
Dx=@(d)[1 0 0 d;0 1 0 0;0 0 1 0;0 0 0 1];
Dy=@(d)[1 0 0 0;0 1 0 d;0 0 1 0;0 0 0 1];
Dz=@(d)[1 0 0 0;0 1 0 0;0 0 1 d;0 0 0 1];
%% 1. Transformacoes relativas entre referenciais vizinhos (aula de 12/08)
switch char(tipo)
    case 'Cartesiano PPP'
        T01=Dx(q(1));
        T12=Dy(q(2));
        T23=Dz(q(3));
    case 'Cilindrico RPP'
        T01=Rz(q(1))*Dz(l(1));
        T12=Dz(q(2));
        T23=Dx(q(3));
    case 'Esferico RRP'
        T01=Rz(q(1))*Dz(l(1));
        T12=Ry(q(2))*Dx(l(2));
        T23=Dx(q(3));
    % l=[l0 l1 l2]: inclui a altura fixa l0 da base antes dos dois elos
    % planares, igual ao modelo usado pelo planejador e pela IK.
    case 'SCARA RRP'
        T01=Rz(q(1))*Dz(l(1))*Dx(l(2));
        T12=Rz(q(2))*Dx(l(3));
        T23=Dz(q(3));
    case 'Antropomorfico RRR'
        % Ry positivo inclina o elo em direcao a -z, como no quadro.
        if nargin<5, cfg=struct(); end
        T01=Rz(q(1))*Dz(l(1))*offsetLocal(cfg,'e1');
        T12=Ry(q(2))*Dx(l(2))*offsetLocal(cfg,'e2');
        T23=Ry(q(3))*Dx(l(3))*offsetLocal(cfg,'e3');
    otherwise
        error('Tipo de manipulador nao suportado.');
end
%% 2. Composicao ate o punho e deslocamento local da ferramenta (Cap. 2)
T02=T01*T12;
T03=T02*T23;
TTCP=T03;
TTCP(1:3,4)=T03(1:3,4)+T03(1:3,1:3)*eTCP;
p=TTCP(1:3,4);
pts=[zeros(3,1),T01(1:3,4),T02(1:3,4),T03(1:3,4),p];
end

function T=offsetLocal(cfg,nome)
T=eye(4);
if isfield(cfg,nome)
    vetor=cfg.(nome);
    T(1:3,4)=vetor(:);
end
end
