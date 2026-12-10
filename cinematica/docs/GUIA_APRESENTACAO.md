# Guia único de apresentação — Cinemática Robótica

Este é o documento para manter aberto durante a apresentação. O README serve
para iniciar o programa. As referências para o relatório estão reunidas ao final
deste guia; a entrega não inclui notas nem resultados de versões anteriores.

## 1. Roteiro para apresentar

1. **Objetivo:** “Este primeiro trabalho calcula a cinemática direta e inversa.
   Não simula dinâmica nem controle.”
2. **Geometria e workspace:** selecione o robô, identifique suas juntas R/P,
   medidas e limites. Comece com **Sem pulso (3 GL)**. Clique em **Espaço de
   trabalho** ou no primeiro **SIMULAR** e explique o domínio antes de definir
   a trajetória.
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

## Do quadro ao programa

Na aula de 12/08, o professor desenhou os referenciais do antropomórfico e escreveu a transformação de cada elo em relação ao anterior. Para demonstrar isso, abra `fk_cadeia_aberta.m`. A primeira seção define as três matrizes locais para cada arquitetura. A segunda multiplica as matrizes e lê a posição na quarta coluna. As três primeiras colunas descrevem os eixos do último referencial vistos da base. Compare com as fotos de 12/08 às 18h52 e 18h55.

Na inversa de 17/08, o professor partiu das mesmas equações de posição e distinguiu as soluções de ombro e cotovelo. No RRR nominal, chame de `r` a projeção horizontal com sinal e de `u = l1-z` a queda vertical. Elevar as duas equações ao quadrado e somar elimina a direção do primeiro elo e dá `cos(q3) = (r²+u²-l2²-l3²)/(2 l2 l3)`. Os dois sinais de `sen(q3)` dão os cotovelos. Para cada um, `q2 = atan2(u,r) − atan2(l3 sen(q3),l2+l3 cos(q3))`. Essa eliminação é uma forma equivalente à resolução trigonométrica por ramos do quadro. No punho, primeiro recue o alvo até o centro do punho e depois decomponha a rotação restante, como nas fotos de 02/09 às 18h58 e 19h30.

| Para explicar a inversa nominal | Equação do mesmo modelo direto a resolver |
|---|---|
| PPP | Cada deslocamento já é uma coordenada cartesiana. |
| Cilíndrico | O azimute vem de `atan2(y,x)`, o curso radial de `hypot(x,y)` e o vertical de `z−altura da base`. |
| Esférico | No plano radial, a inclinação vem da queda vertical e do raio horizontal. A distância à articulação menos o comprimento fixo fornece o curso. |
| SCARA | Resolva o triângulo de dois elos no plano XY pelo cosseno do cotovelo. A altura fornece a terceira junta diretamente. |
| Stewart | No desenho de 23/09, cada perna liga duas ancoragens. Para a pose (p,R), o vetor da perna i é `p+R P_i−B_i`. Seu comprimento é a norma. Na direta, procure a pose que reproduz os seis comprimentos simultaneamente. |

O capítulo 2 fundamenta essas transformações e a solução de posição. Na aula de 12/08 o Jacobiano linear aparece ao derivar essa mesma posição em relação às juntas, como no capítulo 3. Para a demonstração pedida no plano V2, mostre a fronteira do espaço de trabalho antes de escolher o caminho. Depois compare o referencial desejado sobre a superfície com o obtido pela direta na ferramenta.

## Como se localizar quando o professor perguntar

No MATLAB, abra o arquivo indicado na tabela abaixo e use **Ctrl+F** para
`SE O PROFESSOR PERGUNTAR` ou `TEORIA`. Todos os arquivos `.m` possuem
um cabeçalho que explica seu papel; os blocos matemáticos principais também
explicam as equações junto às contas. Nos arquivos de cores, janelas e leitura,
o comentário esclarece que se trata de suporte, não de uma teoria cinemática.

| Pergunta | Arquivo/função a mostrar |
|---|---|
| “Onde está a direta deste robô?” | `fk_cadeia_aberta`, selecione o nome do braço no `switch`. Para a pose com pulso, mostre também `fkTotal`. |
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

### Estrutura da versão atual

