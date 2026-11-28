# Próximas etapas — após a auditoria final

## Pronto para uso e apresentação

- Central única com cadeia aberta sem pulso (3 GL), cadeia aberta com
  pulso (4/6 GL) e plataforma Stewart 6-UPS.
- Planejamento no plano `{F}`: reta, polilinha por lista/importação/clique,
  arco e circunferência; perfis cúbico, quíntico, sétimo e LSPB.
- FK, IK, limites, excentricidades, centro de massa, Jacobiano,
  singularidade, comparação desejada/real, espaço de trabalho e gráficos.
- Proteções de regressão para tela pequena, rolagem, tamanho da janela de
  workspace, cores dos gráficos, timer e abertura dos dois simuladores.

## Melhoria implementada — pendente de validação MATLAB

**Curva suave por tabela de pontos nos manipuladores abertos 3/4/6 GL.**
A interface oferece `polilinha` ou `curva interpolada (spline C2)`, usando
os mesmos pontos digitados, importados ou marcados no plano `{F}`.

- Spline cúbica interpoladora not-a-knot, parametrizada pela distância
  acumulada entre pontos; dois pontos dão uma reta, três uma parábola.
- Continuidade C2 nos nós: posição, primeira e segunda derivadas contínuas.
  Não impõe parada nos pontos e não garante jerk contínuo. O perfil
  temporal continua independente; o parâmetro não é comprimento de arco exato.
- Pode ultrapassar os segmentos da polilinha. As amostras geradas passam
  pelos verificadores existentes de alcance, limites, célula e singularidade;
  a amostragem não garante viabilidade entre amostras.
- Listas não finitas, fora do plano ou com pontos consecutivos repetidos
  são rejeitadas. Curva fechada periódica ainda não é uma opção.
- Importação e cliques preservam a escolha de curva interpolada.
- A Stewart mantém o planejador atual; esta opção foi integrada apenas
  aos manipuladores abertos.

Foram adicionados testes de interpolação, continuidade, derivadas, entradas
inválidas, plano inclinado e reprovação por célula/limites, além da integração
nos cinco robôs com e sem pulso. **Ainda não executados no MATLAB nesta revisão.**
Execute `verificar_codigo_simulador` e `verificar_simulador_robotica`, depois
abra a central e compare polilinha e curva usando a mesma lista de pontos.
A confirmação anterior de testes sem erros se refere à versão anterior.

## Segunda melhoria implementada — pendente de validação MATLAB

Nos manipuladores abertos de 3/4/6 GL:

- **Elipse:** `C` é o centro; `Pi-C` e `Pf-C` são semieixos
  perpendiculares e não nulos. O caminho começa e termina em `Pi`;
  `Pf` define o segundo semieixo, não o destino. Derivadas analíticas.
- **Triângulo, quadrado e hexágono regulares:** `C` é o centro e `Pi`
  o primeiro vértice. `Pf` é ignorado. Percurso anti-horário em `{F}`,
  com fechamento automático e paradas nos vértices.
- **Polilinha com paradas:** mesmos pontos/importação/cliques da polilinha,
  mas uma interpolação quíntica local zera as duas primeiras derivadas
  do percurso em cada vértice. Mantém os segmentos retos e continuidade
  C2, sem garantir jerk contínuo. A divisão do parâmetro entre segmentos
  é proporcional aos comprimentos; não representa velocidade uniforme.

As paradas são da posição cartesiana desejada. No modo com pulso, a
orientação segue o perfil global e pode continuar mudando durante uma
parada de posição. A amostragem temporal pode não coincidir exatamente
com os instantes dos vértices. Figuras fechadas retornam à posição inicial;
para fechar a pose completa, use orientações inicial/final iguais.

Ajuda da interface e testes foram ampliados para equação da elipse,
fechamento, lados iguais, derivadas, condições de parada, entradas inválidas
e integração em todos os manipuladores com e sem pulso. A Stewart não
foi alterada. Validação MATLAB e visual permanecem pendentes.

A análise de sintaxe dos seis arquivos MATLAB alterados passou com
MISS_HIT. Uma conferência numérica independente em Python verificou
as fórmulas de spline, elipse, lados regulares e derivadas das paradas;
essa conferência não foram executados os arquivos MATLAB. As abas
Equações/Resumo tratam derivadas nulas nos extremos sem divisão por zero.

## Etapas posteriores, dependentes de escopo

- Figuras planas adicionais: polígonos com número arbitrário de lados,
  curvas livres fechadas periódicas e regras de suavização de cantos.
- Superfícies 3D: esfera, calota, elipsóide, superfície parametrizada e
  toroide, cada uma com parametrização, orientação/tangente e teste de
  alcançabilidade.
- Biblioteca de robôs reais por datasheet: só deve ser criada depois de
  escolher fabricante e modelo, para não misturar parâmetros didáticos com
  parâmetros industriais.
- Dinâmica completa e acionamento: torques, inércias, gravidade, motor,
  PWM e ponte H exigem o modelo dinâmico e ficam além da cinemática atual.
- Colisão e uma ferramenta física: requerem geometria volumétrica e regras
  de colisão; `l_e` hoje representa apenas a extensão cinemática final.

## Confirmação didática recomendada

Antes de mudar a arquitetura dos pulsos, confirmar com o professor as
sequências de eixos esperadas para o cilíndrico e o esférico. O
antropomórfico usa `X-Y-X` conforme a anotação recebida; os outros possuem
valores padrão editáveis, mas a sequência física final depende do desenho
escolhido para o pulso.

## Auditoria de layout desta atualização

Foram adicionados canvas roláveis aos três apps, posicionamento seguro
para monitores secundários e tema escuro explícito nos controles.
Veja `AUDITORIA_ATUALIZACAO_E_LAYOUT.md`. O teste gráfico
`verificar_layout_responsivo` foi preparado, mas ainda não executado.
A matemática da Stewart foi preservada; sua apresentação visual foi ajustada.

## Continuidade RRR 6 GL

O padrão de extensão de 20 cm da interface era inviável em parte do
caminho; foi corrigido para 14 cm. A IK agora compara deslocamentos físicos,
considera os dois ombros e trata o pulso XYX singular; a orientação usa
menor rotação em SO(3). Saltos propostos são reprovados, sem torcer o
modelo. Veja `AUDITORIA_CONTINUIDADE_RRR_6GL.md` para evidências,
limitações e regressões MATLAB ainda pendentes de execução.
