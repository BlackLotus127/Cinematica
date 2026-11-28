# Auditoria de estabilidade e requisitos

> Atualizacao posterior em 24/11/2026: ajuste temporal uniforme, limites
> amostrados informados, busca limitada de alternativas com escolha explicita,
> comparacao/restauracao do pedido original e recorte Stewart implementados.
> Veja ASSISTENCIA_PLANEJAMENTO.md para uso, limites e testes. 51 arquivos M.
> Escalas PPP/SCARA receberam fontes oficiais; RPP/RRP/Stewart continuam
> didaticos. Execucao MATLAB/GUI e benchmark ainda pendentes.


## Conclusao e limite de validacao

Foram encontradas regressoes reais na camada grafica e duas falhas de
contrato/calculo. Foram corrigidas nesta revisao. **Esta auditoria nao
certifica a GUI no MATLAB Online:** este ambiente nao possui MATLAB.
A aprovacao numerica informada pela usuaria refere-se a versoes anteriores.
A revisao atual exige checkcode, suite numerica e validacao grafica na
instalacao da apresentacao. Nao se promete ausencia universal de erros.

O relatorio recuperado pela usuaria confirmou a causa do fechamento bloqueado:
`AnnotationPane` nao expoe `BeingDeleted`. A rotina antiga percorria objetos
internos com `findall` e falhava antes de excluir a figura. A revisao atual
nao percorre primitivas internas: desativa apenas callbacks da figura e
paineis publicos. O helper de validade consulta propriedades opcionais
somente apos `isprop`. O `DeleteFcn` dos dois simuladores encerra seus
proprios timers tambem quando a exclusao ocorre sem `CloseRequestFcn`.

## Falhas concretas corrigidas

1. **Construcoes parciais visiveis:** quatro construtores criavam a janela
   visivel antes de concluir componentes/estado. Agora constroem ocultos,
   mostram somente ao terminar e, em excecao, registram o erro, fecham a
   janela parcial e relancam a excecao original.
2. **Teste grafico invasivo:** procurava novas figuras por diferenca de
   handles e instalava limpeza somente apos o construtor retornar. Agora
   nao cria qualquer janela no fluxo padrao. A chamada explicita
   `verificar_layout_responsivo(true)` cria somente uma figura minima oculta
   com eixos e painel rolavel; nao abre apps, nao simula e nao cria timers.
   Os testes de corrida automatica foram removidos deste verificador.
3. **Erros sem registro duravel:** todas as inicializacoes e os callbacks
   principais registram caminho e stack em `robotica_ultimo_erro.txt`, no
   diretorio do projeto (fallback: `tempdir`), alem da Command Window. Pode-se ler com:
   `type(fullfile(fileparts(which('registrar_erro_simulador')),'robotica_ultimo_erro.txt'))`.
4. **Resize do canvas:** removido o AutoResizeChildren off introduzido no
   canvas interno. O viewport conserva ajuste manual e protecoes; o grid
   do conteudo pode acompanhar o painel. Isso reverte uma alteracao grafica
   nao comprovada da rodada anterior.
5. **RPR com salto de velocidade:** a fracao de emenda era 0,35 para
   intervalos parametricos 0,3/0,4/0,3. Foi ajustada para 0,60, que iguala
   as derivadas dos dois lados. E C1, nao C2; os pontos intermediarios
   desse caminho composto mudam e devem ser revalidados. Stewart usa
   agora a mesma funcao geometrica das cadeias abertas.
6. **Jacobianos por referencial em 3 GL generico:** o terminal era repetido
   e exportado em forma 3x3x(5N). Agora cada origem possui seu proprio
   Jacobiano, em 3x3x5xN, incluindo zero na base fixa.
7. **Entradas degeneradas:** NaN/Inf, elos moveis nulos, planos paralelos,
   intervalos nao inteiros e limites invertidos passam a ser rejeitados
   antes da FK/IK. Nao foram aumentadas tolerancias para aprovar tarefas.

## Conferencia dos cinco capitulos fornecidos

