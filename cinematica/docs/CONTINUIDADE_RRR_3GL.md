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
