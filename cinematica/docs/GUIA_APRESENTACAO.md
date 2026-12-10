# Guia único de apresentação — Cinemática Robótica

Este é o documento para manter aberto durante a apresentação. O README serve
apenas para iniciar o programa. Registros antigos estão em `historico/` e os
manuais de referência em `fontes/`; não é necessário abri-los na demonstração.

## 1. Roteiro para apresentar

1. **Objetivo:** “Este primeiro trabalho calcula a cinemática direta e inversa.
   Não simula dinâmica nem controle.”
2. **Arquitetura:** selecione um robô e identifique suas juntas R (rotação) e P
   (translação), medidas e limites. Comece com **Sem pulso (3 GL)**.
3. **Direta:** mostre as juntas e a pose calculada na aba de matrizes. Explique
   que multiplicar transformações leva da base até a ponta.
4. **Inversa:** mostre o alvo da trajetória e as juntas obtidas para alcançá-lo.
   Compare a posição pedida com a calculada; mostre o gráfico de erro.
5. **Movimento:** rode uma trajetória curta já conferida no seu MATLAB. Mostre
   o espaço de trabalho, a animação, q(t) e os avisos. Não improvise medidas ou
   limites durante a apresentação.
6. **Pulso:** em um modelo de 6 GL, mostre as tríades TCP/Desejado e escolha
   **Superfície: normal + tangente**. Explique o alinhamento da ferramenta.
7. **Conclusão técnica:** a solução deve respeitar alcance, limites e
   continuidade. Um alvo rejeitado não é um movimento executável.

Para PPP/SCARA com 4 GL, explique que um único eixo de pulso não permite
orientação espacial arbitrária. Para Stewart, explique a diferença: a inversa
calcula comprimentos das pernas a partir da pose; a direta recupera a pose a
partir desses comprimentos e de uma estimativa inicial.

## Como se localizar quando o professor perguntar

No MATLAB, abra o arquivo indicado na tabela abaixo e use **Ctrl+F** para
`SE O PROFESSOR PERGUNTAR` ou `TEORIA`. Todos os arquivos `.m` possuem
um cabeçalho que explica seu papel; os blocos matemáticos principais também
explicam as equações junto às contas. Nos arquivos de cores, janelas e leitura,
o comentário esclarece que se trata de suporte, não de uma teoria cinemática.

| Pergunta | Arquivo/função a mostrar |
|---|---|
| “Onde está a direta deste robô?” | `planejar_cadeia_aberta_plano`: `matrizesModelo`; RRR: `planejar_antropomorfico_plano`: `direta`. |
| “Como encontrou os ângulos?” | `ikModelo`/`resolverModelo`; RRR: `sementesAnaliticas`/`ikNumerica`. |
| “Como tratou os vários ramos?” | `selecionarContinua` e `ikBase` em `planejar_manipuladores_6gl`; `ikNumerica` no RRR 3 GL. |
| “Como a ferramenta segue a superfície?” | `referencial_ferramenta`; na Stewart, `rotacao_superficie` em `funcoes_stewart`. |
| “De onde vêm as velocidades?” | Jacobianos nos planejadores; `jacobiano_stewart` para as pernas; `pose_caminho` para a orientação desejada. |
| “Como calcula o espaço de trabalho?” | `superficies_workspace`/amostragem; Stewart: `dominio_workspace` em `funcoes_stewart`. |
| “Como sabe se a inversa acertou?” | Comparar a pose da direta com a pedida, conferir os erros e `resumo_validacao`. |
| “Isso é dinâmica ou controle?” | Não nesta entrega. Perfil temporal e Jacobiano descrevem movimento; não calculam forças ou torques. |

Para consultar no Command Window, por exemplo: `help funcoes_stewart`.
Os comentários são uma orientação de leitura, não substituem estudar a dedução.
O roteiro deste guia reúne as fórmulas nominais e aponta as limitações com offsets.

### O que foi retirado e o que permanece

Dinâmica e integração não fazem parte da árvore ativa. Os dois resultados antigos
`RRR.mat` e `ErroRRR.mat` foram transferidos para `docs/historico/dados/`, pois
nenhuma rotina ativa os carrega por nome. São dados históricos, não resultados
certificados da versão atual. Recalcule antes de usá-los em apresentação.

