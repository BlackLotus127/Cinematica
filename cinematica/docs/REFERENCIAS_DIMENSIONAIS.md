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
