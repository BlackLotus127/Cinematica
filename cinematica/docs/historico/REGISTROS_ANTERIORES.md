# Registros anteriores — consulta histórica

Não usar como roteiro da apresentação nem como validação da versão atual.
Os textos abaixo preservam os registros antigos, com seus nomes e caminhos de origem.
Links e instruções dentro dos blocos são históricos.


## ASSISTENCIA_PLANEJAMENTO.md

~~~~text
# Assistencia de planejamento — 24/11/2026

## Uso e visualizacao

Nas duas familias existe uma aba **Assistencia**, separada de geometria,
plano e superficies. Os controles sao criados somente ao visitar a aba;
ler valores padrao nao cria controles nem executa a busca. Os callbacks
criados depois da abertura passam pelos mesmos handlers de erro dos apps.
A tela principal continua com os botoes usuais. Legenda serial compacta,
titulo sem o vetor completo q; juntas e matrizes continuam em suas abas.

1. Configure tarefa, geometria e limites. Clique em SIMULAR.
2. Ajustar duracao automaticamente vem habilitado; pode ser desabilitado.
   Tempo no formulario e o **pedido**, nao o tempo efetivo aumentado. Assim,
   simular novamente nao multiplica repetidamente a duracao. Resumo e
   Assistencia exibem pedido, efetivo e fator.
3. Limites opcionais de velocidade/aceleracao: [] desabilita; um valor para
   todos ou vetor na ordem das juntas. Rotativas usam rad/s, rad/s^2;
   prismaticas m/s, m/s^2. Stewart usa seis pernas. Esses campos nao seguem
   o seletor de graus da exibicao. Preencha dados do seu projeto.
4. Se a geometria for reprovada, **Analisar e propor** busca uma alternativa.
   Escolha Percurso, Orientacao ou ambos. A proposta mostra a mudanca antes
   de aplicar. Manter original e a opcao padrao. Aplicar apenas preenche
   campos; SIMULAR recalcula. Restaurar tarefa original reverte a proposta.
5. Na Comparacao, cinza pontilhado e o pedido anterior, amarelo o pedido
   atual e magenta o resultado. A referencia antiga nao polui a animacao.
   Pedido original tambem acompanha a saida exportada; restauracao pela
   interface e preservada na sessao. Nao se promete restauracao automatica
   do historico em uma nova sessao MAT.

## O que o ajuste temporal faz

Dilatacao uniforme por f>=1: t'=f*t, dq'=dq/f, ddq'=ddq/f^2,
jerk'=jerk/f^3. Geometria, representacao das juntas, Jacobianos e indicadores
geometricos permanecem iguais. Jdot, dados de elos/CM e derivadas do TCP
acompanham a mesma escala. Nao recalcula toda a IK nem aumenta amostras.

Fator cobre os limites amostrados informados (tambem verifica diferencas
finitas da posicao articular) e uma politica conservadora de condicionamento:
min(4,max(1,sqrt(condMax/condReferencia))). Referencia padrao 100, editavel;
se houver condicao normalizada disponivel, usa-a. Esse criterio heuristico
nao e um limite industrial e nao compara arquiteturas como equivalentes.
Fator total >100 reprova o ajuste e pede revisao, sem animacao automatica.

A geometria reprovada nao e aprovada por retiming. Com ajuste desabilitado,
excesso dos limites informados suspende a animacao automatica. Inspecao por
reinicio continua sendo visualizacao de um resultado reprovado, nao execucao
fisica certificada. Cantos, LSPB e singularidades ainda exigem analise de
continuidade; a verificacao e amostrada, nao prova limites continuos.

## Busca de alternativas

Busca limitada e sob demanda: em uma reta tenta dois controles Bezier com
os mesmos extremos; depois seis translacoes no referencial F. Para superficie,
a translacao muda o centro da superficie, sem deformar sua parametrizacao.
Quando ha controle de orientacao, tenta quatro mudancas de yaw; nao altera
silenciosamente os angulos originais. Nao ha busca combinatoria universal.

Faz triagem com ate 51 amostras e valida o vencedor novamente na resolucao
pedida. Rejeita indices invalidos, fora da celula, singularidades detectadas
e cruzamentos de eixo detectados. Nao relaxa cursos, ramos ou tolerancias.
Limite de 20 s e verificado entre candidatos: uma avaliacao individual pode
ultrapassar esse tempo. Fechar cancela entre avaliacoes; sem threads ou timers
adicionais. Nenhum candidato aprovado nao prova inviabilidade global.
A proposta pode voltar a ser reprovada ao recalcular ou mudar os parametros.

## Plano Stewart

Agora usa poligono_plano_celula em W, como as cadeias abertas. A borda e
fechada e desenhada separadamente da face. Plano fora da celula nao cria
um poligono falso. Superficie de tarefa continua sendo malha espacial,
nao e confundida com o plano ou com uma casca de workspace.

## Evidencia e limites

51 arquivos M: parser/lint e referencias Python disponiveis. Adicionados
500 casos de identidades de dilatacao temporal e regressao MATLAB de escala
de derivadas, limites, rejeicao, proposta PPP real e cancelamento. Os testes
MATLAB foram preparados, nao executados aqui. Sem MATLAB neste ambiente,
nao ha aprovacao visual, benchmark de abertura/movimento ou teste de timers.

Dimensoes: novas fontes oficiais igus (volume XYZ) e Yamaha (bracos SCARA)
consultadas; detalhes em REFERENCIAS_DIMENSIONAIS.md. RPP/RRP e Stewart
continuam didaticos. Colisao, dinamica e restricoes passivas completas nao
foram implementadas. O simulador nao transforma DLS em criacao de alcance.

## Roteiro de aceitacao no MATLAB

Primeiro executar diagnosticar_compatibilidade, verificar_codigo_simulador,
verificar_simulador_robotica e verificar_layout_responsivo (padrao sem GUI).
Somente depois abrir app_simulador_robotica. Nao executar teste completo de
apps ocultos ou estresse de timers. O teste grafico opcional continua sendo
uma unica figura minima, agora com criacao sob demanda da Assistencia.

Conferir: padroes nas duas familias; RRR 3 GL Euler 45 graus e 45 radianos;
RRR 6 GL l=[0.1625 0.2000 0.3922] reprovado antes de propor; aceitar e
recusar proposta, comparar/restaurar; digitar limites e verificar que os
graficos/tempo efetivo acompanham; repetir SIMULAR para confirmar que o
pedido nao acumula dilatacoes; pausa/retomada/fechamento e zoom/DPI.
Os tempos de preparacao sao registrados pelos apps; desempenho de web
renderizacao e inspecao manual nao podem ser inferidos do lint.

~~~~


## AUDITORIA_CALCULOS_E_AVISOS.md

~~~~text
# Calculos, condicoes especificas e avisos — 25/11/2026

> **Estado consolidado nesta conversa:** a usuária executou o checkcode completo
> e a suíte numérica até “todos os robôs passaram”, após a restauração do arquivo
> serial. A auditoria independente e o parser/lint dos 53 M foram repetidos.
> Para o estado atual, consulte [AUDITORIA_CONSOLIDADA.md](AUDITORIA_CONSOLIDADA.md)
> e [ROTEIRO_TESTE_COMPLETO.md](ROTEIRO_TESTE_COMPLETO.md).
> As seções abaixo preservam registros anteriores e suas pendências da época;
> não significam que a última execução numérica ainda esteja pendente.
> Inspeção visual permanece necessária; jerk de juntas/TCP e convenção de
> intervalos na Stewart são interpretações a confirmar.


## Base e alcance da conferencia

Codigo completo do pacote, notas iniciais, auditorias anteriores e
identidades de cinematica/diferencial. As tentativas de resolver novamente
os anexos antigos dos capitulos 2, 3 e 5 nao puderam ser resolvidas
pelo armazenamento nesta sessao. Nao se afirma releitura desses PDFs nesta
rodada; a revisao usa matematica explicita e os registros ja existentes.
Nao ha MATLAB no ambiente: referencias Python e parser/lint nao executam
os planejadores, renderer ou timers MATLAB.

## Conferencia por arquitetura

| Arquitetura | Equacao nominal / pontos conferidos | Restricoes |
|---|---|---|
| PPP | p=q+eTCP; Jacobiano linear I, angular zero | Sem pulso controla posicao; com pulso axial controla yaw, nao pose 6D arbitraria. |
| RPP | p=[0,0,l1]+Rz(q1)*[q3+ex,ey,q2+ez] | Equivalentes de q1 nos cursos e alternativa radial; eixo degenerado sinalizado. |
| RRP | p=[0,0,l1]+Rz(q1)*Ry(q2)*[l2+q3+ex,ey,ez] | Raio fisico e curso configurado; quadrantes/hemisferios avaliados; nao e orientacao arbitraria 3 GL. |
| SCARA | p=[0,0,l1]+Rz(q1)*[l2,0,0]+Rz(q1+q2)*[l3+ex,ey,q3+ez] | Dois ramos de cotovelo avaliados; com pulso axial controla yaw. |
| RRR | Rz-Ry-Ry e translacoes locais e1/e2/e3/eTCP, pulso XYX quando ativo | Busca de ramos, offsets, vazio interno, continuidade e cursos. Inviabilidade global nao e provada por falha numerica. |
| Pulsos 4/6 GL | Jacobiano geometrico por derivadas de FK e rotacao; ferramenta recuada antes da IK | Eixos/sequencias do modelo didatico, nao qualquer arquitetura industrial. |
| Stewart | q_i=norm(p+R*P_i-B_i)-L0_i; J_i=[u_i^T,(r_i x u_i)^T] | J mapeia twist da plataforma, nao diretamente o TCP excentrico. Direta recuperada das pernas e validada por residuo. |

A regra de aceleracao e a=J*ddq+Jdot*dq e alpha=JA*ddq+JAdot*dq.
Em superficies: v=R*p_s*sd e a=R*(p_ss*sd^2+p_s*sdd). Foram preservadas
as verificacoes anteriores de derivadas/normais das cinco superficies.
Rotacoes para W devem transformar tambem orientacoes e vetores, nao so posicoes.

## Correcoes desta rodada

- Genericos 3 GL nao recortam uma proposta invalida para outra postura:
  mantem a pose anterior, indicam a falha e zeram dq/ddq e dados de movimento
  dos frames rejeitados. Trilha rejeitada continua interrompida por NaN.
- SCARA avalia os dois sinais de cotovelo. RPP/RRP consideram alternativas
  geometricas e representacoes equivalentes que cabem nos cursos; comparam
  deslocamento fisico ate a pose anterior. Offset local segue na FK/IK/J.
- Limite de passo angular tambem nos genericos 3 GL. Bloqueia salto, sem
  chamar uma volta de 360 graus de deslocamento zero. Nao se aplica a metros
  como se fossem radianos. Primeira pose e o inicio da tarefa, nao uma viagem
  fisica desde a semente qInicial.
- Aceleracao linear/angular generica passa a usar o ddq corrigido por Jdot;
  o campo exibido respeita a mesma identidade usada no calculo articular.
- Stewart usa menor rotacao SO3 por padrao. +179 a -179 graus percorre 2 graus,
  em vez de uma volta longa. Aba Assistencia oferece Euler ZYX com voltas
  explicitas quando esse e o pedido. A mesma opcao agora e acessivel no app
  serial, usando o backend ja existente de 4/6 GL.
- No modo SO3, omega=omega_s*sd e alpha=omega_s*sdd. No modo Euler,
  alpha inclui tambem (dE/ds)*deltaEuler*sd^2. Nao diferencia numeros Euler
  enrolados para deduzir velocidade fisica. gimbal lock e avisado como
  singularidade de representacao, separado do Jacobiano do manipulador.
- Orientacoes Xtcp_W/Xdir_W na Stewart agora incluem RW0, alem da translacao
  que ja era aplicada. Xdir continua sendo a pose recuperada da plataforma;
  o TCP recuperado inclui a ferramenta nos graficos/comparacao.
- Stewart rejeita raios nao positivos, L0 negativo, curso com comprimento
  de perna nao positivo e parametros numericos invalidos antes do calculo.
- Limite de recursos: ate 3200 intervalos nas cadeias abertas e 2000 amostras
  na Stewart. A busca automatica respeita o mesmo teto; nao elimina guardas
  para alocar arrays arbitrariamente grandes. Nao e limite da teoria.

## Avisos

resumo_validacao cria um resultado global exportavel com nivel, texto e
bloqueio da animacao automatica. Reprovacoes por IK, continuidade, celula,
velocidade/aceleracao, singularidade amostrada, cruzamento de eixo entre
amostras de reta e gimbal lock nao dependem apenas do quadro atual.
A barra de status e o Resumo mantem a informacao; pausa/retomada e fim
preservam o alerta. Inspecionar um resultado reprovado por REINICIAR nao
pode terminar com uma classificacao global de aprovado.

Erros de entrada/convergencia continuam no status e no arquivo de log.
Aparencia, rolagem do texto e efetiva execucao dos callbacks requerem teste
no MATLAB. Nao se declara que os avisos foram vistos num renderer aqui.

## Evidencias

- Parser/lint dos 53 arquivos M e contratos de fonte.
- 800 referencias adicionais PPP/RPP/RRP/SCARA com geometria e eTCP variados:
  Jacobiano vs diferenca finita e aceleracao vs segunda derivada da FK.
- 200 rotacoes SO3, omega vs Rdot*R^T, aceleracao Euler vs diferenca finita,
  corte +/-pi e composicao de referenciais; testes anteriores mantidos.
- Testes MATLAB preparados: RPP cruzando pi com cursos amplos/restritos,
  SCARA com curso de cotovelo negativo, PPP rejeitado, consistencia de
  aceleracao, SO3/meia volta/voltas Euler e niveis de aviso. Nao executados.

## Condicoes que o professor pode variar

Comprimentos positivos, cursos, plano inclinado, base deslocada/rotacionada,
TCP excentrico, ramos RRR, percursos e superficies configuraveis sao entradas
previstas. Recalcular sempre; nao supor que alterar um elo preserve alcance.
Ramos proibidos, destino no vazio interno, orientacao incompatível e falta
de convergencia devem ser apresentados como rejeicao/diagnostico, nao como
uma trajetoria executada. Curso que impede continuar por +/-pi nao deve
ser contornado enrolando o numero sem movimento fisico.

Nao ha garantia para toda combinacao de parametros: amostragem e derivadas
numericas possuem erro, IK com offsets tem busca limitada, DLS fornece
estimativas diferenciais amortecidas e nao um controlador dinamico integrado.
Cantos/LSPB podem ter derivadas descontinuas; jerk mostrado e do perfil.
Nao ha prova continua de colisao/alcance, dinamica de motores, juntas passivas
completas, calibracao industrial ou controle de ferramenta pela normal.
Massas sao positivas no modelo de CM e unidades devem ser respeitadas.
O teto de amostras protege recursos, mas nao certifica tempo de execucao.

## Aceitacao restante

Executar diagnosticar_compatibilidade, verificar_codigo_simulador,
verificar_simulador_robotica e verificar_layout_responsivo na copia completa.
Depois testar visualmente alteracoes de parametros, rejeicoes e avisos,
pausa/retomada/fechamento. A aprovacao de uma copia anterior nao valida esta.

## Saida recebida do MATLAB em 25/11/2026

MATLAB R2026b Update 2, 26.2.0.3468271: diagnostico de versao, recursos,
propriedades e arquivos aprovado. O checkcode interrompeu a sequencia com
12 apontamentos em cinco arquivos: FXSETA nos loops de controles dos apps,
MSNU em supressao antiga do RRR, AGROW nas listas de propostas/resumo,
ALIGN e NASGU no Stewart. A saida nao registra execucao dos testes numericos
ou do layout depois dessa interrupcao.

Corrigidas as causas sem desabilitar verificadores: indexacao dos controles
por contador, capacidade de 12 candidatos prealocada com contagem explicita,
registro da contagem de pontos fora da celula antes de montar a mensagem,
remocao da supressao obsoleta e do calculo de plano sobrescrito, bloco
if/else/end com alinhamento normal. Sem alteracao das formulas cinematicas,
limites, ordem ou numero de candidatos considerados na busca.

Parser/lint dos 53 M e auditoria independente repetidos apos a correcao.
Novo checkcode e testes numericos precisam ser executados no MATLAB;
nao se declara que a nova saida do Code Analyzer ja foi aprovada.

~~~~


## AUDITORIA_CONSOLIDADA.md

~~~~text
# Auditoria consolidada do escopo de cinemática

Referência de código: `30b5b4a`, revista nesta conversa em 25/11/2026.
Este documento prevalece sobre os estados históricos “MATLAB pendente”
das auditorias anteriores para a cópia efetivamente testada pela usuária.
Não substitui uma rubrica diferente ainda não fornecida pelo professor.

## Base e conclusão

Confrontados o texto `Notas_conversa_antiga.txt` (“PROJETO MATLAB — SIMULADOR
DE ROBÓTICA”), as duas fotos do quadro e os pedidos posteriores da conversa
com os 53 arquivos MATLAB, os verificadores e as evidências independentes.
Os capítulos antigos não foram relidos nesta rodada: não estavam acessíveis
para nova consulta. Não se atribui a eles uma verificação que não ocorreu.

Os recursos principais do escopo conhecido estão implementados e a última
saída enviada pela usuária termina com “Verificacao global concluida:
todos os robos passaram.” Não há prova de ausência de erros em qualquer
combinação de parâmetros; restam inspeção visual/operacional e as duas
ambiguidades de requisito explicitadas abaixo. Nesta rodada não foi
necessária outra alteração dos cálculos ou da interface.

## Matriz de requisitos e evidências