Os testes `verificar_*` permanecem porque detectam regressões. As funções de
janelas, gráficos, validação e leitura permanecem porque são chamadas pelo programa.
Os antigos atalhos `app_cadeias_abertas`, `app_antropomorfico` e
`simulador_6gl` foram removidos: a central atual abre diretamente a interface.
O verificador parcial `verificar_codigo_6gl` foi removido porque repetia parte
ampliada por `verificar_codigo_simulador`. O diagnóstico consulta o inventário
único desse verificador; não mantém mais uma lista independente.
A entrada principal continua sendo `app_robotica_cinematica.m`, na raiz.
Na revisão de dependências após essa limpeza, ficaram **52 módulos** em
`codigo/`: **42 de aplicação/apoio** e **10 de verificação**, além da entrada
principal na raiz. Foram consideradas chamadas e callbacks; menções em
comentários ou listas de inventário não foram tratadas como uso funcional.
Todos têm chamadas a partir da central ou das verificações, exceto
`verificar_layout_responsivo`, que é um teste opcional indicado pelo diagnóstico.
Os dez testes não são necessários para simplesmente abrir o programa, mas
permanecem para conferir o funcionamento. Documentação e dados históricos em
`docs/` são material de consulta, não dependências executáveis.
A análise é estática; a execução nativa no MATLAB continua necessária.

Para uso normal, basta executar **`app_robotica_cinematica`**; não é necessário
abrir ou executar manualmente todos esses arquivos.

## 2. Respostas rápidas e onde mostrar no código

| Pergunta do professor | Resposta e ponto de consulta |
|---|---|
| Como faz a direta? | Composição de rotações/translações homogêneas, Cap. 2. Ver `matrizesModelo` e `direta`. |
| Como faz a inversa dos simples? | Geometria cartesiana/polar/esférica e lei dos cossenos; refinamento numérico quando necessário. Ver `ikModelo` e `resolverModelo`. |
| E o antropomórfico? | Ramos geométricos como sementes, direta completa e refinamento por Jacobiano amortecido. Ver `sementesAnaliticas` e `ikNumerica`. |
| É tudo Denavit–Hartenberg? | Não. As cadeias deste programa usam transformações elementares explícitas; a tabela DH industrial é referência, não o modelo didático implementado. |
| Como orienta o pulso? | Desacopla posição/orientação, recua a ferramenta e decompõe a rotação relativa na sequência física. Ver `ikBase` e `ikPulso`. |
| Por que existem duas soluções? | SCARA/RRR podem alcançar o mesmo ponto com ramos distintos. Seleciona-se uma solução dentro dos limites e próxima da anterior. |
| Como calcula velocidades? | Jacobiano geométrico/diferencial, Cap. 3; não é dinâmica. |
| Como resolve Stewart? | Fechamento vetorial das seis pernas; direta por mínimos quadrados amortecidos, local e sem garantia de unicidade. |

Os nomes acima são funções dentro dos arquivos da próxima seção; não são novos
arquivos para abrir separadamente. Os comentários `TEORIA` ficam junto às contas.

## 3. Mapa mínimo de arquivos

| O que procurar | Arquivo em `cinematica/codigo/` |
|---|---|
| PPP, cilíndrico, esférico e SCARA de 3 GL | [planejar_cadeia_aberta_plano.m](../codigo/planejar_cadeia_aberta_plano.m) |
| Antropomórfico de 3 GL | [planejar_antropomorfico_plano.m](../codigo/planejar_antropomorfico_plano.m) |
| Todos os modelos com pulso | [planejar_manipuladores_6gl.m](../codigo/planejar_manipuladores_6gl.m) |
| Orientação pela superfície | [referencial_ferramenta.m](../codigo/referencial_ferramenta.m) |
| Inversa e Jacobiano da Stewart | [funcoes_stewart.m](../codigo/funcoes_stewart.m) |
| Direta da Stewart | [resolver_direta_stewart.m](../codigo/resolver_direta_stewart.m) |

O Cap. 2 dos materiais enviados é a referência conceitual de posição e orientação;
o Cap. 3 fundamenta Jacobianos/velocidades; o Cap. 5 trata de trajetórias.
Os métodos numéricos e critérios de seleção implementados são explicados nos
comentários como escolhas computacionais. Não foram atribuídos números de
páginas/equações nem autoria bibliográfica que não tenham sido conferidos.

## 4. Fundamentação e limites para o relatório


## Escopo e evidência

