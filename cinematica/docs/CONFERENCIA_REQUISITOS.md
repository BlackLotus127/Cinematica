# Conferencia do escopo academico

> **Estado consolidado nesta conversa:** a usuária executou o checkcode completo
> e a suíte numérica até “todos os robôs passaram”, após a restauração do arquivo
> serial. A auditoria independente e o parser/lint dos 53 M foram repetidos.
> Para o estado atual, consulte [AUDITORIA_CONSOLIDADA.md](AUDITORIA_CONSOLIDADA.md)
> e [ROTEIRO_TESTE_COMPLETO.md](ROTEIRO_TESTE_COMPLETO.md).
> As seções abaixo preservam registros anteriores e suas pendências da época;
> não significam que a última execução numérica ainda esteja pendente.
> Inspeção visual permanece necessária; jerk de juntas/TCP e convenção de
> intervalos na Stewart são interpretações a confirmar.


> Revisao de 25/11/2026: correcoes diferenciais/continuidade 3 GL, orientacao
> e referencia mundial Stewart, avisos globais persistentes e teto de recursos.
> Ver AUDITORIA_CALCULOS_E_AVISOS.md. 53 M; execucao MATLAB ainda pendente.


> Atualizacao posterior em 24/11/2026: ajuste temporal uniforme, limites
> amostrados informados, busca limitada de alternativas com escolha explicita,
> comparacao/restauracao do pedido original e recorte Stewart implementados.
> Veja ASSISTENCIA_PLANEJAMENTO.md para uso, limites e testes. 51 arquivos M.
> Escalas PPP/SCARA receberam fontes oficiais; RPP/RRP/Stewart continuam
> didaticos. Execucao MATLAB/GUI e benchmark ainda pendentes.


## Referencia e conclusao

Base: texto inicial enviado pela usuaria, intitulado **PROJETO MATLAB —
SIMULADOR DE ROBOTICA**, confrontado com os 51 arquivos M, os verificadores,
o roteiro vigente e as anotacoes historicas. A usuaria confirmou nesta
conferencia que esse texto sera a referencia por enquanto; consultara suas
anotacoes depois. Nao e uma certificacao de atendimento a uma rubrica
formal diferente que ainda nao foi fornecida.

O nucleo cinematico esta implementado. Nao se deve afirmar atendimento
integral sem ressalvas: a discretizacao da Stewart usa outra convencao,
a interface reorganizada ainda exige conferencia no MATLAB, e a aplicacao
de DLS nao equivale a contornar qualquer singularidade e a validacao
visual/desempenho da ultima copia no MATLAB ainda esta pendente.

“Implementado” abaixo significa localizado no codigo, nao aprovado por
execucao da versao atual no MATLAB neste ambiente. Os relatos anteriores
sem erros se referem as copias entao executadas pela usuaria.

## Matriz de rastreabilidade