| Pedido conhecido | Implementação localizada | Verificação e limite |
|---|---|---|
| Cinco modelos sem pulso | `fk_cadeia_aberta`, planejadores genérico e RRR | PPP PxPyPz, RPP RzPzPr, RRP RzRyPr, SCARA RzRzPz, RRR RzRyRy. Suíte nativa passou. |
| Versões com pulso | `planejar_manipuladores_6gl` | PPP/SCARA 4 GL axial Z; RPP/RRP 6 GL com sequências configuráveis; RRR 6 GL XYX. Não se exige pose arbitrária nos modelos 3/4 GL. |
| Stewart 6-UPS | `funcoes_stewart`, `resolver_direta_stewart`, `app_stewart` | IK, Jacobiano, FK recuperada das pernas, ferramenta excêntrica e referenciais testados. Modelo ideal, sem todas as restrições das juntas passivas. |
| Referenciais W, 0 e F | Planejadores e interfaces | Transformações, base deslocada/rotacionada, Euler ZYX em [roll pitch yaw], plano inclinado e unidades testados. |
| Definição do plano | Interfaces | Normal + x, Euler ou três pontos; ortogonalização e rejeição de degeneração. |
| Reta, várias retas, arco e círculo | `catalogo_trajetorias`, `caminho_plano` | Catálogo compartilhado nas duas famílias, com testes de geometria e planos inclinados. |
| Variável, pontos por mouse/tabela e figuras fechadas regulares | Spline C2, lista/importação, polilinha com paradas; triângulo, quadrado, hexágono | Matemática testada; cliques, importação real e fluxo de GUI requerem inspeção. Número arbitrário de lados não foi explicitamente exigido nem implementado. |
| Esfera, calota, superfície qualquer, elipsoide, toroide | `caminho_superficie`, `painel_superficie` | Cinco superfícies com curva UV, derivadas e normais; superfície livre parametrizada. Separadas do seletor de percursos planares e da casca do workspace. |
| Perfis cúbico, quíntico, sétimo e LSPB | Planejadores | Extremos e derivadas testados. Quinas de polilinha e LSPB não têm a mesma suavidade de uma reta quíntica regular. |
| Arranque/jerk | Perfil temporal | Exibe derivada terceira de s(t), em 1/s³. Não calcula automaticamente jerk de cada junta ou do TCP; confirmar se o professor pretendia estes últimos. |
| Discretização | Interfaces e planejadores | Cadeias abertas: N intervalos → N+1 amostras. Stewart: campo explicitamente “Amostras”, d.N pontos. Confirmar se a mesma convenção de intervalos é obrigatória para a Stewart; não alterada silenciosamente. |
| Posição, velocidade e aceleração | Juntas, TCP, elos/pontos e CM | q/dq/ddq, componentes lineares/angulares, J e Jdot; testes de identidades e referências independentes. Próximo de singularidade, DLS dá estimativas amortecidas, não uma garantia de rastreamento dinâmico. |
| Matrizes e equações | Abas Matrizes, Jacobianos e Equações | T01/T12/T23/T03/TTCP/TW0/TWF nos modelos seriais; transformações próprias da plataforma na Stewart. Expressões nominais em texto, sem depender de Symbolic Toolbox. |
| Ombro, cotovelo e excentricidades | IK RRR 3/6 GL e camada robusta | Quatro ramos, cursos, e1/e2/e3/eTCP locais e equivalentes angulares. Excentricidades são translações, não desalinhamento angular genérico. |
| Flange, pulso e ferramenta | FK/IK com recuo terminal orientado | Centro do pulso não precisa estar na reta do TCP. Comprimentos e pontos exportados são distintos. |
| Singularidades, alcance e continuidade | Sigma/condição, DLS, diagnóstico de alcance, camada robusta RRR | Vazio interno, eixo da base, XYX degenerado, limites, refinamento e rejeição testados. Não cria alcance nem garante atravessar toda singularidade. |
| Avisos e trajetórias inviáveis | `resumo_validacao`, status, logs e trilha com NaN | Rejeição conserva pose/erro para análise, não liga trilha inválida. Alertas globais preservados no término. Testar visualmente texto e pausa/reinício. |
| Comparação desejada × realizada | FK serial e direta independente Stewart | Erros de posição/orientação separados. Precisão numérica não certifica colisões ou um robô físico. |
| Workspace | Amostragem FK, cascas e cortes/projeções | Considera cursos/offsets sob hipóteses declaradas. Pulso fixo e Stewart representam cortes translacionais, não todo o espaço de poses 6D. Vistas lado a lado em janela comum. |
| Interface, controles e desempenho | Grids, rolagem, timers e handles reutilizados | Simular, pausar/continuar, reiniciar, foco, câmera e fechamento protegidos. Sem garantia para todo monitor/versão; mínimo base R2019b com diagnóstico de recursos. Benchmark visual real ainda pendente. |
| Salvamento e dados do professor | MAT serial/exportação Stewart, `ler_mat_professor` | Esquema do app conhecido; importação externa tolerante não garante interpretar qualquer MAT sem nomes/unidades. Testar arquivo real quando disponível. |
| Dimensões realistas | Referências UR5e/UR3e, Yamaha SCARA, cursos igus PPP | RRR compacto é opcional. RPP/RRP/Stewart mantêm hipóteses didáticas identificadas; faltam modelos comerciais compatíveis confirmados para esses três. Não são réplicas industriais. |

## Evidências efetivamente obtidas

- Nesta rodada: parser e lint MISS_HIT dos 53 M sem apontamentos; cobertura
  dos arquivos pelo checkcode conferida; `git diff --check` limpo.
- Auditoria independente repetida: 34 contratos literais; 1000 referências
  RPR, 200 RRR com offsets, 101 poses Stewart, 300 casos de superfícies,
  500 dilatações temporais, 450 posições de janelas, 800 estados dos modelos
  3 GL e 200 rotações SO3. Resultados em `evidencias/auditoria_independente.json`.
  Referências Python/SciPy/SymPy não executam os solvers ou a GUI MATLAB.
- MATLAB R2026b Update 2 da usuária: checkcode completo limpo e suíte global
  concluída após restaurar o arquivo serial divergente. A saída inclui
  superfícies, 3 GL, 4/6 GL, camada robusta RRR e Stewart. O teste novo dos
  exemplos dimensionados executa antes das mensagens restantes da suíte 6 GL.
- Manual RRR 3 GL: caminho afastado com curvas sem saltos, bom condicionamento
  e erro TCP máximo informado de 2,99e-16 m. Não estender essa evidência a
  outro caminho ou ao modo 6 GL.
- MAT RRR 6 GL investigado: pose correta, mas centro do pulso próximo ao eixo,
  condicionamento desfavorável e alta velocidade. Motivou exemplo novo com
  conferência prévia e opção compacta, não afrouxamento dos critérios.

## Pendências reais e fronteira do escopo

1. Executar o roteiro visual `ROTEIRO_TESTE_COMPLETO.md`, incluindo os dois
   exemplos RRR, workspace lado a lado, avisos e fechar durante movimento.
2. Confirmar a interpretação de jerk e de intervalos/amostras na Stewart.
3. Confirmar arquitetura e dimensões comerciais se o professor pedir um robô
   industrial específico; não confundir geometria didática com calibração.
4. Um MAT real do professor e outras anotações podem revelar requisitos
   adicionais; não foram presumidos como atendidos.

Colisões volumétricas, dinâmica/torques/motores, DH arbitrário editável,
orientação automática pela normal e desvio universal não estão implementados.
Não foram identificados como exigências explícitas do escopo de cinemática
fornecido. Não são adicionados como novas obrigações nesta auditoria.

~~~~


## AUDITORIA_ESTABILIDADE.md

~~~~text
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

~~~~


## AUDITORIA_PLANO_SUPERFICIE.md

~~~~text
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

~~~~


## COMPATIBILIDADE_TELAS.md

~~~~text
# Compatibilidade e dimensionamento — 24/11/2026

## Versoes

Nao e possivel prometer qualquer versao do MATLAB. A base declarada e
R2019b (9.7), por causa dos componentes usados. Agora os pontos de entrada
recusam versoes anteriores com mensagem clara, antes de construir a janela.
Isso nao equivale a homologacao de todas as releases posteriores.

O diagnostico confere funcoes e, por metadados publicos, propriedades
obrigatorias: Panel.Scrollable/AutoResizeChildren/SizeChangedFcn,
Label.WordWrap e GridLayout.RowHeight/ColumnWidth/Padding. Nao cria figuras,
nao percorre AnnotationPane e nao inicia timers. Uma instalacao sem algum
recurso recebe erro explicito. Exportacao PNG continua opcional/fallback.

Os relatos da usuaria em R2026b pertencem a versoes anteriores do codigo;
nao certificam a versao atual nem outras releases, sistemas ou navegadores.

## Telas, DPI e polegadas

O tamanho em polegadas nao define a area disponivel: importam os pixels
logicos reportados pelo MATLAB, escala do sistema, zoom do navegador e
barras da interface. Nao se multiplica o tamanho novamente pelo DPI.

- Usa o monitor do ponteiro, inclusive origens negativas; ha fallback para
  ScreenSize se a lista de monitores nao for utilizavel.
- Posicao inicial centralizada, limitada ao tamanho pedido e a 92% da area
  apos margens para moldura/barras. Nao cresce proporcionalmente numa tela 4K/8K.
- Central: ate 1000 x 650; apps: ate 1000 x 700; workspace: ate 1050 x 700
  pixels logicos, sempre reduzidos se a area reportada for menor.
- Retirada a maximizacao automatica dos tres aplicativos. O usuario ainda
  pode maximizar/redimensionar manualmente.
- Rolagem preserva os tamanhos minimos dos controles quando falta espaco,
  sem prometer todos os controles simultaneamente visiveis numa tela minima.

No MATLAB Online, a area virtual reportada pelo servidor pode diferir do
viewport real do navegador. Essa diferenca nao pode ser resolvida por
polegadas ou ScreenSize apenas. Os limites iniciais reduzem o problema,
mas zoom, navegacao e moldura devem ser conferidos no ambiente real.

## Janela do workspace

Atualizacao de 25/11: vistas 3D e 2D permanecem lado a lado em todos os
manipuladores, incluindo Stewart. Canvas minimo de 1040 x 740, com rolagem
em janelas menores; janela inicial continua limitada a 1050 x 700.
Colunas com proporcao 1.2:1 preservam espaco para ambas as vistas.

Removido o callback SizeChangedFcn do canvas: ele era inibido por
AutoResizeChildren='on', gerava aviso e podia deixar o layout empilhado
mesmo em uma janela larga. O grid redimensiona as vistas automaticamente;
nao e necessario recalcular FK, nuvem, cascas ou cortes ao redimensionar.
Validacao visual no MATLAB ainda necessaria apos atualizar.

## Verificacoes e limite real

- Parser e lint dos 51 arquivos M, com alvo sintatico R2019b.
- Referencia Python: 450 combinacoes de resolucao, escala 100/125/150/200/300%,
  origem de monitor e tamanho pedido. Nao testa renderer/DPI reais.
- Regressoes MATLAB ampliadas para tela pequena, retrato, ultrawide, 4K/8K,
  coordenadas negativas e ausencia de maximizacao automatica na fonte.
- Essas regressoes MATLAB, abertura, fechamento e disposicao visual ainda
  nao foram executadas neste ambiente sem MATLAB.

Executar diagnosticar_compatibilidade, verificar_codigo_simulador,
verificar_simulador_robotica e verificar_layout_responsivo antes de abrir.
Depois conferir a janela normal e manualmente maximizada, workspace e
controles em 100%, 125%, 150% e 200%, inclusive num navegador menor.
O teste grafico opcional continua sendo uma unica figura minima, sem
abrir os apps ou fazer estresse de timers.

~~~~


## CONFERENCIA_REQUISITOS.md

~~~~text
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

~~~~


## CONTINUIDADE_RRR_3GL.md

~~~~text
# Continuidade do RRR 3 GL no plano Euler

## Caso recebido e reproducao

A usuaria informou restante padrao, primeiro Euler `[0 45 0]` em radianos,
e depois o mesmo vetor em graus, com mudanca abrupta de postura nos dois.
45 rad nao equivale a 45 graus: apos voltas completas corresponde a cerca
de 58,3101 graus. Porem a unidade nao era a causa unica do problema.

A interface usa uma rotacao adicional sobre o referencial vertical
`R_0F=Rz(yaw)*Ry(pitch)*Rx(roll)*[1 0 0;0 0 1;0 -1 0]`. Essa convencao,
o caminho, os comprimentos, o perfil, a duracao e os limites foram mantidos.
Nesse caso a reta cruza x_0=y_0=0. A cada ponto, o solver anterior priorizava
a primeira semente geometrica, cujo `atan2(y,x)` salta em pi ao mudar o
sinal de x nessa reta. O automatico nao escolhia a continuacao fisica mais
proxima: a base podia girar 180 graus entre amostras.

## Correcao

- Sementes continuam respeitando ombro/cotovelo permitidos. Entre solucoes
  com residuo valido, prioriza continuacao dentro do passo configurado e
  proximidade fisica a postura anterior; nao o indice da primeira semente.
- Angulos equivalentes sao escolhidos dentro dos limites, perto do ultimo
  valor fisico. Nao se usa distancia enrolada como substituta do movimento.
- No eixo, o azimute geometricamente livre preserva o valor anterior;
  no caso totalmente dobrado de elos iguais, preserva a coordenada livre.
- Passo proposto maior que `maxPassoAngular` (padrao pi/4) reprova a amostra
  e preserva a pose anterior. Isso tambem protege selecoes explicitas que
  nao permitem continuar por um ramo suave. Nao relaxa limites ou ramos.
- Amostras rejeitadas mantidas paradas exibem dq/ddq nulos, em vez de
  velocidades calculadas para o movimento desejado que nao foi executado.
- A reta pode cruzar o eixo entre amostras, mesmo sem sigma_min amostrado
  igual a zero. Novo campo `indices_cruzamento_eixo` informa os segmentos
  que contem essa intersecao; alerta aparece no status, final e Resumo.
  Nao e aplicado como prova de intersecao exata a curvas nao lineares.
- Tooltip esclarece graus/radianos sem converter silenciosamente a entrada.

## Evidencias e limites

Referencia geometrica independente com 100 intervalos, valores padrao de
interface e selecao automatica:

| Entrada | Maior passo anterior | Maior passo continuo de referencia |
|---|---:|---:|
| 45 graus | 180 graus | 2,6591 graus |
| 45 radianos | 180 graus | 2,9846 graus |

A referencia preserva q1 constante e reproduz o TCP com erro de ordem
1e-16 m. Sao referencias NumPy, **nao execucao do solver MATLAB**.
CSV e JSON em `evidencias/`. O parser/lint dos 47 M passou.

Testes MATLAB preparados em verificar_simulador_cadeias_abertas: ambos
os angulos em automatico, ramo imposto reprovado com pose mantida,
representacao atravessando pi com limites amplos e ponto exatamente no
eixo com azimute preservado. Execucao MATLAB/GUI continua pendente.

O cruzamento continua singular: o Jacobiano perde posto no eixo, mas
esta tarefa XZ admite uma continuacao com q1 constante. Isso nao significa
que qualquer velocidade/orientacao possa atravessa-lo. O caminho proximo
a base ainda pode exigir forte dobramento; o modelo nao certifica colisao
do braco com a base, piso ou ambiente. Nenhum waypoint foi movido para
esconder a singularidade ou garantir artificialmente o seguimento.

~~~~


## Notas_conversa_antiga.txt

~~~~text
PROJETO MATLAB — SIMULADOR DE ROBÓTICA

Contexto:
Projeto acadêmico de Robótica em MATLAB. O simulador reúne:
1. Cinco manipuladores de cadeia aberta:
   - Cartesiano PPP
   - Cilíndrico RPP
   - Esférico RRP
   - SCARA RRP
   - Antropomórfico RRR
2. Plataforma de Stewart 6-UPS, como cadeia fechada.
3. Versões dos manipuladores abertos:
   - Sem pulso: 3 GL;
   - Com pulso: 4 GL para PPP e SCARA;
   - Com pulso: 6 GL para Cilíndrico, Esférico e Antropomórfico.

Objetivo:
Planejar trajetórias no plano {F}, converter para a célula de produção {W}, resolver cinemática direta/inversa, animar, avaliar limites articulares, singularidades, espaço de trabalho, erros, velocidades, acelerações, arranque/jerk e orientar a apresentação didática.

PASTA PRINCIPAL ATUAL:
C:\Users\ESTER\Documents\Codex\2026-09-11\ol\outputs\manipuladores_6GL

Existe uma cópia mestre que deve permanecer sincronizada:
C:\Users\ESTER\Documents\Codex\2026-09-11\ol\outputs\simulador_robotica_unificado_com_pulso_4e6gl

ARQUIVOS PRINCIPAIS:
- app_simulador_robotica.m
  Central do programa. Abre cadeia aberta ou Stewart.
- app_cadeias_abertas_com_pulso.m
  Interface principal dos cinco manipuladores, com 3, 4 e 6 GL. É o arquivo mais alterado e mais importante para interface/visualização.
- planejar_manipuladores_6gl.m
  Planejador cinemático dos manipuladores com pulso.
- planejar_antropomorfico_plano.m
  Planejador especializado do RRR sem pulso, incluindo excentricidades, ramos de ombro/cotovelo e Jacobiano.
- planejar_cadeia_aberta_plano.m
  Planejador dos demais robôs sem pulso.
- caminho_plano.m
  Geometrias no plano: reta, polilinha, arco e circunferência.
- fk_cadeia_aberta.m
  Cinemática direta dos modelos abertos.
- app_stewart.m
  Interface/simulação da plataforma de Stewart.
- funcoes_stewart.m
  Funções matemáticas da Stewart.
- verificar_codigo_simulador.m
  Executa checkcode em todos os arquivos.
- verificar_simulador_robotica.m
  Executa verificações numéricas do conjunto.
- verificar_simulador_cadeias_abertas.m
  Verifica os cinco modelos sem pulso.
- verificar_simulador_6gl.m
  Verifica os modelos com pulso.
- verificar_stewart.m
  Verifica a Stewart.
- verificar_regressoes.m
  Regressões de interface, abertura, workspace e dados.
- diagnosticar_compatibilidade.m
  Diagnóstico de versão/layout/arquivos.

COMO RODAR:
1. Entrar na pasta do pacote.
2. Rodar:
   diagnosticar_compatibilidade
   verificar_codigo_simulador
   verificar_simulador_robotica
3. Abrir o sistema por:
   app_simulador_robotica

Nunca abrir apenas app_antropomorfico.m esperando acessar a Stewart. O ponto correto de entrada é app_simulador_robotica.m.

CONVENÇÕES DE REFERENCIAIS:
- {0}: base do manipulador.
- {F}: referencial do plano de trajetória.
- {W}: célula de produção/mundo.
- Para o plano:
  p_0 = R_0F * p_F + O_F
- Para a célula:
  p_W = R_W0 * p_0 + O_W0
- Convenção Euler ZYX:
  [roll pitch yaw] = [phi theta psi]
  R = Rz(yaw) * Ry(pitch) * Rx(roll)

PLANO E TRAJETÓRIA:
- O plano pode ser definido por:
  1. Origem, normal z_F e direção x_F;
  2. Euler ZYX;
  3. Três pontos.
- x_F deve ser ortogonalizado em relação a z_F.
- y_F = z_F × x_F.
- O caminho é planejado em {F}; os pontos Pi, Pf e C têm z_F = 0.
- Caminhos disponíveis:
  - reta;
  - polilinha/lista de pontos;
  - arco;
  - circunferência.
- A polilinha pode ser inserida manualmente, importada por .xlsx/.csv/.txt ou marcada no plano 2D.
- N intervalos produzem N+1 amostras.
- Perfis temporais:
  - cúbico;
  - quíntico;
  - sétimo grau;
  - LSPB, reta-parábola-reta.
- Sétima ordem é usada para suavizar jerk/arranque.

MODELOS CINEMÁTICOS:
- PPP: P(x)-P(y)-P(z).
- RPP cilíndrico: R(z)-P(z)-P(radial).
- RRP esférico: R(z)-R(y)-P(radial).
- SCARA: R(z)-R(z)-P(z).
- RRR antropomórfico: R(z)-R(y)-R(y).

ANTROPOMÓRFICO RRR:
- Possui configuração de ombro direito/esquerdo e cotovelo acima/abaixo.
- Excentricidades locais disponíveis:
  e1, e2, e3 e eTCP.
- Excentricidades entram na FK, IK e Jacobiano.
- A trajetória sem pulso usa IK específica e preserva o ramo escolhido.
- Quando uma pose é inalcançável ou ultrapassa limite:
  - a pose física limitada é mantida para cálculo de erro;
  - a trajetória magenta é interrompida visualmente com NaN;
  - o programa informa a causa na barra de status;
  - não deve ligar visualmente configurações incompatíveis.

PULSOS:
- PPP e SCARA:
  - Pulso de 1 GL axial Z.
  - Total de 4 GL.
- Cilíndrico e Esférico:
  - Pulso genérico de 3 GL.
  - Sequências editáveis: ZYX, XYX e ZYZ.
  - Total de 6 GL.
- Antropomórfico:
  - Pulso esférico XYX.
  - Total de 6 GL.
- Comprimentos editáveis:
  - l_p: centro do pulso até a flange;
  - l_e: flange até a extremidade.
- O deslocamento terminal é:
  d = [l_p + l_e; 0; 0] + eTCP
- O planejador recua d da ponta desejada para obter a posição do centro do pulso antes de resolver a IK da base.
- O TCP é a ponta final/vermelha. A trajetória desejada vale apenas para o TCP.
- Centro do pulso e flange podem ficar fora da linha da trajetória; isso é fisicamente esperado.
- O app tem campos:
  - Euler inicial do PT;
  - Euler final do PT.
  Eles controlam a orientação desejada do ponto terminal quando o pulso está ativo.
