% Exemplo de reutilizacao: massa-mola-amortecedor.
% A rotina tambem aceita K e P diretamente, sem modelar corpos.
x = sym('x','real');
vx = sym('vx','real');
ax = sym('ax','real');
m = sym('m','real');
k = sym('k','real');
b = sym('b','real');
F = sym('F','real');
s=lagrange_geral(x,vx,ax,m*vx^2/2,k*x^2/2);
% Amortecimento nao faz parte de P: acrescentar o esforco dissipativo.
Fnecessaria=simplify(s.Q+b*vx); % m*ax + b*vx + k*x
% Dinamica direta: M*ddq = Qaplicada - h - G - dissipacao.
aceleracao=simplify(s.M\(F-s.h-s.G-b*vx));
% Para carga externa Qext aplicada AO mecanismo:
% Qatuador = s.Q - Qext + Qdissipacao.
% Se houver uma forca cartesiana, Qext=J.'*forca no mesmo referencial.
