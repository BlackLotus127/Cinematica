# Dinâmica das cinco famílias com 3 GDL

**Atualizacao:** os templates seriais e a interface agora incluem 4/6 GL. Veja [a expansao e sua validacao](MANIPULADORES_6GDL.md). As referencias a somente 3 GL abaixo descrevem o alcance da revisao anterior.

## O que esta versão faz

Foram acrescentados modelos explícitos para SCARA, esférico, cilíndrico, antropomórfico e cartesiano, todos com **três graus de liberdade**, conforme solicitado. A rotina `dinamica_manipulador` recebe a descrição física do robô e o estado; não escolhe fórmulas prontas de torque conforme o nome da família.

Os cinco exemplos do capítulo 4 continuam disponíveis para estudar e conferir o núcleo simbólico. Eles não são, por si só, os modelos dessas cinco famílias.

## Configurações e coordenadas

Convenção DH **standard**: A = Rz(theta) Tz(d) Tx(a) Rx(alpha). A matriz `robo.dh` tem colunas **[theta0, d0, a, alpha]**. Para junta R, theta = theta0 + sentido*q; para junta P, d = d0 + sentido*q. `sentido` vale +1 ou −1.

| Família | Juntas | Coordenadas no modelo fornecido | Unidades de q | Unidades dos esforços |
|---|---|---|---|---|
| SCARA | RRP | Dois ângulos no plano horizontal; deslocamento vertical positivo para baixo | rad, rad, m | N·m, N·m, N |
| Esférico | RRP | Azimute; ângulo a partir da vertical; extensão radial | rad, rad, m | N·m, N·m, N |
| Cilíndrico padrão | RPP | Azimute; elevação; extensão radial | rad, m, m | N·m, N, N |
| Cilíndrico opcional | PRP | Elevação; azimute; extensão radial | m, rad, m | N, N·m, N |
| Antropomórfico | RRR | Azimute; ombro; cotovelo relativo ao braço | rad, rad, rad | N·m, N·m, N·m |
| Cartesiano | PPP | Translações x, y, z | m, m, m | N, N, N |

O cilíndrico padrão voltou a **RPP**, preservando o uso original. A configuração PRP indicada no capítulo 1 também está disponível:

```matlab
p = parametros_manipulador('cilindrico');
p.ordem = 'RPP'; % padrao: q=[azimute; elevacao; extensao radial]
r = criar_manipulador('cilindrico',p);

p.ordem = 'PRP'; % opcao: q=[elevacao; azimute; extensao radial]
r = criar_manipulador('cilindrico',p);
```

O mesmo motor calcula ambas a partir de `r.tipo`, `r.dh`, massas, centros de massa e inércias. Para outra variante, informe sua descrição DH. **A ordem física das juntas não deve ser alterada apenas permutando q**: ela também determina quais corpos cada junta transporta. Modelos `r` já salvos mantêm a sequência contida em `r.tipo`; não são reinterpretados ao mudar o padrão do construtor.

O SCARA aqui é o RRP de três eixos, sem o quarto eixo de orientação da ferramenta. O esférico e o SCARA têm ambos sequência RRP, mas seus eixos e sua cinemática são diferentes.

Com a base padrão, sem transformação adicional da ferramenta, as posições das pontas são:

- SCARA: x=L1*cos(q1)+L2*cos(q1+q2), y=L1*sin(q1)+L2*sin(q1+q2), z=h−q3.
- Esférico: x=(r0+q3)*sin(q2)*cos(q1)−d2*sin(q1), y=(r0+q3)*sin(q2)*sin(q1)+d2*cos(q1), z=h+(r0+q3)*cos(q2). O caso ideal usa d2=0; o deslocamento segue a eq. (2.60) do livro.
- Cilíndrico RPP (padrão): x=(r0+q3)*cos(q1), y=(r0+q3)*sin(q1), z=h+q2.
- Cilíndrico PRP (opcional): x=(r0+q3)*cos(q2), y=(r0+q3)*sin(q2), z=h+q1.
- Antropomórfico: rho=L1*cos(q2)+L2*cos(q2+q3), x=rho*cos(q1), y=rho*sin(q1), z=h+L1*sin(q2)+L2*sin(q2+q3).
- Cartesiano: x=q1, y=q2, z=h+q3.