- Padrões:
  - PPP/SCARA: Euler final [0 0 0.12] rad.
  - Cilíndrico/Esférico/RRR: Euler final [0.05 -0.04 0.08] rad.
  - Euler inicial padrão: [0 0 0].
- No RRR, os limites padrão do pulso são [-pi, pi] para as três juntas. Não voltar ao limite antigo de ±2.199 rad na junta central: ele reprovava a própria trajetória padrão.

REGRA IMPORTANTE SOBRE 3 GL:
- Um robô de 3 GL pode seguir uma trajetória de posição com erro praticamente nulo.
- Isso não significa que ele controla a pose completa de 6 GL.
- Sem pulso, a orientação exibida é apenas informativa/referencial, não uma exigência de rastreamento.
- Com pulso, posição e orientação são controladas.

MATRIZES E SAÍDAS:
- T01, T12, T23: transformações dos três elos da base.
- T03: transformação até o centro do pulso/final do braço.
- TTCP: transformação até o ponto terminal.
- TW0: transformação da base {0} para a célula {W}.
- TWF: transformação do plano {F} para {W}.
- P_desejada_W: trajetória pedida em W.
- P_TCP_W: trajetória efetivamente alcançada pelo TCP em W.
- P_flange_W: flange do pulso em W.
- q, dq, ddq: posição, velocidade e aceleração articular.
- J: Jacobiano total.
- sigmaMin/condJ: métricas de singularidade.
- erro_posicao: norma entre TCP real e ponto desejado.
- erro_orientacao_rad: erro angular do ponto terminal.

SINGULARIDADE:
- Avaliar por sigma mínimo e condição do Jacobiano.
- Limiar padrão: 1e-5.
- Próximo da singularidade: aviso e uso de DLS.
- Cor no workspace:
  - azul/ciano: seguro;
  - laranja: alerta;
  - vermelho: singularidade.
- O robô exibido no workspace não deve ser vermelho, pois vermelho é reservado para singularidade.

INTERFACE E REGRAS VISUAIS:
- Tema escuro.
- Barra lateral esquerda deve possuir rolagem dentro de cada aba.
- Botões principais ficam fixos em “Ações e câmera”.
- Não usar posições rígidas dependentes de resolução.
- Layout com uifigure/grid responsivo.
- Não deixar gráficos pequenos ou deslocados; usar grids e centralização.
- Animação 3D:
  - braço em azul;
  - pulso em laranja;
  - TCP em vermelho;
  - trajetória desejada em amarelo tracejado;
  - trajetória real em magenta;
  - plano em azul claro tracejado.
- Referenciais:
  - x vermelho;
  - y verde;
  - z azul.
- A visualização principal foi simplificada para não ficar poluída:
  - manter {0} e o referencial final do braço {3};
  - ocultar os referenciais intermediários {1} e {2}.
- Não voltar a desenhar muitos eixos internos do pulso na animação principal: isso deixou a cena bagunçada.
- A sequência do pulso deve aparecer no título/status, por exemplo: “Antropomórfico RRR com pulso XYX”.
- Durante pulso, a barra de status informa o erro atual do TCP em metros.

BOTÕES E ANIMAÇÃO:
- SIMULAR: recalcula usando os valores atuais.
- PAUSAR: interrompe e muda para CONTINUAR.
- CONTINUAR: retoma da pose onde parou.
- REINICIAR: volta à primeira pose e inicia automaticamente.
- Não apagar/deletar timer dentro do próprio TimerFcn.
- Usar token de animação para impedir callback antigo de alterar uma execução nova.
- O erro “DestroyedObject PrivateButtonPushedFcn” já foi tratado com cuidado de timers e callbacks.

ESPAÇO DE TRABALHO:
- Cadeias abertas:
  - nuvem gerada por FK e projeções XY/XZ/YZ;
  - considerar limites, singularidade e offsets.
- Com pulso:
  - o workspace completo teria 4 ou 6 dimensões;
  - mostrar corte translacional com pulso fixo é aceitável, desde que explicado.
- Stewart:
  - workspace é translacional/local e deve ser apresentado com corte 3D e projeções;
  - evitar janela gigantesca e eixos sem enquadramento.
- Ajustar limites da figura com base nos dados reais, não valores globais enormes.

STEWART:
- Não alterar sua matemática sem necessidade.
- Campos da plataforma usam origem/plano, Euler da plataforma, geometria, q mínimo/máximo, limiar de cond(J), DLS etc.
- Pausar/continuar e reiniciar já foram ajustados.
- A trajetória correta é a do centro/plataforma/TCP definido; não confundir com aro da plataforma.
- Workspace foi reformulado para usar fronteira/projeções, não aparência “apocalíptica”.
- Ainda pode exigir refinamento estético, mas não é prioridade atual quando estamos focando nos manipuladores abertos.

VALIDAÇÕES JÁ IMPLEMENTADAS:
- Plano inclinado preserva trajetória em z_F = 0.
- Convenção Euler ZYX consistente.
- Perfis cúbico, quíntico, sétimo e LSPB validados.
- Geometrias reta, polilinha, arco e circunferência validadas.
- Cinco manipuladores 3 GL validados.
- Cinco manipuladores com pulso 4/6 GL validados.
- Excentricidades do RRR entram em FK, IK e Jacobiano.
- Singularidade de SCARA/RRR preserva dados e informa alerta.
- Checkcode estava limpo na última execução confirmada pela usuária.

CUIDADOS AO EDITAR:
- Não quebrar as duas cópias do pacote: sincronizar o arquivo alterado na pasta principal e na cópia mestre.
- Não remover os campos de plano, orientação, espaço de trabalho, singularidade, comparação ou ajuda.
- Não tratar orientação como requisito de 3 GL.
- Não mostrar uma linha de trajetória real contínua através de amostras inválidas.
- Não chamar qualquer trajetória “aprovada” se houver índices inválidos ou pontos fora da célula.
- Não afirmar que um pulso mudou visualmente só porque a sequência foi alterada: se o TCP final tiver a mesma pose, a silhueta externa pode parecer semelhante; as diferenças aparecem em q_p, matrizes, Jacobianos e orientação.

ÚLTIMO ESTADO:
- O arquivo mais recentemente editado foi:
  app_cadeias_abertas_com_pulso.m
- Foram incluídos campos padrão de orientação do ponto terminal.
- Foram ampliados os limites padrão do pulso XYX do RRR.
- A animação foi simplificada novamente após os eixos internos do pulso terem deixado a tela poluída.
- O próximo passo recomendável é executar:
  verificar_codigo_simulador
  verificar_simulador_robotica
  e então testar visualmente o RRR com pulso usando “Restaurar padrão deste robô”.


~~~~


## PROXIMAS_ETAPAS.md

~~~~text
# Estado atual e próximas etapas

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


> Revisao de telas: maximizacao inicial removida, workspace limitado com
> disposicao adaptavel e diagnostico de recursos/propriedades. Veja
> COMPATIBILIDADE_TELAS.md. Nenhuma homologacao universal de versao/DPI.


> Atualizacao posterior em 24/11/2026: ajuste temporal uniforme, limites
> amostrados informados, busca limitada de alternativas com escolha explicita,
> comparacao/restauracao do pedido original e recorte Stewart implementados.
> Veja ASSISTENCIA_PLANEJAMENTO.md para uso, limites e testes. 51 arquivos M.
> Escalas PPP/SCARA receberam fontes oficiais; RPP/RRP/Stewart continuam
> didaticos. Execucao MATLAB/GUI e benchmark ainda pendentes.


Este é o roteiro ativo. Relatórios e listas anteriores foram retirados da
pasta dos códigos e preservados em `historico/`. Movê-los não significa
que testes MATLAB ainda pendentes foram aprovados.

## Correções incorporadas

- Caminhos planares: reta, polilinha, spline C2, polilinha com paradas,
  arco, circunferência, elipse e triângulo/quadrado/hexágono regulares.
- Continuidade RRR com pulso: padrão viável de extensão de 14 cm,
  representação angular dentro dos limites, dois ombros/dois cotovelos,
  tratamento XYX singular e bloqueio de saltos propostos excessivos.
- Orientação entre extremos pela menor rotação em SO(3), sem exigir
  orientação arbitrária em 3 GL ou nas arquiteturas axiais de 4 GL.
- Layout com rolagem, posicionamento de janelas, tema escuro, modo de foco
  e organização de Equações/Resumo/Ajuda por seções.
- Duração inicial de 10 s, unidades do RRR e legendas do Jacobiano/DLS
  corrigidas. Erros de posição e orientação em subabas diferentes.
- Referenciais didáticos corrigidos: o plano `{F}` não integra a cadeia
  serial de elos. Robô e plano partem da base `{0}` por ramos diferentes.
- Velocidades e acelerações angulares por elo no modo com pulso agora
  incluem os elos do braço; anteriormente a interface preenchia zeros
  nesses campos e atualizava somente o TCP.
- No RRR com pulso, Resumo descreve a seleção por proximidade da postura
  anterior. Seletores agora ficam habilitados em 3 e 6 GL, com modos automáticos
  ou ramos explícitos; a revisão atual implementa a restrição no solver 6 GL.

- Padroes de bancada coerentes para PPP, cilindrico, esferico, SCARA e
  Stewart, com extensoes terminais e cursos ajustados em conjunto. Valores
  didaticos e fontes estao em `REFERENCIAS_DIMENSIONAIS.md`.

## Validação ainda pendente na instalação de uso

```matlab
diagnosticar_compatibilidade
verificar_codigo_simulador
verificar_simulador_robotica
verificar_layout_responsivo
```

A análise sintática atual dos 37 arquivos passou; as novas fórmulas angulares
foram conferidas independentemente em Python em 500 estados/2000
referenciais. Isso não substitui executar os verificadores MATLAB.
As imagens fornecidas pela usuária demonstram execução de uma versão
anterior do RRR, mas não constituem execução de todas as regressões atuais.

Conferir também os três modos pela central, telas com diferentes tamanhos
úteis, DPI/zoom, pausa/continuação/reinício e navegação das novas seções.
Arquivos MAT antigos preservam os valores salvos, incluindo duração.

## Próximas extensões, dependentes de definição de escopo

- Polígonos com número arbitrário de lados e curvas livres periódicas.
- Superficies espaciais: esfera, calota, elipsoide, toroide e livre foram
  implementadas apos a foto do quadro. Validacao MATLAB/GUI pendente;
  orientacao do TCP e independente, e nao ha certificacao de colisao.
- Biblioteca industrial somente após escolher fabricante/modelo/datasheet.
- Confirmar com o professor as sequências físicas do pulso cilíndrico e
  esférico antes de modificar as arquiteturas didáticas editáveis.
- Limites de velocidade/aceleração exigem valores físicos por junta; o
  critério atual de passo angular é diagnóstico da amostragem.
- Dinâmica de torques, inércia, motores/PWM e colisões ainda não são
  capacidades implementadas. Massas e centros de massa não as substituem.

Não eliminar essas pendências por apenas alterar texto ou arquivar relatórios.

## Evidência recebida do MATLAB R2026b (commit 140f2f7)

A usuária clonou a main no MATLAB Drive. O diagnóstico e o Code Analyzer
passaram nos 27 arquivos. As regressões e os cinco modelos sem pulso
passaram. No modo com pulso, passaram os casos especiais RRR/XYX,
orientação de fronteira e os modelos PPP, cilíndrico, esférico e SCARA.

O teste geral do RRR com excentricidade eTCP=[0.012;-0.006;0.008] falhou.
Na reprodução independente, 100 intervalos propõem um passo de 45,28 graus,
acima do diagnóstico de 45 graus; a pose mantida produz o desvio que a
asserção genérica chamava de erro de posição. Com 200 intervalos, a mesma
tarefa propõe no máximo 22,84 graus e não aciona a proteção na reprodução.
O teste desse caso foi refinado para 200 intervalos, preservando caminho,
limites e tolerâncias. Uma regressão separada mantém o caso de 100
intervalos para exigir a rejeição e retenção da pose. Esses testes novos
ainda precisam de execução MATLAB. Stewart e o teste gráfico de layout
não têm conclusão confirmada na saída recebida, pois a suíte parou no RRR.

## Espaço de trabalho com pulso: visualização revisada

3D maior, projeção XY/XZ/YZ selecionável, legenda externa e controles de
visibilidade/enquadramento. Amostragem determinística de baixa discrepância
mais limites/pontos médios, sem RNG ou toolbox. O robô usa o mesmo pulso
fixo do corte. A envoltória convexa foi retirada para não sugerir ausência
de vazios. As cores são da margem posicional do corte, não de todo o
Jacobiano de pose. A interface e a nova regressão de amostragem ainda
precisam ser executadas no MATLAB; análise estática não as valida.

## Casca nominal e distinção de cortes/projeções

Workspace com pulso inicia com superfície translúcida; nuvem opcional.
Para o RRR nominal sem offsets, com cursos completos e vetor distal
coplanar, usa casca esférica analítica que incorpora o TCP. Padrão:
raios externo/interno 0,9572/0,1072 m na escala RRR atual. Limites parciais ou componente lateral
impedem afirmar esse modelo; a alternativa é envoltória amostrada aproximada.
XY/XZ/YZ são vistas 2D com seleção explícita entre corte central e projeção.
Corte analítico é anular; a projeção é disco. Sem solução analítica, pontos
próximos do plano são rotulados como faixa amostrada, não seção exata.
Regressões de raios, FK, centro em W e rejeição dos casos não esféricos
foram adicionadas; execução MATLAB/visual permanece pendente.

## Janela unificada e plano recortado

Todos os manipuladores abertos (3/4/6 GL) e a Stewart usam agora a janela
com casca 3D, corte/projeção 2D e controles de visibilidade. PPP usa caixa;
cilíndrico usa cilindro/setor; SCARA usa cilindro anular; esférico e RRR
usam cascas radiais quando as hipóteses permitem. Casos fora das hipóteses
usam envoltória amostrada identificada como aproximada. Seções intersectam
os triângulos da malha; não são preenchimentos convexos das projeções.

O plano visual é recortado na célula W e incluído no enquadramento. Isso
não modifica nem aprova a trajetória física. A Stewart passa a recuar o
offset TCP antes de verificar os atuadores no workspace, mantendo a mesma
convenção usada pela simulação principal. A trajetória pode ter orientações
diferentes da orientação fixa usada na envoltória local.

Foram removidos os visualizadores antigos duplicados. A análise estática
passou nos 33 arquivos; uma conferência independente cobriu 500 recortes
de planos e 1000 estados SCARA. Novas regressões MATLAB de recorte,
cortes de malha e geometria das cascas foram adicionadas, ainda não executadas.

## Dimensões e seleção de ramos — atualização atual

Escala RRR baseada nos valores verificados da descrição oficial UR5e:
0,1625/0,425/0,3922 m. Modelo continua didático, com pulso XYX e limites
próprios; não é réplica industrial. Fonte e interpretação em
`REFERENCIAS_DIMENSIONAIS.md`. O padrão foi conferido numericamente em
uma reprodução independente. As quatro combinações de ramo foram
conferidas numa tarefa curta viável. A trajetória longa pode ser inviável
para certos ramos dentro dos limites, e não deve ser aprovada à força.

Ramos explícitos agora restringem a IK 6 GL; há tratamento numérico para
offsets e seleção inicial com uma amostra de antecipação para resolver
ambiguidades de representação em +/-pi. Testes MATLAB foram adicionados,
mas ainda precisam ser executados. Os demais datasheets estão pendentes:
www.universal-robots.com, global.yamaha-motor.com, www.igus.com e
www.festo.com foram adicionados ao rascunho de rede. Salvar o rascunho
não aplicou o acesso nem publicou o ambiente. É preciso revisar/salvar e
publicar a configuração para concluir a consulta dos fabricantes.

## PDFs recebidos em docs/

Recebidos e lidos os dois PDFs UR: manual UR5e v5.8 e tabela D-H.
Confirmam as dimensões de referência já usadas. A aba Equações inclui
agora os seis parâmetros D-H para comparação, claramente separados do
modelo didático. Nenhum limite/offset industrial foi transplantado para
outra arquitetura. Fontes, páginas e tabela em REFERENCIAS_DIMENSIONAIS.md.
Ainda faltam fontes para os quatro outros tipos de cadeia aberta; esses
PDFs documentam apenas Universal Robots. MATLAB precisa validar a nova
seção visual; análise sintática não substitui essa conferência.

## Revisao de comparacao, PPP e controles

- Barra do workspace: linhas de 36/38 px com espaco para separacao;
  os grids internos tem margens e altura de linha explicitas. Corrigidas
  tambem margens dos seletores de pontos/elos, matrizes e Jacobianos.
  A area de acoes da Stewart recebeu mais altura para botoes e status.
- Comparacao de todas as cadeias abertas e Stewart usa enquadramento
  metrico comum com limites cubicos. Retas com Y ou Z constante deixam
  de comprimir a caixa 3D. Extremos destacados tornam a sobreposicao legivel.
- Comparacao 3 GL auditada: a curva realizada vem da FK das juntas
  limitadas, nao de copiar a referencia. O titulo com pulso agora tambem
  afirma somente coincidencia posicional, sem inferir erro de orientacao.
- PPP auditado por formula independente, incluindo ferramenta, excentricidade
  e transformacao da base: q1/q2/q3 sao o centro do pulso. O Resumo explica
  por que esse ponto difere do TCP final. O exemplo da imagem chega a
  [0,15;0;0,10] m com ferramenta de 0,15 m e yaw=0,12 rad.
- Stewart: antes a direta recebia a pose desejada em cada amostra, fazendo
  a comparacao retornar zero sem exercitar a recuperacao. Agora o primeiro
  palpite e perturbado e os seguintes usam a solucao anterior. Todas as
  amostras exigem convergencia por residuo das pernas em metros. Falha
  numerica interrompe o calculo com diagnostico, sem aprovar a comparacao.
- `resolver_direta_stewart.m` e compartilhado pelo app e por
  `funcoes_stewart('direta',...)`, removendo a dependencia residual de
  fsolve/Optimization Toolbox. O metodo e local: nao certifica unicidade
  do modo de montagem nem limites mecanicos das juntas passivas.
- Teste de layout ampliado para criar a janela real do workspace, conferir
  o botao e testar enquadramento de reta horizontal/ponto. Regressao PPP
  confere o TCP final com base girada. Regressao Stewart usa TCP excentrico,
  base movida e caso que nao converge.

Evidencia nesta revisao: sintaxe dos 37 arquivos e diff sem erros;
reproducao independente Python de 302 poses Stewart (com/sem offset),
Jacobian analitico conferido por diferencas finitas. Maior erro TCP
1,31e-9 m, residuo de pernas menor que 1e-10 m; ate quatro correcoes por
pose. O caso sem convergencia foi corretamente rejeitado nessa reproducao.
Isso nao substitui executar os novos testes MATLAB e inspecionar os controles.

Pendencias mantidas: validacao MATLAB/visual, parametros fisicos para
velocidade/aceleracao, sequencias de pulso a confirmar com o professor,
colisoes e dinamica. Superficies espaciais e biblioteca industrial continuam
extensoes que exigem especificacao propria; nao foram marcadas como feitas.

## RRR com comprimentos alterados: alcance e singularidades

Relato recebido: provavelmente segundo elo, modo 6 GL; comprimento exato
mensagem ainda nao disponiveis. Nao se afirma reproducao dessa configuracao.
Foi reproduzida uma familia de variacoes do segundo elo mantendo o restante
do exemplo, inclusive ferramenta e orientacao.

A casca nominal do centro do pulso tem centro [0;0;l1], raio interno
abs(l2-l3) e externo l2+l3. Antes de testa-la, o TCP desejado e recuado por
R_desejada*([l_p+l_e;0;0]+eTCP). Com l1=0,1625 m e o caminho padrao,
a distancia requerida varia aproximadamente entre 0,05106 e 0,28152 m.
Portanto, alteracoes pequenas podem excluir pontos do caminho:
l2=0,45 m com l3=0,3922 m produz vazio interno de 0,0578 m.
Mesmo aumentar um elo pode aumentar o vazio interno.