| Item do texto inicial | Situacao encontrada | Evidencia e limite |
|---|---|---|
| PPP, cilindrico RPP, esferico RRP, SCARA, antropomorfico | Implementado | `fk_cadeia_aberta`, tres planejadores e seletor da interface. |
| 3 GL; PPP/SCARA 4 GL; demais com pulso 6 GL | Implementado | `planejar_manipuladores_6gl`; 4 GL nao controla orientacao arbitraria de 6 GL. |
| Stewart 6-UPS | Implementado | `app_stewart`, `funcoes_stewart`, `resolver_direta_stewart`. Modelo cinematico, sem restricoes volumetricas/passivas completas. |
| Central unica e atalhos antigos | Implementado | `app_simulador_robotica`, tres atalhos preservados. |
| {W}, {0}, {F}, transformacoes e Euler ZYX | Implementado | Planejadores, `rotW`, transformacoes exibidas; testes de plano inclinado e convencao Euler. |
| Plano por normal/x, Euler ou tres pontos | Implementado | Interfaces e ortogonalizacao; pontos colineares rejeitados. |
| Caminhos em z_F=0 e conversao para W | Implementado | `caminho_plano` e transformacoes dos planejadores. |
| Reta, polilinha, arco e circunferencia | Implementado nas duas familias | Catalogo planar compartilhado com 12 percursos, separado das cinco superficies; execucao da expansao Stewart pendente no MATLAB. |
| Tabela/importacao/cliques no plano | Implementado nas duas familias | Lista numerica, readmatrix e ginput; curvas variaveis usam spline C2. Testar o novo fluxo Stewart no MATLAB. |
| N intervalos -> N+1 amostras | Implementado nas cadeias abertas; diferente na Stewart | Stewart usa `d.N` como numero de amostras e `linspace(0,d.T,d.N)`. Nao confundir as duas entradas. |
| Perfis cubico, quintico, setimo e LSPB | Implementado nas duas familias | Perfis dos planejadores; LSPB temporal nao e a geometria reta-parabola-reta. |
| Arranque/jerk | Implementado para o perfil temporal | `jerk` do parametro temporal, unidade 1/s^3. Nao e automaticamente jerk cartesiano m/s^3 ou articular rad/s^3 de cada junta. |
| q, dq, ddq; velocidades/aceleracoes lineares e angulares | Implementado | Planejadores e abas de juntas, TCP, elos/pontos; Jdot participa da aceleracao. |
| Matrizes T01/T12/T23/T03/TTCP/TW0/TWF | Implementado, conforme familia | Campos de saida e aba Matrizes; Stewart usa transformacoes base-plataforma/TCP, sem inventar cadeia serial T01/T12/T23. |
| Ombro/cotovelo em RRR, com e sem pulso | Implementado | Seletores, IK especializada e `planejar_rrr_robusto`; restricoes de ramo podem tornar a tarefa inviavel. |
| e1/e2/e3/eTCP no RRR | Implementado como translacoes locais | FK/IK/Jacobiano; nao modelam desalinhamentos angulares de fabricacao. |
| Pulso XYX do RRR; Z axial PPP/SCARA; sequencias editaveis restantes | Implementado | `planejar_manipuladores_6gl`; arquitetura fisica de pulsos cilindrico/esferico ainda depende da confirmacao didatica. |
| l_p/l_e, flange, recuo da ferramenta e orientacao do TCP | Implementado | IK recua ferramenta orientada; TCP, centro do pulso e flange sao pontos distintos. |
| Limites articulares e celula de producao | Implementado por amostragem | `indices_invalidos`, `indices_fora_sala`; nao e verificacao de colisao de todo o volume do robo. |
| Comparacao entre solicitado e FK realizada | Implementado | Graficos de erro e comparacao; direta Stewart recuperada pelas pernas. Erro numerico minimo nao comprova desempenho fisico. |
| Distinguir singularidade de falta de alcance | Implementado | sigma/condicao, diagnostico da casca RRR, amostras reprovadas e retencao da pose. |
| DLS proximo de singularidade | Implementado em inversoes/solvers especificos | Nao e algoritmo universal de desvio de obstaculos/singularidades. Nem todo ponto sinalizado em vermelho foi resolvido usando DLS; existe IK analitica e rejeicao. |
| Nao ligar trilha atraves de pontos invalidos | Implementado | NaN na trilha completa, inclusive quando a apresentacao pula quadros. |
| Workspace por FK, limites, offsets e indicadores de singularidade | Implementado com aproximacoes explicitas | Amostragem, cascas por arquitetura, projecoes e secoes; cascas exatas somente sob as hipoteses declaradas. |
| Workspace com pulso e Stewart como corte translacional | Implementado | Nao e todo o espaco 4D/6D de poses; postura/orientacao fixada deve acompanhar a figura. |
| Tema escuro, grades, rolagem, botoes fixos e documentacao organizada | Implementado estruturalmente | Helpers de layout/documentacao; aparencia em DPI/zoom/resolucoes reais ainda requer conferencia MATLAB. |
| Referenciais {0}/{3}, cores e pulso sem excesso de eixos | Implementado com opcao adicional solicitada depois | Seletor permite essenciais ou completos {0}/{1}/{2}/{3}; nao foram removidos os referenciais apos a reclamacao da usuaria. |
| Simular, pausar/continuar, reiniciar, camera | Implementado | Timers e handles reutilizados; a ultima otimizacao de movimento e abertura ainda nao tem benchmark MATLAB. |
| Nao apagar timer dentro do TimerFcn; callbacks antigos inofensivos | Protecoes presentes; garantia de runtime pendente | Cadeia aberta usa token; Stewart usa handlers proprios e StopFcn de limpeza. Conferir fechamento/retomada na ultima versao, sem declarar ausencia universal de corridas. |
| Erros acessiveis e arquivos de diagnostico | Implementado | Texto selecionavel/rolavel e `robotica_ultimo_erro.txt`; versao atual precisa ser instalada para usar as correcoes. |
| Importacao .mat do professor | Implementado com esquema flexivel | `ler_mat_professor`; nomes alternativos usuais. Compatibilidade com um arquivo real ainda nao fornecido nao esta comprovada. |
| Verificadores globais e Code Analyzer | Implementado | Cobertura de todos os 51 M; checkcode MATLAB nao foi executado aqui. |

