# Auditoria de plano e superficie

> Atualizacao posterior em 24/11/2026: ajuste temporal uniforme, limites
> amostrados informados, busca limitada de alternativas com escolha explicita,
> comparacao/restauracao do pedido original e recorte Stewart implementados.
> Veja ASSISTENCIA_PLANEJAMENTO.md para uso, limites e testes. 51 arquivos M.
> Escalas PPP/SCARA receberam fontes oficiais; RPP/RRP/Stewart continuam
> didaticos. Execucao MATLAB/GUI e benchmark ainda pendentes.


Base de comparacao: as duas fotos do quadro enviadas pela usuaria.
A selecao salva continua Robotica_cinematica. Nenhum arquivo foi movido
para outro repositorio. Ha um novo catalogo compartilhado, total de 51 M.

## Separacao realizada nas duas interfaces

- **Tipo de tarefa**, acima das abas: **No plano** ou **Sobre superficie**.
- **Percurso no plano**: somente percursos planares. Inclui reta,
  varias retas, arco, circulo, curva variavel e tres figuras regulares,
  alem de parabola, reta-parabola-reta, elipse e polilinha com paradas.
- **Tipo de superficie**, na aba Superficies: esfera, calota, superficie
  livre, elipsoide e toroide. Nunca aparecem no seletor de percurso planar.
- Quando a tarefa e superficial, controles de Pi/Pf/C, lista/importacao/
  mouse e percurso planar ficam inativos. O referencial {F}, o perfil,
  tempo e orientacao do TCP continuam compartilhados e explicitados.
- Abrir a aba nao executa calculo nem simula. Os controles continuam sendo
  construidos sob demanda; o modo chama sua construcao explicitamente,
  sem depender de SelectionChangedFcn disparar numa selecao programatica.
- Construcao parcial de painel e removida em caso de excecao, permitindo
  uma nova tentativa; nao usa propriedades internas de objetos graficos.

## Conferencia do quadro

| Quadro | Codigo atual | Limite |
|---|---|---|
| Reta | `reta`, nas duas familias | Precisa de extremos distintos. |
| Varias retas | `polilinha`, lista de pontos | Cantos mudam tangente; usar spline ou paradas para outra continuidade. |
| Arco | `arco`, por Pi, C intermediario e Pf | Tres pontos nao colineares. C nao e o centro. |
| Circulo | `circunferencia` | C e o centro; Pi define raio/inicio; Pf nao define o fim. |
| Variavel | `curva_interpolada` | Spline cubica C2 pelos pontos; pode ultrapassar segmentos, nao e curva periodica fechada. |
| Figuras fechadas regulares | Triangulo, quadrado e hexagono | Numero arbitrario de lados ainda nao implementado. Pi e vertice, C centro. |
| Pontos por mouse e/ou tabela | Digitacao, readmatrix, ginput em ambas as familias | Pontos finitos, nao repetidos consecutivamente, em z_F=0. |
| Esfera/calota/livre/elipsoide/toroide | Cinco tipos no seletor de superficies | Curva UV sobre a superficie; nao cobre toda a area automaticamente. |

A Stewart anteriormente oferecia apenas reta/parabola/RPR. Agora usa a
mesma geometria e catalogo planar, com lista/importacao/mouse. A semente
inicial da direta e o limite do workspace local usam extremos/curva
efetivamente planejados: figuras fechadas nao sao tratadas como uma reta
nula entre Pi e Pf. A janela local considera a curva amostrada inteira,
sem provar alcance continuo entre as amostras.

## Compatibilidade e manutencao

Os planejadores mantem o identificador `cfg.caminho` ja utilizado. A GUI
combina a escolha de tarefa com o seletor correspondente para gerar esse
identificador. Na interface de cadeia aberta, MAT antigo com
`caminho='superficie_toroide'` volta ao modo
superficial e preserva os parametros; IDs planares permanecem planares.
Aliases `circulo`, `varias_retas` e `rpr` sao normalizados no carregamento.
Os dois menus conservam suas escolhas enquanto se alterna o modo.

Nao foram alterados nesta rodada FK, IK, pulsos, convencao Euler, DLS,
limites ou a correcao de continuidade RRR 3 GL. O catalogo e compartilhado
pelas interfaces e painel para evitar listas divergentes.

## Auditoria matematica e regressao

- Parser e lint MISS_HIT em todos os 51 M; nao e o checkcode MATLAB.
- Auditoria independente existente: transformacoes/Jacobianos com offsets,
  referencia Stewart, continuidade RPR, derivadas das superficies e
  reproducao RRR Euler 45 graus/45 radianos.
- Conferencia de fonte: catalogos disjuntos, todos os 12 IDs planares
  implementados em caminho_plano, todas as dependencias listadas.
- Testes MATLAB preparados, ainda nao executados: catalogo/aliases,
  todos os percursos em uma Stewart inclinada com TCP excentrico e
  recuperacao por direta, RRR inclinado com offsets coplanares e rejeicao
  de alvo no vazio criado por um offset lateral.
- Teste GUI minimo opcional (`verificar_layout_responsivo(true)`): tipo
  superficial restaurado antes de criar a aba; construcao programatica,
  leitura/aplicacao de parametros, ausencia de controles duplicados e
  fechamento da propria figura. O fluxo padrao permanece sem GUI.

## Pendencias reais

Nao declarar aprovacao da interface sem executar MATLAB. Conferir troca
de modo, reabertura da aba, carga MAT antiga, mouse/tabela e fechamento
no MATLAB Online. A aparencia e o desempenho ainda exigem essa execucao.
Permanecem limitacoes: superficie livre por um chart UV regular, orientacao
nao alinhada automaticamente a normal, sem colisao volumetrica, sem limites
fisicos de velocidade/aceleracao e diferenca N intervalos nas cadeias
abertas versus N amostras na Stewart. DLS nao cria alcance nem garante
atravessar uma singularidade em toda direcao.

## Ativação explícita pelo seletor de superfície — 26/11/2026

Relato de uso: escolher uma superfície na Stewart e simular ainda mostrava
um plano. O seletor de geometria e o domínio da tarefa eram independentes:
com Tipo de tarefa = No plano, a geometria superficial era ignorada.

Agora a alteração explícita do seletor Tipo de superfície notifica o app e
ativa Sobre superfície; botão Usar esta superfície permite ativar também o
valor já selecionado. Fluxo compartilhado pela Stewart e cadeias abertas.
A seleção do domínio continua separada do percurso planar. Abrir a aba,
carregar parâmetros ou selecionar tipo programaticamente não muda o domínio
por conta própria. SIMULAR continua necessário para recalcular/desenhar;
falha de alcance ou parâmetros deve ser lida no status, não interpretada
como uma nova simulação aprovada.

Callbacks não calculam IK nem criam timers. Durante cálculo/fechamento a
ativação é ignorada pelas guardas do app. Teste opcional gráfico em
verificar_layout_responsivo(true) cobre troca explícita, botão de ativação
e ausência de ativação ao restaurar parâmetros. Parser/lint 53 M e auditoria
independente passaram; execução nativa dos novos callbacks pendente.

Ensaio manual: selecionar Esfera (ou Usar esta superfície), conferir domínio
Sobre superfície, simular e observar malha/curva; trocar para Toroide e
simular novamente; retornar a No plano e Reta e verificar o plano. Repetir
nas duas famílias. Superfície/curva e orientação continuam sujeitas ao alcance.
