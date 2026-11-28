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