| Capitulo | Conferencia aplicada | Limite declarado |
|---|---|---|
| 1 — Fundamentos | Arquiteturas, GL, referenciais e finalidade do simulador | Modelo academico cinematico, nao controlador industrial certificado |
| 2 — Posicao | Transformacoes ordenadas, FK/IK, quadrantes, DH comparativo, destreza e degeneracao | Posicao alcancavel nao garante orientacao; offsets em metros nao representam eixos inclinados |
| 3 — Diferenciais | J, velocidades/aceleracoes, condicionamento e Jacobianos por referencial | DLS nao cria alcance; valores derivados/amostrados nao certificam atuadores |
| 4 — Dinamica/forcas | Significado de massas, CM, inercia e torques; revisao da fronteira do escopo | Nao ha M(q), C(q,dq), gravidade/torques/motores; CM didatico nao foi apresentado como dinamica completa |
| 5 — Trajetorias | Separacao caminho/tempo, splines, paradas, suavidade e RPR | Spline pode ultrapassar segmentos; refinamento nao evita toda singularidade nem certifica colisoes entre amostras |

Os capitulos foram fornecidos pela usuaria. Exemplos e exercicios do livro
nao foram todos transformados em novos recursos do simulador. Ha tambem
uma ressalva ao trecho de determinante do capitulo 2: singularidade e
avaliada pelo Jacobiano, nao pelo determinante de uma transformacao rigida.

## Inventario arquivo por arquivo

Todos os itens abaixo tiveram fonte/contrato e analise independente
verificados; isso **nao** significa execucao de cada arquivo no MATLAB.
O manifesto de hashes identifica a copia auditada.

| Arquivo | Conferencia/acao |
|---|---|
| `amostrar_juntas_workspace.m` | Amostragem deterministica, limites, extremos e juntas fixas. |
| `aplicar_tema_escuro.m` | Tema explicito para componentes; avisos TextArea respeitados; nao altera dados cinematicos. |
| `app_antropomorfico.m` | Atalho mantido para o modo 3 GL; sem duplicar interface. |
| `app_cadeias_abertas.m` | Atalho mantido para o modo 3 GL; sem duplicar interface. |
| `app_cadeias_abertas_com_pulso.m` | Abertura oculta, limpeza em falha, callbacks protegidos, aviso rolavel e diagnostico persistente. |
| `app_simulador_robotica.m` | Inicializacao oculta/atomica; erros da central registrados; fechamento seguro. |
| `app_stewart.m` | Mesma protecao de abertura/callbacks; aviso rolavel; caminho geometrico compartilhado. |
| `area_rolavel_responsiva.m` | Viewport manual com protecao de reentrada; canvas volta a permitir ajuste automatico do grid interno. |
| `caminho_plano.m` | RPR corrigido para C1 nas emendas; ponto inicial deixa de sombrear a constante pi. |
| `corte_malha_workspace.m` | Interseccao dos triangulos, preservando vazios; nao e preenchimento convexo. |
| `diagnosticar_alcance_rrr.m` | Estrutura escalar; casca nominal necessaria, nao suficiente; nao certifica geometrias com offsets. |
| `diagnosticar_compatibilidade.m` | Inclui os novos arquivos essenciais; diagnostico nao abre GUI. |
| `enquadrar_comparacao.m` | Escala cubica metrica para retas/pontos; dados invalidos nao entram nos limites. |
| `envoltoria_esferica_rrr.m` | Somente casca nominal valida; offsets laterais/cursos parciais nao recebem afirmacao esferica exata. |
| `fechar_janela_segura.m` | Idempotencia, callbacks de botoes/valores/tamanho desligados antes da destruicao. |
| `fk_cadeia_aberta.m` | FK por produto ordenado de transformacoes e TCP local; formula PPP/SCARA/RPP/RRP conferida. |
| `funcoes_stewart.m` | IK/Jacobiano de pernas e encaminhamento a direta local sem fsolve. |
| `ler_mat_professor.m` | Importacao por nomes alternativos; dados importados ainda passam pela validacao antes de simular. |
| `modelo_simbolico_cadeia_aberta.m` | Textos nominais identificados; nao sao dinamica nem substituem FK com offsets. |
| `painel_documentacao.m` | Navegacao de Equacoes/Resumo/Ajuda por secoes; guarda de objetos em destruicao. |
| `planejar_antropomorfico_plano.m` | Contrato 3 GL, Jacobianos/excentricidades e diagnostico preservados; validacao de entrada comum. |
| `planejar_cadeia_aberta_plano.m` | Corrigidos Jacobianos por referencial, antes repetidos do TCP e com dimensao errada; validacao comum. |
| `planejar_manipuladores_6gl.m` | Busca conjunta braco/pulso, limites, continuidade, XYX singular e offsets preservados; validacao comum. |
| `planejar_rrr_robusto.m` | Ramos completos e refinamento limitado; nao relaxa limites nem muda o caminho/orientacao. |
| `poligono_plano_celula.m` | Recorte apenas visual na celula W; nao desloca nem aprova a tarefa. |
| `posicao_janela_segura.m` | Limites por area util e monitor, incluindo coordenadas negativas; nao depende de polegadas. |
| `referencia_dimensional_rrr.m` | Escala UR5e e metadados DH separados da cadeia didatica XYX. |
| `referencias_bancada.m` | Dimensoes didaticas/cursos centralizados; sem atribuicao industrial indevida. |
| `registrar_erro_simulador.m` | Novo: relatorio integral na Command Window e em arquivo, sem substituir o erro por falha de gravacao. |
| `resolver_direta_stewart.m` | Residuo de pernas, DLS/busca de passo e convergencia explicita; nao prova unicidade global. |
| `simulador_6gl.m` | Atalho mantido para 4/6 GL; chamada posicional compativel. |
| `superficies_workspace.m` | Cascas especificas por arquitetura; casos fora das hipoteses permanecem aproximados. |
| `validar_entradas_cinematicas.m` | Novo: dados reais finitos, dimensoes, elos, tempos, intervalos, plano e celula antes dos calculos. |
| `verificar_codigo_6gl.m` | Verificacao auxiliar mantida; a verificacao global e a referencia completa. |
| `verificar_codigo_simulador.m` | Lista cobre todos os 44 arquivos M; nenhuma supressao nova de Code Analyzer. |
| `verificar_layout_responsivo.m` | Padrao sem GUI; opcao explicita limitada a uma figura minima oculta, sem simulacao/timers. |
| `objeto_grafico_ativo.m` | Handle escalar, validade grafica e propriedade opcional protegida por isprop. |
| `verificar_planejamento_rrr_robusto.m` | Busca limitada, amostragem, escala e offsets; nao confunde falta de alcance com singularidade. |
| `verificar_regressoes.m` | Orcamento de rodape, validacao de entradas e continuidade RPR; contratos literais conferidos. |
| `verificar_simulador_6gl.m` | Casos de comprimentos, offsets, ramos, fronteiras e singularidades preservados. |
| `verificar_simulador_cadeias_abertas.m` | Novo teste independente dos Jacobianos de base/juntas/TCP; existentes preservados. |
| `verificar_simulador_robotica.m` | Suite numerica separada da GUI; continua incluindo todos os modelos e camada robusta. |
| `verificar_stewart.m` | Direta com semente anterior perturbada, TCP excentrico e base movida; limites preservados. |
| `visualizar_workspace.m` | Construcao oculta e limpeza em falha; curvas/cascas/cortes e botoes preservados. |

