# Apresentação de cinemática robótica

Abra a pasta que contém `app_robotica_cinematica.m` no MATLAB e execute `app_robotica_cinematica`. Para a apresentação, use a tabela abaixo com o simulador aberto. As deduções e as fontes estão mais abaixo para consulta.

[Conferência do plano V2](#conferência-do-plano-v2) · [Fotos do quadro e contas](#do-quadro-ao-programa) · [Ensaios para o relatório](#ensaios-e-relatório)

## Roteiro na tela

| Passo | O que fazer | O que explicar ao professor |
|---|---|---|
| **1 · Mostrar o alcance** | Na central, abra **Cadeia aberta sem pulso (3 GL)** e selecione o antropomórfico RRR. Confira a geometria e clique em **Espaço de trabalho**. Em **Corte por plano**, escolha XZ e indique o valor fixo de Y. | “Com esses elos e cursos, esta seção mostra onde o braço chega nesse plano. Se eu trocar para projeção, também aparecem pontos de outras profundidades.” |
| **2 · Explicar a inversa e a direta** | Volte à janela do braço, escolha uma reta e clique em **SIMULAR**. Pause, mostre as juntas e abra a comparação do ponto terminal. | “Comecei pelo ponto pedido. A inversa encontrou as juntas. A direta usou essas juntas para reconstruir a ponta. O erro é a distância entre o ponto pedido e o reconstruído.” |
| **3 · Mostrar o referencial na ponta** | Na central, abra **Cadeia aberta com pulso (4/6 GL)**. Use o RRR e a orientação por **normal e tangente**. Pause o movimento e selecione **Comparar TCP e desejado**. | “No RRR, o eixo X vermelho aponta contra a normal da superfície e o Z azul acompanha a tangente. Os dois vetores fixam como a ferramenta toca e percorre a peça.” |
| **4 · Explicar a Stewart** | Abra **Plataforma de Stewart**. Com a geometria padrão, clique em **Espaço de trabalho**. Examine o corte, retorne à janela da Stewart e clique em **SIMULAR**. Abra **Atuadores → Comprimentos q** e **Análise → Comparação**. | “Conhecendo a pose do disco, obtenho seis comprimentos. A direta parte desses comprimentos e recupera a pose. Aqui comparo o TCP recuperado com o pedido.” |

**Se o primeiro clique em SIMULAR abrir o workspace**, o programa está na primeira etapa prevista no V2. Examine a casca e volte à janela do robô. O próximo **SIMULAR** executa a trajetória. Na Stewart, uma mudança nos cursos, na geometria, na base ou na orientação do corte exige atualizar o workspace. Alterar apenas Pi e Pf permite usar o corte já calculado.

#### Demonstração do cartesiano com 4 GL

1. Abra **Cadeia aberta com pulso (4/6 GL)** e selecione **Cartesiano PPP**. Em uma sessão nova, o app seleciona **Contato PPP: montagem fixa do exemplo**. Se estiver com uma configuração editada, clique em **Exemplo cartesiano no plano** para recuperar a diagonal e o plano de bancada.
2. Clique em **SIMULAR**. Na primeira vez, examine o espaço de trabalho, volte à janela do robô e clique em **SIMULAR** novamente. Na diagonal, o TCP percorre 10 cm em −X e sobe 10 cm. O pulso mantém o ângulo porque a normal do plano e a tangente da reta são constantes.
3. **Para mostrar as quatro juntas em movimento**, escolha **Tipo de tarefa → Superfície livre** e clique em **SIMULAR**. O TCP descreve uma hélice num cilindro de raio 6,5 cm. Na aba **Juntas**, mostre X e Y contornando a peça, Z subindo 9,1 cm e o pulso girando 1,4 rad (80,2°).
4. Em **Comparar TCP e desejado**, pause no meio da hélice. A seta vermelha da ponta aponta contra a normal do cilindro e a azul segue a tangente. **CONTINUAR** retoma desse instante. Para testar os outros suportes, escolha **Esfera**, **Calota**, **Elipsoide** ou **Toroide**. Cada exemplo percorre um arco horizontal sobre a peça, com Z constante e giro do pulso durante o contato.

**Se o professor perguntar como um pulso de um eixo consegue seguir a hélice**, mostre a expressão `R_TCP = Rz(q4) Rx(β)`. O simulador representa uma ferramenta montada com ângulo fixo β em torno do próprio eixo longitudinal X. O exemplo plano e a hélice usam 45°. Os quatro arcos usam 90°. A montagem é escolhida antes de cada ensaio e permanece fixa em todas as amostras. As quatro coordenadas comandadas são X, Y, Z e q4. Na montagem original, acessível em **Superfície: normal + tangente**, β vale zero.

**O SCARA com pulso faz os mesmos ensaios.** Selecione **SCARA RRP** com pulso. O app escolhe **Contato SCARA: montagem fixa do exemplo** e o botão **Exemplo SCARA no plano** carrega a mesma diagonal. Como a base do SCARA também só gira em torno de Z, a orientação do TCP é `R_TCP = Rz(q1+q2+q4) Rx(β)`, o mesmo conjunto de orientações do cartesiano. Por isso a diagonal, a hélice e os quatro arcos usam as mesmas montagens de 45° e 90°. A diferença está nas juntas: no SCARA, q1 e q2 giram os elos para posicionar o pulso, e q4 compensa a rotação que esses giros acrescentam à ferramenta.

Para guardar o ensaio, use **Salvar .mat** depois de simular. O arquivo inclui a configuração e o resultado correspondente. Se você editar a tarefa e salvar antes de simular de novo, ele guarda a configuração para a próxima execução. Ao salvar uma superfície, o programa também guarda o que estava digitado para o plano.

### Como trocar o suporte da trajetória

Em **Tipo de tarefa**, escolha **No plano** ou diretamente o nome da superfície. Na aba **Superfícies**, confira o centro, os raios e os parâmetros UV inicial e final. Clique em **SIMULAR** para calcular o novo percurso. O seletor **Plano / superfície** na animação dos braços controla a visibilidade do suporte. No SCARA e no cartesiano com pulso Z, use a montagem fixa do exemplo (**Contato SCARA** ou **Contato PPP**) para percorrer o plano e as cinco superfícies. Com a montagem original (β = 0), escolha **Superfície livre** no plano vertical padrão. O exemplo usa um cilindro parabólico e percorre uma reta vertical de 9 cm sobre ele. As demais superfícies podem exigir inclinações que o pulso axial não produz. Na Stewart, os exemplos começam em trechos curtos para respeitar os cursos das seis pernas. Se editar o trecho e uma perna atingir o limite, o diagnóstico identifica a perna, o instante e o comprimento solicitado.

## Consulta durante as perguntas

| Se o professor pedir… | Vá direto para… |
|---|---|
| A dedução feita no quadro ou a fórmula de outro braço | [Exemplo do RRR](#do-quadro-ao-programa) · [Direta e inversa dos cinco braços](#modelos-dos-cinco-braços) |
| O eixo de uma junta ou a orientação de contato | [Referenciais das juntas](#leitura-da-animação) · [Tríade do TCP](#orientação-na-ponta) |
| O desenho das pernas ou o fechamento da cadeia | [Geometria e seis restrições da Stewart](#plataforma-de-stewart) |
| As três superfícies e seus resultados | [Parâmetros dos seis ensaios](#ensaios-e-relatório) |
| O código usado ou o capítulo do livro | [Mapa dos arquivos](#onde-encontrar-cada-assunto) · [Fontes](#fontes-para-o-relatório) |

## Conferência do plano V2

| Pedido do professor | Situação desta entrega |
|---|---|
| Direta, inversa e relatório dos manipuladores simples (p. 1) | O programa calcula as duas cinemáticas dos cinco braços. O guia reúne convenções e fórmulas. A entrega escrita ainda precisa das deduções por manipulador, figuras do ensaio e discussão dos resultados. |
| Espaço de trabalho, fronteira e legenda de margens (p. 3) | A primeira etapa usa geometria e cursos. O gráfico oferece corte, projeção e legenda das classes. Na Stewart, cada volume corresponde a uma orientação fixa e sua fronteira é estimada por amostragem. Confira a legibilidade no monitor da apresentação. |
| Referencial na ponta e três superfícies (pp. 2–3) | O verificador compara posição e orientação recuperadas pela direta para o RRR com pulso e a Stewart em plano inclinado, elipsoide e superfície livre. Os seis ensaios estão descritos em [Ensaios e relatório](#ensaios-e-relatório). |
| Discos e pernas da Stewart, interface responsiva (p. 3) | O desenho usa as seis ancoragens periféricas da cinemática. As duas janelas têm áreas roláveis. A confirmação de aparência, tempo de abertura e reprodução no MATLAB R2026b permanece pendente. |
| Dinâmica e controle da Stewart (pp. 1–3) | Etapa posterior. O modelo cinemático fornece seis equações de fechamento. Faltam a dedução de Euler–Lagrange com multiplicadores, o controlador e a integração dinâmica. O V2 admite usar o integrador do MATLAB para a Stewart. |
| Antropomórfico com CAD e Simulink e relatório final (pp. 1–4) | Etapa posterior. Faltam CAD, dedução por pseudoinércia, malha com controlador, dinâmica e integrador, cálculo automático dos ganhos a partir do erro de 2% ou 5% e do tempo de assentamento, e *scopes*. O relatório final pede também comparação por junta entre desejado e integrado, erro articular, torque calculado e simulado e decomposição inercial, centrífuga, de Coriolis e gravitacional. |

## Do quadro ao programa

Na aula de 12/08, o professor desenhou um referencial em cada elo do antropomórfico. Imagine um ponto descrito nos eixos do elo 3. A matriz `T23` escreve esse ponto nos eixos do elo 2. Depois, `T12` leva o resultado ao elo 1 e `T01` à base. Com vetores coluna, o produto fica `T03 = T01*T12*T23`. As três primeiras colunas do bloco superior dão as direções dos eixos do elo 3 vistas da base. A quarta coluna dá a posição de sua origem. Com uma ferramenta deslocada dessa origem, o cálculo continua até o TCP. [Direta dos cinco braços](../codigo/fk_cadeia_aberta.m)

**Exemplo para explicar sem decorar a matriz.** Considere um RRR didático com altura de base de 0,30 m, dois elos de 0,20 m, sem pulso nem deslocamentos adicionais.

1. **Direta.** Coloque a base e o ombro em 0° e o cotovelo em 90°. O primeiro elo fica horizontal, 0,20 m à frente da base. Na convenção da aula, a rotação positiva em Y leva o segundo elo para baixo. A ponta fica em **(0,20; 0; 0,10) m**.
2. **Inversa.** Agora comece pelo ponto. No plano do braço, a ponta está 0,20 m à frente e 0,20 m abaixo do ombro. Pela lei dos cossenos, `cos(q3) = (0,20² + 0,20² − 0,20² − 0,20²)/(2 × 0,20 × 0,20) = 0`. Logo o cotovelo pode valer +90° ou −90°. No ramo de base a 0°, os pares **(ombro, cotovelo)** são **(0°, 90°)** e **(90°, −90°)**.
3. **Conferência.** No segundo par, o primeiro elo desce e o segundo fica horizontal. Desenhe as duas posturas e marque a ponta: o ponto coincide. Isso explica os ramos da inversa vistos em 17/08. A escolha para uma trajetória depende dos limites configurados e da postura anterior.

Os ângulos acima estão em graus para facilitar o desenho. As equações do código usam radianos. As medidas e posturas deste exemplo servem para a conta manual. As dimensões efetivas da simulação são as que aparecem na interface.

**Como localizar as contas nas fotos da pasta Robótica**

| Foto | Passagem do quadro para o código |
|---|---|
| 12/08, `IMG_20260812_185551.jpg` e `IMG_20260812_191047.jpg` | O produto das matrizes fornece a posição. Derivar essa posição em relação às três juntas fornece as colunas do Jacobiano linear. |
| 17/08, `IMG_20260817_185917.jpg` e `IMG_20260817_192142.jpg` | O professor procura onde o determinante se anula e desenha soluções distintas da inversa. No programa, o RRR nominal perde posto com cotovelo esticado ou dobrado, ou com o punho sobre o eixo da base. |
| 24/08, `IMG_20260824_181604.jpg`; 31/08, `IMG_20260831_194727.jpg` | O quadro separa o referencial móvel do percurso e a montagem braço–pulso–ferramenta. A seção sobre orientação abaixo mostra a relação entre os dois. |
| 14/09, `IMG_20260914_184944.jpg` | Na Stewart, o comprimento da perna é a norma do vetor entre ancoragens. Quando o programa usa uma referência de comprimento, o deslocamento indicado é `q_i = L_i − L0_i`. |
| 16/09, `IMG_20260916_183005.jpg` e `IMG_20260916_183011.jpg` | Para cada robô, o roteiro do quadro pede mecanismo e referenciais, direta e inversa de posição e diferencial, singularidades, workspace, planejamento, simulação, discussão e conclusão. Use essa ordem no relatório. |

A inversa do RRR usa a lei dos cossenos e `atan2` para resolver o triângulo do ombro e do cotovelo em cada ramo. É a mesma geometria das soluções A e B do quadro, escrita de forma que a divisão por `cos(q1)` seja dispensável. O antropomórfico é o exemplo deduzido no quadro. Para os demais braços, aplicamos a mesma composição com os eixos e juntas de cada arquitetura. As dimensões de bancada e os limites adotados estão identificados nas fontes do guia.

## Leitura da animação

A animação abre com **J1, J2, J3 e TCP**. X é vermelho, Y é verde e Z é azul. Os elos têm espessura ilustrativa e as juntas ficam nas posições calculadas pela direta.

- Para ver **onde cada junta atua**, abra o seletor que inicialmente diz **Juntas do braco e TCP**. Escolha **Juntas: mostrar todos os eixos** ou, depois de simular, escolha uma **Junta: q…**. A letra indica o eixo local. Por exemplo, no esférico, q2 gira em Y e q3 desliza em X radial. Os eixos do pulso ideal têm a mesma origem. Selecione q4, q5 ou q6 individualmente para explicar sua orientação.
- Para ler as matrizes do relatório, selecione o **elo** correspondente. A origem no fim do elo pode ficar longe do pivô que o gira. **Marcar juntas R/P** identifica as três juntas do braço. O círculo indica o pivô de uma junta rotativa (R). O quadrado indica a posição da extremidade móvel de uma junta prismática (P).
- **Comparar TCP e desejado** sobrepõe as duas tríades. A desejada aparece tracejada quando há uma orientação de referência. **Plano / superfície** mostra o suporte da trajetória.
- **Plano / superfície** também mostra o início (**Pi**, círculo verde) e o fim (**Pf**, quadrado vermelho) do percurso.
- Na linha **Para explicar a trajetória**, duas caixas começam desmarcadas. **Referencial do percurso** desenha setas em cinco pontos do caminho: **t** (âmbar) é a tangente, **n** (ciano) é a normal do plano ou da superfície e **n×t** (lilás) completa a base. São as colunas `[t, n×t, n]` da matriz do percurso descrita em [Orientação na ponta](#orientação-na-ponta). Use-as para mostrar que a ferramenta segue o percurso e não ataca a peça de lado. **Poses inicial e final** desenha silhuetas claras do braço na primeira e na última amostra, úteis para as figuras do relatório. O disco cinza sob a base indica onde o robô está fixado.

**Como ler os elos na animação**

| Modelo | O que observar |
|---|---|
| Cartesiano | Cada uma das três juntas prismáticas permite translação em um eixo (q1 em X, q2 em Y e q3 em Z). Quando o deslocamento de uma junta é zero, as extremidades do trecho colorido coincidem. O desenho segue um pórtico: dois trilhos cinza em X, nas bordas do curso de Y, sustentam a ponte (trilho Y), que leva a coluna Z. É só ilustração; a cinemática continua sendo X, Y e Z. |
| Cilíndrico | A segunda junta é prismática e desloca o braço ao longo da coluna. A altura do braço em relação à base é `l(1)+q2`. Quando q2 diminui, o braço desce. A terceira junta, q3, produz o deslocamento radial. A coluna cinza cobre todo o curso vertical. O braço radial atravessa o carro e deixa um toco cinza de 4 cm atrás do eixo, só para mostrar que a barra passa pelo carro. |
| Esférico | A distância radial assinada do pivô ao centro do pulso é `l(2)+q3`. O braço termina nesse centro. A lança atravessa o pivô e deixa um toco cinza de 4 cm atrás dele. A extensão laranja segue a orientação do pulso até o TCP. |
| SCARA | Na base do robô, os dois elos azul e ciano ficam à mesma altura e giram no plano XY. A haste final desce da ponta do segundo elo até o centro do pulso, desliza em Z com q3 e sobra 3 cm acima do elo. Isso vale para as duas versões. Se um elo parecer inclinado, é a perspectiva: os dois elos ficam sempre na altura do topo da coluna. A de quatro juntas acrescenta a rotação do pulso em Z. A vista inicial mais alta facilita distinguir os dois elos quando o cotovelo dobra. |

No antropomórfico, um cruzamento na imagem pode ser efeito da vista. A inversa verifica em 3D se a linha central do elo entre cotovelo e pulso atravessa o interior da coluna nas poses amostradas. Se o ramo for imposto e a pose for rejeitada, consulte o resumo. A espessura desenhada é ilustrativa.

**Exemplo para a apresentação.** No ensaio do RRR de 3 GL com o plano inclinado a 45°, a coluna vai da base até 16,25 cm. Com a origem do plano a 30 cm, a reta cruza o eixo a 5,64 cm do chão, dentro da coluna. O resumo indica o bloqueio e a simulação conserva a última pose aceita nas amostras rejeitadas. Com a origem a 65 cm, a mesma reta cruza o eixo a 40,64 cm, acima do ombro. Nesse caso, a base pode manter seu ângulo enquanto o TCP atravessa o eixo.

Na projeção 2D, os três eixos locais são projetados no plano XW–ZW;
  um eixo perpendicular à vista pode aparecer como um ponto.

<details>
<summary>Tela pequena e verificação da interface</summary>

A janela usa a área disponível do monitor. Quando a tela for menor que a área
útil dos controles, aparece rolagem horizontal/vertical em vez de comprimir ou
cortar as opções. **Foco nos gráficos** libera a área lateral; legenda e mensagem
de estado ocupam faixas distintas. A disposição visual deve ser conferida no
MATLAB, incluindo escala/DPI. Para os testes de layout com janelas ocultas:

```matlab
addpath(fullfile('cinematica','codigo'))
verificar_simulador_robotica('interface')
```

</details>

## Orientação na ponta

Nas cadeias abertas, a extensão da ferramenta aponta ao longo de X local. Para abordar a superfície, a seta vermelha aponta contra a normal e a azul segue a tangente. Na Stewart a montagem é axial em Z. A seta azul segue a normal e a vermelha segue a tangente. Em ambos os casos, o produto vetorial fornece o terceiro eixo.

Em **Comparar TCP e desejado**, as setas contínuas mostram a orientação obtida pela direta e as tracejadas mostram a pedida. No PPP e no SCARA com pulso Z, só há uma rotação disponível no pulso. Um alvo pode estar dentro do espaço de trabalho e ainda exigir uma inclinação impossível.

**Por que a seta tangente muda de cor?** No arco da aula de 24/08, X acompanha a tangente e Z é a normal do plano. Escreva a tangente unitária como `t` e a normal unitária como `n`. Para a tangente perpendicular à normal, a matriz do percurso tem colunas `[t, n×t, n]`. Se houver componente numérica na direção normal, primeiro projete e normalize a tangente.

A Stewart usa essas colunas no TCP. Nos braços, o comprimento da ferramenta está em X local. A montagem aplica uma rotação fixa de +90° em torno de Y do percurso, dando as colunas `[−n, n×t, t]`. Assim a seta vermelha mostra a aproximação à peça e a azul acompanha o avanço. A origem das duas tríades coincide no ponto de contato. [Cálculo da tríade](../codigo/referencial_ferramenta.m)

<details>
<summary>Equações da tríade e tratamento de paradas</summary>

No modo Superficie, a derivada geométrica dp/ds fornece a tangente, inclusive
quando ds/dt=0 no início/fim. Com normal unitária n, definir:

```
x_T = -n
z_T = normalize(t - x_T*(x_T' * t))
y_T = normalize(cross(z_T,x_T))
z_T = cross(x_T,y_T)
R_0Td = [x_T y_T z_T]
```

A escolha de x para aproximação respeita o eixo de extensão já usado pelo modelo.
Assim a haste não fica tangente quando deveria aproximar-se normalmente da superfície.
Não confundir a tríade da trajetória com a tríade física: uma montagem real em outro
eixo exigiria transformação fixa calibrada entre flange e ferramenta.
Normal e tangente são transformadas de F para 0 antes de formar R.
Em paradas geométricas, consulta-se a tangente unilateral do percurso; se ela
não existir, conserva-se a tangente anterior projetada quando possível ou rejeita-se.
Cantos podem exigir mudança abrupta de orientação: o limite de passo articular
continua ativo. Para movimento suave, usar caminho suave ou tratar a transição
explicitamente; refinar amostras não torna um canto geometricamente suave.

</details>

## Plataforma de Stewart

1. Abra a Stewart e mantenha a geometria padrão para o primeiro teste. Use **Configuração → Ir para uma aba...** para abrir qualquer seção da lateral. A rolagem de cada aba leva até o último campo.
2. Use **Espaço de trabalho**, mesmo antes de preencher a trajetória. O campo
   **Euler inicial / corte** define a orientação fixa desse corte. O domínio
   vem das ancoragens e comprimentos máximos, não dos pontos Pi/Pf.
   O primeiro **SIMULAR** também calcula/exibe esse workspace e encerra a
   etapa 1. Só depois de examiná-lo, defina o percurso e clique em **SIMULAR**
   novamente para executar a trajetória.
3. Para o ensaio de contato, mantenha **Superfície: normal e tangente**. O modo **Manual: Euler** serve para uma orientação especificada por ângulos.
   Na Stewart, z_TCP segue a normal e x_TCP a tangente; isso corresponde a
   uma ferramenta axial Z (nas cadeias abertas, a extensão é axial X).
4. Execute **SIMULAR**. Poses com atuadores fora dos cursos, ancoragens
   móveis abaixo da base ou saltos de orientação são rejeitadas. Singularidades
   continuam sinalizadas; o workspace é aproximado e não certifica colisões.
5. Confira comparação, erro, cursos e condicionamento antes de apresentar.

O prato superior tem espessura e acompanha a pose recuperada pela direta. Cada uma das seis pernas tem uma camisa presa à ancoragem inferior e uma haste alinhada à ancoragem móvel. Na projeção XZ, o disco horizontal visto de lado aparece como um segmento. A linha amarela no gráfico do workspace delimita o corte no nível selecionado.

**Explique uma perna antes das seis.** Marque a ancoragem fixa B no disco inferior. A ancoragem P do disco superior está descrita em coordenadas locais. Para saber onde ela está vista da base, gire P pela orientação do disco e some a posição do centro. A distância desse ponto até B dá o comprimento da perna. A inversa repete essa conta seis vezes. Na direta, os seis comprimentos são conhecidos e procuramos a pose do disco que satisfaz todos ao mesmo tempo. O programa começa de uma estimativa e confere a pose recuperada, pois pode haver mais de uma montagem. [Direta e inversa da Stewart](../codigo/funcoes_stewart.m)

<details>
<summary>Ancoragens, geometria e equações de fechamento</summary>

O modelo didático utiliza raios de 0,40/0,32 m e meios ângulos de pares
20°/15°. As ancoragens superiores são associadas na ordem `[6 1 2 3 4 5]`
da lista angular, formando pernas com desvios azimutais alternados de
−25° e +25° (60° − 20° − 15°) na pose neutra. Na altura nominal de
0,416 m as pernas ficam a cerca de 23° da vertical (antes eram 29°, com
prato de 0,24 m e pares de 10°). O número de condição do Jacobiano na pose
neutra passa de 3,1 para 3,5: a plataforma continua longe da singularidade,
mas as pernas ficam mais em pé. Pernas totalmente verticais deixariam a
rotação em torno de z sem rigidez, por isso se mantém uma inclinação.
As medidas são hipóteses de bancada, não cotas de fabricação fornecidas
pelo professor.

Cada disco é um único objeto gráfico, com face preenchida e borda integradas. A base é fixa em
`{0}` e o disco móvel é centrado em `p_plataforma`, com rotação R. Não se usa
o TCP como centro quando há excentricidade. Cada perna liga `B_i` a
`p_plataforma+R*P_i`, com as ancoragens na circunferência dos discos.
`funcoes_stewart('geometria',...)` centraliza essa mesma definição para o
simulador e os testes. A permutação identifica pernas; não é a ordem de
desenho do contorno do disco.

Para o relatório cinemático, as seis restrições escalares podem ser escritas:

```
Phi_i(X,q)=||p+R*P_i-B_i||²-(L0_i+q_i)²=0, i=1,...,6.
```

Com os comprimentos positivos, cada equação contém seu próprio deslocamento de atuador. As seis restrições são independentes nas 12 variáveis de pose e deslocamento. Restam seis graus de liberdade nesse modelo reduzido. Para recuperar a pose a partir dos comprimentos, importa o posto do Jacobiano em relação ao movimento do prato.

Escreva `r_i = R P_i` e `u_i = (p + r_i − B_i)/L_i`. Derivando o comprimento, resulta `dq_i/dt = u_i · v + (r_i × u_i) · ω`, com a velocidade do centro e a velocidade angular expressas na base. Empilhar as seis linhas dá o Jacobiano das pernas. Se ele perder posto, existe um movimento infinitesimal do prato que deixa os seis comprimentos instantaneamente constantes. O indicador de condicionamento da tela usa metros e radianos e depende dessa escala.
O plano também pede Euler–Lagrange com multiplicadores para a etapa dinâmica:
essa formulação não foi implementada nesta entrega restrita à cinemática.

</details>

## Modelos dos cinco braços

Nas expressões abaixo, Tx, Ty e Tz são translações nos eixos locais. Rx, Ry e Rz são rotações pela regra da mão direita. Use l0 para a altura, a/b para comprimentos horizontais e r para alcance radial.
Os nomes correspondem aos valores de `cfg.l`, conforme a arquitetura.

| Modelo | Transformação até o fim do braço | Posição |
|---|---|---|
| PPP | Tx(q1) Ty(q2) Tz(q3) | [q1,q2,q3] |
| Cilíndrico | Rz(q1) Tz(l0+q2) Tx(q3) | [q3 cos(q1),q3 sin(q1),l0+q2] |
| Esférico | Rz(q1) Tz(l0) Ry(q2) Tx(a+q3) | [r cos(q1)cos(q2),r sin(q1)cos(q2),l0-r sin(q2)] |
| SCARA | Rz(q1) Tz(l0) Tx(a) Rz(q2) Tx(b) Tz(q3) | [a cos(q1)+b cos(q1+q2),a sin(q1)+b sin(q1+q2),l0+q3] |
| RRR | Rz(q1) Tz(l0) Ry(q2) Tx(a) Ry(q3) Tx(b) | [cos(q1)rho,sin(q1)rho,l0-a sin(q2)-b sin(q2+q3)] |

No RRR, rho=a cos(q2)+b cos(q2+q3). Os eixos móveis são X/Y/Z
prismáticos no PPP; Z rotativo e Z/X prismáticos no cilíndrico; Z/Y rotativos
e X prismático no esférico; Z/Z rotativos e Z prismático no SCARA; Z/Y/Y
rotativos no RRR. Eixos locais transformados para a base mudam com as juntas
anteriores. A tríade na extremidade do elo não implica que toda junta gire em z.

<details>
<summary>Cinemática inversa e escolha do ramo</summary>

Aplicar primeiro o recuo da ferramenta no modo com pulso.

- PPP: q=p.
- Cilíndrico: q1=atan2(y,x), q2=z-l0, q3=hypot(x,y), no ramo radial positivo.
- Esférico: h=hypot(x,y), v=l0-z; q1=atan2(y,x),
  q2=atan2(v,h), q3=hypot(h,v)-a, no ramo radial positivo.
  A mesma posição admite o par (q1+π, π−q2), importante quando a articulação
  passa de 90°. Se o curso permitir extensão total negativa, somar π à
  elevação e inverter o sinal de a+q3 também preserva a posição.
- SCARA: c2=(x²+y²-a²-b²)/(2ab); q2=±acos(c2),
  q1=atan2(y,x)-atan2(b sin(q2),a+b cos(q2)); q3=z-l0.
  Com elos iguais totalmente dobrados sobre a base, a posição deixa q1 livre.
  O programa conserva o azimute anterior para acompanhar um deslocamento vertical.
- RRR: para cada ramo de ombro, escolher rho=±hypot(x,y) e q1 coerente;
  v=l0-z; c3=(rho²+v²-a²-b²)/(2ab); q3=±acos(c3),
  q2=atan2(v,rho)-atan2(b sin(q3),a+b cos(q3)).

Rejeitar |c|>1 além da tolerância numérica. Nas singularidades, conservar a
coordenada livre anterior quando possível. Não trocar de ramo para esconder
uma falha. Para offsets não nulos, conferir a inversa contra a direta completa;
as fórmulas acima são referências nominais, não soluções gerais com offsets.
Com a montagem original, resolver R_3T=R_03' R_0Td na sequência física configurada (RRR: XYX). No contato indexado do PPP, retirar primeiro a montagem fixa da orientação pedida: R_flange,d = R_0Td Rx(β)ᵀ. O recuo do TCP até o centro do pulso usa o deslocamento físico expresso nessa flange.
PPP/SCARA possuem só um eixo adicional Z e não realizam qualquer rotação 3D.

</details>

<details>
<summary>Convenção de matrizes e recuo do centro do pulso</summary>

Vetores coluna; transformações homogêneas T_AB levam coordenadas de B para A.
T_WT=T_W0*T_03*T_3pulso*T_pulsoT. A ferramenta com pulso possui deslocamento
local d=[l_p+l_e;0;0]+e_TCP expresso na flange. Logo p_T=p_3+R_flange*d e o centro desejado é
p_3d=p_Td−R_flange,d*d. A orientação da flange coincide com a do TCP quando β=0. O alvo não deve ser usado diretamente como centro do pulso.
R_y positivo inclina o eixo x para z negativo. Esse sinal é parte da convenção,
não um defeito a corrigir apenas porque o braço aparenta subir ao contrário.
As excentricidades e1/e2/e3 pertencem aos referenciais locais dos respectivos elos.

</details>

<details>
<summary>Capítulos do livro, tabelas D-H e determinantes do Jacobiano</summary>

- **Cap. 1, seção 1.8:** graus de liberdade. Controlar posição e orientação
  arbitrárias requer capacidades distintas; um pulso axial não oferece três rotações.
- **Cap. 1, seções 1.10, 1.11 e 1.14:** configurações cartesiana/pórtico (3P),
  cilíndrica, esférica, articulada e SCARA (rígida em z); referenciais Global,
  Articulação e Ferramenta; espaço de trabalho obtido varrendo os cursos das
  juntas. Os desenhos das arquiteturas seguem a Figura 1.5. O livro chama o
  cilíndrico de PRP pela contagem de juntas; o código o nomeia RPP pela ordem
  base→ponta, com o mesmo modelo da Equação (2.33).
- **Cap. 2, seções 2.4–2.5:** vetores coluna, bases ortonormais e produtos de
  transformações homogêneas. A ordem dos produtos importa.
- **Cap. 2, seção 2.9:** posição em coordenadas cartesianas, cilíndricas e
  esféricas; a cinemática geométrica de cada arquitetura parte dessas relações.
- **Cap. 2, seções 2.10–2.11:** orientação por rotações sucessivas e combinação
  de posição/orientação. O pulso é resolvido pela rotação relativa `R03ᵀ Rd`.
- **Cap. 2, seção 2.3 (n, o, a):** o livro chama de **a** (abordagem) o eixo
  pelo qual a ferramenta chega à peça, de **o** a orientação e de **n = o × a**.
  No código a ferramenta é axial em X, então `x_TCP = a = −normal`,
  `z_TCP = o = tangente` e `y_TCP = n = z × x`. É só uma troca cíclica de
  nomes (`[x y z] = [a n o]`, determinante +1): a base é a mesma do livro.
- **Cap. 2, seção 2.12:** representação D-H. As tabelas abaixo são equivalentes
  aos modelos nominais do código, não tabelas de um robô industrial.
- **Cap. 3, seção 3.10:** o Jacobiano é obtido derivando a cinemática em relação
  às variáveis articulares. Os planejadores agora avaliam essa derivada na forma
  geométrica exata: para junta R, `Jv=a×(p−o), Jw=a`; para P, `Jv=a, Jw=0`.
  `a` é o eixo unitário da junta em {0}, `o` um ponto desse eixo e `p` o TCP.
- **Cap. 5, seção 5.2 e planejamento por polinômios/segmentos:** caminho é a
  geometria; trajetória acrescenta tempo. Os perfis atuam no avanço `s`; aplicar
  a regra da cadeia produz velocidade e aceleração ao longo da curva.

O Jacobiano geométrico relaciona `dq` a **[v;ω]**. Não confundir ω com as
três derivadas de Euler: para estas é necessária a matriz de conversão da
parametrização. DLS é uma escolha numérica de regularização da inversa;
não deve ser apresentado como garantia de convergência ou alcance.
O Jacobiano principal do TCP usa a geometria acima. Algumas consultas auxiliares, como o Jacobiano linear de um ponto intermediário nas cadeias de 3 GL e os indicadores de condicionamento no workspace dos braços, usam diferenças finitas. O programa também estima derivadas no tempo a partir das amostras.

### D-H nominal e equivalência com a implementação

A convenção é **D-H clássica**:
`A_i=Rz(theta_i) Tz(d_i) Tx(a_i) Rx(alpha_i)`.
A pose nos referenciais do programa é `T=B_DH A1 A2 A3 C_DH`.
`B_DH`/`C_DH` são rotações fixas de mudança de base/terminal, não juntas.
O eixo z de um frame D-H não precisa coincidir com o z do frame visual do elo.

Nas tabelas: `h` é altura, `a,b` são os comprimentos do braço, e cada linha é
`(theta,d,a_DH,alpha)`. Os valores estão em radianos e metros.

| Manipulador | Linha 1 | Linha 2 | Linha 3 | B_DH e C_DH |
|---|---|---|---|---|
| PPP | (0,q1,0,−π/2) | (π/2,q2,0,−π/2) | (0,q3,0,0) | B=Ry(π/2); C=[Ry(π/2)Rx(−π/2)Rz(π/2)Rx(−π/2)]⁻¹ |
| Cilíndrico | (q1,h,0,0) | (π/2,q2,0,π/2) | (0,q3,0,0) | B=I; C=[Rz(π/2)Rx(π/2)]⁻¹ |
| Esférico | (q1,h,0,−π/2) | (q2+π/2,0,0,π/2) | (0,a+q3,0,0) | B=I; C=Ry(−π/2) |
| SCARA | (q1,h,a,0) | (q2,0,b,0) | (0,q3,0,0) | B=C=I |
| RRR | (q1,h,0,−π/2) | (q2,0,a,0) | (q3,0,b,π/2) | B=C=I |

Estas tabelas não incluem `e1/e2/e3`, deslocamento do TCP ou pulso. Para
configurações com offsets, a FK completa continua usando as transformações
locais explícitas, e o Jacobiano exato usa os eixos e origens dessa mesma FK.
Para consultar a equivalência nominal numericamente, sem toolbox simbólica:
`m=modelo_simbolico_cadeia_aberta(tipo,q,l); m.TnominalDH`.

### Sinais do Jacobiano e interpretação do RRR

Defina `rho=a cos(q2)+b cos(q2+q3)` e `v=a sin(q2)+b sin(q2+q3)`.
A posição nominal do RRR é `[cos(q1)rho; sin(q1)rho; h−v]`.
Derivando cada componente em relação a `[q1,q2,q3]`:

```
J_L = [−sin(q1)rho, −cos(q1)v, −b cos(q1)sin(q2+q3);
        cos(q1)rho, −sin(q1)v, −b sin(q1)sin(q2+q3);
        0,          −rho,      −b cos(q2+q3)]
det(J_L) = +a*b*sin(q3)*rho
```

As duas primeiras linhas podem ser projetadas nas direções radial e tangente
por uma rotação de determinante +1. A expansão do determinante restante usa
`sin(q2+q3)cos(q2)−sin(q2)cos(q2+q3)=sin(q3)`, produzindo o sinal positivo.
Para a mesma ordem de juntas e a convenção Ry implementada, os determinantes são:
PPP `1`; cilíndrico `q3`; esférico `−(a+q3)^2 cos(q2)`;
SCARA `a*b*sin(q2)`; RRR `+a*b*sin(q3)*rho`.
O sinal depende da convenção, mas deve estar correto na convenção declarada.

No RRR, q2=0 deixa o braço nominal horizontal; q2 positivo gira pelo eixo Y
positivo e reduz z. O mesmo sinal vale para q3. Não trocar o sinal na animação
sem trocar também FK, IK e Jacobiano.

No PPP/SCARA com pulso Z, a **montagem axial X implementada** mantém o eixo
longitudinal da ferramenta horizontal. Isso não significa que todo SCARA físico
precise usar ferramenta horizontal: uma montagem fixa diferente pode apontá-la
verticalmente. O limite da arquitetura é não controlar inclinação arbitrária
com apenas um eixo de pulso. O programa rejeita orientações incompatíveis;
não as substitui silenciosamente por uma aproximação.

</details>

## Ensaios e relatório

O plano V2 (p. 2–3) pede **plano inclinado, elipsoide e superfície qualquer** para o antropomórfico com pulso e para a Stewart. São três tarefas em dois robôs. O comando abaixo executa as seis conferências numéricas em sequência. Durante a apresentação, abra a interface para mostrar a animação e os gráficos.

```matlab
addpath(fullfile('cinematica','codigo'))
verificar_simulador_robotica('ensaios')
```

### Como reproduzir os ensaios

Selecione o modo do plano **Vetores**. Nos dois robôs use normal `[0.119712 0 0.992809]` e direção x do plano `[0.992809 0 -0.119712]` (inclinação de 0,12 rad em torno de Y, arredondada para digitação). Selecione a orientação da ferramenta pela superfície. As medidas abaixo estão em metros.

| Campo | Antropomórfico com pulso X–Y–X | Plataforma de Stewart |
|---|---|---|
| Origem do plano em relação à base | `[0.38 0 0.29]` | `[0 0 0.416]` |
| Geometria usada no ensaio | Altura 0,30 e elos 0,45 e 0,35. Pulso 0,06 e efetuador 0,08. Excentricidades nulas. | Raios 0,40 e 0,32. Pares 20° e 15°. L0 e excentricidade do TCP nulos. |
| Juntas e cursos | Semente do braço `[0 -1.012647 2.258702]` rad. Pulso inicialmente em zero. Cursos de −π a π nas seis juntas. | Cursos de 0,28 a 0,72 nas seis pernas. Base fixa na origem. |

| Tarefa | Campos da trajetória em {F} | O que mostrar |
|---|---|---|
| **Plano inclinado** | **No plano → Reta**. Pi `[0 0 0]`, Pf `[0.035 0 0]`. | Pause no meio. A normal permanece perpendicular ao plano e a tangente aponta de Pi para Pf. |
| **Elipsoide** | **Tipo de tarefa → Elipsoide**. Centro `[0 0 0]`, semieixos `[0.05 0.04 0.03]`. UV inicial `[0 0.1]`, final `[0 0.2]`. | Compare início e fim. A normal e o referencial da ponta mudam com a curvatura. |
| **Superfície livre** | **Tipo de tarefa → Superfície livre**. Centro `[0 0 0]`. Preencha os campos x, y, z com `u`, `v`, `u^2+v^2`. Domínio UV `[-0.1 0.1 -0.1 0.1]`. Vá de `[0 0]` a `[0.035 0]`. | Mostre a expressão da superfície e a ponta seguindo o trecho do paraboloide. |

O verificador usa 41 amostras por tarefa e confere a orientação reconstruída pela direta, inclusive nos extremos do caminho. Na Stewart, a vista do workspace usa o **Euler inicial / corte** para fixar a orientação da plataforma. Durante a tarefa sobre uma superfície, a orientação varia com a normal e a tangente.

Para cada execução, anote a geometria e os limites usados. Guarde a comparação entre o movimento desejado e o obtido pela direta, os erros de posição e orientação e as amostras rejeitadas. No antropomórfico, acompanhe também os ângulos do pulso. Na Stewart, acompanhe os seis comprimentos das pernas e a pose recuperada a partir deles. Esses registros fornecem as figuras e os valores da simulação para o relatório.

<details>
<summary>O que registrar para cada manipulador</summary>

Para cada arquitetura, incluir diagrama dos eixos, medidas e limites; deduzir as
matrizes acima; desenvolver todos os ramos da inversa; explicar singularidades;
apresentar um caso válido, um fora do alcance e um próximo de singularidade.
Comparar direta(inversa(alvo)) com posição e orientação pedidas. Mostrar q(t),
erros, comprimentos dos elos e ausência de saltos. Para 3/4 GL explicar quais
componentes de orientação não são controladas. Esses resultados devem vir da
execução, não de uma afirmação de que todo manipulador já foi validado.

</details>

### Conferência antes da apresentação

Na pasta raiz, execute os comandos abaixo. O primeiro torna o verificador disponível antes de abrir a interface.

```matlab
addpath(fullfile('cinematica','codigo'))
verificar_simulador_robotica
```

Para executar só os seis ensaios do plano, use `verificar_simulador_robotica('ensaios')`. O modo `geometria` confere cortes, elos e referenciais. O modo `ambiente` confere os recursos da instalação.

O modo `verificar_simulador_robotica('interface')` também exercita janelas ocultas. Confira no monitor da apresentação a legenda, a rolagem, o movimento e a comparação entre alvo e ponta. A auditoria em Python verifica fórmulas de referência. Os gráficos e erros que entram no relatório devem vir de uma execução do projeto no MATLAB.

### O que levar para o relatório desta etapa

Para cada braço, salve uma imagem da postura com os referenciais, registre as medidas e apresente a direta e pelo menos uma solução da inversa para o mesmo alvo. Para os seis ensaios do V2, registre a comparação do TCP e o maior erro de posição e orientação. Na Stewart, inclua o gráfico dos comprimentos e identifique as seis restrições de fechamento. Guarde o corte do workspace com a orientação e o nível do plano visíveis.

O V2 também descreve a entrega final de dinâmica e controle. Ela pede Euler–Lagrange com multiplicadores para a Stewart e CAD, Simulink, ganhos, torques e *scopes* para o antropomórfico. A etapa apresentada neste guia cobre a cinemática. Os gráficos de pose recuperada verificam o modelo geométrico.

## Onde encontrar cada assunto

No MATLAB, abra o arquivo indicado na tabela abaixo e use **Ctrl+F** para
`SE O PROFESSOR PERGUNTAR` ou `TEORIA`. Todos os arquivos `.m` possuem
um cabeçalho que explica seu papel; os blocos matemáticos principais também
explicam as equações junto às contas. Nos arquivos de cores, janelas e leitura,
o comentário esclarece que se trata de suporte, não de uma teoria cinemática.

| Pergunta | Arquivo/função a mostrar |
|---|---|
| “Onde está a direta deste robô?” | `fk_cadeia_aberta`, selecione o nome do braço no `switch`. Para a pose com pulso, mostre também `fkTotal`. |
| “Como encontrou os ângulos?” | `ikModelo`/`resolverModelo`; RRR: `sementesAnaliticas`/`ikNumerica`. |
| “Como tratou os vários ramos?” | `selecionarContinua` e `ikBase` em `planejar_manipuladores_6gl`; `ikNumerica` no RRR 3 GL. |
| “Como a ferramenta segue a superfície?” | `referencial_ferramenta`; na Stewart, `rotacao_superficie` em `funcoes_stewart`. |
| “De onde vêm as velocidades?” | Jacobianos nos planejadores; `jacobiano_stewart` para as pernas; `pose_caminho` para a orientação desejada. |
| “Como calcula o espaço de trabalho?” | `superficies_workspace`/amostragem; Stewart: `dominio_workspace` em `funcoes_stewart`. |
| “Como sabe se a inversa acertou?” | Comparar a pose da direta com a pedida, conferir os erros e `resumo_validacao`. |
| “Isso é dinâmica ou controle?” | Não nesta entrega. Perfil temporal e Jacobiano descrevem movimento; não calculam forças ou torques. |

Para consultar no Command Window, por exemplo: `help funcoes_stewart`.
Os comentários são uma orientação de leitura, não substituem estudar a dedução.
O roteiro deste guia reúne as fórmulas nominais e aponta as limitações com offsets.

<details>
<summary>Mapa dos 24 arquivos MATLAB por função</summary>

| Assunto | Arquivos MATLAB (nomes sem a extensão .m) |
|---|---|
| Abertura e interface (6) | `app_robotica_cinematica` na raiz inicia o programa. `app_simulador_robotica`, `app_cadeias_abertas_com_pulso` e `app_stewart` controlam as telas. `JanelasRobotica` e `PaineisRobotica` reúnem os controles gráficos em seções. |
| Modelos e solução da cinemática (7) | `fk_cadeia_aberta`, `modelo_simbolico_cadeia_aberta`, `planejar_cadeia_aberta_plano`, `planejar_antropomorfico_plano`, `planejar_manipuladores_6gl`, `planejar_rrr_robusto`, `funcoes_stewart`. |
| Trajetória e orientação da ferramenta (5) | `Trajetorias` reúne catálogo, perfil de tempo, proposta de alternativa e ajuste da duração. `caminho_plano`, `caminho_superficie`, `referencial_ferramenta` e `interpolar_orientacao` fornecem posição e orientação. |
| Espaço de trabalho e alcance (2) | `GeometriaWorkspace` reúne amostragem, malha, cortes e recorte do plano. `visualizar_workspace` exibe o resultado. `envoltoria_esferica_rrr` e `diagnosticar_alcance_rrr` tratam da geometria do antropomórfico. |
| Parâmetros e conferência (4) | `referencias_bancada`, `validar_entradas_cinematicas`, `resumo_validacao` e `verificar_simulador_robotica`. O modo **ambiente** do verificador confere a instalação. |

Para chamadas diretas em scripts, as rotinas de catálogo, proposta e ajuste temporal agora são `Trajetorias.catalogo(...)`, `Trajetorias.propor(...)` e `Trajetorias.retemporizar(...)`. Os argumentos e os resultados dessas três operações são os mesmos.

</details>

## Fontes para o relatório

As referências ficam registradas aqui para não depender da memória do chat.
Na redação final, conferir autor, título completo, edição e ano dos capítulos
fornecidos; esses dados bibliográficos ainda não foram confirmados.

| Material | Uso no trabalho |
|---|---|
| Cap. 1 — Fundamentos (PDF enviado) | Conceitos e definições de robótica. |
| Cap. 2 — Análise de Posição (PDF enviado) | Referenciais, rotações, transformações homogêneas e cinemática direta/inversa. |
| Cap. 3 — Movimentos e Velocidades Diferenciais (PDF enviado) | Jacobianos, velocidades e orientação diferencial. |
| Cap. 5 — Planejamento de Trajetórias (PDF enviado) | Caminho geométrico e perfis temporais. |
| Plano de atualização de robótica v2 (PDF enviado), pp. 1–4 | Recorte dos manipuladores simples, referencial da ferramenta, Stewart e espaço de trabalho. |
| Cap. 4 — Análise Dinâmica e Forças (PDF enviado) | Reservado para a etapa posterior de dinâmica; não fundamenta forças/torques nesta entrega cinemática. |

### Fontes dimensionais

- [Universal Robots — descrição UR5e, revisão fixa](https://github.com/UniversalRobots/Universal_Robots_ROS2_Description/blob/0eb1a861f7772fceb38510d90fa2f98ec668070c/config/ur5e/default_kinematics.yaml):
  escala do RRR `[0.1625 0.425 0.3922]` m; não significa que o modelo
  Z-Y-Y com pulso XYX reproduza o UR5e industrial.
- [Universal Robots — descrição UR3e](https://github.com/UniversalRobots/Universal_Robots_ROS2_Description/blob/master/config/ur3e/default_kinematics.yaml):
  escala compacta `[0.15185 0.24355 0.2132]` m. A revisão consultada está
  preservada no [registro da fonte](https://github.com/BlackLotus127/Dinamica_Cinematica/blob/d0e11ca23b044490d4dc08578c482756041305a6/cinematica/docs/historico/evidencias/ur3e_default_kinematics_20261125.yaml).
- [igus — Gantry Robots](https://www.igus.com/automation/gantry-robots):
  referência de cursos XYZ de até 800 × 800 × 500 mm. A origem de coordenadas,
  ferramenta e limites do demonstrador continuam sendo escolhas didáticas.
- [Yamaha — YK-XE, especificações](https://global.yamaha-motor.com/business/robot/lineup/ykxg/yk-xe/spec/):
  referência de comprimentos 235/275 mm do YK510XE-10 para o SCARA.
  Os demais parâmetros não devem ser atribuídos ao fabricante sem conferência.
- [Manual UR5e, versão 5.8](https://github.com/BlackLotus127/Dinamica_Cinematica/blob/d0e11ca23b044490d4dc08578c482756041305a6/cinematica/docs/fontes/99404_UR5e_User_Manual_en_Global.pdf) e
  [tabela D-H oficial fornecida em PDF](https://github.com/BlackLotus127/Dinamica_Cinematica/blob/d0e11ca23b044490d4dc08578c482756041305a6/cinematica/docs/fontes/Universal%20Robots%20-%20Par%C3%A2metros%20DH%20para%20c%C3%A1lculos%20de%20cinem%C3%A1tica%20e%20din%C3%A2mica.pdf): materiais de consulta
  preservados por links fixos, sem cópias adicionais na pasta de entrega.

Os modelos cilíndrico, esférico e Stewart usam hipóteses didáticas identificadas;
não há uma especificação industrial validada para apresentá-los como réplicas.
As fontes dimensionais não certificam massas, limites, velocidades ou dinâmica.