A entrada principal é `app_robotica_cinematica.m`, na raiz. Em `codigo/` há
29 módulos de aplicação/apoio e um arquivo de verificação. As seções desse arquivo
conferem casos de direta/inversa, limites, continuidade e orientação.
O modo opcional `'interface'` exercita as janelas.
Não é necessário abrir todos esses arquivos durante a apresentação.
`docs/` contém somente este guia, incluindo as referências de consulta.

### Onde encontrar cada assunto

| Assunto | Arquivos MATLAB (nomes sem a extensão .m) |
|---|---|
| Abertura e interface (6) | `app_robotica_cinematica` na raiz inicia o programa. `app_simulador_robotica`, `app_cadeias_abertas_com_pulso` e `app_stewart` controlam as telas. `JanelasRobotica` e `PaineisRobotica` reúnem os controles gráficos em seções. |
| Modelos e solução da cinemática (7) | `fk_cadeia_aberta`, `modelo_simbolico_cadeia_aberta`, `planejar_cadeia_aberta_plano`, `planejar_antropomorfico_plano`, `planejar_manipuladores_6gl`, `planejar_rrr_robusto`, `funcoes_stewart`. |
| Trajetória e orientação da ferramenta (7) | `catalogo_trajetorias`, `caminho_plano`, `caminho_superficie`, `referencial_ferramenta`, `interpolar_orientacao`, `propor_trajetoria`, `retemporizar_trajetoria`. |
| Espaço de trabalho e alcance (4) | `GeometriaWorkspace` reúne amostragem, malha, cortes e recorte do plano. `visualizar_workspace` exibe o resultado. `envoltoria_esferica_rrr` e `diagnosticar_alcance_rrr` tratam da geometria do antropomórfico. |
| Parâmetros, comparação e conferência (7) | `referencia_dimensional_rrr`, `referencias_bancada`, `enquadrar_comparacao`, `validar_entradas_cinematicas`, `resumo_validacao`, `diagnosticar_compatibilidade`, `verificar_simulador_robotica`. |

## Visualização dos referenciais e tamanho da tela

A cena das cadeias abertas inicia com **somente o referencial TCP**. A legenda
fixa mostra **X vermelho, Y verde e Z azul**, com setas; essas cores também
ficam na legenda da animação, abaixo da cena, para exportação.

- No seletor **Referencial**, escolha a base ou um elo para inspecionar
  sua origem e orientação individualmente. Isso não altera a cinemática.
- **Comparar TCP e desejado** mostra o real contínuo e o desejado tracejado.
  Nos modelos sem orientação desejada independente, só o TCP real aparece.
- **Todos os referenciais do robô** é uma inspeção opcional: oculta os
  textos das tríades para evitar rótulos sobrepostos.
- **Marcar juntas R/P** e **Plano / superfície** ficam desligados inicialmente.
  Ligue-os quando precisar explicar esses elementos. R usa círculo no pivô e P
  quadrado no carro móvel. A origem de um referencial de elo não precisa coincidir
  com a junta que o movimenta; por isso os marcadores e as tríades são controles separados.
- Na projeção 2D, os três eixos locais são projetados no plano XW–ZW;
  um eixo perpendicular à vista pode aparecer como um ponto.

A janela usa a área disponível do monitor. Quando a tela for menor que a área
útil dos controles, aparece rolagem horizontal/vertical em vez de comprimir ou
cortar as opções. **Foco nos gráficos** libera a área lateral; legenda e mensagem
de estado ocupam faixas distintas. A disposição visual deve ser conferida no
MATLAB, incluindo escala/DPI. Para os testes de layout com janelas ocultas:

```matlab
addpath(fullfile('cinematica','codigo'))
verificar_simulador_robotica('interface')
```

## 2. Respostas rápidas e onde mostrar no código

