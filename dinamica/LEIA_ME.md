# Rotina de dinâmica — exemplos 4.1 a 4.5

**Versão revisada pela matriz de massa e executada em GNU Octave.** Comece por `testar_rotina`. Veja `REVISAO_MATRIZ_MASSA.md` para a interface genérica e `VALIDACAO.md` para os resultados.

## Como executar

1. Extraia o ZIP e selecione a pasta no **Current Folder** do MATLAB.
2. Execute `executar_cap4`.
3. O programa deriva as energias e as equações dos cinco sistemas, mostra M, h, G e os esforços e verifica igualdade simbólica com as respostas do livro.

Requer **Symbolic Math Toolbox**. Recomenda-se MATLAB R2016b ou posterior. Não usa Robotics System Toolbox. Ângulos em radianos; no sistema SI, comprimentos em m, massas em kg, forças em N e torques em N·m. As coordenadas prismáticas são comprimentos, não ângulos.

Os exemplos do livro pedem equações simbólicas, sem fornecer valores numéricos. O caso numérico ao final do script usa dados ilustrativos escolhidos para demonstrar a avaliação, não dados do enunciado.

## O que cada arquivo faz

- `lagrange_geral.m`: núcleo de Lagrange para qualquer número de coordenadas, dadas K e P.
- `energia_corpos.m`: constrói K e P a partir de centros de massa, massas, velocidades angulares e tensores de inércia.
- `modelo_cap4.m`: fornece somente os modelos físicos dos cinco exemplos ao núcleo.
- `resposta_livro.m`: respostas de referência para comparação; não é usada para gerar as equações.
- `executar_cap4.m`: executa todos os modelos e os testes e exporta uma função numérica do exemplo 4.5.
- `exemplo_novo_sistema.m`: mostra inclusão de amortecimento e cálculo de aceleração.
- `validar_independente.py`: verificação matemática adicional com Python/SymPy.

## Método comum

Para q, dq e ddq, vetores coluna independentes:

K = soma de [mᵢ vᵢᵀvᵢ/2 + ωᵢᵀIᵢωᵢ/2], com vᵢ = (∂rᵢ/∂q)dq.

P = −soma de mᵢ gvetorᵀrᵢ + energia das molas.

L = K − P.

Q = d/dt(∂L/∂dq) − ∂L/∂q = M(q)ddq + h(q,dq) + G(q).

A derivada temporal é calculada pela regra da cadeia: se p = ∂L/∂dq, então dp/dt = (∂p/∂q)dq + (∂p/∂dq)ddq. Assim não é necessário representar q como função simbólica do tempo. O programa também constrói uma matriz C de Christoffel, com h = C dq. C não é única; compare h e o esforço total com o livro, não necessariamente a apresentação de C.

## Resolução dos cinco exemplos

Nas fórmulas abaixo, ponto indica derivada no tempo; s₁ = sen θ₁, c₂ = cos θ₂, s₁₂ = sen(θ₁+θ₂), etc. O termo h reúne os efeitos quadráticos das velocidades. Para cada exemplo, a resposta completa é Q = M ddq + h + G.

### Exemplo 4.1 — carrinho e mola (pp. 120–121)

q = x. K = m ẋ²/2; P = kx²/2.

**F = m ẍ + kx.**

Por Newton: F − kx = m ẍ, que dá exatamente a mesma equação. As rodas têm inércia desprezível; não há amortecimento no enunciado.

### Exemplo 4.2 — carrinho e pêndulo (pp. 121–122)

q = [x; θ], Q = [F; T]. θ é medido a partir da vertical para baixo.

Posição da massa do pêndulo: [x + l sen θ; −l cos θ].

K = (m₁+m₂)ẋ²/2 + m₂l²θ̇²/2 + m₂l ẋθ̇ cos θ.

P = kx²/2 + m₂gl(1 − cos θ).

M = [m₁+m₂, m₂l cos θ; m₂l cos θ, m₂l²].

h = [−m₂l sen θ θ̇²; 0].

G = [kx; m₂gl sen θ].

Portanto:

**F = (m₁+m₂)ẍ + m₂l cos θ θ̈ − m₂l sen θ θ̇² + kx.**

**T = m₂l cos θ ẍ + m₂l²θ̈ + m₂gl sen θ.**

Se o pêndulo for passivo, imponha T = 0; isso não elimina sua equação nem seu grau de liberdade.

### Exemplo 4.3 — dois elos com massas pontuais (pp. 123–124)

q = [θ₁; θ₂], Q = [T₁; T₂]. θ₁ parte da vertical para baixo; θ₂ é relativo ao elo 1.

r₁ = [l₁ sen θ₁; −l₁ cos θ₁].

r₂ = r₁ + [l₂ sen(θ₁+θ₂); −l₂ cos(θ₁+θ₂)].