Esta entrega retira dinâmica e integração, conforme o recorte informado pelo aluno.
O plano v2, páginas 1 e 3, exige direta/inversa e relatório para os manipuladores
simples e prioriza a orientação diferencial da ferramenta. As etapas de dinâmica,
controle e Simulink de Stewart/antropomórfico pertencem a outro escopo.
Os documentos antigos desta pasta registram revisões anteriores; não são um
certificado de execução da versão atual.

## Convenção comum

Vetores coluna; transformações homogêneas T_AB levam coordenadas de B para A.
T_WT=T_W0*T_03*T_3pulso*T_pulsoT. A ferramenta com pulso possui deslocamento
local d=[l_p+l_e;0;0]+e_TCP. Logo p_T=p_3+R_T*d e o centro desejado é
p_3d=p_Td-R_Td*d. O alvo não deve ser usado diretamente como centro do pulso.
R_y positivo inclina o eixo x para z negativo. Esse sinal é parte da convenção,
não um defeito a corrigir apenas porque o braço aparenta subir ao contrário.
As excentricidades e1/e2/e3 pertencem aos referenciais locais dos respectivos elos.

## Cadeias nominais, sem excentricidades

Use l0 para a altura, a/b para comprimentos horizontais e r para alcance radial.
Os nomes correspondem aos valores de `cfg.l`, conforme a arquitetura.

| Modelo | Transformação até o fim do braço | Posição |
|---|---|---|
| PPP | Tx(q1) Ty(q2) Tz(q3) | [q1,q2,q3] |
| Cilíndrico | Rz(q1) Tz(l0+q2) Tx(q3) | [q3 cos(q1),q3 sin(q1),l0+q2] |
| Esférico | Rz(q1) Tz(l0) Ry(q2) Tx(a+q3) | [r cos(q1)cos(q2),r sin(q1)cos(q2),l0-r sin(q2)] |
| SCARA | Rz(q1) Tz(l0) Tx(a) Rz(q2) Tx(b) Tz(q3) | [a cos(q1)+b cos(q1+q2),a sin(q1)+b sin(q1+q2),l0+q3] |
| RRR | Rz(q1) Tz(l0) Ry(q2) Tx(a) Ry(q3) Tx(b) | [cos(q1)rho,sin(q1)rho,l0-a sin(q2)-b sin(q2+q3)] |

No RRR, rho=a cos(q2)+b cos(q2+q3). Os eixos móveis são X/Y/Z
prismáticos no PPP; Z rotativo e Z/X prismáticos no cilíndrico; Z/Y rotativos
e X prismático no esférico; Z/Z rotativos e Z prismático no SCARA; Z/Y/Y
rotativos no RRR. Eixos locais transformados para a base mudam com as juntas
anteriores. A tríade na extremidade do elo não implica que toda junta gire em z.

## Inversa nominal e ramos

Aplicar primeiro o recuo da ferramenta no modo com pulso.

- PPP: q=p.
- Cilíndrico: q1=atan2(y,x), q2=z-l0, q3=hypot(x,y), no ramo radial positivo.
- Esférico: h=hypot(x,y), v=l0-z; q1=atan2(y,x),
  q2=atan2(v,h), q3=hypot(h,v)-a, no ramo radial positivo.
- SCARA: c2=(x²+y²-a²-b²)/(2ab); q2=±acos(c2),
  q1=atan2(y,x)-atan2(b sin(q2),a+b cos(q2)); q3=z-l0.
- RRR: para cada ramo de ombro, escolher rho=±hypot(x,y) e q1 coerente;
  v=l0-z; c3=(rho²+v²-a²-b²)/(2ab); q3=±acos(c3),
  q2=atan2(v,rho)-atan2(b sin(q3),a+b cos(q3)).

Rejeitar |c|>1 além da tolerância numérica. Nas singularidades, conservar a
coordenada livre anterior quando possível. Não trocar de ramo para esconder
uma falha. Para offsets não nulos, conferir a inversa contra a direta completa;
as fórmulas acima são referências nominais, não soluções gerais com offsets.
No pulso, resolver R_3T=R_03' R_0Td na sequência física configurada (RRR: XYX).
PPP/SCARA possuem só um eixo adicional Z e não realizam qualquer rotação 3D.

## Referencial da tarefa e da ferramenta

No modo Superficie, a derivada geométrica dp/ds fornece a tangente, inclusive
quando ds/dt=0 no início/fim. Com normal unitária n, definir:

