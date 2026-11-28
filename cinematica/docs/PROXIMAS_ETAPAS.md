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
