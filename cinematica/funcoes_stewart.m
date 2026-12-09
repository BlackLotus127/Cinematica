function varargout = funcoes_stewart(acao,varargin)
% FUNCOES_STEWART - funcoes numericas da plataforma de Stewart.
% Este arquivo nao deve ser executado sozinho.

switch lower(acao)
    case 'geometria'
        [varargout{1},varargout{2}]=geometria_ancoragens(varargin{:});
    case 'rotacao'
        varargout{1} = rotacao_zyx(varargin{1},varargin{2},varargin{3});
    case 'inversa'
        varargout{1} = cinematica_inversa(varargin{1},varargin{2});
    case 'jacobiano'
        varargout{1} = jacobiano_stewart(varargin{1},varargin{2});
    case 'valido'
        [varargout{1},varargout{2},varargout{3}] = ...
            ponto_valido(varargin{1},varargin{2},varargin{3},varargin{4});
    case 'direta'
        [varargout{1},varargout{2},varargout{3}] = ...
            cinematica_direta(varargin{1},varargin{2},varargin{3});
    otherwise
        error('Acao invalida.');
end
end

function R = rotacao_zyx(phi,theta,psi)
R = [cos(psi)*cos(theta), ...
     cos(psi)*sin(theta)*sin(phi)-sin(psi)*cos(phi), ...
     cos(psi)*sin(theta)*cos(phi)+sin(psi)*sin(phi);
     sin(psi)*cos(theta), ...
     sin(psi)*sin(theta)*sin(phi)+cos(psi)*cos(phi), ...
     sin(psi)*sin(theta)*cos(phi)-cos(psi)*sin(phi);
     -sin(theta), cos(theta)*sin(phi), cos(theta)*cos(phi)];
end

function q = cinematica_inversa(X,par)
% TEORIA - fechamento vetorial de cadeia paralela (Cap. 2, conceitos
% de posicao/orientacao): s_i=p+R*P_i-B_i. P_i e ancoragem local
% na plataforma; B_i e ancoragem fixa na base; L_i=norm(s_i).
% Atuador q_i=L_i-L0_i. As seis restricoes fecham as pernas 6-UPS.
% Nao e a inversa serial por lei dos cossenos nem um modelo dinamico.
p = X(1:3);
R = rotacao_zyx(X(4),X(5),X(6));
s = p + R*par.P - par.B;
q = sqrt(sum(s.^2,1)).' - par.L0;
end

function Jq = jacobiano_stewart(X,par)
% TEORIA - Cap. 3: derivar L_i^2=s_i'*s_i fornece
% qdot_i=u_i'*v+(r_i cross u_i)'*omega, u_i=s_i/L_i.
% Este Jacobiano recebe twist [v;omega], NAO taxas Euler diretamente;
% o solver de pose converte taxas Euler para omega com a matriz E.
p = X(1:3);
R = rotacao_zyx(X(4),X(5),X(6));
Jq = zeros(6,6);

for i = 1:6
    ri = R*par.P(:,i);
    si = p + ri - par.B(:,i);
    comprimento=norm(si);
    if comprimento<1e-12
        error('Configuracao degenerada: a perna %d possui comprimento nulo.',i);
    end
    ui = si/comprimento;
    Jq(i,1:3) = ui.';
    Jq(i,4:6) = cross(ri,ui).';
end
end

function [ok,q,Jq] = ponto_valido(X,par,qmin,qmax)
q = cinematica_inversa(X,par);
Jq = jacobiano_stewart(X,par);
ok = all(q >= qmin) && all(q <= qmax) && rank(Jq,1e-8) == 6;
end

function [Xsol,residuo,saida] = cinematica_direta(q,Xinicial,par)
[Xsol,info]=resolver_direta_stewart(q,Xinicial,par,1e-10,.01);
residuo=residuo_direta(Xsol,q,par);
saida=2*double(info.convergiu)-1;
end

function F = residuo_direta(X,q,par)
p = X(1:3);
R = rotacao_zyx(X(4),X(5),X(6));
F = zeros(6,1);

for i = 1:6
    si = p + R*par.P(:,i) - par.B(:,i);
    F(i) = si.'*si - (q(i)+par.L0(i))^2;
end
end

function [B,P]=geometria_ancoragens(rb,rp,ab,ap)
% TEORIA - seis fechamentos vetoriais B_i -> p+R*P_i.
% Pares na base centrados em 0/120/240 graus; na plataforma em 60/180/300.
% A ordem das COLUNAS define a ligacao fisica das pernas, nao o contorno.
% Permutar [6 1 2 3 4 5] alterna os desvios angulares das pernas;
% usar as duas listas ordenadas ligava todas no mesmo sentido azimutal.
validateattributes(rb,{'numeric'},{'real','finite','scalar','positive'});
validateattributes(rp,{'numeric'},{'real','finite','scalar','positive'});
validateattributes(ab,{'numeric'},{'real','finite','scalar','>',0,'<',pi/3});
validateattributes(ap,{'numeric'},{'real','finite','scalar','>',0,'<',pi/3});
aB=[-ab ab 2*pi/3-ab 2*pi/3+ab 4*pi/3-ab 4*pi/3+ab];
aP=[pi/3-ap pi/3+ap pi-ap pi+ap 5*pi/3-ap 5*pi/3+ap];
aP=aP([6 1 2 3 4 5]);
B=[rb*cos(aB);rb*sin(aB);zeros(1,6)];
P=[rp*cos(aP);rp*sin(aP);zeros(1,6)];
end
