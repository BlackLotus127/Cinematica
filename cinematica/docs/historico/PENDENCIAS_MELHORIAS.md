# Pendências e melhorias — Simulador de Robótica

Lista viva das melhorias levantadas para o projeto unificado (manipuladores de cadeia aberta e plataforma de Stewart).

## Já atendido

- Posições dos referenciais, juntas, elos e ponto terminal nas cadeias abertas.
- Centros de massa dos elos e centro de massa total nas cadeias abertas.
- Trajetória no plano, vetores normal e tangente, orientação por vetores ou por Euler ZYX.
- Perfis temporal cúbico, quinta, sétima ordem e LSPB, com gráficos de posição, velocidade, aceleração e jerk quando aplicável.
- Comparação entre trajetória desejada e realizada, incluindo indicação de amostras inviáveis.
- Proteção contra raízes complexas para poses fora do espaço alcançável.
- Definição do plano por três pontos não colineares (`P1`, `P2`, `P3`) nas cadeias abertas e na Stewart. O app calcula `O_F=P1`, `x_F=P2-P1` e `n_F=(P2-P1)x(P3-P1)`; falta apenas a validação de execução no MATLAB.
- Stewart: gráfico de posição separado do gráfico de Euler ZYX, com orientação desejada comparada à recuperada pela cinemática direta.
- Situação da trajetória explícita nos dois apps: aprovada, aprovada com alerta de singularidade ou reprovada para a célula de produção.
- Stewart: corte do espaço de trabalho diferencia, por cor, poses seguras, poses próximas do limite de singularidade e poses rejeitadas pela condição do Jacobiano.
- Stewart: as abas de Equações, Resumo e Ajuda informam a tangente inicial/final do caminho e a relação de perpendicularidade com a normal do plano.
- Stewart: massas da base e da plataforma, centros de massa simplificados e gráficos individuais dos pontos `B_i`, `A_i`, centro móvel e ponto terminal.
- Cadeias abertas: espaço de trabalho classifica a nuvem por margem de singularidade usando `sigma_min(J)` (azul, laranja e vermelho).
- Cadeias abertas: caminhos planares disponíveis na interface: reta, polilinha por lista de pontos, arco por três pontos e circunferência; todos permanecem em `z_F=0`.
- Modelo simbólico nominal exportável em texto para PPP, RPP, RRP, SCARA e RRR, apresentado também na aba Equações. A validação de execução no MATLAB ainda é necessária.
- Verificador das cadeias abertas cobre o planejador completo, em plano inclinado, para reta, polilinha, arco e circunferência. Ele confere extremos, permanência no plano, dados finitos e reprodução exata no PPP.

## Anotações adicionais — fora do foco imediato

- **Pulso/4–6 GL:** esta etapa deixou de ser pendência. O pacote atual
  mantém os cinco manipuladores no modo sem pulso (3 GL) e também oferece
  PPP/SCARA com 4 GL e cilíndrico/esférico/antropomórfico com 6 GL. O RRR
  usa pulso `X-Y-X`; os comprimentos `l_p` e `l_e`, limites e postura
  inicial podem ser editados na interface. Uma ferramenta física com
  geometria, massa e colisão continua fora do escopo atual.
- **Trajetória por pontos e curvas:** a polilinha por lista já pode receber tabela importada (`.xlsx`, `.xls`, `.csv` ou `.txt`) ou pontos clicados no plano 2D. A curva interpolada cúbica C2 foi adicionada aos manipuladores abertos, com validação MATLAB ainda pendente nesta revisão; veja PLANO_PROXIMAS_ETAPAS.md. Elipse, triângulo/quadrado/hexágono regulares e polilinha com paradas foram adicionados aos manipuladores abertos, ainda pendentes de validação MATLAB. Polígonos arbitrários e curvas periódicas livres continuam como extensões futuras.
- **Datasheets:** futura biblioteca de parâmetros reais (medidas, limites articulares, velocidades e acelerações) para modelos de robô escolhidos; não substituir os valores didáticos sem identificar um fabricante/modelo.
- **Pulsos/ferramentas:** futura etapa de estudo por aplicação (antropomórfico, paletização, SCARA etc.). A ferramenta ainda não será modelada.
- **Superfícies (calota, elipsóide, toroide):** futura etapa de planejamento geométrico; requer definição matemática, restrições de alcance/colisão e uma interface específica.

### Estudo futuro: pulso por manipulador e paletização

- A escolha de pulso depende da orientação exigida pela tarefa, não apenas do tipo de robô.
- **Antropomórfico RRR:** candidato natural a pulso esférico `RRR` (três eixos concorrentes), formando um robô de 6 eixos com desacoplamento aproximado entre posicionamento e orientação.
- **SCARA:** normalmente basta um pulso de 1 eixo em torno de `z` para orientar peças no plano; não priorizar pulso de 3 GL.
- **Cartesiano/cilíndrico/esférico:** receberiam 1, 2 ou 3 eixos rotativos somente se a aplicação pedir orientação da peça.
- **Paletização:** estudar como modelo próprio. Em tarefas de caixas mantidas verticais, a arquitetura típica é 4 eixos e um pulso de rotação em torno da vertical; 5 ou 6 eixos só se houver necessidade de inclinar/orientar a carga livremente.
- **Stewart:** a própria plataforma já controla pose; normalmente não requer pulso separado.

