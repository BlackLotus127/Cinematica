function [R,omegaS,alphaSS]=interpolar_orientacao(Ri,Rf,s,modo)
% PAPEL DESTE ARQUIVO: Interpola matrizes de rotacao ou angulos Euler explicitamente.
% SE O PROFESSOR PERGUNTAR: SO(3) representa rotacoes rigidas. O modo de rotacao minima evita a
% volta longa em +/-pi; o modo Euler preserva voltas explicitamente pedidas.
% LEITURA: assinatura da funcao identifica entradas e saidas; detalhes junto as contas.
% GUIA UNICO: ../docs/GUIA_APRESENTACAO.md. O guia indica quando este arquivo deve ser aberto na
% demonstracao.
% INTERPOLAR_ORIENTACAO Geodesica SO(3); omegaS em {0} por unidade de s.
% Velocidade angular = omegaS*sd; aceleracao angular = omegaS*sdd.
if nargin<4,modo='rotacao_minima';end
validateattributes(s,{'numeric'},{'real','finite','scalar'});
if s< -1e-12 || s>1+1e-12,error('Parametro s deve estar entre 0 e 1.');end
s=min(1,max(0,s));alphaSS=zeros(3,1);
if strcmp(modo,'euler_zyx')
    validateattributes(Ri,{'numeric'},{'real','finite','numel',3});validateattributes(Rf,{'numeric'},{'real','finite','numel',3});
    delta=Rf(:)-Ri(:);e=Ri(:)+s*delta;theta=e(2);psi=e(3);
    Rx=[1 0 0;0 cos(e(1)) -sin(e(1));0 sin(e(1)) cos(e(1))];
    Ry=[cos(theta) 0 sin(theta);0 1 0;-sin(theta) 0 cos(theta)];Rz=[cos(psi) -sin(psi) 0;sin(psi) cos(psi) 0;0 0 1];R=Rz*Ry*Rx;
    E=[cos(psi)*cos(theta) -sin(psi) 0;sin(psi)*cos(theta) cos(psi) 0;-sin(theta) 0 1];
    dE=[-sin(psi)*delta(3)*cos(theta)-cos(psi)*sin(theta)*delta(2) -cos(psi)*delta(3) 0;...
        cos(psi)*delta(3)*cos(theta)-sin(psi)*sin(theta)*delta(2) -sin(psi)*delta(3) 0;...
        -cos(theta)*delta(2) 0 0];
    omegaS=E*delta;alphaSS=dE*delta;return
elseif ~strcmp(modo,'rotacao_minima')
    error('Modo de interpolacao de orientacao desconhecido.');
end
validateattributes(Ri,{'numeric'},{'real','finite','size',[3 3]});
validateattributes(Rf,{'numeric'},{'real','finite','size',[3 3]});
if norm(Ri'*Ri-eye(3),'fro')>1e-8 || norm(Rf'*Rf-eye(3),'fro')>1e-8 || abs(det(Ri)-1)>1e-8 || abs(det(Rf)-1)>1e-8
    error('Orientacoes devem ser rotacoes proprias em SO(3).');
end
rel=Ri'*Rf;vetor=[rel(3,2)-rel(2,3);rel(1,3)-rel(3,1);rel(2,1)-rel(1,2)]/2;
angulo=atan2(norm(vetor),max(-1,min(1,(trace(rel)-1)/2)));
omegaS=zeros(3,1);
if angulo<1e-12,R=Ri;return,end
if pi-angulo<1e-6
    [V,D]=eig((rel+rel')/2);[~,i]=max(diag(D));eixo=V(:,i);
    if norm(vetor)>1e-12
        if dot(eixo,vetor)<0,eixo=-eixo;end
    else
        [~,i]=max(abs(eixo));if eixo(i)<0,eixo=-eixo;end
    end
else
    eixo=vetor/norm(vetor);
end
K=[0 -eixo(3) eixo(2);eixo(3) 0 -eixo(1);-eixo(2) eixo(1) 0];
R=Ri*(eye(3)+sin(s*angulo)*K+(1-cos(s*angulo))*(K*K));omegaS=Ri*(angulo*eixo);
end