| Pergunta do professor | Resposta e ponto de consulta |
|---|---|
| Como faz a direta? | Composição de rotações/translações homogêneas, Cap. 2. Ver `matrizesModelo` e `direta`. |
| Como faz a inversa dos simples? | Geometria cartesiana/polar/esférica e lei dos cossenos; refinamento numérico quando necessário. Ver `ikModelo` e `resolverModelo`. |
| E o antropomórfico? | Ramos geométricos como sementes, direta completa e refinamento por Jacobiano amortecido. Ver `sementesAnaliticas` e `ikNumerica`. |
| Qual é a relação com D-H? | A FK usa transformações explícitas das seções 2.5/2.9. A aba Equações também apresenta tabelas D-H nominais equivalentes, conforme 2.12, com mudanças fixas de frame. A tabela industrial UR5e continua sendo só referência dimensional. |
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
| Direta da Stewart | [funcoes_stewart.m](../codigo/funcoes_stewart.m), seção “Direta pelas seis restrições de comprimento” |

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
Resultados para o relatório devem ser produzidos pela execução da versão atual.

## Convenção comum

Vetores coluna; transformações homogêneas T_AB levam coordenadas de B para A.
T_WT=T_W0*T_03*T_3pulso*T_pulsoT. A ferramenta com pulso possui deslocamento
local d=[l_p+l_e;0;0]+e_TCP. Logo p_T=p_3+R_T*d e o centro desejado é
p_3d=p_Td-R_Td*d. O alvo não deve ser usado diretamente como centro do pulso.
R_y positivo inclina o eixo x para z negativo. Esse sinal é parte da convenção,
não um defeito a corrigir apenas porque o braço aparenta subir ao contrário.
As excentricidades e1/e2/e3 pertencem aos referenciais locais dos respectivos elos.

## Fundamentação conferida nos capítulos enviados

- **Cap. 1, seção 1.8:** graus de liberdade. Controlar posição e orientação
  arbitrárias requer capacidades distintas; um pulso axial não oferece três rotações.
- **Cap. 2, seções 2.4–2.5:** vetores coluna, bases ortonormais e produtos de
  transformações homogêneas. A ordem dos produtos importa.
- **Cap. 2, seção 2.9:** posição em coordenadas cartesianas, cilíndricas e
  esféricas; a cinemática geométrica de cada arquitetura parte dessas relações.
- **Cap. 2, seções 2.10–2.11:** orientação por rotações sucessivas e combinação
  de posição/orientação. O pulso é resolvido pela rotação relativa `R03ᵀ Rd`.
- **Cap. 2, seção 2.12:** representação D-H. As tabelas abaixo são equivalentes
  aos modelos nominais do código, não tabelas de um robô industrial.
- **Cap. 3, seção 3.10:** o Jacobiano é obtido derivando a cinemática em relação
  às variáveis articulares. Os planejadores agora avaliam essa derivada na forma
  geométrica exata: para junta R, `Jv=a×(p−o), Jw=a`; para P, `Jv=a, Jw=0`.
  `a` é o eixo unitário da junta em {0}, `o` um ponto desse eixo e `p` o TCP.
- **Cap. 5, seção 5.2 e planejamento por polinômios/segmentos:** caminho é a
  geometria; trajetória acrescenta tempo. Os perfis atuam no avanço `s`; aplicar
  a regra da cadeia produz velocidade e aceleração ao longo da curva.

O Jacobiano geométrico relaciona `dq` a **[v;ω]**. Não confundir ω com as
três derivadas de Euler: para estas é necessária a matriz de conversão da
parametrização. DLS é uma escolha numérica de regularização da inversa;
não deve ser apresentado como garantia de convergência ou alcance.
Diferenças finitas continuam úteis como referência de teste e para derivadas
no tempo de grandezas amostradas; não são a fórmula do Jacobiano principal.

### D-H nominal e equivalência com a implementação

A convenção é **D-H clássica**:
`A_i=Rz(theta_i) Tz(d_i) Tx(a_i) Rx(alpha_i)`.
A pose nos referenciais do programa é `T=B_DH A1 A2 A3 C_DH`.
`B_DH`/`C_DH` são rotações fixas de mudança de base/terminal, não juntas.
O eixo z de um frame D-H não precisa coincidir com o z do frame visual do elo.

Nas tabelas: `h` é altura, `a,b` são os comprimentos do braço, e cada linha é
`(theta,d,a_DH,alpha)`. Os valores estão em radianos e metros.