## Requisitos anteriores preservados

- Cinco cadeias abertas, com/sem pulso, e Stewart; atalhos antigos convergem
  para as mesmas interfaces. Sem toolboxes de robotica/otimizacao obrigatorias.
- Tema escuro, navegacao por assunto, entradas rolaveis, modo de foco,
  posicionamento dentro da area util e diagnostico selecionavel/rolavel.
- Ombro/cotovelo explicitos respeitados em 6 GL; automatico avalia ramos
  da trajetoria inteira. Busca limitada nao e prova de inexistencia global.
- Excentricidades entram na FK, IK e Jacobiano. Casca nominal nao e usada
  como prova de alcance com offsets que invalidam suas hipoteses.
- Destino/orientacao nao sao mudados automaticamente para aprovar tarefa.
  No caso [0,1625;0,2;0,3922], o caminho padrao continua geometricamente
  inviavel; o exemplo afastado e uma alteracao explicita da tarefa.
- TCP PPP inclui ferramenta orientada. Stewart recua o offset do TCP,
  recupera pose pelas pernas e nao copia a referencia como resultado da direta.
- Comparacao usa FK realizada em W; erro numerico proximo de zero nao e
  falha fisica. Orientacao nao e requisito arbitrario nos modelos de 3 GL.
- Cascas por arquitetura, secoes/projecoes distintas, vazios internos e
  plano visual recortado na celula permanecem. Workspace 6 GL e corte
  com orientacao/postura fixada, nao prova de todo o espaco de poses.