Essas relações são verificadas por testes independentes da multiplicação das matrizes DH. Se seus desenhos usam zeros ou sentidos diferentes, ajuste o modelo DH e `sentido` antes de comparar os esforços.

## Seus parâmetros físicos

```matlab
nome = 'antropomorfico';
p = parametros_manipulador(nome);

p.L = [0.6 0.35];           % comprimentos dos dois bracos, m
p.h = 0.25;                % altura da base, m
p.massas = [3; 2; 1];      % massa de cada corpo, kg
% cm(:,i): centro de massa no referencial DH do elo i.
p.cm(:,1) = [0;0;0];
p.cm(:,2) = [-p.L(1)/2;0;0];
p.cm(:,3) = [-p.L(2)/2;0;0];
% Substitua tambem p.inercias pelos tensores do SEU robo.
p.B = diag([0.05 0.03 0.02]);

r = criar_manipulador(nome,p);
q = [0.3;0.5;-0.2]; dq = [0.2;-0.1;0.1]; ddq = [0.4;0.1;-0.3];
s = dinamica_manipulador(r,q,dq,ddq);
disp(s.M)
disp(s.tau)
```

`parametros_manipulador` fornece valores ilustrativos para executar o programa. Não são medidas dos equipamentos da aula. Os campos são:

- `L`: dois comprimentos, usados pelo SCARA e antropomórfico.
- `h`: altura da base dos modelos fornecidos.
- `r0`: alcance radial inicial, usado por esférico e cilíndrico.
- `d2`: deslocamento lateral fixo do esférico, padrão zero; permite representar o posicionamento do Stanford com offset.
- `massas`: vetor 3×1 com massas positivas.
- `cm`: matriz 3×3; cada coluna é o centro de massa local de um corpo.
- `inercias`: arranjo 3×3×3; cada tensor é em torno do centro de massa e expresso no referencial DH desse corpo.
- `gravidade`: vetor de aceleração no referencial fixo, normalmente [0;0;−9.81].
- `base`: transformação rígida adicional da base no referencial fixo.
- `ferramenta`: transformação fixa do último elo para a ferramenta.
- `B`: matriz de amortecimento viscoso simétrica semidefinida positiva.
- `ordem`: no cilíndrico, RPP (padrão original) ou PRP (opção indicada no livro).
- `sentido`: campo opcional para substituir os sinais padrão das juntas.

Mudar o comprimento não atualiza automaticamente a massa, o centro de massa ou o tensor. Eles são entradas físicas independentes e devem representar o corpo que você está modelando. Para uma barra prismática uniforme alinhada com x local, de dimensões a,b,c, o tensor no CM é m/12 * diag([b²+c², a²+c², a²+b²]).

A transformação `ferramenta` define somente geometria; ela não acrescenta massa. A massa da ferramenta e de uma carga transportada deve estar incluída nas propriedades do último corpo, com seu centro de massa e tensor equivalentes.

## A mesma equação para todos

```
tau + Qext + Qdis = M(q)*ddq + H1(q,dq) + H2(q,dq) + D(dq) + G(q)
```

O campo `tau` contém esforços generalizados: torque em juntas R e força em juntas P.

Para cada corpo, a rotina transforma a inércia local por I_fixo = R*I_CM*R.' e constrói:

```
M = soma(m*Jv.'*Jv + Jw.'*I_fixo*Jw)
G = -soma(m*Jv.'*gravidade)
D = B*dq
```

C é construída com os coeficientes de Christoffel derivados de M; h=C*dq. H1 contém as velocidades ao quadrado e H2 contém os produtos de velocidades distintas. As derivadas numéricas de M usam complex-step sobre as funções DH analíticas, com passo 1e-20 e transpostas sem conjugação. Não há fórmulas de torque específicas de uma família nem parâmetros físicos embutidos no motor.

## Força e momento externos

A carga é aplicada **ao robô**. O ponto é local ao elo selecionado; a força e o binário são expressos no referencial fixo:

```matlab
carga = struct('elo',3, 'ponto',r.ferramenta(1:3,4), ...
               'forca',[0;0;-10], 'momento',[0;0;0]);
s = dinamica_manipulador(r,q,dq,ddq,carga);
disp(s.Qext)
disp(s.tau)
```