| Manipulador | Linha 1 | Linha 2 | Linha 3 | B_DH e C_DH |
|---|---|---|---|---|
| PPP | (0,q1,0,−π/2) | (π/2,q2,0,−π/2) | (0,q3,0,0) | B=Ry(π/2); C=[Ry(π/2)Rx(−π/2)Rz(π/2)Rx(−π/2)]⁻¹ |
| Cilíndrico | (q1,h,0,0) | (π/2,q2,0,π/2) | (0,q3,0,0) | B=I; C=[Rz(π/2)Rx(π/2)]⁻¹ |
| Esférico | (q1,h,0,−π/2) | (q2+π/2,0,0,π/2) | (0,a+q3,0,0) | B=I; C=Ry(−π/2) |
| SCARA | (q1,h,a,0) | (q2,0,b,0) | (0,q3,0,0) | B=C=I |
| RRR | (q1,h,0,−π/2) | (q2,0,a,0) | (q3,0,b,π/2) | B=C=I |

Estas tabelas não incluem `e1/e2/e3`, deslocamento do TCP ou pulso. Para
configurações com offsets, a FK completa continua usando as transformações
locais explícitas, e o Jacobiano exato usa os eixos e origens dessa mesma FK.
Para consultar a equivalência nominal numericamente, sem toolbox simbólica:
`m=modelo_simbolico_cadeia_aberta(tipo,q,l); m.TnominalDH`.

### Sinais do Jacobiano e interpretação do RRR

Defina `rho=a cos(q2)+b cos(q2+q3)` e `v=a sin(q2)+b sin(q2+q3)`.
A posição nominal do RRR é `[cos(q1)rho; sin(q1)rho; h−v]`.
Derivando cada componente em relação a `[q1,q2,q3]`:

```
J_L = [−sin(q1)rho, −cos(q1)v, −b cos(q1)sin(q2+q3);
        cos(q1)rho, −sin(q1)v, −b sin(q1)sin(q2+q3);
        0,          −rho,      −b cos(q2+q3)]
det(J_L) = +a*b*sin(q3)*rho
```

As duas primeiras linhas podem ser projetadas nas direções radial e tangente
por uma rotação de determinante +1. A expansão do determinante restante usa
`sin(q2+q3)cos(q2)−sin(q2)cos(q2+q3)=sin(q3)`, produzindo o sinal positivo.
Para a mesma ordem de juntas e a convenção Ry implementada, os determinantes são:
PPP `1`; cilíndrico `q3`; esférico `−(a+q3)^2 cos(q2)`;
SCARA `a*b*sin(q2)`; RRR `+a*b*sin(q3)*rho`.
O sinal depende da convenção, mas deve estar correto na convenção declarada.

No RRR, q2=0 deixa o braço nominal horizontal; q2 positivo gira pelo eixo Y
positivo e reduz z. O mesmo sinal vale para q3. Não trocar o sinal na animação
sem trocar também FK, IK e Jacobiano.

No PPP/SCARA com pulso Z, a **montagem axial X implementada** mantém o eixo
longitudinal da ferramenta horizontal. Isso não significa que todo SCARA físico
precise usar ferramenta horizontal: uma montagem fixa diferente pode apontá-la
verticalmente. O limite da arquitetura é não controlar inclinação arbitrária
com apenas um eixo de pulso. O programa rejeita orientações incompatíveis;
não as substitui silenciosamente por uma aproximação.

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

## Geometria e restrições da Stewart

O modelo didático utiliza raios de 0,40/0,24 m e meios ângulos de pares
20°/10°. As ancoragens superiores são associadas na ordem `[6 1 2 3 4 5]`
da lista angular, formando pernas com desvios azimutais alternados de
−30° e +30° na pose neutra. As medidas são hipóteses de bancada, não
cotas de fabricação fornecidas pelo professor.

Cada disco é um único objeto gráfico, com face preenchida e borda integradas. A base é fixa em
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

## Stewart: operação básica após as correções

1. Abra a Stewart e mantenha a geometria padrão para o primeiro teste.
2. Use **Espaço de trabalho**, mesmo antes de preencher a trajetória. O campo
   **Euler inicial / corte** define a orientação fixa desse corte. O domínio
   vem das ancoragens e comprimentos máximos, não dos pontos Pi/Pf.
   O primeiro **SIMULAR** também calcula/exibe esse workspace e encerra a
   etapa 1. Só depois de examiná-lo, defina o percurso e clique em **SIMULAR**
   novamente para executar a trajetória.
