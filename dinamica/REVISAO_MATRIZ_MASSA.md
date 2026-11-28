# Revisão da rotina a partir da matriz de massa

## Como a matriz é construída e conferida

A rotina não recebe a matriz de massa pronta e não escolhe uma fórmula de torque conforme o número do exemplo. Para cada corpo, são informados massa m, posição do centro de massa r(q), velocidade angular omega(q,dq) e tensor de inércia I(q) no referencial fixo.

1. Calcula JL = ∂r/∂q e JA = ∂omega/∂dq.
2. Monta K = soma[m*vᵀv/2 + omegaᵀI*omega/2], com v=JL*dq.
3. Obtém **M = ∂²K/∂dq²**, a Hessiana de K nas velocidades.
4. Calcula independentemente **Mgeo = soma[m*JLᵀJL + JAᵀI*JA]**.
5. Deriva Euler–Lagrange e calcula **M_EL = ∂Q/∂ddq**.
6. Exige igualdade simbólica entre as três matrizes.

Por isso, acrescentar corpos ou coordenadas não exige reescrever o algoritmo. O arquivo `modelo_cap4` fornece somente a descrição física de cada exemplo. `resposta_livro` fornece referências independentes usadas nos testes, sem participar da derivação.

## Alterações desta revisão

- A Hessiana de K passou a ser o ponto de partida explícito para M.
- O cálculo por jacobianos é mantido como conferência independente.
- `resolver_dinamica(modelo)` passou a ser a interface comum aos cinco exemplos e a novos mecanismos.
- Foram acrescentadas verificações de dimensões, símbolos independentes, inércia simétrica, omega linear nas velocidades e K quadrática homogênea nas velocidades.
- Foram acrescentados testes numéricos de dinâmica direta e inversa e um modelo espacial novo com três GDL.
- `dinamica_direta` resolve o sistema linear com barra invertida e rejeita matrizes singulares ou numericamente mal condicionadas.
- Os scripts passaram a compartilhar `verifica_zero`, evitando depender de funções locais em scripts.
- O exemplo espacial usa matrizes inicialmente simbólicas para evitar um erro de concatenação entre números e símbolos observado no Octave.

## Entrada única

```matlab
base = modelo_cap4(4);
modelo = base.entrada;
s = resolver_dinamica(modelo);

s.M       % matriz de massa
s.H1      % termos com velocidades ao quadrado
s.H2      % produtos entre velocidades distintas
s.G       % potencial: gravidade e molas
s.D       % dissipacao derivavel de Rayleigh
s.Qext    % cargas externas generalizadas
s.tau     % esforcos necessarios dos atuadores
```

Sem os campos opcionais `Rayleigh` e `cargas`, D e Qext são zero. As inércias dos exemplos 4.4 e 4.5 continuam gerais em s. Para comparar com as barras uniformes do livro, use:

```matlab
tau_livro = simplify(subs(s.tau, base.inercias, base.barras));
```

Para adicionar atrito e carga:

```matlab
syms b1 b2 Fx Fy Mz real
modelo.Rayleigh = (b1*modelo.dq(1)^2 + b2*modelo.dq(2)^2)/2;
modelo.cargas = struct('ponto',base.ponto_carga, ...
    'Jangular',base.Jangular,'F',[Fx;Fy;sym(0)], ...
    'momento',[sym(0);sym(0);Mz]);
s = resolver_dinamica(modelo);
```

Escolha b1,b2 não negativos para representar dissipação física. As cargas são aplicadas ao mecanismo. O ponto pode ser alterado; Jangular deve corresponder ao corpo que recebe o momento.

Para cadastrar um mecanismo novo, veja `exemplo_modelo_generico`, que fornece a entrada de um corpo com duas translações e uma rotação espacial. Para um sistema de vários corpos, preencha `modelo.corpos(1)`, `modelo.corpos(2)`, etc., com os mesmos campos m, r, omega e I. O número de corpos e o número de coordenadas podem ser diferentes.

## Executar

No MATLAB, com Symbolic Math Toolbox e esta pasta selecionada:

```matlab
testar_rotina
executar_cap4
executar_etapas_professor
[s, modelo] = exemplo_modelo_generico();
```

`testar_rotina` verifica as três construções de M, as respostas do livro, a simetria de M, a identidade de energia e três estados numéricos por exemplo com parâmetros físicos positivos. Em cada estado, calcula tau para uma aceleração escolhida e exige que a dinâmica direta a recupere. Também verifica o modelo novo de três GDL e a rejeição de algumas entradas inválidas.

## Alcance de “qualquer um”

A mesma rotina atende a qualquer um dos cinco exemplos e a outros mecanismos autônomos descritos por coordenadas independentes, energias quadráticas nas velocidades e cinemática informada corretamente. Ela não interpreta desenhos automaticamente.

Para outro mecanismo, mudam as entradas físicas e a cinemática; o algoritmo não muda. Inércia no centro de massa, orientação do tensor, ponto de aplicação de forças e convenções dos ângulos continuam sendo dados necessários.

Cadeias fechadas com coordenadas redundantes, restrições dependentes do tempo e movimentos de base impostos explicitamente no tempo precisam de extensões próprias. A rotina não afirma resolver esses casos. O cálculo simbólico também pode ficar caro para mecanismos grandes.

A verificação de condicionamento numérico em `dinamica_direta` usa um limiar fixo de 1e-12. Em problemas com escalas de unidades muito diferentes, convém primeiro adimensionalizar ou escalar as coordenadas.
