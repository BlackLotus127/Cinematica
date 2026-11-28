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