`diagnosticar_alcance_rrr.m` distingue isso de limites/ramos/convergencia
em 6 GL e fornece diagnostico tambem em 3 GL. O Resumo mostra os raios,
a menor margem e o numero de alvos fora da casca. A afirmacao analitica
fica desabilitada com offsets locais que invalidam a geometria nominal;
nesses casos, permanecem FK, IK e Jacobiano completos.

Atalho novo, na aba Atalhos: **Exemplo de caminho afastado da base**.
Substitui explicitamente plano/caminho por uma reta de [0,45;-0,05;0]
a [0,35;0,20;0] em F, com plano vertical em z=0,30 m. Mantem geometrias,
offsets e limites editados; SIMULAR ainda deve validar a nova tarefa.
Nao preserva os extremos anteriores e nao deve ser chamado de desvio
automatico de uma trajetoria especificada. Pontos finais inalcancaveis nao
podem ser corrigidos simplesmente inserindo waypoints intermediarios.

Regressoes novas: segundo elo em 0,35/0,40/0,425 m com caminho original;
0,30/0,45/0,50 m com rejeicao geometrica obrigatoria de alvos no vazio;
os seis valores com o caminho alternativo; fronteira singular alcancavel;
rejeicao da casca nominal com offsets. Conferencia independente em Python
cobriu a casca e solucoes geometricas/XYX dessas variantes. Sintaxe dos
38 arquivos passou. Execucao dos novos testes MATLAB continua pendente.

### Consulta dos capitulos enviados no chat

Foram consultados os textos extraidos dos PDFs:
- Cap. 3, Jacobiano inverso, equacoes 3.30/3.31 (pagina PDF 17): relacao
  entre velocidades cartesianas e articulares e atualizacao do Jacobiano.
- Cap. 5, secao 5.3, pagina impressa 145 / PDF 2: caminho cartesiano
  pode sair do envelope ou exigir saltos articulares; especificar pontos
  intermediarios pode evitar certas regioes problematicas.

DLS e uma tecnica numerica do simulador; nao se atribui sua formulacao
especifica a esses trechos do livro. Amortecimento limita amplificacao mas
pode introduzir erro; reduzir velocidade nao muda o posto geometrico de J.
Nao foram relaxados limites, erro de pose ou protecao de continuidade.
O capitulo 2 excedeu o limite de transferencia de 32 MiB desta ferramenta
e nao foi consultado nesta revisao. Os capitulos 1 e 4 foram recebidos,
mas nao fundamentaram mudancas desta revisao. Os PDFs nao foram publicados
no repositorio por esta alteracao; as copias recebidas estao nos anexos do chat.

## RRR 6 GL: recuperacao da pose completa e IK com offsets

Base consultada: capitulo 2 comprimido enviado no chat (10.254.681 bytes),
secao 2.15, paginas impressas 78–79 / paginas PDF 52–53. Distingue
restricoes por limites, perda de mobilidade por alinhamento de eixos e
destreza: alcancar a posicao nao basta para garantir orientacao. Os trechos
sobre calculo dos quadrantes reforcam o uso conjunto de seno/cosseno.
A referencia a determinante da matriz de posicao no texto nao foi
transposta ao codigo: singularidade e avaliada pelo Jacobiano, nao pelo
determinante de uma transformacao homogenea rigida.

Foi identificada uma limitacao real na escolha sequencial: a IK escolhia
o braco mais proximo antes de resolver o pulso. Se esse braco bloqueasse
a orientacao nos limites do pulso, outra configuracao valida podia ser
ignorada. Agora, quando a tentativa falha ou propoe salto excessivo,
a recuperacao RRR avalia braco e pulso em conjunto. Preserva:
- pose cartesiana e orientacao pedidas;
- limites fisicos e ombro/cotovelo explicitos;
- representacoes angulares fisicamente continuas;
- passo maximo de continuidade, sem afrouxa-lo;
- rejeicao de alvos no vazio interno/fora do alcance.

Busca local: nao certifica encontrar todo caminho globalmente viavel e
nao conecta ramos distantes por um salto. Com offsets, usa sementes
nominais mais a postura anterior e confirma a FK completa. O Resumo
registra quantas amostras foram recuperadas.

A IK numerica do braco RRR com offsets passou a adaptar o amortecimento
a escala/espectro do Jacobiano. Ha limitacao de passo e busca de reducao;
um passo que nao reduz erro nao e aceito. Essa e uma implementacao
numerica do simulador, nao uma formula atribuida literalmente ao livro.
O DLS nao muda alcance, nao elimina singularidades fisicas e pode limitar
a precisao/velocidade de convergencia. A tolerancia de pose foi mantida.

Regressao nova: bracos iguais de 0,30 m, centro [0,6*cos(0,6);0;0,2],
orientacao Ry(-0,1), pulso XYX com angulos externos limitados a ±0,1 e
angulo central de 0,4 a 0,6 rad. O cotovelo inicialmente mais proximo
exige pitch relativo -0,7; o outro permite +0,5. Antes era rejeitado;
a nova busca deve recuperar a mesma pose e respeitar a escolha explicita
quando o usuario proibe esse outro cotovelo. Pose constante nao pode
produzir alternancia de configuracao.

Conferencia independente Python: exemplo acima confirmado; 240 casos
com offsets, quatro comprimentos do segundo elo e escalas 0,5/1/2
convergiram com erro menor que 2e-6 m (tolerancia mantida), ate 116
iteracoes. Analise sintatica dos 38 arquivos passou. Execucao dos
verificadores MATLAB, checkcode e inspecao visual continuam pendentes.
Nao se afirma reproduzir exatamente a configuracao relatada sem os
comprimentos e a mensagem originais.

## Evidencia MATLAB R2026b Update 2 — versao 8b99c02

Diagnostico de compatibilidade e checkcode passaram em todos os 38 arquivos.
As regressoes de posicionamento, amostragem, plano recortado e cascas
passaram. A suite numerica parou em conferirConvencaoEulerDaCelula:
`diagnosticar_alcance_rrr` construia um vetor de estruturas ao receber
varios alvos, pois a cell de mensagens era passada diretamente a struct.
A lista agora e atribuida depois da construcao escalar. Regressao nova
cobre 0/1/5/101 alvos, mensagens internas/externas e geometria com offsets.
As etapas posteriores da suite e o teste visual continuam sem conclusao
confirmada; precisam ser executadas novamente apos esta correcao.

## Caso reproduzido: l=[0,1625;0,2000;0,3922] e caminho afastado

Aviso final de 88,86 graus reproduzido independentemente com orientacao
padrao [.05;-.04;.08] e 100 intervalos. A primeira falha ocorre em t=1,5 s
(passo 45,94 graus), perto do pulso XYX singular. Depois de reter a pose,
os avisos posteriores acumulam a diferenca em relacao a essa pose; o valor
final nao e a primeira causa. Nao era falta de alcance nesse caminho.

Mantendo caminho, orientacao, geometria e limites, 200 intervalos reduzem
o maior passo para 26,37 graus; 400 para 13,65 graus na reproducao Python.
O atalho agora usa pelo menos 200 intervalos no modo com pulso, preservando
valores ja maiores. A mensagem de animacao identifica a PRIMEIRA falha,
em vez de exibir apenas o erro acumulado. O limiar de 45 graus permanece.
Esse refinamento nao certifica limites fisicos de velocidade/aceleracao,
nem evita toda singularidade para geometrias/orientacoes arbitrarias.

Regressao MATLAB acrescentada para rejeicao/retencao com 100 e pose exata
continua com 200; l2=20 cm incluido na matriz de comprimentos do caminho
alternativo. A recomendacao anterior verificava apenas alcance e foi
insuficiente para a amostragem de 100 intervalos desse pulso. Execucao no
MATLAB e validacao visual ainda sao necessarias.

## Planejamento geral RRR 6 GL — ramos e amostragem

A interface agora chama `planejar_rrr_robusto`, uma camada acima da IK.
A correção pontual que impunha 200 intervalos ao atalho foi retirada:
o refinamento passa a depender do resultado real do planejamento.

1. Calcula a tarefa com as escolhas do usuario.
2. Quando ombro/cotovelo estao automaticos, avalia tambem trajetorias
   inteiras nos ramos permitidos, antes da animacao.
3. Se todas as rejeicoes sao de continuidade, dobra os intervalos ate
   encontrar uma solucao ou atingir o limite. O padrao permite ate 8 vezes
   o pedido, limitado a 3200 (sem reduzir pedidos originalmente maiores).
   `cfg.maxIntervalosAutomaticos` permite definir outro limite explicito.
4. Dentre as trajetorias validas, prefere a maior margem minima do
   Jacobiano com escala de comprimento; em empate, menor percurso articular.
5. Registra tentativas, ramo escolhido, intervalos pedidos/usados e picos
   de velocidade/aceleracao no Resumo. A interface atualiza Intervalos
   para refletir o resultado realmente desenhado.

Posicao, orientacao, duracao, waypoints, comprimentos, excentricidades,
limites e maximo passo angular nao sao relaxados. Ramos explicitamente
escolhidos nao sao substituidos. A postura inicial e uma semente de IK:
a busca nao certifica um movimento desde uma pose fisica de repouso ate
essa postura. Os caminhos candidatos sao escolhidos antes da animacao.
A busca e limitada, nao uma prova de inexistencia de outra solucao global.

No Jacobiano de pose, as linhas lineares sao divididas por uma escala
formada pelos comprimentos do braco, extensao terminal e offsets. Isso
separa a avaliacao relativa de condicionamento da mistura direta de
metros/radianos. Sigma normalizada abaixo de 0,01 gera alerta diagnostico,
nao e limite fisico certificado nem muda a definicao geometrica de
singularidade. Configuracao singular alcancavel continua distinta de
ponto geometricamente fora da casca.

Nao se refina indefinidamente um alvo no vazio interno. Falhas de limites
ou IK numerica nao sao automaticamente tratadas como simples falta de
amostragem. Para offsets, continuam ativas a FK completa, a recuperacao
conjunta braco/pulso e a busca DLS com reducao de passo. Uma falha numerica
com offsets e relatada como solucao nao encontrada, sem alegar prova de
inalcancabilidade por uma esfera nominal que deixou de ser valida.

### Base nos capitulos consultados novamente

- Cap. 2, secao 2.15, pp. impressas 78–79: limites, alinhamento de eixos
  e destreza; posicao alcancavel nao garante orientacao.
- Cap. 3, Jacobiano inverso, eqs. 3.30/3.31: relacao entre velocidades e
  necessidade de atualizar o Jacobiano ao mudar a configuracao.
- Cap. 5, secao 5.3, p. impressa 145: um caminho cartesiano pode sair do
  envelope ou exigir mudancas articulares abruptas; inserir pontos pode
  evitar certas regioes. O software nao modifica automaticamente esses
  pontos nem a orientacao para fingir cumprir a tarefa original.

DLS, escalonamento numerico e limite de refinamento sao escolhas de
implementacao, nao formulas atribuidas literalmente ao livro. Refinar
amostragem nao reduz a velocidade fisica de uma mesma trajetoria temporal,
nao elimina perda de posto e nao certifica ausencia de singularidades ou
colisoes entre amostras. Sem limites fisicos por junta, os picos mostrados
nao aprovam dimensionamento de motores/atuadores.

### Validacao preparada

`verificar_planejamento_rrr_robusto` integra a suite global. Cobre ramo
imposto com refinamento automatico, esgotamento do limite, escolha
automatica, FK/IK com offsets em tres escalas e caminhos reta/spline,
caso geometricamente inviavel e fronteira singular alcancavel.

Conferencia independente do caso l2=0,20: ramo acima com 100 intervalos
reproduz a rejeicao; com 200, maior passo 26,37 graus e menor sigma
normalizada aproximadamente 0,000758. Ramo abaixo com 100: maior passo
3,73 graus e sigma normalizada aproximadamente 0,01845. Jacobianos dessa
conferencia foram obtidos por diferencas finitas da FK. Portanto ha uma
alternativa melhor condicionada para a mesma tarefa quando esse ramo
esta permitido. Isso nao substitui a execucao da camada MATLAB integrada.

A sintaxe dos 40 arquivos passou; execucao da suite MATLAB atualizada,
checkcode e conferencia visual ainda pendentes.

Na aba Analise/Singularidade do RRR com esta camada, o grafico usa os
indicadores com escala de comprimento e identifica o limiar como
**diagnostico**. Indicadores originais permanecem nos resultados numericos;
o alerta relativo nao e apresentado como igualdade exata de perda de posto.

## Rechecagem apos relato de queda de energia

A versao 4bf6c99 foi confirmada publicada integralmente na main, sem
alteracoes locais pendentes. A conferencia foi ampliada para os blocos
aplicaveis do capitulo 2; mapa de cobertura, limites e fontes em
`REVISAO_CAPITULO_2.md`. Foi corrigida uma singularidade nominal adicional
no RRR 6 GL: bracos iguais dobrados no ombro agora preservam a coordenada
q2 livre, em vez de seleciona-la arbitrariamente. Ha regressao especifica.
A ajuda esclarece que offsets em metros nao representam inclinacoes de
eixos. A nova revisao nao implica que todos os exercicios do livro sejam
funcionalidades do simulador. A execucao dos testes MATLAB atuais e a
conferencia visual permanecem pendentes.

## Validacao informada e aviso cortado na lateral

A usuaria informou que todos os robos passaram na suite MATLAB apos a
correcao ISCL do verificador. A imagem posterior com l=[0,1625;0,20;0,3922]
mostra o caminho padrao, cujo alvo final exige raio 0,069813 m para o centro
do pulso, abaixo do raio interno de 0,1922 m. Isso e uma rejeicao geometrica
esperada, nao falha do refinamento ou dependencia dos comprimentos padrao.
Nao se altera automaticamente o destino da tarefa para esconder isso.

A mensagem estava em uilabel de 48 px. Foi substituida por uitextarea
somente leitura, com rolagem/selecao e altura 72 px; a area lateral de
acoes aumentou para acomodar os controles. Em foco nos graficos o mesmo
componente continua rolavel. O termino da animacao preserva o primeiro
motivo de reprovacao na mensagem. Novo botao lateral **Exemplo afastado
da base (RRR)** chama a mesma acao explicita dos Atalhos, sem mudar
comprimentos/orientacao/limites nem iniciar simulacao automaticamente.

O teste grafico agora abre a janela real sem simular, atribui um texto
longo e verifica preservacao do conteudo/altura em tres larguras, alem
da presenca do novo botao. Somente essa janela nova e fechada pelo teste.
Sintaxe dos 40 arquivos passou; execucao desse teste grafico e inspecao
visual da revisao ainda pendentes no MATLAB.

## Regressao estatica do rodape — versao e094a92

O MATLAB confirmou diagnostico e checkcode sem apontamentos. A suite
parou porque um assert antigo exigia literalmente rodape de 280 px,
embora a revisao do aviso o tenha aumentado para 336 px. O teste foi
substituido pela conferencia do orcamento vertical: soma das linhas,
espacamento, margens e reserva do titulo. Na configuracao atual sao
necessarios 325 px, cobertos pelos 336 px reservados. Nao se desativou
a verificacao do rodape. A suite numerica desta revisao precisa ser
executada novamente; essa parada nao demonstra defeito de cinematica.

## Ciclo de vida da interface: fechar e callbacks pendentes

Relato MATLAB: depois de fechar uma janela, um callback SIMULAR ainda
executava e o catch tentava escrever em status.Value destruido, ocultando
o erro original. Isso e distinto dos avisos anteriores de arquivos antigos
inacessiveis no MATLAB Drive. A suite numerica foi confirmada concluida
pela usuaria; esta revisao nao altera a cinematica.

Correcoes:
- Estado de fechamento/inicializacao definido antes de registrar CloseRequestFcn.
- Eventos de botoes passam por verificacao de janela/componente ainda vivos.
- SIMULAR bloqueia reentrada e libera botoes com onCleanup quando a janela
  continua aberta; verifica novamente os handles depois de processar eventos.
- O tratamento de erro preserva o relatorio original na Command Window e
  nunca depende de escrever em um aviso destruido. Fechamento intencional
  cancela o restante do callback.
- Timers tem callbacks removidos antes de parar/excluir. Cada janela encerra
  apenas seu proprio timer; abrir um app nao para a animacao de outros.
- Frames usam drawnow limitrate nocallbacks para nao executar fechamento
  recursivamente dentro do TimerFcn.
- `fechar_janela_segura` desliga callbacks de tamanho/botoes antes de excluir.
- A area rolavel ignora objetos em destruicao, fechamento sinalizado e
  medidas transitorias invalidas. Evita reentrada e atribuicoes de tamanho
  identicas, mantendo a rolagem/responsividade.

Verificador grafico ampliado: captura callbacks de botoes, figura e painel,
fecha a janela real e os chama novamente para simular eventos pendentes.
Tambem agenda fechamento enquanto o callback de simulacao esta em andamento,
verificando que nao sobra timer pertencente a essa janela. O teste nao deve
fechar janelas ou timers de outras instancias.

Sintaxe dos 41 arquivos e diff passaram. O ambiente nao tem MATLAB:
os testes graficos novos e checkcode precisam ser executados no MATLAB
Online. Janelas antigas ja abertas guardam callbacks da versao antiga;
reiniciar a sessao limpa esses callbacks antes de testar a nova copia.

## Avisos MOCUP recebidos no MATLAB — versao 61d01fc

O checkcode apontou que callbacks onCleanup aninhados modificavam estado
partilhado (`emAtualizacao` e `calculando`), que poderia ter sido libertado
antes da limpeza. Nao foram suprimidos os avisos nem removidas as protecoes.

Os indicadores de reentrada passaram para appdata dos componentes vivos.
A limpeza usa funcoes locais (nao aninhadas), com handles capturados por
valor, verifica se os objetos ainda existem e nao altera workspaces de
callbacks destruidos. Fechamento durante callback e verificacoes de vida
permanecem ativos. O teste grafico tambem confere a liberacao da protecao
de redimensionamento. Sintaxe dos 41 arquivos passou; checkcode e teste
visual atualizados ainda precisam de execucao no MATLAB R2026b.

## Extracao de medidas no verificador do rodape

Apos a atualizacao b26b66a, o MATLAB confirmou checkcode sem apontamentos.
A suite parou no leitor das medidas do rodape: tres expressoes usavam
\b como fronteira de palavra, mas esse token no regexp MATLAB corresponde
a backspace. O problema era no teste, nao ausencia de controles no app.
Foi substituido por uma assercao negativa explicita de caractere anterior
alfanumerico/underscore, preservando a conferencia do orcamento vertical.
O arquivo a atualizar e somente verificar_regressoes.m. A suite numerica
precisa ser executada novamente; nao se afirma que os passos posteriores
passaram a partir dessa saida interrompida.

## Auditoria integral de estabilidade apos regressoes graficas

A revisao ativa esta detalhada em **AUDITORIA_ESTABILIDADE.md**, com
inventario dos 43 arquivos, conferencia dos cinco capitulos, falhas
concretas, evidencias e pendencias. Esta secao substitui instrucoes antigas
de testes graficos visiveis ou de copiar apenas alguns arquivos.

Construtores de central/cadeias/Stewart/workspace agora recebem opcao
oculta para teste e so mostram a janela quando a inicializacao termina.
Falha inicial fecha a janela parcial, registra a excecao e a relanca.
O teste grafico usa handles retornados diretamente; o teste de corrida
com timer/simulacao e opcional, fora da verificacao padrao.