### Sequência indicada no quadro para trajetórias e superfícies

**Etapa planar `{F}`:** reta, várias retas (polilinha), arco, círculo, forma variável/curva interpolada e figuras fechadas regulares. Os pontos devem poder ser fornecidos por tabela e, posteriormente, selecionados por mouse.

**Etapa espacial:** esfera, calota esférica, superfície genérica parametrizada, elipsóide e toroide. Estas superfícies devem ser implementadas somente depois de validar o planejamento planar; cada uma precisará de sua parametrização, intervalo de parâmetros, orientação/tangente e teste de alcançabilidade.

## Auditoria conceitual das anotações de aula

### Válido e já coberto

- Cinemática direta/inversa, referenciais, medidas, variáveis articulares `q`, `dq`, `ddq`, velocidades/acelerações, Jacobiano, espaço de trabalho, limites e comparação entre trajetória desejada e realizada.
- Plano `{F}`, vetor normal, reta pertencente ao plano (`z_F=0`), vetor tangente e célula de produção `{W}`.
- Perfis cúbico, quinta, sétima e LSPB; 100 intervalos geram 101 amostras.
- Para Jacobiano quadrado, `det(J)=0` caracteriza singularidade; `cond(J)` e `sigma_min(J)` são os indicadores numéricos mais robustos já usados pelo app.

### Válido, mas apenas se houver exigência didática

- Gráficos separados de velocidade angular por elo, além dos já existentes por junta e ponto terminal.
- Bibliotecas de parâmetros de robôs reais baseadas em datasheets identificados.
- Trajetórias por tabela/mouse e curvas geométricas, incluindo controle de continuidade e velocidade nula nos pontos de parada.

### Conceitos que não devem ser tratados como regra do simulador

- Estar fora do espaço de trabalho **não é** o mesmo que estar em singularidade: fora do alcance pode tornar uma solução geométrica inexistente; singularidade é perda de posto do Jacobiano em uma pose alcançável.
- “Somente o antropomórfico passa por todas as superfícies” não é uma regra geral. A capacidade depende de alcance, juntas, orientação requerida, obstáculos e tarefa; SCARA e cartesiano são adequados para outros conjuntos de superfícies.
- O plano 2D exibido deve ser chamado de **projeção** ou **seção**, conforme a construção. Uma projeção não é automaticamente uma seção física do volume.
- PWM, ponte H, servo e dinâmica de atuadores pertencem à camada de acionamento/controle, além do escopo cinemático atual.

## Base nos capítulos fornecidos

- **Cap. 1 - Fundamentos:** sustenta terminologia, graus de liberdade, manipuladores industriais, aplicação e célula de produção.
- **Cap. 2 - Cinética/posição:** sustenta referenciais, transformações, posição/orientação, cinemática direta e inversa, ponto terminal e deslocamentos/excentricidades.
- **Cap. 3 - Movimentos diferenciais:** sustenta `q`, `dq`, velocidade linear/angular, Jacobiano, aceleração e leitura de singularidade.
- **Cap. 4 - Dinâmica e forças:** sustenta massas/centros de massa, forças, torques e inércias. O app atual mostra massa/centro de massa nas cadeias abertas, mas ainda não é um simulador dinâmico de torque ou de acionamento.
- **Cap. 5 - Planejamento:** sustenta a distinção entre percurso e trajetória, planejamento em espaço cartesiano/articular, discretização, perfis temporais e comparação entre movimento solicitado e realizado.

## Observações conceituais para a apresentação

- Perfil de ordem maior não reduz vibração automaticamente. A suavidade nos extremos melhora porque reduz descontinuidades nas derivadas; aumentar o tempo total diminui picos de velocidade, aceleração e jerk e tende a reduzir a excitação de vibrações.
- Se a trajetória solicitada sair do espaço alcançável, o simulador não usa valores complexos: registra a inviabilidade e mostra a diferença entre o caminho desejado e o que foi possível realizar.


## Continuidade RRR 6 GL

O padrão de extensão de 20 cm da interface era inviável em parte do
caminho; foi corrigido para 14 cm. A IK agora compara deslocamentos físicos,
considera os dois ombros e trata o pulso XYX singular; a orientação usa
menor rotação em SO(3). Saltos propostos são reprovados, sem torcer o
modelo. Veja `AUDITORIA_CONTINUIDADE_RRR_6GL.md` para evidências,
limitações e regressões MATLAB ainda pendentes de execução.