As barras são sem massa; m₁ e m₂ estão nas pontas. K = m₁|ṙ₁|²/2 + m₂|ṙ₂|²/2.

P = −(m₁+m₂)gl₁ c₁ − m₂gl₂ c₁₂.

Defina B = m₂l₁l₂ e D = m₂l₂²:

M₁₁ = (m₁+m₂)l₁² + D + 2B c₂.

M₁₂ = M₂₁ = D + B c₂; M₂₂ = D.

h = [−B s₂(2θ̇₁θ̇₂ + θ̇₂²); B s₂ θ̇₁²].

G = [(m₁+m₂)gl₁ s₁ + m₂gl₂ s₁₂; m₂gl₂ s₁₂].

**T₁ = M₁₁θ̈₁ + M₁₂θ̈₂ − B s₂(2θ̇₁θ̇₂+θ̇₂²) + G₁.**

**T₂ = M₁₂θ̈₁ + Dθ̈₂ + B s₂θ̇₁² + G₂.**

### Exemplo 4.4 — dois elos com massa distribuída (pp. 124–126)

q = [θ₁; θ₂]. Agora θ₁ parte da horizontal positiva, diferentemente do exemplo 4.3.

rC₁ = [l₁ cos θ₁; l₁ sen θ₁]/2.

rC₂ = [l₁ cos θ₁; l₁ sen θ₁] + [l₂ cos(θ₁+θ₂); l₂ sen(θ₁+θ₂)]/2.

ω₁ = θ̇₁; ω₂ = θ̇₁+θ̇₂.

K = m₁|ṙC₁|²/2 + I₁θ̇₁²/2 + m₂|ṙC₂|²/2 + I₂(θ̇₁+θ̇₂)²/2.

P = (m₁/2+m₂)gl₁ s₁ + m₂gl₂ s₁₂/2.

O programa primeiro mantém I₁ e I₂ gerais, ambos **em torno dos centros de massa**. Para reproduzir o livro, substitui I₁ = m₁l₁²/12 e I₂ = m₂l₂²/12 (barras uniformes). A inércia do primeiro elo em torno da articulação é então I₁ + m₁(l₁/2)² = m₁l₁²/3; não deve ser somada uma segunda vez.

Para barras uniformes, defina B = m₂l₁l₂/2 e D = m₂l₂²/3:

M₁₁ = m₁l₁²/3 + m₂l₁² + D + 2B c₂.

M₁₂ = M₂₁ = D + B c₂; M₂₂ = D.

h = [−B s₂(2θ̇₁θ̇₂+θ̇₂²); B s₂θ̇₁²].

G = [(m₁/2+m₂)gl₁ c₁ + m₂gl₂ c₁₂/2; m₂gl₂ c₁₂/2].

**T₁ = M₁₁θ̈₁ + M₁₂θ̈₂ + h₁ + G₁.**

**T₂ = M₁₂θ̈₁ + Dθ̈₂ + h₂ + G₂.**

Essas são as equações (4.11) e (4.12). Para outros valores de I₁ e I₂, use s.Q diretamente, sem a substituição por s.barras.

### Exemplo 4.5 — braço polar (pp. 126–127)

q = [θ; r], Q = [T; F]. θ parte da horizontal; **r é a distância da base ao centro de massa do elo exterior**, e não o comprimento até sua ponta. A distância até a ponta é r+l₂/2. A coordenada θ₂ não existe aqui: o segundo movimento é prismático.

rC₁ = [l₁ cos θ; l₁ sen θ]/2; rC₂ = [r cos θ; r sen θ].

Ambos os elos têm velocidade angular θ̇.

K = [I₁ + m₁l₁²/4 + I₂ + m₂r²]θ̇²/2 + m₂ṙ²/2.

P = (m₁gl₁/2 + m₂gr)sen θ.

Para barras uniformes:

M = diag(m₁l₁²/3 + m₂l₂²/12 + m₂r², m₂).

h = [2m₂r ṙθ̇; −m₂r θ̇²].

G = [(m₁gl₁/2+m₂gr)cos θ; m₂g sen θ].

**T = (m₁l₁²/3+m₂l₂²/12+m₂r²)θ̈ + 2m₂r ṙθ̇ + (m₁gl₁/2+m₂gr)cos θ.**

**F = m₂r̈ − m₂r θ̇² + m₂g sen θ.**

O termo 2m₂r ṙθ̇ é o acoplamento de Coriolis. Não deve ser descartado quando há rotação e extensão simultâneas.

## Avaliar outros valores

Exemplo 4.5, após executar o script:

```matlab
Q = cap4_ex5_numerico([pi/6;1.1], [0.7;0.2], [0.3;-0.1], ...
                      [2 1 0.8 0.6 9.81]);
% parametros = [m1 m2 l1 l2 g]
% Q(1) = 16.949847501... N*m; Q(2) = 4.266 N
```