3. Escolha **Manual: Euler** para manter o comportamento anterior ou
   **Superfície: normal e tangente** para orientar a ferramenta pelo caminho.
   Na Stewart, z_TCP segue a normal e x_TCP a tangente; isso corresponde a
   uma ferramenta axial Z (nas cadeias abertas, a extensão é axial X).
4. Execute **SIMULAR**. Poses com atuadores fora dos cursos, ancoragens
   móveis abaixo da base ou saltos de orientação são rejeitadas. Singularidades
   continuam sinalizadas; o workspace é aproximado e não certifica colisões.
5. Confira comparação, erro, cursos e condicionamento antes de apresentar.

Ao redesenhar, todos os artistas do eixo são removidos, inclusive os ocultos,
para não deixar discos de simulações anteriores. O corpo visual de cada atuador
tem comprimento fixo de 55% de `(L0+qmin)`; a haste completa o comprimento
até a ancoragem superior. Essa proporção é didática, não uma dimensão de fabricante.
Disco, ancoragens e pernas usam a mesma pose em cada quadro.
`verificar_simulador_robotica('interface')` acrescenta um teste gráfico oculto de simulações repetidas.

A animação usa a pose recuperada pela cinemática direta. A tríade curta
mostra a pose recuperada e a longa a desejada; X vermelho, Y verde, Z azul.
A validação compara tanto o TCP reconstruído quanto a orientação, além do
resíduo dos comprimentos, para detectar recuperação de outra pose de montagem.
O offset entre o centro móvel e o TCP entra nessa comparação.

O corte de workspace é restrito à montagem superior, na orientação informada.
Sua caixa de amostragem é a interseção dos limites cartesianos das seis esferas
`||p_TCP-(B_i-R*P_i+R*e)||<=Lmax_i`. Depois, cada amostra é testada contra
os cursos mínimo/máximo e o condicionamento. A envoltória continua sendo uma
aproximação por amostragem, não a fronteira exata do espaço 6D.

Foram incluídas verificações nativas na seção Stewart para alinhamento
normal/tangente, derivadas angulares contra um meridiano elipsoidal analítico,
reconstrução direta/inversa com offset e domínio independente da trajetória.
A análise de sintaxe passou nos arquivos MATLAB. Uma conferência independente em
Python/SciPy verificou 151 poses elipsoidais e 10 mil amostras do domínio;
essa conferência não executa os arquivos MATLAB. A suíte nativa e a aparência
das janelas ainda precisam ser verificadas no MATLAB.

Na raiz do projeto, para a primeira execução:

```matlab
addpath(fullfile('cinematica','codigo'))
verificar_simulador_robotica
app_robotica_cinematica
```

## Conferência da fundamentação e limites de validação

A auditoria independente em SymPy/NumPy/SciPy conferiu os sinais dos
determinantes, 540 configurações nominais D-H e 600 Jacobianos das cadeias com
pulso, incluindo offsets no RRR. O maior erro da equivalência D-H foi inferior
a 6×10⁻¹⁶; a diferença do Jacobiano contra a perturbação da FK foi inferior
a 4×10⁻¹⁰. Isso valida as formulações de referência, não executa o MATLAB.
Os testes nativos de D-H e Jacobiano foram integrados na seção Pulso do verificador.

O fluxo atende à sequência do plano v2: **geometria/cursos → cálculo e exibição
do workspace → definição e execução da trajetória**. Nas cadeias abertas e na
Stewart, o primeiro **SIMULAR** realiza apenas a etapa do workspace e retorna,
sem ler/planejar a trajetória. O botão **Espaço de trabalho** permite antecipar
essa etapa. Depois de observar o espaço disponível, defina o percurso e clique
em **SIMULAR** para a etapa seguinte.

A configuração geométrica só é registrada depois de a janela ser exibida com
sucesso. Se o cálculo ou a exibição falhar, a trajetória não é liberada e o
workspace será tentado novamente. Alterar geometria, limites, montagem da base
ou parâmetros do corte exige nova exibição; mudar apenas pontos/tempo da
trajetória não repete o cálculo. A janela anterior é substituída, sem acumular
workspaces. O leitor de geometria não depende dos pontos da trajetória.