- Perfis e caminhos, N+1 amostras, CM/elos, importacao de MAT/tabelas,
  equacoes e dados de ajuda permanecem; arquivo MAT antigo guarda seus valores.

## Evidencias executadas aqui

- Parser e lint MISS_HIT: 44 arquivos, sem apontamentos nessa ferramenta.
  **Nao e o checkcode MATLAB.**
- `scripts/auditoria_independente.py`: inventario integral do checkcode,
  28 contratos literais de fonte e verificacao das aberturas ocultas.
- RPR: 1000 conjuntos de pontos e as duas emendas; derivadas continuas
  na tolerancia da conferencia independente.
- RRR com offsets: 200 estados, produto de transformacoes versus soma
  vetorial e Jacobiano geometrico versus diferencas finitas.
- Stewart: 101 poses com TCP excentrico, recuperadas por SciPy a partir
  das pernas, para referencia independente; isso nao executa o DLS MATLAB.
- PPP: referencia fechada para Jacobianos da base, juntas e TCP.

Resultados e hashes em `docs/evidencias/`. Nenhum teste foi relaxado para
aprovar estados sem alcance ou saltos articulares. Testes graficos sao
separados porque erros nessa camada nao sao detectados por FK/IK.

## Pendencias que impedem chamar esta copia de validada para apresentacao

1. Executar no MATLAB R2026b: diagnostico, checkcode e suite numerica atual.
2. Executar opcionalmente o teste grafico minimo (`verificar_layout_responsivo(true)`) e conferir o fechamento.
3. Abrir manualmente central, cadeia aberta 3/6 GL e Stewart, simular,
   pausar/retomar, reiniciar, mudar foco/tamanho e fechar durante animacao.
4. Conferir visualmente telas pequenas/DPI e rolagem. Nao ha como certificar
   isso por quantidade de polegadas ou por analise estatica.
5. Se a inicializacao falhar, recuperar o relatorio integral antes de
   propor outra alteracao. A causa interna da imagem ainda exige esse dado.

Usar uma copia completa/coerente apos reiniciar a sessao; nao apagar uma
pasta que ainda tem janelas ou callbacks abertos. Nao voltar a aplicar
correcoes parciais manuais sobre varios clones misturados.

## Segunda revisao de fechamento

- Acesso a `BeingDeleted` centralizado e protegido; o fechamento nao depende
  dessa propriedade em objetos internos.
- Resize e liberacao de onCleanup verificam validade e encerramento.
- Exclusao direta e fechamento normal encerram timers pertencentes ao app.
- Erros de workspace sao registrados e mostrados no texto selecionavel,
  com verificacao da janela antes de acessar controles.
- Parser, lint e referencias numericas independentes repetidos apos as
  alteracoes. Os planejadores numericos nao foram alterados nesta rodada.
- Revisao dos cinco capitulos mantida na matriz de requisitos abaixo/acima:
  alcance, pose, Jacobiano, singularidades, offsets e trajetorias continuam
  sujeitos aos limites documentados; dinamica e colisao nao sao simuladas.

## Ajuste da apresentacao inicial

Nos tres aplicativos, a maximizacao agora e solicitada com a figura ainda
oculta, seguida de drawnow nocallbacks e ajuste final do layout antes de
Visible=on. Evita-se solicitar uma segunda organizacao somente depois de
mostrar a janela. O cliente web ainda pode aplicar a maximizacao de forma
assincrona: tempo de abertura e ausencia de quadros intermediarios precisam
ser medidos no MATLAB Online. Nao se atribui toda a demora a esta ordem.

## Resumo com comprimentos incompletos

O stack recebido demonstra cfgR.l com menos de tres elementos, mas nao
registra o texto original do campo. Nao e possivel afirmar como foi inserido.
A leitura agora rejeita comprimentos sem tres valores antes dos atalhos e
o resumo valida sua configuracao antes de indexar vetores. O leitor comum
usa conversao integral por token, rejeitando texto em vez de aproveitar
silenciosamente apenas o prefixo numerico. Nenhum comprimento e preenchido
ou alterado automaticamente.

## Otimizacao de animacao sem reduzir a resolucao numerica

