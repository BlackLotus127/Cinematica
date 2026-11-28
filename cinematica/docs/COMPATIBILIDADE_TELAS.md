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