O workspace 3D das cadeias com pulso fixa a postura do pulso; na Stewart fixa
uma orientação da plataforma e considera a montagem superior. São cortes
identificados, não a representação completa do espaço de poses 4D/6D.

Esta entrega continua sendo de cinemática. Não contém integração dinâmica,
Simulink, CAD nem dedução de torques. Os capítulos 1/2/3/5 fundamentam as partes
usadas; o Cap. 4 e as exigências dinâmicas do plano pertencem à etapa posterior.
A validação nativa de todos os solvers, gráficos e janelas continua necessária.

## 5. Referências reservadas para o relatório

As referências ficam registradas aqui para não depender da memória do chat.
Na redação final, conferir autor, título completo, edição e ano dos capítulos
fornecidos; esses dados bibliográficos ainda não foram confirmados.

| Material | Uso no trabalho |
|---|---|
| Cap. 1 — Fundamentos (PDF enviado) | Conceitos e definições de robótica. |
| Cap. 2 — Análise de Posição (PDF enviado) | Referenciais, rotações, transformações homogêneas e cinemática direta/inversa. |
| Cap. 3 — Movimentos e Velocidades Diferenciais (PDF enviado) | Jacobianos, velocidades e orientação diferencial. |
| Cap. 5 — Planejamento de Trajetórias (PDF enviado) | Caminho geométrico e perfis temporais. |
| Plano de atualização de robótica v2 (PDF enviado), pp. 1 e 3 | Recorte dos manipuladores simples, referencial da ferramenta, Stewart e espaço de trabalho. |
| Cap. 4 — Análise Dinâmica e Forças (PDF enviado) | Reservado para a etapa posterior de dinâmica; não fundamenta forças/torques nesta entrega cinemática. |

### Fontes dimensionais

- [Universal Robots — descrição UR5e, revisão fixa](https://github.com/UniversalRobots/Universal_Robots_ROS2_Description/blob/0eb1a861f7772fceb38510d90fa2f98ec668070c/config/ur5e/default_kinematics.yaml):
  escala do RRR `[0.1625 0.425 0.3922]` m; não significa que o modelo
  Z-Y-Y com pulso XYX reproduza o UR5e industrial.
- [Universal Robots — descrição UR3e](https://github.com/UniversalRobots/Universal_Robots_ROS2_Description/blob/master/config/ur3e/default_kinematics.yaml):
  escala compacta `[0.15185 0.24355 0.2132]` m. A revisão consultada está
  preservada no [registro da fonte](https://github.com/BlackLotus127/Dinamica_Cinematica/blob/d0e11ca23b044490d4dc08578c482756041305a6/cinematica/docs/historico/evidencias/ur3e_default_kinematics_20261125.yaml).
- [igus — Gantry Robots](https://www.igus.com/automation/gantry-robots):
  referência de cursos XYZ de até 800 × 800 × 500 mm. A origem de coordenadas,
  ferramenta e limites do demonstrador continuam sendo escolhas didáticas.
- [Yamaha — YK-XE, especificações](https://global.yamaha-motor.com/business/robot/lineup/ykxg/yk-xe/spec/):
  referência de comprimentos 235/275 mm do YK510XE-10 para o SCARA.
  Os demais parâmetros não devem ser atribuídos ao fabricante sem conferência.
- [Manual UR5e, versão 5.8](https://github.com/BlackLotus127/Dinamica_Cinematica/blob/d0e11ca23b044490d4dc08578c482756041305a6/cinematica/docs/fontes/99404_UR5e_User_Manual_en_Global.pdf) e
  [tabela D-H oficial fornecida em PDF](https://github.com/BlackLotus127/Dinamica_Cinematica/blob/d0e11ca23b044490d4dc08578c482756041305a6/cinematica/docs/fontes/Universal%20Robots%20-%20Par%C3%A2metros%20DH%20para%20c%C3%A1lculos%20de%20cinem%C3%A1tica%20e%20din%C3%A2mica.pdf): materiais de consulta
  preservados por links fixos, sem cópias adicionais na pasta de entrega.

Os modelos cilíndrico, esférico e Stewart usam hipóteses didáticas identificadas;
não há uma especificação industrial validada para apresentá-los como réplicas.
As fontes dimensionais não certificam massas, limites, velocidades ou dinâmica.