Gargalos encontrados por leitura do codigo:
- A cadeia aberta desenhava todas as amostras em um timer fixedSpacing.
  Refinar IK ate milhares de amostras multiplicava callbacks e o custo
  acumulado de renderizacao prolongava a apresentacao.
- Stewart executava cla/plot3/patch/legend e recalculava a curva completa
  da direta nos dois desenhos a cada quadro.

Alteracoes: timers fixedRate com BusyMode drop e periodo minimo 50 ms.
A pose vem do tempo decorrido; callbacks atrasados nao geram uma fila de
poses obrigatorias. Pausa/retomada reinicia o relogio na pose exibida, e a
ultima amostra e apresentada antes de concluir. Textos sao atualizados
a cada 0,2 s de simulacao ou em eventos importantes. Stewart reaproveita
os objetos 3D/2D, alterando apenas coordenadas dos elementos moveis; a
camera e a escala escolhidas pelo usuario nao sao redefinidas por quadro.

Na cadeia aberta a trilha completa e preparada uma vez com NaN nos pontos
invalidos: pular quadros visuais nao liga trechos reprovados. A primeira
falha e mostrada quando a reproducao e solicitada. Trajetorias reprovadas
nao iniciam animacao automaticamente; REINICIAR permite inspecionar os
resultados. Pontos, ramos, limites, IK, DLS, excentricidades, todas as
amostras numericas e todos os graficos de analise foram preservados.

Conferencia independente do agendamento: 3201 amostras em 10 s resultam
em 200 poses apresentadas na referencia de 20 Hz, mantendo final, primeira
falha e pausa/retomada. Isso e uma referencia Python, nao um benchmark ou
um teste de timers/GUI MATLAB. Parser e lint dos 44 arquivos e referencias
numericas executados novamente. Medir fluidez, tempo total e uso de CPU
no MATLAB Online continua necessario; nao se afirma um ganho percentual.

## Custo de preparacao da interface

Os ajustes iniciais de modelo/modo/plano reconstruíam Equacoes e Resumo
varias vezes. Agora inicializando bloqueia essas atualizacoes intermediarias;
a configuracao final e lida uma vez e as duas fichas sao montadas ao final.
O painel de documentacao conserva o conteudo anterior e nao reconstrói
secoes nem reenvia propriedades quando o texto e identico. A navegacao
e as atualizacoes apos editar os dados permanecem ativas.

As tres interfaces registram TempoPreparacaoSegundos em appdata e imprimem
o tempo quando abertas visivelmente. A medida cobre execucao do construtor
e processamento de layout sincronizado; nao mede todo o carregamento e
renderizacao assincrona do navegador MATLAB Online. Todos os eixos e
controles continuam sendo criados; carregamento sob demanda de graficos
nao foi introduzido nesta correcao para evitar alterar seus contratos.
Nao foi medido ganho de abertura no MATLAB. A analise estatica dos 44
arquivos e as conferencias numericas independentes passaram novamente.

## Conferencia dos 44 arquivos e possibilidade de consolidacao

Inventario conferido por nome de funcao principal, chamadas entre fontes, listas de diagnostico/Code Analyzer e pontos de entrada. A tabela registra referencias textuais indicativas; callbacks e chamadas externas pelo usuario nao formam um grafo fechado de execucao. Esta etapa nao representa uma nova execucao de cada arquivo no MATLAB.

**Decisao: manter os 44 arquivos nesta rodada.** Sao 3 interfaces, 29 funcoes de apoio/calculo/diagnostico, 3 atalhos de compatibilidade e 9 verificadores. Nao foi identificado arquivo claramente morto. Nenhum recurso, teste ou comando foi removido para reduzir a contagem.

Os nove verificadores nao sao executados automaticamente ao abrir a interface. Os tres atalhos somam apenas 17 linhas e preservam comandos usados anteriormente. Apagar esses arquivos nao trata o custo de criar controles/eixos ou renderizar a animacao. O MATLAB nao executa todos os arquivos M de uma pasta apenas porque estao presentes.

`ler_mat_professor` e `modelo_simbolico_cadeia_aberta` possuem apenas um consumidor interno principal, mas oferecem importacao e consulta direta. Incorpora-los como funcoes locais retiraria esse acesso. Helpers de fechamento, validade grafica, layout, trajetoria e workspace sao compartilhados ou usados diretamente por testes; duplicar suas implementacoes recriaria divergencias. Os planejadores 3 GL, 4/6 GL e Stewart possuem contratos diferentes e nao sao copias intercambiaveis.