Foi introduzido relatorio duravel em
`fullfile(tempdir,'robotica_ultimo_erro.txt')`. A causa exata da falha da
imagem recebida ainda precisa desse stack integral; as condicoes que
permitiam janelas parciais e erros invisiveis foram corrigidas, sem alegar
execucao local do MATLAB.

Correcao numerica de RPR para continuidade C1 nas emendas e Jacobianos
por referencial de PPP/RPP/RRP/SCARA em 3x3x5xN. Validacao comum rejeita
dados invalidos antes da FK/IK. As regressoes numericas anteriores foram
mantidas e receberam testes especificos, sem aumento de tolerancias.

Parser/lint: 43 arquivos sem apontamentos na ferramenta independente.
Conferencia independente: 1000 caminhos RPR, 200 estados RRR com offsets,
101 poses Stewart e referencias PPP. Evidencias/manifesto em docs/evidencias.
Checkcode, suite MATLAB atual e inspecao visual continuam pendentes.

## Code Analyzer MATLAB da revisao bf81f18

O diagnostico passou e o checkcode aprovou os demais arquivos. Foram
reportados NOCOMMA nos tres blocos de maximizacao e ALIGN em dois blocos
if/elseif/else de registro de callbacks. Os blocos foram expandidos para
linhas/indentacao convencionais, sem mudar o comportamento. As ferramentas
independentes nao haviam reportado esses avisos especificos do MATLAB.
A suite numerica e grafica desta revisao ainda nao foi executada nessa
saida, pois a verificacao de codigo interrompeu o bloco de comandos.

## Causa confirmada das janelas presas — AnnotationPane

A usuaria recuperou o stack integral: fechar_janela_segura consultava
BeingDeleted de todo objeto retornado por findall. No MATLAB R2026b,
matlab.graphics.shape.internal.AnnotationPane e grafico mas nao possui
essa propriedade. A excecao abortava o fechamento depois de alterar os
callbacks/estado, deixando a janela presa; tambem interrompia onCleanup.

Corrigido com isprop antes da consulta. O argumento de fechamento deve
ser uma figura. Se ocorrer outro erro ao limpar callbacks, a figura ainda
e excluida antes de relancar a excecao; nao fica presa por limpeza parcial.
Foi acrescentado um teste com eixos/objetos internos e fechamento repetido.
Os outros acessos a BeingDeleted foram conferidos: operam sobre Figure,
Panel, GridLayout, TextArea ou Button conhecidos, nao sobre findall generico.

A verificacao grafica que revelou o defeito foi mantida, sem remover suas
assercoes. O logger passa a salvar junto dos codigos no
MATLAB Drive (com fallback em tempdir), para permitir recuperar o texto
por outra aba do navegador. O arquivo local e ignorado pelo Git.
A sintaxe/lint e as conferencias independentes passam; o fechamento no
MATLAB Online atualizado ainda precisa ser confirmado.

## Revisao apos recuperacao da sessao MATLAB

A usuaria recuperou a sessao e excluiu a copia local. Entregar uma copia
coerente completa, sem misturar atualizacoes de arquivos isolados. A causa
confirmada AnnotationPane foi eliminada do fechamento; timers tambem sao
encerrados no DeleteFcn. A verificacao de layout padrao agora e sem GUI;
a opcao true usa somente uma figura minima. Parser/lint dos 44 arquivos
e auditoria independente passaram em duas rodadas. Validacao de execucao
e aparencia no MATLAB continua pendente; nao declarar aprovacao grafica.

## Animacao pesada — revisao de renderizacao

Concluido no codigo: separar quadros visuais (ate 20 Hz) da malha calculada,
seguir relogio na retomada, manter trilha com lacunas invalidas e reutilizar
cena Stewart. Animacao automatica suspensa para trajetorias reprovadas;
REINICIAR preserva a inspecao. Validacao pendente no MATLAB: comparar
N=100/3200, pausa/retomada, velocidade, pose final, referenciais, camera,
fechamento, Stewart e trilhas interrompidas. Sem promessa de benchmark.

## Conferencia do escopo inicial com a usuaria

Referencia temporariamente confirmada: texto PROJETO MATLAB — SIMULADOR
DE ROBOTICA; anotacoes adicionais serao consultadas depois. Matriz atual
em CONFERENCIA_REQUISITOS.md. Nao declarar atendimento integral: Stewart
usa N amostras, possui catalogo de caminhos menor e nao oferece a mesma
importacao/cliques; jerk exibido e do perfil temporal. Superficies espaciais
e dinamica continuam nao implementadas, sem presumir obrigatoriedade nova.
Corrigida ligacao do Resumo aos resultados e exibicao de q completo 4/6 GL.

## Foto do quadro — superficies incorporadas

Esfera, calota, superficie livre, elipsoide e toroide agora compartilham
um nucleo geometrico e uma interface de parametros nas cadeias abertas
e Stewart. Curva UV no suporte {F}, normais locais, derivadas e malha
de tarefa separada do workspace. Campos novos criados sob demanda; malha
fora do TimerFcn. Sao dois helpers compartilhados e um verificador novo,
totalizando 47 M. Regras planares e verificadores anteriores preservados.

Executados aqui: parser/lint, 300 referencias de derivadas extraidas da
fonte contra SymPy e pesos de diferencas finitas nas bordas. Escritos, nao
executados sem MATLAB: verificar_superficies e testes de um trecho espacial
em cada arquitetura 3/4/6 GL. Conferir uso na Stewart, carregar/salvar cfg,
novos campos, normais, reprovar alcances e expressoes invalidas. Nao declarar
que toda superficie ou orientacao arbitraria seja alcancavel.

## RRR 3 GL — colapso no plano Euler

Caso recebido: [0 45 0] em radianos e depois graus, restante padrao.
Referencia reproduziu salto de 180 graus em q1 ao cruzar o eixo da base.
Corrigida selecao por continuidade fisica em automatico, equivalentes
angulares dentro dos limites e guarda de passo no 3 GL. Ramo explicito
sem continuacao reprova e mantem a pose; nao muda o caminho nem limites.
Novo diagnostico de cruzamento do eixo entre amostras em retas, separado
de sigma_min amostrado. Detalhes em CONTINUIDADE_RRR_3GL.md.

Referencia independente: passos maximos 2,6591 graus (45 graus) e
2,9846 graus (45 rad), contra 180 graus antes. A trajetoria continua
singular no cruzamento, e colisao nao e certificada. Testes MATLAB
preparados para ambos os casos, eixo exato, limites amplos e rejeicao
com dq/ddq nulos. Parser/lint e referencias passaram; execucao MATLAB
e conferencia visual permanecem pendentes.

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

~~~~


## RECONFERENCIA_PEDIDOS.md

~~~~text
# Reconferencia dos pedidos — 24/11/2026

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


Versao de codigo examinada: 6eca3cb, Robotica_cinematica. Base: notas
originais em Notas_conversa_antiga.txt, fotos e pedidos posteriores da
conversa, matriz CONFERENCIA_REQUISITOS.md e codigo atual. Esta conferencia
nao significa execucao de todos os arquivos no MATLAB. Nao ha MATLAB neste
ambiente; os PDFs dos cinco capitulos nao estao no checkout atual. Foram
consultadas as revisoes registradas, nao relidos os cinco PDFs nesta rodada.

## Pedidos localizados na fonte

| Pedido | Evidencia atual | Situacao e limite |
|---|---|---|
| Cinco cadeias abertas 3 GL, pulsos 4/6 GL e Stewart | tres planejadores, fk_cadeia_aberta, funcoes_stewart e interfaces | Presente; validacao da ultima copia no MATLAB pendente. |
| Plano por vetores, Euler, tres pontos, unidades e transformacoes W/0/F | interfaces, planejadores, testes de plano/Euler | Presente; convencao vertical adicional da cadeia aberta explicitada em CONTINUIDADE_RRR_3GL.md. |
| Separar reta/parabola de esfera/toroide | catalogo_trajetorias, dois seletores TipoTarefa e painel_superficie | Presente nas duas interfaces; 12 percursos e cinco superficies disjuntos. |
| Reta, varias retas, arco, circulo, variavel, figuras regulares; tabela/mouse | caminho_plano, lista/readmatrix/ginput nas duas interfaces | Presente; figuras regulares restritas a tres numeros de lados e spline livre nao periodica. |
| Esfera, calota, livre, elipsoide, toroide | caminho_superficie e painel_superficie | Curvas UV e malha de apoio presentes; nao cobre toda a superficie nem orienta automaticamente pela normal. |
| Mudar comprimentos e ombro/cotovelo no RRR 6 GL | seletores, planejar_rrr_robusto e planejar_manipuladores_6gl | Presente; ramo, alcance e limites podem impedir a tarefa. Comprimentos nao devem mover o caminho silenciosamente. |
| Singularidades, quadrantes, continuidade e excentricidades | atan2/candidatos, equivalentes limitados, SVD/DLS, offsets FK/J e testes | Presente com busca limitada; nao garante atravessar toda singularidade nem considera desalinhamentos angulares. |
| Colapso 3 GL com Euler [0 45 0] | planejar_antropomorfico_plano, testes e referencia Python | Correcao presente; execucao real do solver MATLAB e inspecao visual pendentes. |
| Reprovar vazio interno sem salto/trilha falsa | diagnosticar_alcance_rrr, pose anterior, NaN na trilha, status/log | Presente; falha da busca numerica nao prova inviabilidade global para offsets arbitrarios. |
| Propor alternativa para caso inviavel | aplicarCaminhoAfastado, diagnostico e busca de ramos | Parcial: atalho fixo/manual; nao ha gerador automatico de desvio ou de outra orientacao. |
| Reduzir velocidade proximo de singularidade | perfil temporal e inversoes examinados | Nao ha retiming automatico por condicionamento ou limites fisicos. Mudar velocidade de reproducao nao implementa esse recurso. |
| Casca apropriada por arquitetura e vistas 2D | superficies_workspace, visualizar_workspace, corte_malha_workspace | Presente: caixa/cilindro/anel/esfera quando hipoteses permitem; demais envoltorias amostradas. Stewart local com orientacao fixa. |
| Recortar plano na celula e contorno completo | desenharPlano usa poligono_plano_celula nas cadeias abertas | Parcial na familia completa: Stewart ainda desenha retangulo sem usar esse recorte. Conferir tambem enquadramento visual. |
| Referenciais que desapareceram, TCP/PPP final | seletor essenciais/completos, FK/transformacoes e referencia PPP | Estrutura presente; PPP final e sobreposicoes exigem conferencia visual. |
| Comparacao 3 GL/Stewart | enquadrar_comparacao e resolver_direta_stewart | Presente; Stewart recupera pose pelas pernas, nao so copia alvo. Testes reais pendentes. |
| Equacoes/Resumo/Ajuda organizados e aviso completo | painel_documentacao, areas rolaveis, formatacao de vetores e status | Presente estruturalmente; recorte em DPI/zoom real ainda precisa ser testado. |
| Fechar/pausar/reiniciar sem callbacks de objetos apagados | fechar_janela_segura, objeto_grafico_ativo e guardas/timers | Protecoes presentes; nao certificar ausencia de corrida sem runtime MATLAB. |
| Abertura/movimento leves e sem janela parcial | Visible off ate montagem, abas sob demanda, handles/cache e salto de quadros | Otimizacoes presentes; sem benchmark na instalacao da usuaria. |
| Reduzir arquivos sem perder recursos | 48 M, catalogo/painel/matematica/testes compartilhados | Nao removidos arquivos por contagem; nao ha evidencia de que mesclar arquivos melhore desempenho. |
| Dimensoes apoiadas em datasheets | referencias_bancada e referencia_dimensional_rrr | Parcial: escala UR5e referenciada; outros modelos sao hipoteses didaticas identificadas. Nao sao todos modelos comerciais. |
| Cinematica separada de dinamica | checkout Robotica_cinematica | Nenhuma migracao de arquivos feita nesta revisao. Dinamica/torques nao fazem parte deste programa. |

## Resultados repetidos aqui

- Parser MISS_HIT e lint: 48 arquivos, sem apontamentos dessas ferramentas.
- Auditoria independente: 28 contratos de fonte, 1000 casos RPR, 200
  referencias de offsets/J, 101 poses Stewart, 300 referencias de derivadas
  superficiais, PPP, agendamento visual de referencia e dois casos RRR Euler.
- Catalogos e implementacoes de percursos conferidos na fonte.
- Nao executados: checkcode, suite MATLAB, fluxo GUI, timers reais ou benchmark.

## Pendencias de implementacao, distintas de testes

1. Alternativa automatica de caminho/orientacao e retiming automatico nao
   estao implementados. A descricao anterior como estrategia foi proposta,
   nao confirmacao de que ja funcionavam no programa.
2. Recorte do plano na celula ainda nao foi uniformizado na Stewart.
3. Stewart usa N amostras, cadeias abertas N intervalos; jerk e do perfil,
   nao automaticamente cartesiano/articular.
4. Biblioteca industrial de todas as arquiteturas, restricoes passivas
   completas, colisao e limites fisicos de velocidade/aceleracao ausentes.
5. Figuras com numero arbitrario de lados, curva livre periodica, cobertura
   de area e orientacao automatica pela normal sao extensoes ausentes;
   nao estao demonstradas como exigencias adicionais do professor.

Conclusao: ha cobertura ampla dos pedidos, mas nao cobertura integral nem
aprovacao da versao atual no MATLAB. Os pontos acima nao devem ser ocultados
por mensagens de verificadores ou pela aprovacao de uma copia anterior.

~~~~


## REFERENCIAS_DIMENSIONAIS.md

~~~~text
# Referências dimensionais

## RRR: dimensões verificadas na documentação oficial do UR5e

