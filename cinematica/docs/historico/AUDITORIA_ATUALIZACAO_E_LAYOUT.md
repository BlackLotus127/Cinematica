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
