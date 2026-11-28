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