É possível fornecer um vetor de cargas, em elos diferentes. O binário é adicional: o jacobiano do ponto já inclui o efeito do braço de alavanca da força. Se os valores forem especificados no referencial da ferramenta, rotacione-os para o fixo antes de informar a carga.

O sinal é tau = M*ddq+h+D+G−Qext−Qdis. Qdis é opcional e vale zero nas chamadas antigas; veja NOTAS_DINAMICA.md. A reação de uma força que o robô exerce no ambiente tem sinal oposto àquela força.

## Dinâmica direta

```matlab
% s deve ter sido calculado no estado q,dq atual.
ddq_calculada = dinamica_direta(s.M,s.h,s.G,s.D,tau_aplicada,s.Qext,s.Qdis);
```

Não use `inv(M)` para resolver o sistema. Essa chamada usa barra invertida e verifica o condicionamento de M.

## Equações simbólicas e ligação com o capítulo 4

```matlab
r = criar_manipulador('scara');
[simb, modelo] = dinamica_simbolica_dh(r);
disp(simb.M)
disp(simb.tau)
```

As coordenadas, velocidades e acelerações ficam simbólicas; os parâmetros físicos são os do modelo informado. A conversão constrói r_CM, omega e I de todos os corpos e chama **o mesmo `resolver_dinamica`/`lagrange_geral` dos exemplos do livro**. Nesse caminho, a matriz M é novamente conferida pela Hessiana de K e por Euler–Lagrange. Requer Symbolic Math Toolbox no MATLAB e pode levar alguns minutos.

Para outro conjunto de parâmetros, recrie r e execute a rotina; não edite equações de torque. Para fórmulas com parâmetros físicos também simbólicos, o núcleo original continua aceitando K/P ou corpos com propriedades simbólicas diretamente; o construtor DH desta entrega recebe parâmetros numéricos.

## Executar e conferir

```matlab
testar_manipuladores
executar_manipuladores
testar_simbolico_manipuladores % opcional; requer toolbox simbolica
```

A rotina numérica não requer Symbolic Math Toolbox nem Robotics System Toolbox. Os testes incluem 20 conjuntos de parâmetros/estados por família, com centros de massa arbitrários, inércias com produtos não nulos, gravidade oblíqua e base rotacionada. Veja `VALIDACAO_MANIPULADORES.md` para os resultados.

## Limites físicos

A independência dos valores significa que as equações são recalculadas para os dados fornecidos; não que parâmetros fisicamente impossíveis sejam válidos. O modelo é de corpos rígidos em cadeia serial, base fixa, juntas ideais R/P e coordenadas independentes. Massas, tensores e unidades devem ser consistentes. A rotina rejeita, entre outros erros, massas negativas e tensores impossíveis. Matrizes de massa singulares não permitem a inversão da dinâmica.

Elasticidade dos elos, redutores, inércia dos motores e folgas não são acrescentados automaticamente. Atrito não viscoso pode ser informado por Qdis. Restrições e multiplicadores possuem agora uma interface matemática opcional, descrita em NOTAS_DINAMICA.md; ela não cria um mecanismo fechado automaticamente. O motor usa o número de juntas da descrição DH; esta entrega fornece e valida os cinco modelos de **3 GDL**, deixando os modelos de 6 GDL para a etapa seguinte.

## Extensoes matematicas das notas

Qdis pode ser informado no sexto argumento de `dinamica_manipulador`. As chamadas anteriores usam Qdis=0. Atrito estatico e restricoes geometricas estao documentados em `NOTAS_DINAMICA.md`; nao sao acrescentados automaticamente ao nome da familia.

## Condicoes especificas e carga rigida

Consulte [a auditoria de condicoes do professor](AUDITORIA_CONDICOES_PROFESSOR.md). No motor serial, um elo ideal sem massa e aceito com tensor nulo, desde que exista alguma massa positiva no sistema; a dinamica direta rejeita M singular. O motor numerico tambem retorna K, P e Rayleigh. O helper `agregar_carga_rigida` calcula massa, CM e tensor combinados para um objeto preso, com todos os dados expressos nos mesmos eixos.