Uma futura reorganizacao em pastas pode reduzir a poluicao visual da raiz, mas nao o numero total de funcionalidades/arquivos e exige revisar caminhos, importacao e verificadores. Nao foi realizada como suposta otimizacao de desempenho.

| Arquivo | Grupo | Consumidores internos identificados / motivo de preservacao |
|---|---|---|
| `amostrar_juntas_workspace.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_stewart`, `verificar_regressoes`, `verificar_simulador_6gl` |
| `aplicar_tema_escuro.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_simulador_robotica`, `app_stewart`, `verificar_layout_responsivo`, `visualizar_workspace` |
| `app_antropomorfico.m` | Compatibilidade | Comando direto do usuario; entrada preservada. |
| `app_cadeias_abertas.m` | Compatibilidade | Comando direto do usuario; entrada preservada. |
| `app_cadeias_abertas_com_pulso.m` | Interface | `app_antropomorfico`, `app_cadeias_abertas`, `app_simulador_robotica`, `simulador_6gl` |
| `app_simulador_robotica.m` | Interface | Comando direto do usuario; entrada preservada. |
| `app_stewart.m` | Interface | `app_simulador_robotica` |
| `area_rolavel_responsiva.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_simulador_robotica`, `app_stewart`, `verificar_layout_responsivo`, `verificar_regressoes`, `visualizar_workspace` |
| `caminho_plano.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_stewart`, `planejar_antropomorfico_plano`, `planejar_cadeia_aberta_plano`, `planejar_manipuladores_6gl`, `verificar_regressoes`, `verificar_simulador_cadeias_abertas` |
| `corte_malha_workspace.m` | Apoio/calculo/diagnostico | `verificar_regressoes`, `visualizar_workspace` |
| `diagnosticar_alcance_rrr.m` | Apoio/calculo/diagnostico | `planejar_antropomorfico_plano`, `planejar_manipuladores_6gl`, `verificar_regressoes`, `verificar_simulador_6gl` |
| `diagnosticar_compatibilidade.m` | Apoio/calculo/diagnostico | `app_simulador_robotica` |
| `enquadrar_comparacao.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_stewart` |
| `envoltoria_esferica_rrr.m` | Apoio/calculo/diagnostico | `superficies_workspace`, `verificar_simulador_6gl` |
| `fechar_janela_segura.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_simulador_robotica`, `app_stewart`, `verificar_layout_responsivo`, `visualizar_workspace` |
| `fk_cadeia_aberta.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `planejar_cadeia_aberta_plano`, `verificar_simulador_cadeias_abertas` |
| `funcoes_stewart.m` | Apoio/calculo/diagnostico | `resolver_direta_stewart`, `verificar_stewart` |
| `ler_mat_professor.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso` |
| `modelo_simbolico_cadeia_aberta.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso` |
| `objeto_grafico_ativo.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_stewart`, `area_rolavel_responsiva`, `fechar_janela_segura`, `painel_documentacao` |
| `painel_documentacao.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_stewart` |
| `planejar_antropomorfico_plano.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `verificar_simulador_cadeias_abertas` |
| `planejar_cadeia_aberta_plano.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `verificar_simulador_cadeias_abertas` |
| `planejar_manipuladores_6gl.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `planejar_rrr_robusto`, `verificar_simulador_6gl` |
| `planejar_rrr_robusto.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `verificar_planejamento_rrr_robusto` |
| `poligono_plano_celula.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `verificar_regressoes` |
| `posicao_janela_segura.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_simulador_robotica`, `app_stewart`, `verificar_layout_responsivo`, `verificar_regressoes`, `visualizar_workspace` |
| `referencia_dimensional_rrr.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `verificar_simulador_6gl` |
| `referencias_bancada.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `verificar_simulador_6gl`, `verificar_simulador_cadeias_abertas` |
| `registrar_erro_simulador.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_simulador_robotica`, `app_stewart`, `verificar_layout_responsivo`, `visualizar_workspace` |
| `resolver_direta_stewart.m` | Apoio/calculo/diagnostico | `app_stewart`, `funcoes_stewart`, `verificar_stewart` |
| `simulador_6gl.m` | Compatibilidade | Comando direto do usuario; entrada preservada. |
| `superficies_workspace.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `verificar_regressoes` |
| `validar_entradas_cinematicas.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `planejar_antropomorfico_plano`, `planejar_cadeia_aberta_plano`, `planejar_manipuladores_6gl`, `verificar_regressoes` |
| `verificar_codigo_6gl.m` | Verificacao | Comando direto do usuario; entrada preservada. |
| `verificar_codigo_simulador.m` | Verificacao | Comando direto do usuario; entrada preservada. |
| `verificar_layout_responsivo.m` | Verificacao | Comando direto do usuario; entrada preservada. |
| `verificar_planejamento_rrr_robusto.m` | Verificacao | `verificar_simulador_robotica` |
| `verificar_regressoes.m` | Verificacao | `verificar_layout_responsivo`, `verificar_simulador_robotica` |
| `verificar_simulador_6gl.m` | Verificacao | `verificar_simulador_robotica` |
| `verificar_simulador_cadeias_abertas.m` | Verificacao | `verificar_simulador_robotica` |
| `verificar_simulador_robotica.m` | Verificacao | `app_simulador_robotica` |
| `verificar_stewart.m` | Verificacao | `verificar_simulador_robotica` |
| `visualizar_workspace.m` | Apoio/calculo/diagnostico | `app_cadeias_abertas_com_pulso`, `app_stewart`, `verificar_regressoes` |