Fonte consultada: [Universal Robots — descrição oficial UR5e](https://github.com/UniversalRobots/Universal_Robots_ROS2_Description/blob/0eb1a861f7772fceb38510d90fa2f98ec668070c/config/ur5e/default_kinematics.yaml).
Snapshot verificado: `0eb1a861f7772fceb38510d90fa2f98ec668070c`.

| Parâmetro do simulador | Valor | Campo da fonte |
|---|---:|---|
| Altura de referência do ombro `l1` | 0,1625 m | `shoulder.z` |
| Comprimento de referência do braço `l2` | 0,425 m | módulo de `forearm.x` |
| Comprimento de referência do antebraço `l3` | 0,3922 m | módulo de `wrist_1.x` |

Esses valores são adotados para a **escala dimensional do modelo didático**.
O UR5e possui offsets e eixos que nosso RRR + pulso XYX não reproduz.
Não transplantamos seus limites, inércias, torques ou velocidades para
uma arquitetura diferente. As massas de 1 kg do demonstrador continuam
sendo hipóteses didáticas, não dados do fabricante. A exatidão cinemática
de um UR5e exigiria um modelo separado, com sua cadeia completa e calibração.

O arquivo oficial de [limites](https://github.com/UniversalRobots/Universal_Robots_ROS2_Description/blob/0eb1a861f7772fceb38510d90fa2f98ec668070c/config/ur5e/joint_limits.yaml)
indica como fonte o manual UR5e. Ele também alerta sobre limites artificiais
de planejamento e ausência de acelerações públicas. Não foram apresentados
como limites físicos certificados do nosso simulador.

## PDFs fornecidos e efetivamente consultados

A usuária adicionou ao repositório os dois documentos abaixo. Ambos são da
Universal Robots; não contêm medidas para SCARA, cartesiano, cilíndrico ou
esférico de outros fabricantes.

- [Manual UR5e, versão 5.8](99404_UR5e_User_Manual_en_Global.pdf):
  seção 4.2, Workspace of the Robot, e apêndice D, Technical Specifications
  (página PDF 89). Alcance de 850 mm, curso de ±360° para as juntas e
  velocidade articular máxima de 180°/s, conforme essa versão do manual.
- [Tabela D-H oficial salva em PDF](<Universal Robots - Parâmetros DH para cálculos de cinemática e dinâmica.pdf>):
  bloco UR5e/UR7e, páginas PDF 6–7. Confirma a escala já adotada e informa
  todos os offsets e torções abaixo.

| Junta | a [m] | d [m] | alpha [rad] |
|---|---:|---:|---:|
| 1 | 0 | 0,1625 | π/2 |
| 2 | -0,425 | 0 | 0 |
| 3 | -0,3922 | 0 | 0 |
| 4 | 0 | 0,1333 | π/2 |
| 5 | 0 | 0,0997 | -π/2 |
| 6 | 0 | 0,0996 | 0 |

Os sinais de `a` e as torções pertencem à convenção D-H da UR; os módulos
dos dois comprimentos foram usados somente como escala do nosso RRR.
Os offsets `d4/d5/d6` não podem ser somados e inseridos arbitrariamente em
`l_p/l_e`, pois os eixos têm direções diferentes. O alcance real de 850 mm
não é o raio da casca do nosso modelo simplificado. O manual alerta que
passar perto do volume cilíndrico acima/abaixo da base pode provocar
velocidades articulares elevadas mesmo com TCP lento; isso é coerente com
a necessidade de examinar Jacobiano, trajetória e limites, não apenas erro TCP.

A aba Equações agora disponibiliza essa tabela em uma seção identificada
como comparação industrial. Os dados são metadados de referência, não uma
alteração silenciosa da FK, da IK, das excentricidades ou das singularidades.
Os limites reais não certificam o desempenho de uma arquitetura diferente.


## Padroes didaticos de bancada

A escolha foi autorizada como alternativa aos datasheets indisponiveis.
Os valores abaixo compoem modelos didaticos. A atualizacao de 24/11
usa cursos PPP e bracos SCARA como referencias comerciais de escala,
sem reproduzir toda a mecanica; os demais valores permanecem hipoteses. Estao centralizados em `referencias_bancada.m` e sao
usados pela interface e pelos testes dos padroes atuais.

| Modelo | Geometria fixa [m] | Limites articulares (rad ou m) | Pulso + ferramenta [m] |
|---|---|---|---|
| PPP | sem elos fixos | X: -0,40 a 0,40; Y: -0,40 a 0,40; Z: 0 a 0,50 | 0,05 + 0,10 |
| Cilindrico RPP | altura 0,30 | giro: ±pi; vertical: -0,25 a 0,35; radial: 0,025 a 0,60 | 0,04 + 0,06 |
| Esferico RRP | altura 0,30; raio de referencia 0,25 | azimute: ±pi; elevacao: ±pi/2; extensao: -0,15 a 0,40 | 0,04 + 0,06 |
| SCARA RRP | altura 0,30; bracos 0,235 e 0,275 | giros: ±pi; vertical: -0,25 a 0,20 | 0,02 + 0,02 |
| RRR | altura 0,1625; bracos 0,425 e 0,3922 | giros didaticos: ±pi | 0,06 + 0,08 |

Cursos negativos indicam deslocamento em relacao ao zero de montagem.
No esferico, o raio fisico e `l2+q3`: varia de 0,10 a 0,65 m.
No SCARA, o alcance radial nominal sem ferramenta e 0,04 a 0,51 m;
a diferenca entre bracos preserva o vazio interno. O pulso do cilindrico
e do esferico foi encurtado junto com o ajuste de escala: manter uma
ferramenta longa aproximava o centro do pulso do eixo da base no exemplo.
O caminho vertical existente (TCP de [0,35;0;0,35] a [0,15;0;0,10] m)
foi preservado porque cabe nos novos cursos com e sem pulso. Trocar
apenas dimensoes nao deve modificar silenciosamente um caminho personalizado.

### Stewart de bancada

A geometria anterior foi reduzida uniformemente a 80%: raio da base
0,40 m, raio movel 0,24 m, altura do plano 0,416 m e pernas de 0,28 a
0,72 m. Os pontos do caminho e o controle da parabola foram reduzidos
na mesma proporcao; angulos de montagem e orientacoes foram preservados.
Massas continuam hipoteses didaticas, sem inferencia de resistencia ou torque.

### Limites e validacao

As verificacoes de singularidade, continuidade, ramos, orientacao, celula
e limites permanecem ativas; nenhum limiar foi afrouxado para aprovar
estes exemplos. As cascas sao recalculadas a partir da geometria e dos
limites atuais, incluindo recortes quando a esfera completa nao se aplica.
Excentricidades alteradas pelo usuario continuam sujeitas a nova validacao;
nao se afirma que qualquer ferramenta ou caminho seja alcancavel.
A Stewart mostra um corte com orientacao fixa; nao certifica limites das
juntas passivas, colisoes nem todo o espaco de poses 6D.

Conferencia independente em Python/SciPy: 201 pontos por reta, quatro
arquiteturas, com/sem pulso; casos com pulso tambem com eTCP=[0,012;
-0,006;0,008] m. Erro de reconstrucao inferior a 2e-16 m, limites
respeitados e maior passo articular inferior a 0,020 rad. Na Stewart,
com orientacao variavel e o mesmo offset adicional, pernas entre 0,4549
e 0,6594 m e condicao maxima do Jacobiano geometrico inferior a 82.
Isso verifica viabilidade geometrica independentemente; nao executa os
solvers MATLAB nem comprova a aparencia da interface.

Os testes MATLAB agora usam os novos padroes nos percursos principais,
incluindo TCP excentrico em 4/6 GL e orientacao variavel na Stewart.
Casos historicos de singularidade, ramos e descontinuidade foram mantidos.
Execucao no MATLAB Online e inspecao visual continuam pendentes.

## Novas fontes consultadas em 24/11/2026

- [igus — Gantry Robots](https://www.igus.com/automation/gantry-robots):
  volume publicado para XYZ Gantry Robot de ate 800 x 800 x 500 mm.
  O padrao PPP usa esses cursos como escala, com origem XY no centro e
  Z no inicio do curso; essa origem e uma escolha didatica. Ferramenta,
  massas, motorizacao e aceleracao nao foram copiados nem certificados.
- [Yamaha — YK-XE especificacoes](https://global.yamaha-motor.com/business/robot/lineup/ykxg/yk-xe/spec/):
  YK510XE-10, comprimentos X/Y de 235/275 mm. Estes passaram a definir os
  bracos SCARA. Altura de montagem de 0,30 m e cursos ainda sao didaticos.
  A fonte informa limites de giro +/-134 e +/-152 graus e curso Z de
  200 mm; NAO foram transplantados para o modelo simplificado, que permite
  outros cursos explicitamente configuraveis. O padrao nao e uma replica
  certificada Yamaha e velocidades publicadas nao sao limites de junta
  automaticamente aplicaveis ao nosso programa.

Trechos e hash dos HTML consultados em evidencias/fontes_dimensionais_20261124.json.
Os valores novos so afetam restauracao/troca de padrao; configuracoes MAT
com dimensoes personalizadas continuam preservadas. Referencia geometrica
independente conferiu 201 pontos da reta padrao, PPP/SCARA sem/com pulso,
com TCP excentrico no modo com pulso. Nao executa os solvers MATLAB.

Nao foi localizada nesta rodada uma especificacao comercial validada
compativel para RPP/RRP e Stewart. Paginas indisponiveis/bloqueadas nao
foram usadas como fontes. Esses tres modelos mantem hipoteses identificadas,
sem dados industriais inventados. Isso permanece pendente.

## Opção compacta RRR (25/11/2026)

Atalhos → **RRR compacto: escala UR3e + exemplo** usa
`[0.15185 0.24355 0.2132]` m, extraídos de shoulder.z,
abs(forearm.x), abs(wrist_1.x) da descrição oficial:
https://github.com/UniversalRobots/Universal_Robots_ROS2_Description/blob/master/config/ur3e/default_kinematics.yaml
Snapshot do conteúdo consultado: `evidencias/ur3e_default_kinematics_20261125.yaml`.
É escala comercial de referência, não réplica UR3e: offsets DH,
limites, massas e pulso XYX permanecem próprios do demonstrador.
Não altera os padrões dos demais robôs nem arquivos MAT existentes.

O exemplo afastado dimensiona a reta por l2+l3 e pela norma da extensão
terminal, em vez de reutilizar coordenadas fixas do caso 3 GL.
Preserva orientação terminal, ferramenta, excentricidades e limites;
substitui explicitamente plano e percurso. O atalho compacto também altera
os três comprimentos. Ambos calculam o percurso na resolução solicitada
antes de aplicar; qualquer alerta/reprovação mantém os campos anteriores.
A configuração anterior fica disponível na Assistência para restauração.
Não há promessa de solução para configurações arbitrárias nem colisões.

Referência independente SciPy, 201 pontos, orientação terminal de zero a
[.05 -.04 .08] rad, extensão .14 m: distância mínima do centro do pulso
ao eixo .450 m (escala UR5e) e .252 m (UR3e). Condicionamento de referência
menor que 9 nas duas escalas. Não executa o solver MATLAB.
Teste MATLAB `conferirExemploRRRDimensionado` acrescentado à suíte 6 GL;
execução nativa e inspeção visual desta mudança ainda pendentes.

~~~~


## REVISAO_CAPITULO_2.md

~~~~text
# Conferencia do capitulo 2 e do antropomorfico

Fonte: PDF comprimido fornecido no chat, “Cap 2 - Cinetica de Robos -
Analise de Posicao”. Esta conferencia amplia a revisao anterior, que
priorizava quadrantes, degeneracao e destreza. Nao significa implementar
todos os exemplos/exercicios do capitulo nem certificar todos os projetos.

| Conteudo conferido | Aplicacao e limite no simulador |
|---|---|
| Mecanismos, convencoes e configuracao zero (2.1–2.3) | Cadeia Rz-Ry-Ry e pulso XYX definidos explicitamente; radianos internos. Configuracao inicial e semente de IK, nao trajetoria desde uma pose fisica de repouso. |
| Pontos, vetores, referenciais e transformacoes (2.4–2.8) | Composicao ordenada de FK; referencias W, base e plano separadas. Translacoes locais apos cada elo para e1/e2/e3 e ferramenta orientada para eTCP. Ordem das rotacoes/translacoes nao e intercambiavel. |
| Posicao e orientacao (2.9–2.11) | Em 3 GL controla-se posicao; em 6 GL a orientacao entra na IK do pulso e no recuo do TCP. Orientacoes sao interpoladas em SO(3), sem presumir continuidade dos numeros Euler. |
| Denavit-Hartenberg (2.12) | O modelo didatico e calculado por transformacoes explicitas. A tabela UR5e e comparativa, nao substitui nossos eixos/offsets nem torna o modelo uma replica industrial. |
| Cinematica inversa e quadrantes (2.13) | atan2, candidatos de ombro/cotovelo e equivalentes angulares dentro dos cursos. Busca conjunta braco/pulso e avaliacao da trajetoria inteira nos ramos permitidos. |
| Degeneracao e destreza (2.15) | Distingue perda de posto do Jacobiano, restricoes por limites e posicao/orientacao inviaveis. Casca posicional e somente condicao necessaria. Passagens XYX singulares e fronteiras do braco possuem testes. |
| Limitacoes de representacao e montagem (2.16) | e1/e2/e3 sao translacoes, nao inclinacoes de eixos. Os offsets locais sao aplicados fora de uma parametrizacao DH restrita. Desalinhamentos angulares exigem rotacoes adicionais/calibracao, ainda nao implementadas. |
| Projetos e exemplos finais (2.17 e exercicios) | Fundamentam escolhas de geometria e referenciais; nao sao todos novos modelos do programa. Robotica movel, fabricacao, atuadores e calibracao fisica nao sao certificados pelo simulador cinematico. |

## Correcao adicional encontrada nesta conferencia

Com l2=l3 e centro do pulso exatamente no ombro, o braco esta totalmente
dobrado. O alvo posicional deixa de determinar q2; a formula geometrica
podia substituir esse angulo por um valor arbitrario obtido perto de
atan2(0,0). No RRR 6 GL nominal, agora preserva-se q2 anterior nessa
configuracao, assim como o azimute anterior quando o raio e nulo.
O pulso ainda precisa satisfazer a orientacao e seus limites; singularidade
continua sinalizada. Nao se declara que uma trajetoria arbitraria possa
atravessar essa configuracao continuamente.

Regressao: l=[0,2;0,3;0,3], qInicial=[0,7;0,4;pi], sem ferramenta,
centro no ombro e orientacao compativel constante. Exige manter as
coordenadas livres, cumprir a pose e sinalizar singularidade. A FK e a
orientacao do exemplo foram conferidas independentemente em Python;
erro posicional aproximado de 2,8e-17 m. A sintaxe dos 40 arquivos passou.
O novo teste MATLAB e a camada geral de planejamento precisam de execucao
na instalacao de uso.

## Ressalvas teoricas e pendencias reais

- A passagem sobre determinante da “matriz de posicao” nao e usada como
  teste de singularidade de uma transformacao homogenea rigida: esse teste
  deve usar o Jacobiano. Para uma rotacao rigida propria, det(R)=1.
- A discussao de DH e erros de montagem nao deve ser generalizada como
  impossibilidade de representar qualquer deslocamento em y. Transformacoes
  rigidas explicitas podem representa-lo; inclinacoes requerem seu proprio
  modelo, diferente de um vetor de translacao em metros.
- Refino de amostragem nao elimina uma singularidade fisica. DLS reduz
  amplificacao numerica e pode introduzir erro; nao cria alcance.
- Desviar de uma regiao singular alterando waypoints/orientacao e uma
  mudanca da tarefa. A busca atual conserva essa tarefa; nao faz desvios
  geometricos automaticos nem certifica colisoes entre amostras.
- Uma busca limitada que falha nao prova inexistencia de qualquer caminho.
- Permanecem pendentes checkcode/testes MATLAB da versao atual, inspeção
  visual, limites fisicos por junta e eventuais dados de montagem inclinada.

~~~~


## ROTEIRO_TESTE_COMPLETO.md

~~~~text
# Roteiro de aceitação do simulador de cinemática

Este roteiro verifica os casos escolhidos; não prova ausência universal de
bugs nem viabilidade de toda tarefa. Não mudar tolerâncias para aprovar.

## 1. Conferência automática sem abrir os apps

Fechar primeiro as janelas do simulador e do workspace. Na pasta do projeto:

```matlab
clear functions
rehash
diary(fullfile(pwd,'conferencia_matlab.txt'))
try
    diagnosticar_compatibilidade
    verificar_codigo_simulador
    verificar_simulador_robotica
    verificar_layout_responsivo
catch ME
    fprintf(2,'%s\n',getReport(ME,'extended','hyperlinks','off'));
    diary off
    rethrow(ME)
end
diary off
```

Esperado: checkcode sem apontamentos; verificação global concluída; contratos
de layout conferidos. O layout padrão não abre aplicativos nem valida o
renderer. Se falhar, preservar log e MAT do caso; não executar o restante
como se estivesse aprovado. Nome do log pode ser alterado para não anexar
várias sessões no mesmo arquivo.

## 2. Passagem pelos 11 modos da interface

Abrir `app_simulador_robotica`. Testar um app por vez e fechar o anterior
antes do seguinte. Para restaurar geometria serial padrão, selecionar outro
tipo e voltar ao desejado; “Restaurar padrão deste robô” no modo com pulso
restaura parâmetros do pulso, não todos os dados. Selecionar explicitamente
Tipo de tarefa = No plano e percurso Reta; conferir também o plano e os pontos.
Trocar o modelo não deve ser confundido com restaurar toda a tarefa.

| Família | Sem pulso | Com pulso |
|---|---|---|
| PPP | 3 GL | 4 GL, somente yaw solicitado |
| Cilíndrico RPP | 3 GL | 6 GL |
| Esférico RRP | 3 GL | 6 GL |
| SCARA | 3 GL | 4 GL, somente yaw solicitado |
| Antropomórfico RRR | 3 GL | 6 GL XYX |
| Stewart | — | 6-UPS, 6 GL |

Usar tarefa padrão correspondente a cada modelo. Nas cadeias abertas,
começar com quíntico, 20 s e 200 intervalos. Na Stewart, 20 s e 201 amostras
produzem a mesma resolução temporal. Desativar ajuste automático de duração
para comparar tempos; se habilitado, registrar o tempo efetivo do Resumo.
No RRR, testar também “Exemplo afastado da base” e o atalho “RRR compacto:
escala UR3e + exemplo”. Estes substituem explicitamente plano e percurso;
não são apenas uma mudança de câmera.

Para cada execução:

- Conferir GL, unidades, pose/ramo, número de pontos e mensagem final.
- Comparação desejada × FK; erros de posição e orientação no modo com pulso.
  Em 3 GL, orientação exibida não é referência 6D controlada.
- q/dq/ddq sem saltos no caso regular de reta quíntica; início/fim de dq e
  ddq próximos de zero, admitindo erro de diferenciação numérica.
- Erros não precisam ser 1e-16 em todos os solvers: os testes usam tolerâncias
  explícitas por caso. No log nativo recebido PPP/RPP com pulso tiveram erros
  da ordem de 1e-6 m. Verificar em conjunto com limites, status e Jacobiano.
- Singularidade: mínimo de sigma, máximo de condição e eventuais alertas;
  checar também centro do pulso, não apenas TCP. Não aprovar automaticamente
  uma curva suave que exija velocidades muito grandes.
- Matrizes, Jacobianos, elos/pontos, centros de massa e Resumo sem erro ao abrir.
- Salvar um MAT de referência serial; carregar e recalcular. Na Stewart,
  verificar Exportar MAT, sem presumir botão de importação equivalente.

## 3. Percursos, superfícies e referenciais

A suíte numérica já cobre os catálogos; o ensaio manual confirma os controles.
Em uma pequena região alcançável do PPP, percorrer os 12 itens do catálogo:
reta, Bézier, reta-parábola-reta, polilinha, spline C2, polilinha com paradas,
arco, círculo, elipse, triângulo, quadrado e hexágono. Testar lista, CSV/XLSX
com unidades em metros e marcação pelo mouse. Não exigir suavidade C2 em
quinas de polilinha ou aceleração contínua em LSPB.

Mudar Tipo de tarefa para Superfície e passar pelas cinco geometrias. Usar
superfícies pequenas em torno de um ponto já alcançado, sem sair dos cursos.
Conferir curva UV sobre a superfície, separação dos seletores, malha/normais
e rejeição de parâmetros inválidos. Repetir a navegação na Stewart dentro
de sua região local; uma superfície grande pode ser corretamente inviável.

Testar plano por normal/x, três pontos e Euler. Em Graus, [0 45 0] significa
inclinação de 45 graus; em Radianos usar [0 pi/4 0] para a mesma orientação.
Conferir z_F=0 nos percursos planares e transformação consistente para W.
Mover/rotacionar a base e conferir plano, robô e erros no mesmo referencial.

## 4. Casos adversos e condições do professor

Guardar a tarefa viável primeiro. Mudar uma condição por vez:

- Segundo elo RRR para 0,20 m: recalcular alcance; se o alvo cair no vazio
  interno, deve reprovar com causa, manter pose de análise e interromper trilha.
- Percurso pelo eixo da base: exigir alerta ou rejeição coerente; não exigir
  aprovação universal nem concluir que DLS foi usado só pela cor do gráfico.
- Limites articulares incompatíveis e destino fora da célula: rejeição persistente.
- Excentricidade local de 1 cm e outra orientação terminal: recalcular; pode
  mudar alcance e ramo. Não chamar toda reprovação de bug.
- Entrada malformada, NaN/Inf, três pontos colineares e superfície inválida:
  mensagem legível sem deixar cálculo preso ou figura impossível de fechar.
- Seletores ombro/cotovelo: ramos explícitos respeitados; automático pode
  escolher outra postura, preservando pose e continuidade quando viável.
- Assistência: com limites positivos informados em SI, ajuste de tempo deve
  preservar a geometria; proposta exige escolha explícita; restaurar retorna
  à tarefa original. Valores de teste não são limites certificados do fabricante.

Voltar à tarefa viável após cada rejeição e verificar que SIMULAR funciona.
Aumentar T não cria alcance nem remove a singularidade geométrica.

## 5. Resolução temporal e controles

No mesmo percurso regular, ajuste temporal automático desligado:

1. 20 s / 100 intervalos; depois 20 s / 200 e, se necessário, 400.
2. Comparar mesmas posições por fração do percurso, erro e picos de derivadas.
3. 40 s / 200 intervalos: q no mesmo s deve coincidir; dq aproximadamente
   metade e ddq aproximadamente um quarto dos valores em 20 s.

Não comparar gráficos apenas pela escala automática. Refinar não garante
solução em alvo inviável. Derivadas amortecidas perto de singularidade podem
não coincidir com diferenças finitas de uma trajetória analítica.

Durante a animação: pausar, continuar, reiniciar, reenquadrar, alternar abas,
modo foco e redimensionar. Fechar durante movimento e reabrir pela central:
sem callbacks em objetos apagados ou timers remanescentes do app fechado.
Se a interface travar, interromper o teste e preservar o log; não apagar
arquivos com figuras abertas.

## 6. Workspace e aceitação

Abrir workspace em cada família, incluindo pulso e Stewart. Vistas 3D/2D
lado a lado; corte e projeção distintos; seleção XY/XZ/YZ; controles e rodapé
acessíveis com rolagem em janela pequena. Alternar casca, amostras e robô;
reenquadrar, redimensionar, fechar e abrir novamente sem aviso SizeChangedFcn.

Aprovação desta rodada = suíte automática concluída + casos manuais registrados
com configuração, resultado, máximos de erro, métricas de singularidade,
limites, screenshot e MAT quando houver. Uma rejeição corretamente explicada
é sucesso no teste adverso; não deve ser forçada a virar trajetória aprovada.

~~~~


## SUPERFICIES.md

~~~~text
# Superficies da tarefa

A foto do quadro fornecida pela usuaria confirma cinco casos: esfera,
calota, superficie qualquer, elipsoide e toroide. Foram integrados como
**curvas parametrizadas sobre superficies**, nas cadeias abertas 3/4/6 GL
e na Stewart, preservando os caminhos planares.

## Uso

1. No seletor **Tipo de tarefa**, acima das abas de entrada, escolha
   **Sobre superficie**. O percurso planar fica inativo.
2. Na aba **Superficies**, escolha **Tipo de superficie** e configure os
   parametros. Esse seletor contem somente os cinco casos; os controles sao criados
   somente ao abrir essa aba, preservando o fluxo de abertura anterior.
3. Configure o referencial {F}, geometria/limites do robo, orientacao
   desejada, perfil temporal e tempo como antes. Agora {F} e o referencial
   de suporte da superficie: sua normal de origem nao precisa coincidir
   com a normal local da superficie.
4. Execute **SIMULAR**. A curva inteira amostrada passa pela IK, limites,
   excentricidades, alcance, celula e indicadores de singularidade existentes.

Pi/Pf/C dos caminhos planares nao definem a nova curva. A curva e
`p_F(s)=S(u(s),v(s))`, com `UV(s)=UV_inicial+s*(UV_final-UV_inicial)`.
Valores angulares sao radianos. Nao escreva `pi` nos campos numericos:
use seu valor numerico. `pi` e permitido dentro das expressoes livres.
Aumentar u por varias voltas pode gerar uma helice/espiral sobre a superficie;
essa curva nao cobre automaticamente toda a area nem promete espacamento
uniforme entre passadas. u,v lineares tambem nao garantem velocidade linear
constante do TCP. O perfil temporal continua independente.

## Parametrizacoes em {F}, relativas ao centro C

| Caso | Equacao S(u,v)-C | Dimensoes e intervalo |
|---|---|---|
| Esfera | `[r*sin(v)*cos(u); r*sin(v)*sin(u); r*cos(v)]` | Primeiro raio r; u periodico, v em [0,pi]. v e colatitude, medida a partir de +z_F. |
| Calota | Mesma esfera, restrita em v | Raio r; abertura alpha em (0,pi]; v em [0,alpha]. Altura correspondente h=r*(1-cos(alpha)). |
| Elipsoide | `[a*sin(v)*cos(u); b*sin(v)*sin(u); c*cos(v)]` | Tres semieixos positivos a,b,c; v em [0,pi]. |
| Toroide | `[(R+r*cos(v))*cos(u); (R+r*cos(v))*sin(u); r*sin(v)]` | Primeiro raio R maior que segundo raio r, ambos positivos; u,v periodicos. Toro de anel, sem autointersecao. |
| Livre | `[x(u,v); y(u,v); z(u,v)]` | Expressoes editaveis relativas ao centro; dominio UV finito e ordenado. |

Sempre informe tres valores em Raios/semieixos; no toroide o terceiro
nao e usado, e na esfera/calota apenas o primeiro e usado. Todos devem
ser positivos. Centro e dimensoes sao metros; angulos nao acompanham
o seletor de unidade angular das juntas, pois os campos dizem radianos.
Na superficie livre o dominio e `[umin umax vmin vmax]`. Seus parametros
podem ter unidades proprias, conforme a parametrizacao escolhida.

A superficie livre aceita aritmetica e `sin`, `cos`, `tan`, `asin`, `acos`,
`atan`, `atan2`, `sqrt`, `abs`, `exp`, `log`, `sinh`, `cosh`, `tanh`, `min`,
`max`, com u,v escalares e pi. Nomes externos, comandos, atribuicoes e
valores complexos/nao finitos sao rejeitados. A superficie deve ser regular
e suficientemente suave no percurso; aceitar a expressao nao comprova
suavidade global. Normais degeneradas ao longo da curva sao rejeitadas.

## Exemplo editavel de superficie livre

Centro `[0.30 0 0]`, dominio `[0 1 0 1]`, UV inicial `[0 0]`, final `[1 1]`:

```text
x(u,v) = 0.04*u
y(u,v) = 0.04*v
z(u,v) = 0.01*sin(pi*u)*sin(pi*v)
```

Isso define uma pequena superficie ondulada e um percurso diagonal sobre
ela. Para Stewart, o centro inicial do painel e `[0 0 0]`, relativo a
O_F, para manter o exemplo junto da pose central da plataforma. Centro
inicial e exemplos nao sao certificados para toda geometria modificada.

## Derivadas, normais e orientacao

Esfera/calota/elipsoide/toroide usam derivadas analiticas. Superficie livre
usa formulas de cinco pontos, inclusive unilaterais nas bordas, dentro do
dominio informado. A precisao depende da escala, frequencia e suavidade
das expressoes. A normal livre e orientada por `S_u x S_v`. As outras
quatro usam a normal geometrica externa, inclusive nos polos da esfera.

`v_0=R_0F*p_s*s_dot` e
`a_0=R_0F*(p_ss*s_dot^2+p_s*s_ddot)` preservam a regra da cadeia usada pelos
planejadores. Saidas `normal_superficie_F`, `normal_superficie_0` e
`normal_superficie_W` guardam as normais locais. Tangente e normal nos
extremos aparecem na documentacao da cadeia aberta.

**A orientacao do TCP e independente:** continua controlada pelos campos
Euler e pelo pulso ja existentes; seguir a superficie nao alinha
automaticamente uma ferramenta a normal. Robos de 3 GL continuam sem
controle arbitrario de orientacao. Um destino fora do alcance nao se torna
possivel por estar numa superficie, e DLS nao cria alcance.

## Visualizacao e custo

A malha de apoio de 25 x 19 vertices e criada uma vez por simulacao; nao
entra no ciclo de atualizacao dos quadros. Ela nao e a casca de workspace
nem um obstaculo de colisao. As vistas 2D sao projecoes e podem sobrepor
pontos diferentes de uma curva 3D. A classificacao cinemática refere-se as
amostras da curva; nao certifica todos os pontos da malha ou entre amostras.

## Verificacao e estado real

`verificar_superficies` integra a suite global e cobre as cinco geometrias,
derivadas, normais, fechamento periodico, malhas, expressoes/parametros
invalidos, restricao planar anterior e integracao PPP 3/4 GL. Os testes
existentes das cadeias abertas tambem incluem um trecho espacial em cada
uma das cinco arquiteturas, sem e com pulso. Esses testes MATLAB foram
escritos, **mas nao executados neste ambiente sem MATLAB**.

Executados aqui: parser/lint dos 51 M e conferencia de 300 conjuntos de
expressoes de derivadas/normais extraidas da fonte contra derivacao simbolica
em SymPy, alem de pesos de diferencas finitas nas bordas. Isso nao substitui
a execucao dos planejadores ou a validacao visual no MATLAB.

Atualize a pasta completa: ha duas novas funcoes compartilhadas e um novo
verificador; copiar somente a interface deixa dependencias ausentes.

~~~~


## historico/AUDITORIA_ATUALIZACAO_E_LAYOUT.md

~~~~text
# Auditoria da atualização e do layout

## Resultado e limites da evidência

Análise estática dos 26 arquivos MATLAB do pacote, com revisão focada nos arquivos alterados,
nas regras fornecidas para o projeto e nas janelas principais/auxiliares.
A auditoria encontrou e corrigiu problemas de adaptação de tela. A análise
estática não certifica aparência, interação ou execução numérica no MATLAB.
Os testes aprovados pela usuária anteriormente pertencem à versão anterior.

Polegadas não determinam a área útil: resolução, escala/DPI, tamanho da
janela, zoom do navegador e espaço reservado pelo MATLAB Online importam.
Não há garantia de legibilidade simultânea de todos os gráficos em qualquer
área arbitrariamente pequena. Em janelas pequenas, a estratégia é manter
controles/gráficos com tamanho útil mínimo e permitir navegação por rolagem.

## Problemas encontrados e correções

| Achado | Correção |
|---|---|
| Maximização podia falhar ou não fornecer área suficiente | Central e dois apps agora têm canvas com rolagem horizontal/vertical e tamanho útil mínimo |
| Ações de altura fixa podiam comprimir as entradas em janelas baixas | Canvas dos apps preserva área mínima de 900×600; campos continuam roláveis dentro das abas |
| Cartões da central podiam ficar estreitos e textos/botões recortados | Canvas da central preserva 1000×650; em viewport menor, navega-se por rolagem |
| Figuras auxiliares impunham mínimos maiores que telas muito pequenas | Posicionamento centralizado limitado à área do monitor, sem mínimo que ultrapasse seus limites |
| Centralização ignorava origem de monitor secundário | Cálculo preserva coordenadas negativas e seleciona o monitor do ponteiro |
| Tema dos controles dependia parcialmente do MATLAB/SO | Tema escuro explícito em contêineres, controles, workspace e marcação 2D, preservando cores funcionais dos botões e gráficos |
| Derivada nula nos caminhos com paradas causava normalização inválida | Direção geométrica unilateral nas abas Equações e Resumo |

Novos arquivos de suporte precisam acompanhar o pacote:
`area_rolavel_responsiva.m`, `posicao_janela_segura.m`,
`aplicar_tema_escuro.m` e `verificar_layout_responsivo.m`.
Os três primeiros são dependências de execução; o último é teste gráfico.
O diagnóstico e o Code Analyzer foram atualizados para conferir os arquivos.

## Contratos conferidos na leitura do código

- Central única e atalhos existentes preservados; campos de plano,
  orientação, comparação, ajuda e espaço de trabalho mantidos.
- Braço azul, pulso laranja, TCP vermelho, desejada amarela tracejada,
  realizada magenta; cores dos referenciais x/y/z preservadas.
- Referenciais intermediários `{1}` e `{2}` permanecem ocultos na animação
  principal; `{0}` e `{3}` permanecem disponíveis. Não foram adicionados
  eixos internos ao pulso.
- Trilha realizada e comparação usam `NaN` nas amostras inválidas, sem
  apagar a pose física usada no cálculo do erro.
- Tokens de animação, pausa/continuação/reinício e parada sem exclusão do
  timer dentro de seu callback permanecem no código.
- Euler ZYX, transformações `{F}`→`{0}`→`{W}`, N+1 amostras, FK/IK,
  Jacobianos, offsets e limites não foram redefinidos pela revisão visual.
- Pulso RRR XYX e limites padrão de ±pi preservados. Orientação arbitrária
  não é prometida para 3 GL; modelos de 4 GL continuam limitados à
  orientação compatível com seu eixo adicional.
- Geometrias novas passam pelos planejadores existentes. Verificações são
  amostradas; não certificam viabilidade entre amostras ou ausência de colisão.
- A matemática da Stewart não foi alterada; sua janela recebeu as mesmas
  proteções de rolagem, posicionamento e tema.

## Verificações executadas neste ambiente

- MISS_HIT: sintaxe dos **26 arquivos MATLAB**, com alvo de linguagem
  MATLAB R2019b e codificação UTF-8, sem erros. Isso não verifica a
  disponibilidade de cada propriedade gráfica em todas as versões MATLAB.
- Nomes das funções de entrada correspondem aos 26 nomes dos arquivos.
- Presença dos 16 arquivos referidos pelo diagnóstico e dos 26 arquivos
  listados pelo Code Analyzer conferida.
- `git diff --check` sem problemas de whitespace.
- Conferência independente em Python da fórmula de posicionamento em
  sete áreas (320×240 a 1920×1080, incluindo origens negativas): passou.
- Conferência independente anterior das fórmulas de spline, elipse,
  polígonos e paradas: passou. Não executa o código MATLAB.

## Verificações preparadas, ainda não executadas

Quando o pacote completo for transferido ao MATLAB:

```matlab
diagnosticar_compatibilidade
verificar_codigo_simulador
verificar_simulador_robotica
verificar_layout_responsivo
app_simulador_robotica
```

`verificar_layout_responsivo` cria e fecha somente sua janela de teste,
solicita cinco tamanhos, verifica rolagem e dimensões mínimas, e registra
os tamanhos realmente aceitos pelo MATLAB. Não substitui inspeção visual.

Na central, manipuladores 3 GL, manipuladores 4/6 GL e Stewart, conferir:

1. Janela maximizada e restaurada; reduções para 800×600 e 640×480,
   quando aceitas pelo ambiente. Em janela pequena, ambas as direções
   de rolagem devem permitir alcançar o conteúdo.
2. Últimos campos em todas as abas, ações e status, subabas de gráficos,
   resumo e ajuda; nenhum controle essencial deve ficar inacessível.
3. Escalas do sistema de 100%, 125%, 150% e 200%, se disponíveis, e zoom
   do navegador no MATLAB Online. Não foram testadas neste ambiente.
4. Espaço de trabalho e marcação 2D: abertura dentro da área útil; leitura
   das legendas, rótulos e projeções. Figuras auxiliares muito pequenas
   podem exigir maximização para leitura confortável.
5. Cores, `{0}`/`{3}`, ausência de eixos extras do pulso, pausa/continuação,
   reinício e encerramento durante animação.
6. Polilinha, spline, polilinha com paradas, elipse e polígonos; checar
   orientação, fechamento e casos inviáveis. Não mostrar aprovação se
   houver índices inválidos.

As pastas Windows citadas pela usuária e a cópia no MATLAB Drive não estão
acessíveis a partir daqui. A sincronização dessas cópias e o envio ao GitHub
não foram realizados por esta auditoria.

~~~~


## historico/AUDITORIA_CONTINUIDADE_RRR_6GL.md

~~~~text
# Correção de continuidade do antropomórfico de 6 GL

## Causa reproduzida no padrão informado

A interface usava `l_p=0,08 m` e `l_e=0,12 m`, enquanto o verificador
usava `0,06 m` e `0,08 m`. Portanto o teste não cobria o mesmo padrão.

Para `l2=0,45 m` e `l3=0,35 m`, sem excentricidades locais, o centro do
pulso precisa estar a uma distância do ombro entre `0,10 m` e `0,80 m`.
É preciso testar o centro do pulso, obtido recuando a extensão terminal,
e não apenas a posição desejada do TCP.

Na reprodução numérica independente do caminho padrão original e da
interpolação Euler anterior, 16 das 101 amostras ficam dentro do vazio
interno. A menor distância é aproximadamente `0,08825 m`. Nesses pontos,
a IK exata não existe. Retomar outra solução depois desse trecho pode
produzir mudança brusca de configuração. Esse é um defeito concreto do
padrão demonstrativo; não há evidência de que a causa seja um parâmetro D-H.

## Alterações

- O padrão demonstrativo da interface passou a usar `l_p=0,06 m` e
  `l_e=0,08 m`, sem mover os pontos originais da trajetória. Ambos os
  comprimentos continuam editáveis; não são medidas de um robô industrial.
- A IK nominal RRR considera os dois ombros (raio assinado) e os dois
  cotovelos, escolhendo a solução mais próxima da amostra anterior.
- Ângulos equivalentes por voltas de `2*pi` só são utilizados quando
  cabem nos limites articulares. A distância é o deslocamento físico
  dos ângulos, não a distância circular que escondia saltos de uma volta.
- A regra também é usada nas soluções analíticas do SCARA, esférico e
  dos pulsos Z/ZYX/XYX, preservando a natureza prismática de cada junta.
- Nas singularidades XYX com junta central em zero ou pi, a soma/diferença
  dos eixos externos é resolvida analiticamente, preservando proximidade
  com a postura anterior e os limites. Essas poses continuam sinalizadas
  como singulares pelo Jacobiano; não se promete controle diferencial
  arbitrário através de uma singularidade física.
- A orientação desejada usa a menor rotação em SO(3), com tratamento de
  rotações de 180 graus, evitando uma volta artificial ao interpolar
  Euler entre +179 e -179 graus. Os extremos continuam informados em
  Euler ZYX. Isso não mantém interpolação linear dos três componentes
  Euler entre os extremos.
- Para chamadas programáticas ao planejador, o campo opcional
  `interpolacaoOrientacao='euler_zyx'` mantém a interpolação anterior;
  o padrão é `'rotacao_minima'`. A interface usa o novo padrão.
- Soluções inviáveis ou saltos propostos superiores a `pi/4` por amostra
  mantêm a pose física anterior, registram o erro e reprovam a amostra.
  A trilha magenta permanece interrompida nos índices inválidos. O campo
  programático `maxPassoAngular` ajusta esse limiar em radianos.
  Trata-se de diagnóstico da discretização, não de limite físico de
  velocidade/aceleração, nem prova de continuidade entre amostras.
- Os campos `indices_descontinuos` e `passo_angular_proposto` permitem
  identificar os pontos rejeitados. Uma trajetória inviável pode deixar
  o robô parado em vez de retomar com um salto; isso não é aprovação.

## Referenciais e desenho

A composição do RRR no planejador permanece
`Rz(q1)*Tz(l1)*Te1`, seguida de `Ry(q2)*Tx(l2)*Te2` e
`Ry(q3)*Tx(l3)*Te3`. A reconstrução usada pela interface emprega a mesma
ordem. Não foram trocados eixos nem referenciais para mascarar o problema.
O pulso continua XYX; não foram acrescentados eixos internos à animação.
As correções de layout, tema e geometrias das etapas anteriores permanecem.

## Evidência disponível

Não há MATLAB instalado neste ambiente. Resultados abaixo são de uma
reprodução independente em Python/NumPy/SciPy; não são execução dos
arquivos MATLAB nem confirmação visual:

- Padrão corrigido, 101 amostras: nenhuma amostra geométrica inviável;
  distância mínima ao ombro aproximadamente `0,13478 m`; maior passo
  articular aproximadamente `0,28554 rad` (16,36 graus).
- Extensão antiga de 20 cm: continua sendo reprovada. Com proteção de
  saltos ativa, a reprodução rejeitou 65 amostras e manteve a pose anterior
  nos pontos rejeitados; não tentou reproduzir uma trajetória impossível.
- Cruzamento de corte de `atan2` com limites permitindo continuidade:
  maior passo da base aproximadamente `0,00091 rad` na reprodução.
- Pulso XYX atravessando junta central zero e pi: passos de `0,002 rad`
  na reprodução, sem alternância abrupta dos eixos externos.
- Casos de XYX exatamente singular com diferentes rotações externas:
  matrizes de orientação reproduzidas na conferência independente.

A análise estática de sintaxe dos 26 arquivos MATLAB, com alvo R2019b,
passou. Não substitui `checkcode` nem verifica todas as propriedades da GUI.

## Regressões MATLAB adicionadas — ainda não executadas

`verificar_simulador_6gl` agora inclui:

1. Padrão exato de comprimentos/orientação da interface RRR, sem offsets.
2. Reprovação do padrão anterior de 20 cm, mantendo a pose nos pontos inválidos.
3. Continuidade ao cruzar quadrantes e corte de atan2 com curso suficiente.
4. Singularidades XYX em zero e pi, com alerta e erro de orientação baixo.
5. Reprovação de curso insuficiente sem burlar limites físicos.
6. Detector de saltos efetivamente exercitado com limiar restritivo.
7. Orientação +179→-179 graus seguindo dois graus, dentro dos limites.
8. Orientação de exatamente 180 graus sem valores indefinidos.

Os verificadores 4/6 GL usam 100 intervalos, como o padrão da interface,
para não confundir amostragem grosseira com mudança de ramo.

Quando transferir o pacote ao MATLAB, execute:

```matlab
verificar_codigo_simulador
verificar_simulador_robotica
app_simulador_robotica
```

Na central, abra o RRR com pulso e restaure os valores padrão do robô.
Confirme `l_p=0,06` e `l_e=0,08`. Teste também os antigos comprimentos:
o app deve informar reprovação, preservar o erro e interromper a trilha,
em vez de apresentar o movimento como aprovado.

~~~~


## historico/AUDITORIA_TECNICA_4E6GL.md

~~~~text
# Auditoria tecnica — cadeia aberta 3/4/6 GL

Data da revisao: 27/10/2026.

## Contratos conferidos no codigo

- Todos os planejadores usam `N = intervalos + 1`; portanto 100 intervalos
  produzem 101 amostras, incluindo inicio e fim.
- Caminhos sao construidos em `{F}` com `z_F = 0` e transformados para
  `{0}` e para a celula `{W}` por matrizes de rotacao ortonormais.
- PPP, RPP, RRP, SCARA e RRR preservam suas sequencias de junta de base
  documentadas nas abas Equacoes e Ajuda.
- A comparacao usa a ponta efetivamente calculada contra a trajetoria
  pedida. Uma IK inviavel, limite de junta ou saida da celula permanece
  registrada em `status` e em `erro_posicao`.
- O Jacobiano usado para velocidade, aceleracao, singularidade e
  condicionamento inclui a geometria da ponta no modo com pulso.

## Pulso 4/6 GL

- PPP e SCARA usam uma articulacao adicional axial `Z` (4 GL).
- O antropomorfico usa `X-Y-X` para o pulso esferico, conforme a
  convencao anotada pelo professor.
- Cilindrico e esferico iniciam em `Z-Y-X`, mas a sequencia e editavel;
  ela deve ser confirmada quando a geometria fisica for fornecida.
- `l_p` vai do centro do pulso a flange e `l_e` da flange a extremidade.
  A IK recua `l_p + l_e` segundo a orientacao terminal para que a ponta,
  e nao somente o centro do pulso, siga a trajetoria solicitada.
- O verificador 4/6 GL confere numericamente `l_p`, `l_e`, a
  excentricidade terminal, posicao, orientacao nao nula do pulso, plano e
  quantidade de amostras nos cinco modelos.

## Singularidade, excentricidade e espaco de trabalho

- Cadeias abertas usam `sigma_min(J)` como indicador principal. A partir
  do limiar configurado, o planejador sinaliza a amostra e aplica DLS nos
  modelos de 3 GL quando resolve velocidade/aceleracao por Jacobiano.
- Os testes incluem configuracoes proximas da extensao total de SCARA e
  RRR, para conferir que a singularidade e sinalizada sem apagar os dados
  de trajetoria ou comparacao.
- `e1`, `e2`, `e3` e `eTCP` do RRR entram na FK, IK, Jacobiano e na nuvem
  do espaco de trabalho; o verificador compara o modelo nominal contra o
  modelo com deslocamentos locais.
- O espaco das versoes 4/6 GL e apresentado como corte translacional com
  a postura do pulso fixa. O espaco completo inclui orientacao e, por
  isso, possui mais de tres dimensoes.

## Correcao aplicada nesta revisao

No modo com pulso, as matrizes `T01`, `T12` e `T23` exibidas na interface
eram reconstruidas pelas diferencas entre pontos. Isso preservava a
posicao, mas omitia as rotacoes. Elas agora sao reconstruidas pelas mesmas
transformacoes cinemáticas do planejador. A matriz `T_PT` exibida e a
matriz terminal calculada pelo planejador.

Os atalhos antigos (`app_antropomorfico`, `app_cadeias_abertas` e
`simulador_6gl`) foram unificados como atalhos da interface atual, evitando
abrir uma GUI antiga com comportamento divergente.

As interfaces passaram a usar uma hierarquia visual comum: botoes de
simulacao, parada e espaco de trabalho possuem cores funcionais moderadas,
e os eixos usam tema explicito de alto contraste para manter a leitura no
MATLAB Desktop e no MATLAB Online.

## Validacao pendente no MATLAB

Esta revisao foi feita sem executar MATLAB neste computador. Antes de usar
em aula, execute na pasta do pacote:

```matlab
verificar_codigo_simulador
verificar_simulador_robotica
```

Esses comandos devem terminar sem apontamentos do `checkcode` e sem erros
de `assert`. Se algum teste falhar, o texto mostrado informa exatamente o
modelo e o contrato que precisa ser revisto.

~~~~


## historico/AUDITORIA_TEORICA.md

~~~~text
# Auditoria teórica — Simulador de Robótica

Revisão baseada nos capítulos 1 a 5 fornecidos para a disciplina e nos arquivos MATLAB deste pacote.

## O que está coerente com a teoria e implementado

- **Referenciais, posição e graus de liberdade:** o programa separa a célula `{W}`, a base `{0}` e o plano de trajetória `{F}`. Nos modelos de cadeia aberta de 3 GL, a trajetória controla a **posição** do ponto terminal; não promete uma orientação arbitrária de 6 GL. A Stewart trata posição e orientação da plataforma por seis variáveis de pose.
- **Cinemática:** há transformações homogêneas, cinemática direta, cinemática inversa compatível com cada arquitetura, limites articulares e excentricidade/ponto terminal. A aba de matrizes apresenta as transformações utilizadas.
- **Velocidades e acelerações:** o planejador calcula `q`, `dq`, `ddq`, velocidades/acelerações lineares e angulares, Jacobianos linear e angular, e `Jdot`. A relação usada é a cinemática diferencial: `v = J_L*dq` e `a = J_L*ddq + Jdot_L*dq`.
- **Singularidade e alcance:** o programa diferencia pose fora do alcance de perda de posto do Jacobiano. Para Jacobianos quadrados, `det(J)=0` é um critério analítico; `cond(J)` e `sigma_min(J)` são indicadores numéricos usados na simulação.
- **Planejamento:** caminho geométrico e perfil temporal são entradas independentes. Os caminhos visíveis são reta, polilinha por pontos, arco por três pontos e circunferência, todos no plano `z_F=0`. Os perfis são cúbico, quíntico, sétimo grau e LSPB (parábola–reta–parábola). O programa usa `N` intervalos para obter `N+1` amostras.
- **Dados por pontos:** a polilinha aceita uma matriz de pontos `[x_F y_F z_F; ...]`, importação de três colunas e seleção por cliques no plano 2D.

## Delimitações importantes para apresentar corretamente

- O Capítulo 4 fundamenta dinâmica, forças, torques e inércias. Neste projeto, massas e centros de massa são dados geométricos/de distribuição de massa; **não** há ainda o modelo dinâmico completo `M(q)*ddq + C(q,dq)*dq + g(q) = tau`, nem dimensionamento de motores.
- O perfil de sétimo grau é uma extensão matemática válida para tornar as condições de contorno mais suaves. Os perfis diretamente alinhados às formas clássicas discutidas no material são cúbico, quíntico e LSPB. Maior ordem não reduz vibração por si só: aumentar o tempo e reduzir descontinuidades de derivadas tende a reduzir picos e excitação do sistema.
- Arcos, circunferências e polilinhas atendem às anotações de aula/enunciado como extensões do planejamento cartesiano. O capítulo de planejamento é a base para percurso e perfil temporal; ele não substitui a definição geométrica específica de cada curva.
- Uma polilinha preserva os pontos e os trechos retos. Em seus vértices, a direção tangente muda de forma descontínua; para suavidade de velocidade entre trechos seria necessário interpolação/"blending" adicional.
- A cinemática direta numérica da Stewart é resolvida internamente por
  iterações de Gauss–Newton amortecidas (DLS), sem depender de `fsolve` ou
  do Optimization Toolbox. Como todo método iterativo, a qualidade da
  recuperação depende da geometria, dos limites e da tolerância
  configurada; ela deve ser verificada pelos gráficos de comparação e
  erro do próprio programa.

## Como verificar antes da apresentação

No Command Window, dentro desta pasta, execute:

```matlab
diagnosticar_compatibilidade
verificar_codigo_simulador
verificar_simulador_robotica
app_simulador_robotica
```

Os dois verificadores são a confirmação executável no MATLAB da instalação que será usada na apresentação.

~~~~


## historico/LEIA_ME.md

~~~~text
# Histórico de auditorias

Os seis documentos desta pasta são registros das revisões e do planejamento
anteriores. Foram movidos para manter a raiz do projeto concentrada nos
arquivos de execução. O roteiro vigente é [Próximas etapas](../PROXIMAS_ETAPAS.md).

Números de arquivos, valores padrão e afirmações de testes nesses registros
refletem suas respectivas versões; não são evidência da versão atual.
Pendências de validação foram mantidas no roteiro ativo.

~~~~


## historico/PENDENCIAS_MELHORIAS.md

~~~~text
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

~~~~


## historico/PLANO_PROXIMAS_ETAPAS.md

~~~~text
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

~~~~

## LEIA_ME_SIMULADOR_UNIFICADO.txt (versão anterior)

~~~~text
SIMULADOR DE ROBOTICA UNIFICADO
==============================

ABERTURA E ORGANIZACAO
----------------------
Mantenha todos os arquivos .m juntos. Entre nessa pasta no MATLAB e execute:

    app_simulador_robotica

A central abre manipuladores sem pulso (3 GL), com pulso (4/6 GL), ou
Stewart 6-UPS. Atalhos antigos continuam disponiveis, mas a central e o
ponto de entrada recomendado. O requisito documentado e MATLAB R2019b
ou mais recente; use os verificadores na instalacao da apresentacao.

Os documentos antigos sairam da raiz dos codigos:
- docs/PROXIMAS_ETAPAS.md: roteiro ativo e pendencias reais.
- docs/historico/: auditorias e planejamentos anteriores para consulta.

CONFERENCIA NO MATLAB
---------------------
    diagnosticar_compatibilidade
    verificar_codigo_simulador
    verificar_simulador_robotica
    verificar_layout_responsivo

A analise independente de sintaxe/lint dos 53 arquivos passou. Isso nao
substitui o checkcode ou a execucao MATLAB. A copia atual precisa dessas
verificacoes e da conferencia visual. Auditoria: docs/AUDITORIA_ESTABILIDADE.md.
Resultados de versoes anteriores nao validam automaticamente esta versao.

COMO NAVEGAR
-------------
- Configure o modelo, plano/trajetoria e celula nas abas da lateral.
- SIMULAR recalcula; PAUSAR/CONTINUAR preserva o andamento; REINICIAR
  volta a primeira amostra. A camera pode ser reenquadrada.
- Foco nos graficos recolhe as entradas; simular, pausar e status ficam
  acessiveis. Configuracao e graficos restaura a lateral sem apagar dados.
- Graficos estao agrupados por assunto. Perfil/arranque e Erro/pose
  possuem subabas para evitar misturar escalas e unidades diferentes.
- Equacoes, Resumo e Ajuda oferecem assuntos, anterior/proximo e Texto
  completo. Formulas e valores sao preservados na consulta.
- Tamanhos pequenos usam rolagem; resolucao, DPI e zoom do navegador
  importam mais do que as polegadas do monitor.

CAMINHOS E PERFIS
------------------
Manipuladores abertos: reta, polilinha, curva interpolada cubica C2,
polilinha com paradas, arco, circunferencia, elipse e triangulo/quadrado/
hexagono regulares. Pontos da lista podem ser digitados, importados ou
selecionados por mouse em {F}; todos devem ter z_F=0.

Spline passa pelos pontos, mas pode ultrapassar os segmentos originais;
nao impoe parada nem garante jerk continuo. Polilinha com paradas mantem
os segmentos e zera velocidade/aceleracao cartesianas desejadas nos
vertices. A amostragem temporal pode nao coincidir com todos os vertices.

Elipse: C e o centro; Pi-C e Pf-C sao semieixos perpendiculares nao nulos.
Exemplo: C=[0.25 0.05 0], Pi=[0.35 0.05 0], Pf=[0.25 0.10 0].
Poligonos regulares: C e o centro, Pi o primeiro vertice, Pf e ignorado.
Fecham com paradas nos vertices. Fechamento de posicao nao garante
fechamento de orientacao quando os Euler inicial/final sao diferentes.

Caminho e perfil temporal sao independentes. Perfis: cubico, quintico,
setimo grau e LSPB. N intervalos geram N+1 amostras. Duracao inicial:
10 s. Duplicar o tempo do mesmo percurso articular reduz dq pela metade
e ddq a um quarto; nao elimina singularidades ou certifica atuadores.

REFERENCIAIS E RRR COM PULSO
----------------------------
Robo: {W}->{0}->{1}->{2}->{3}->TCP. Plano: {W}->{0}->{F}.
Euler ZYX: R=Rz(yaw)*Ry(pitch)*Rx(roll).
3 GL controlam posicao; 4 GL possuem orientacao axial limitada.
O pulso RRR continua XYX. O padrao e l_p=0.06 m e l_e=0.08 m.
O antigo total de 0.20 m fazia o centro do pulso entrar no vazio interno
do braco no caminho demonstrativo. Comprimentos continuam editaveis.

Com pulso, a IK escolhe a solucao proxima da postura anterior e respeita
limites. Os seletores ombro/cotovelo estao disponiveis no RRR sem e com pulso.
Automatico avalia trajetorias completas em ramos permitidos e refina
amostragem quando indicado; escolhas explicitas impoem o ramo.
Orientacao com pulso usa a menor rotacao entre as poses Euler dos extremos.
Inviabilidade ou salto articular excessivo reprova a amostra e mantem a
pose anterior. A trilha magenta e interrompida nas amostras invalidas.

LEITURA DOS RESULTADOS
----------------------
Diferencas da ordem de 1e-16 m sao arredondamento numerico, nao erro
fisico significativo. A mensagem TCP coincide usa tolerancia de 1e-9 m,
sem ocultar o valor ou aprovar indices invalidos. Singularidade exibe JL
em 3 GL e o Jacobiano completo com pulso; vermelho marca amostras abaixo
do limiar, nao prova de aplicacao de DLS.

No modo com pulso, dados angulares do braco e TCP sao calculados
separadamente: movimento do pulso nao gira automaticamente todos os elos.
Massas/centros de massa nao constituem dinamica de torques ou motores.
Aprovacao cinematica e amostrada: nao verifica colisoes, nao certifica
limites fisicos de velocidade/aceleracao nem viabilidade entre amostras.

Atualize todos os .m ao baixar nova versao. Configuracoes .mat antigas
preservam campos e tempos anteriores; confira os valores antes de simular.

ESPACO DE TRABALHO: TODOS OS MODELOS
------------------------------------
Os cinco manipuladores, sem e com pulso, usam a mesma janela: casca 3D,
plano XY/XZ/YZ selecionavel, corte central 2D ou projecao 2D, controles
para casca/amostras/robo e reenquadramento. O pulso e fixo no valor de
entrada quando ativado; a postura desenhada pertence ao mesmo corte.

Formatos geometricos, quando limites e offsets permitem:
- PPP: caixa cartesiana.
- Cilindrico RPP: cilindro ou setor anular, com limites de altura/raio.
- Esferico RRP: casca esferica com limites radiais.
- SCARA: cilindro anular, preservando o vazio interno.
- Antropomorfico RRR: casca esferica nominal com vazio interno.

Nos demais casos, a envoltoria e amostrada e identificada como aproximada.
As superficies analiticas sao desenhadas com malhas discretizadas. Corte
2D intersecta a malha no plano escolhido; projecao projeta os triangulos,
sem substituir a geometria por um contorno convexo que preencha vazios.
Amostras opcionais em cortes sao uma faixa proxima do plano, nao a secao
exata. O robo/trajectoria so e projetado na vista 2D em modo Projecao.

A Stewart usa uma envoltoria LOCAL amostrada de posicoes do TCP com
orientacao inicial fixa, atuadores dentro dos limites e condicao aceitavel.
Nao e uma esfera nem o workspace completo 6D. A excentricidade e recuada
antes de verificar os comprimentos das pernas. A mesma janela mostra
base, plataforma, pernas e trajetoria; a trajetoria pode variar orientacao.

PLANO NA ANIMACAO E REFERENCIAIS
--------------------------------
O desenho do plano usa todos os pontos amostrados do caminho e e recortado
na caixa da celula W. Seus vertices entram no enquadramento da camera,
e a borda tracejada e desenhada como linha fechada separada. O mesmo
poligono e projetado em 2D. Somente o desenho e recortado: trajetorias
fora da celula continuam reprovadas e visiveis como tal.

O seletor acima dos graficos permite mostrar {0}, {1}, {2} e {3} (padrao),
ou somente {0}/{3}, durante movimento ou pausa. Nao altera FK/IK ou
trajetoria. Nao foram acrescentados eixos internos ao pulso.

ATUALIZACAO E VALIDACAO
-----------------------
Atualize todos os .m, incluindo poligono_plano_celula.m,
superficies_workspace.m, corte_malha_workspace.m e visualizar_workspace.m.
As novas regressoes conferem plano na celula, cortes de malha e formatos
proprios de cada arquitetura. A execucao MATLAB dos testes e a conferencia
visual desta revisao continuam pendentes. Consulte docs/PROXIMAS_ETAPAS.md.

DIMENSOES DE REFERENCIA E RAMOS RRR
----------------------------------
O padrao RRR usa l=[0.1625 0.425 0.3922] m, valores verificados na
descricao oficial UR5e. Nosso pulso XYX e nossa geometria sao didaticos:
nao se trata de uma replica do UR5e e nao se importaram massas/limites
industriais para outro modelo. Consulte docs/REFERENCIAS_DIMENSIONAIS.md.
O novo arquivo referencia_dimensional_rrr.m deve acompanhar o pacote.

Ombro e cotovelo podem ser escolhidos no RRR 3/6 GL. Automatico continua
disponivel. Em escolha explicita, o solver nao troca para outro ramo para
aprovar a tarefa. Um ramo pode nao executar um caminho especifico dentro
dos limites; a amostra e entao reprovada. Com offsets, as denominacoes
seguem a classificacao nominal. O controle continua por SIMULAR. Arquivos MAT antigos agora tem os ramos
selecionados respeitados tambem em 6 GL; escolha Automatico se desejar
retomar a selecao por proximidade.

As dimensoes dos demais modelos ainda nao foram atribuidas a fabricantes:
os sites oficiais estao bloqueados na rede deste ambiente. Nao confunda
os parametros didaticos existentes com valores de datasheet verificado.
A validacao MATLAB desta revisao permanece pendente.

ESTABILIDADE E LEITURA DE ERROS
-------------------------------
As janelas aparecem somente apos construir a interface completa.
O teste verificar_layout_responsivo nao cria janelas por padrao.
A opcao verificar_layout_responsivo(true) testa somente uma figura minima
oculta com eixos e rolagem; nao abre apps, nao simula e nao cria timers.
A aparencia dos aplicativos exige conferencia manual no MATLAB.

Se houver erro, o relatorio integral fica na Command Window e em:
    fullfile(fileparts(which('registrar_erro_simulador')),'robotica_ultimo_erro.txt')
Para ler sem abrir o simulador:
    type(fullfile(fileparts(which('registrar_erro_simulador')),'robotica_ultimo_erro.txt'))

Nao misture arquivos de varias versoes. Feche as janelas antes de trocar
ou apagar pastas. Reinicie a sessao se ainda houver callbacks de uma
pasta antiga inacessivel. Use uma copia completa para esta auditoria.

SUPERFICIES ESPACIAIS
--------------------
No seletor Tipo de tarefa escolha Sobre superficie. Na aba Superficies,
selecione esfera, calota, elipsoide, toroide ou livre e configure os parametros.
No plano habilita exclusivamente o seletor Percurso no plano, nas duas
familias. A Stewart tambem aceita lista de pontos por tabela ou mouse.
As mesmas geometrias estao integradas nas cadeias abertas e na Stewart.
Leia docs/SUPERFICIES.md para unidades, formulas, exemplos e limites.
A curva sobre a superficie e uma tarefa 3D, distinta da casca do workspace.
Pi/Pf/C planares nao determinam essa curva; orientacao do TCP segue os
campos Euler existentes, sem alinhamento automatico com a normal.
O novo verificar_superficies faz parte da verificacao global. A versao
completa deve ser atualizada; nao substitua apenas o arquivo da interface.

ASSISTENCIA (nas duas interfaces)
- Aba separada, criada sob demanda. Ajuste de duracao preserva o percurso.
- Limites opcionais por junta: rad/s, rad/s^2 ou m/s, m/s^2; [] desabilita.
- Analisar e propor apresenta a mudanca antes de aplicar; original restauravel.
- Comparacao inclui o pedido anterior; animacao mantem legenda compacta.
- Tempo do formulario permanece solicitado; Resumo mostra tempo efetivo.
- Atualize a pasta completa. Documentacao: docs/ASSISTENCIA_PLANEJAMENTO.md.
- MATLAB/GUI nao foram executados neste ambiente.

VERSAO E TELAS
- Base minima: MATLAB R2019b, condicionada aos recursos do diagnostico.
- Nao ha garantia para qualquer versao; confira diagnosticar_compatibilidade.
- Janelas iniciam limitadas, sem maximizacao automatica. Pode maximizar manualmente.
- Workspace ate 1050 x 700 pixels reportados; vistas se empilham em janela estreita.
- Polegadas nao definem area util; DPI/zoom e navegador precisam de conferencia.
- Detalhes e limites: docs/COMPATIBILIDADE_TELAS.md.

REVISAO DE CALCULOS E AVISOS (25/11/2026)
- Avisos globais persistem durante animacao/pausa/fim e acompanham a exportacao.
- Menor rotacao SO3 por padrao; Euler com voltas explicitas na Assistencia.
- Limite de recursos: 3200 intervalos abertos, 2000 amostras Stewart.
- Ver docs/AUDITORIA_CALCULOS_E_AVISOS.md para escopo teorico e testes pendentes.

AUDITORIA CONSOLIDADA E TESTE DE ACEITACAO
-----------------------------------------
Estado atual: docs/AUDITORIA_CONSOLIDADA.md.
Roteiro automatico e manual: docs/ROTEIRO_TESTE_COMPLETO.md.
A ultima saida enviada pela usuaria confirma checkcode e suite numerica
completos aprovados. Inspecao visual da copia de uso permanece necessaria.
Esta auditoria nao alterou formulas ou criterios para obter aprovacao.

~~~~