```
x_T = -n
z_T = normalize(t - x_T*(x_T' * t))
y_T = normalize(cross(z_T,x_T))
z_T = cross(x_T,y_T)
R_0Td = [x_T y_T z_T]
```

A escolha de x para aproximação respeita o eixo de extensão já usado pelo modelo.
Assim a haste não fica tangente quando deveria aproximar-se normalmente da superfície.
Não confundir a tríade da trajetória com a tríade física: uma montagem real em outro
eixo exigiria transformação fixa calibrada entre flange e ferramenta.
Normal e tangente são transformadas de F para 0 antes de formar R.
Em paradas geométricas, consulta-se a tangente unilateral do percurso; se ela
não existir, conserva-se a tangente anterior projetada quando possível ou rejeita-se.
Cantos podem exigir mudança abrupta de orientação: o limite de passo articular
continua ativo. Para movimento suave, usar caminho suave ou tratar a transição
explicitamente; refinar amostras não torna um canto geometricamente suave.

## Desenho, movimento e limites

O SCARA agora inclui o pedestal vertical antes do primeiro braço horizontal.
Isso corrige uma ligação diagonal no desenho sem adulterar a direta/inversa.
Os marcadores das juntas continuam nos pontos calculados, não no novo vértice visual.
As tríades TCP e Desejado usam transformações distintas; em 3 GL não se desenha
uma orientação desejada que o planejador não controla.

Comprimentos rígidos, cursos prismáticos, limites rotativos e continuidade são
restrições cinemáticas. Poses rejeitadas mantêm a configuração anterior e registram
erro; não representam uma trajetória executável. A animação é de elos simplificados,
não de um CAD com juntas, carenagens, colisões e atuadores certificados.
Não foram alterados eixos de juntas sem evidência de erro na convenção matemática.

## Relatório e validação a concluir no MATLAB

Para cada arquitetura, incluir diagrama dos eixos, medidas e limites; deduzir as
matrizes acima; desenvolver todos os ramos da inversa; explicar singularidades;
apresentar um caso válido, um fora do alcance e um próximo de singularidade.
Comparar direta(inversa(alvo)) com posição e orientação pedidas. Mostrar q(t),
erros, comprimentos dos elos e ausência de saltos. Para 3/4 GL explicar quais
componentes de orientação não são controladas. Esses resultados devem vir da
execução, não de uma afirmação de que todo manipulador já foi validado.

Nesta revisão, o parser/lint MATLAB foi executado nos arquivos alterados.
A função de construção do referencial recebe teste nativo sem GUI integrado em
`verificar_simulador_robotica`. A suíte completa e a animação 2D/3D precisam ser
executadas em MATLAB R2019b+; este ambiente não possui MATLAB/Octave instalado.

## Ajuste da Stewart pedido no plano v2

O plano v2 (p. 3) pede corrigir os discos e o alinhamento das pernas.
Como o plano não fornece novas cotas de fabricação, foi mantida a escala
didática existente (raios 0,40/0,24 m e meios ângulos de pares 20°/10°).
A correspondência das ancoragens superiores passou da ordem angular simples
para `[6 1 2 3 4 5]`. Isso alterna os desvios azimutais das pernas entre
−30° e +30° na pose neutra, em vez de inclinar todas no mesmo sentido.
Essa mudança altera a geometria cinemática: resultados antigos precisam ser
recalculados; não reutilizar comprimentos antigos como se fossem da nova montagem.

Os discos agora têm faces preenchidas, além do contorno. A base é fixa em
`{0}` e o disco móvel é centrado em `p_plataforma`, com rotação R. Não se usa
o TCP como centro quando há excentricidade. Cada perna liga `B_i` a
`p_plataforma+R*P_i`, com as ancoragens na circunferência dos discos.
`funcoes_stewart('geometria',...)` centraliza essa mesma definição para o
simulador e os testes. A permutação identifica pernas; não é a ordem de
desenho do contorno do disco.

Para o relatório cinemático, as seis restrições escalares podem ser escritas:

```
Phi_i(X,q)=||p+R*P_i-B_i||²-(L0_i+q_i)²=0, i=1,...,6.
```

