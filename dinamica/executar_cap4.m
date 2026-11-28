% EXECUTAR_CAP4 Deriva, verifica e mostra os cinco exemplos.
% Execute com esta pasta como Current Folder. Requer Symbolic Math Toolbox.
clear; clc;
resultados=cell(1,5);
for exemplo=1:5
    s=modelo_cap4(exemplo);
    Q=s.Q;
    if exemplo>=4
        Q=simplify(subs(Q,s.inercias,s.barras));
    end
    referencia=resposta_livro(exemplo,s);
    verifica_zero(Q-referencia,'Divergencia em relacao ao livro.');
    verifica_zero(s.residuo,'Falha na decomposicao dinamica.');
    verifica_zero(s.M-s.M.','Matriz de massa nao simetrica.');
    dM=sym(zeros(size(s.M)));
    for j=1:numel(s.q), dM=dM+diff(s.M,s.q(j))*s.dq(j); end
    S=simplify(dM-2*s.C);
    verifica_zero(S+S.','Falha na identidade de energia.');
    fprintf('\n========== Exemplo 4.%d ==========\n',exemplo);
    disp('Coordenadas:'); disp(s.q);
    disp('Energia cinetica K (inercias gerais):'); disp(s.K);
    disp('Energia potencial P:'); disp(s.P);
    disp('M:'); disp(s.M); disp('h = C*dq:'); disp(s.h); disp('G:'); disp(s.G);
    disp('Esforcos na ordem indicada (barras uniformes nos exemplos 4.4 e 4.5):');
    disp(s.esforcos); disp(Q);
    fprintf('Comparacao simbolica com o livro: APROVADA\n');
    s.Qlivro=Q; resultados{exemplo}=s;
end
% Avaliacao numerica ILUSTRATIVA do exemplo 4.5 (dados escolhidos aqui).
m1 = sym('m1','real');
m2 = sym('m2','real');
l1 = sym('l1','real');
l2 = sym('l2','real');
g = sym('g','real');
s=resultados{5};
parametros=[m1 m2 l1 l2 g]; valores=[2 1 0.8 0.6 9.81];
variaveis=[s.q.' s.dq.' s.ddq.' parametros];
dados=[pi/6 1.1 0.7 0.2 0.3 -0.1 valores];
esforco=double(subs(s.Qlivro,variaveis,dados));
fprintf('\nExemplo numerico 4.5: T = %.9f N*m; F = %.9f N\n',esforco(1),esforco(2));
% Exporta funcao numerica: cap4_ex5_numerico(q,dq,ddq,parametros).
% A funcao gerada pode ser usada sem Symbolic Math Toolbox.
if exist('OCTAVE_VERSION','builtin')
    fprintf('Exportacao matlabFunction reservada ao MATLAB.\n');
else
    matlabFunction(s.Qlivro,'File','cap4_ex5_numerico','Vars', ...
        {s.q,s.dq,s.ddq,parametros},'Outputs',{'Q'});
    fprintf('Funcao cap4_ex5_numerico.m gerada.\n');
end