## Correcao encontrada nesta conferencia

O Resumo tinha um bloco de validacao de resultados condicionado a
`temResultado=true`, mas os chamadores usavam apenas false. A simulacao
agora chama esse bloco depois de calcular e desenhar as saidas. O formatador
de vetores do Resumo tambem passa a mostrar todas as componentes de q,
incluindo as juntas do pulso em 4/6 GL, em vez de truncar para tres.
Configuracoes ainda nao simuladas continuam identificadas como tal.

## Anotacoes posteriores e livro: nao confundir com escopo concluido

- A foto do quadro confirmou superficies de tarefa espaciais como parte
  do escopo: esfera, calota, elipsoide, toroide e superficie qualquer.
  **Agora implementadas no codigo**, com curva UV e superficie livre
  parametrizada nas duas familias; execucao/GUI MATLAB ainda pendentes.
  Formulas e limites em `SUPERFICIES.md`. Casca do workspace continua
  distinta da superficie de tarefa.
- Dinamica completa do capitulo 4 (M, C, g, torques, inercia), relacao de
  forcas J^T F como ferramenta de analise, motores/PWM/ponte H: **nao
  implementados**. Massas e centros de massa nao substituem essa camada.
  O livro abordar esses assuntos nao prova que o professor os exigiu aqui.
- Limites fisicos de velocidade/aceleracao por junta, colisao e restricoes
  mecanicas de todas as juntas passivas: **nao implementados**.
- DH generico editavel para montar qualquer robo e modelos industriais
  certificados: **nao implementados**. Ha transformacoes dos modelos
  definidos, expressoes nominais e referencia dimensional identificada.
- Biblioteca completa de fabricantes para cada arquitetura: **nao
  implementada**. A escala UR5e nao transforma o modelo XYX num UR5e real.
- Desvio automatico universal: **nao implementado**. Ha selecao de ramos,
  refinamento limitado e amortecimento; um destino sem alcance continua
  sem solucao. O atalho afastado altera explicitamente a tarefa.

Esses itens nao foram adicionados como obrigacoes novas. Devem ser
confrontados com as anotacoes da usuaria quando ela as consultar.

## Evidencia e proximos passos

Analise de sintaxe/lint dos 51 arquivos e auditoria independente repetidas
apos a correcao do Resumo. Referencias independentes nao executam MATLAB.
Nao ha nova aprovacao visual nem de desempenho nesta conferencia.

Para concluir a aceitacao academica: conferir se N significa intervalos
ou amostras na Stewart; executar caminhos/importacao nas duas familias;
e confirmar se jerk pedido e do perfil ou das juntas/TCP.
Validar a copia atual no MATLAB, com valores padrao e alterados, trajetoria
viavel e inviavel, pausa/retomada/final, fechamento, resolucao e zoom.