Há 6 coordenadas de pose e 6 deslocamentos de atuadores, ligados por 6
restrições; em configuração regular, o mecanismo tem 6 graus de liberdade.
A independência local deve ser conferida pelo Jacobiano. As juntas passivas
UPS estão condensadas no fechamento pelo comprimento de cada perna.
O plano também pede Euler–Lagrange com multiplicadores para a etapa dinâmica:
essa formulação não foi implementada nesta entrega restrita à cinemática.

Verificação independente em Python/NumPy, nas 151 poses da reta padrão:
comprimentos corrigidos entre 0,4273 e 0,5499 m, dentro dos cursos de 0,28 a
0,72 m. O maior condicionamento do Jacobiano geométrico passou de 81,77 para
9,81; a maior inclinação das pernas em relação à vertical, de 52,33° para
42,88°. O condicionamento depende das unidades/escalas; a comparação usou
as mesmas convenções antes/depois. Esses valores validam essa trajetória
didática, não todas as poses possíveis. A suíte MATLAB e a renderização
nativa continuam pendentes de execução no MATLAB.

## Stewart: operação básica após as correções

1. Abra a Stewart e mantenha a geometria padrão para o primeiro teste.
2. Use **Espaço de trabalho**, mesmo antes de preencher a trajetória. O campo
   **Euler inicial / corte** define a orientação fixa desse corte. O domínio
   vem das ancoragens e comprimentos máximos, não dos pontos Pi/Pf.
   Antes de cada simulação, o programa recalcula e mostra esse workspace.
3. Escolha **Manual: Euler** para manter o comportamento anterior ou
   **Superfície: normal e tangente** para orientar a ferramenta pelo caminho.
   Na Stewart, z_TCP segue a normal e x_TCP a tangente; isso corresponde a
   uma ferramenta axial Z (nas cadeias abertas, a extensão é axial X).
4. Execute **SIMULAR**. Poses com atuadores fora dos cursos, ancoragens
   móveis abaixo da base ou saltos de orientação são rejeitadas. Singularidades
   continuam sinalizadas; o workspace é aproximado e não certifica colisões.
5. Confira comparação, erro, cursos e condicionamento antes de apresentar.

A animação agora usa a pose recuperada pela cinemática direta. A tríade curta
mostra a pose recuperada e a longa a desejada; X vermelho, Y verde, Z azul.
A validação compara tanto o TCP reconstruído quanto a orientação, além do
resíduo dos comprimentos, para detectar recuperação de outra pose de montagem.
O offset entre o centro móvel e o TCP entra nessa comparação.

O corte de workspace é restrito à montagem superior, na orientação informada.
Sua caixa de amostragem é a interseção dos limites cartesianos das seis esferas
`||p_TCP-(B_i-R*P_i+R*e)||<=Lmax_i`. Depois, cada amostra é testada contra
os cursos mínimo/máximo e o condicionamento. A envoltória continua sendo uma
aproximação por amostragem, não a fronteira exata do espaço 6D.

Foram incluídas verificações nativas em `verificar_stewart` para alinhamento
normal/tangente, derivadas angulares contra um meridiano elipsoidal analítico,
reconstrução direta/inversa com offset e domínio independente da trajetória.
A análise de sintaxe passou nos 58 arquivos. Uma conferência independente em
Python/SciPy verificou 151 poses elipsoidais e 10 mil amostras do domínio;
essa conferência não executa os arquivos MATLAB. A suíte nativa e a aparência
das janelas ainda precisam ser verificadas no MATLAB.

Na raiz do projeto, para a primeira execução:

```matlab
addpath(fullfile('cinematica','codigo'))
verificar_stewart
app_robotica_cinematica
```

## 5. Referências dimensionais de consulta

<details>
<summary>Abrir referências técnicas e dimensões (consulta opcional)</summary>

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

- [Manual UR5e, versão 5.8](fontes/99404_UR5e_User_Manual_en_Global.pdf):
  seção 4.2, Workspace of the Robot, e apêndice D, Technical Specifications
  (página PDF 89). Alcance de 850 mm, curso de ±360° para as juntas e
  velocidade articular máxima de 180°/s, conforme essa versão do manual.
- [Tabela D-H oficial salva em PDF](<fontes/Universal Robots - Parâmetros DH para cálculos de cinemática e dinâmica.pdf>):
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

Trechos e hash dos HTML consultados em historico/evidencias/fontes_dimensionais_20261124.json.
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
Snapshot do conteúdo consultado: `historico/evidencias/ur3e_default_kinematics_20261125.yaml`.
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

</details>
