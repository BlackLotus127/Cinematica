% Tres etapas das anotacoes, para todos os cinco exemplos.
% Execute executar_cap4 para a comparacao completa com as respostas do livro.
clear; clc;
b1 = sym('b1','real');
b2 = sym('b2','real');
Fx = sym('Fx','real');
Fy = sym('Fy','real');
Fz = sym('Fz','real');
Mx = sym('Mx','real');
My = sym('My','real');
Mz = sym('Mz','real');
etapas=cell(5,3);
for numero=1:5
    s=modelo_cap4(numero); n=numel(s.q);
    B=diag([b1 b2]); B=B(1:n,1:n); % fisicamente: b1,b2 >= 0
    R=s.dq.'*B*s.dq/2;
    carga=struct('ponto',s.ponto_carga,'Jangular',s.Jangular, ...
        'F',[Fx;Fy;Fz],'momento',[Mx;My;Mz]);
    etapas{numero,1}=complementar_dinamica(s); % sem atrito/carga
    etapas{numero,2}=complementar_dinamica(s,R); % com atrito viscoso
    etapas{numero,3}=complementar_dinamica(s,R,carga); % com carga
    verifica_zero(etapas{numero,1}.tau-s.Q);
    verifica_zero(etapas{numero,2}.D-B*s.dq);
    verifica_zero(s.h-s.H1-s.H2);
    JL=jacobian(carga.ponto,s.q);
    verifica_zero(s.dq.'*etapas{numero,3}.Qext- ...
        (JL*s.dq).'*carga.F-(carga.Jangular*s.dq).'*carga.momento);
    fprintf('\nExemplo 4.%d: M, H1, H2, G\n',numero);
    disp(s.M); disp(s.H1); disp(s.H2); disp(s.G);
    for passo=1:3
        tau=etapas{numero,passo}.tau;
        if numero>=4, tau=subs(tau,s.inercias,s.barras); end
        fprintf('Etapa %d: esforcos necessarios\n',passo); disp(simplify(tau));
    end
end