## Superficies do quadro — extensao posterior ao inventario de 44 arquivos

A foto confirmou os cinco casos como escopo: foram acrescentados somente
caminho_superficie (matematica compartilhada), painel_superficie (controles
compartilhados e criados sob demanda) e verificar_superficies (sem GUI).
O inventario anterior de 44 e historico desta auditoria; a versao atual
possui 47 M, todos na lista de Code Analyzer. Nao ha cinco implementacoes
de superficie duplicadas por arquitetura. Documentacao em SUPERFICIES.md.

O dispatch novo precede a restricao z_F=0 de caminho_plano; todos os
caminhos antigos continuam sob essa restricao. Os tres planejadores e a
Stewart aplicam as transformacoes e controles cinematicos existentes a
pontos 3D da superficie. Derivadas, normais, polos, toro R>r, expressoes
restritas e rejeicoes possuem verificadores preparados. Normal da tarefa
nao e orientacao imposta ao TCP. Superficie nao implica alcance ou colisao
certificada. A malha de 475 vertices e criada so na preparacao da cena.

O Resumo agora mostra todas as componentes dos vetores, inclusive pulsos
4/6 GL; a conferencia de superficies detectou que ainda restava um
formatador limitado a tres componentes nessa rotina.

Parser/lint dos 47 arquivos e auditoria independente passaram. Comparadas
300 combinacoes de derivadas/normais extraidas das expressoes da fonte
contra SymPy; diferenca maxima de ordem 1e-15. Isso nao executa MATLAB,
seus planejadores, controles ou timers; validacao nessa instalacao pendente.

## Caso reproduzido do plano Euler no RRR 3 GL

A semente geometrica de menor indice nao era uma identidade de postura
fisica: atan2 mudava q1 por pi quando a reta passava pelo eixo da base.
O automatico passou a priorizar continuidade e equivalentes proximos
respeitando limites. Ramo imposto sem continuacao ou passo proposto
excessivo reprova e congela a pose, com velocidades/aceleracoes nulas.
O eixo entre amostras de reta possui alerta independente da SVD amostrada.
Sem mudanca automatica de unidades, plano ou destino. Evidencias e limites
em CONTINUIDADE_RRR_3GL.md e no CSV de referencia; nao executado no MATLAB.

## Separacao de plano e superficies

As duas interfaces agora possuem Tipo de tarefa separado do percurso.
Catalogo compartilhado: 12 percursos planares e cinco superficies; total
de 48 arquivos M. Stewart recebeu lista/importacao/mouse e os mesmos
percursos, com extremos e janela local obtidos da curva efetiva.
Construcao da aba superficial e explicita na troca programatica e remove
controles parciais se falhar. Detalhes, requisitos e limites registrados
em AUDITORIA_PLANO_SUPERFICIE.md.

Parser/lint e auditoria independente verificados neste ambiente. Testes
MATLAB adicionais foram escritos, mas sua execucao e a conferencia visual
continuam pendentes. Nao foram alterados IK/FK, DLS ou a correcao RRR.