Para outro exemplo, obtenha s = modelo_cap4(numero), substitua os parâmetros e o estado em s.Q com `subs`, e converta o resultado usando `double`. No 4.4 ou 4.5, escolha entre informar I₁/I₂ ou aplicar `subs(s.Q,s.inercias,s.barras)`.

Para gerar outra função numérica, use `matlabFunction` com a mesma estrutura do final de `executar_cap4`, incluindo em `parametros` todos os símbolos físicos que restarem em Q. Não inclua parâmetros ausentes como se fossem entradas obrigatórias do modelo físico.

## Modelar um mecanismo diferente

1. Defina q, dq e ddq com `syms ... real` como símbolos independentes e na mesma ordem.
2. Para cada corpo, defina m, posição do centro de massa r(q), velocidade angular omega(q,dq) e tensor I.
3. Use `energia_corpos` e depois `lagrange_geral`; ou informe diretamente K e P, como em `exemplo_novo_sistema`.
4. Avalie Q para obter os esforços dos atuadores nas acelerações desejadas.

Não é suficiente mudar apenas a massa se o mecanismo mudou: também é necessário informar sua geometria. A generalidade está no algoritmo de derivação, não na identificação automática de desenhos.

O núcleo admite mecanismos espaciais com tensores e velocidades angulares no mesmo referencial. Os cinco modelos fornecidos são planos. Em 3D não se deve usar derivadas de ângulos de Euler diretamente como componentes de omega. Transforme a inércia local por R*Ilocal*R.' quando omega estiver no referencial fixo.

Para dinâmica direta, após a substituição numérica:

```matlab
ddq = M \ (Qaplicada - h - G);
```

M deve ser invertível. Para juntas passivas, use zero na componente correspondente de Qaplicada. Para simular no tempo, essa aceleração pode compor a função de estado de `ode45`, com estado [q;dq]. O pacote deriva as equações; não inclui uma simulação de trajetória.

Forças externas aplicadas AO mecanismo entram como Qext (por exemplo J.'*f). Então Qatuador = M*ddq+h+G−Qext. Amortecimento viscoso entra como +B*dq no esforço necessário. Restrições geométricas devem ser eliminadas usando coordenadas independentes ou tratadas por multiplicadores de Lagrange; esta rotina não faz essa eliminação automaticamente. K e P não devem depender explicitamente do tempo neste núcleo.

## Validação e limites

A verificação independente executada neste ambiente com Python/SymPy reconstruiu as energias a partir dos centros de massa dos cinco sistemas, derivou Lagrange e confirmou igualdade simbólica com as respostas do capítulo e simetria de M. Resultado: cinco aprovações. O caso numérico 4.5 resultou em T = 16.9498475011382 N·m e F = 4.266 N.

Na revisão atual, os arquivos .m foram executados em GNU Octave 10.3.0 com Symbolic 3.2.2 e SymPy 1.14.0. Passaram os testes de igualdade com as respostas, simetria de M, reconstrução Q=M*ddq+C*dq+G e antissimetria de Mdot−2C, além dos testes descritos em VALIDACAO.md. MATLAB não está instalado; a exportação por matlabFunction é reservada ao MATLAB e não foi executada no Octave.

## Atualização após as fotos das aulas

Veja `CONFERENCIA_ANOTACOES.md` para a comparação com o quadro e a delimitação de cadeia fechada e controle. Execute `executar_etapas_professor` para os cinco exemplos com as três etapas: sem cargas adicionais, com atrito viscoso e com força/momento externos. O núcleo agora também retorna H1 e H2 separadamente.

## Manipuladores da aula com 3 GDL

Para SCARA, esferico, cilindrico, antropomorfico e cartesiano, use `parametros_manipulador`, `criar_manipulador` e `dinamica_manipulador`. Execute `testar_manipuladores` e `executar_manipuladores`; o guia completo esta em `MANIPULADORES_3GDL.md`. Esses modelos complementam os cinco exemplos do capitulo 4.

## Auditoria dos livros

Veja `AUDITORIA_LIVROS.md`. O cilindrico padrao e RPP, restaurado a pedido do usuario; para a ordem PRP indicada no capitulo 1, defina `p.ordem='PRP'` antes de criar o modelo. Ambas usam o mesmo motor DH.

## Novas notas: Qdis e restricoes

As chamadas antigas foram preservadas. Agora `dinamica_manipulador` aceita Qdis no sexto argumento e `dinamica_direta` no setimo; `resolver_dinamica` aceita `modelo.Qdis` e `modelo.phi`. Consulte `NOTAS_DINAMICA.md` antes de modelar atrito estatico ou restricoes. Esta extensao e matematica, sem visualizacao 3D.
