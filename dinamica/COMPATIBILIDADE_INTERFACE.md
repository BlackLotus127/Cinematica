# Compatibilidade, monitores e tamanho das janelas

## Versões do MATLAB

O alvo de compatibilidade é **MATLAB R2016b ou posterior, com sessão gráfica de desktop**. Isso é um alvo de implementação, não uma certificação de todas as versões/sistemas: não havia MATLAB instalado no ambiente de desenvolvimento. A execução foi verificada no Octave 10.3 com interface Qt. Não é possível prometer funcionamento em qualquer versão histórica do MATLAB.

A interface usa `figure`, `uipanel`, `uicontrol`, `uitable` e `ResizeFcn`; não exige App Designer, `uifigure`, `uigridlayout` ou `SizeChangedFcn`. O projeto usa recursos a partir de R2016b, como expansão implícita de matrizes; versões anteriores não são suportadas como conjunto. O código não foi convertido para garantir compatibilidade com elas.

- Os cinco manipuladores e a Stewart são numéricos e não precisam de toolboxes.
- Os cinco exemplos do livro e as derivações simbólicas precisam de **Symbolic Math Toolbox**. A API simbólica também pode variar entre versões: esses caminhos ainda precisam de execução em MATLAB real.
- Não são suportados MATLAB sem sessão gráfica, MATLAB Mobile ou implantação via MATLAB Compiler por esta revisão. O funcionamento no MATLAB Online não foi verificado.

O cálculo e a otimização matemática não dependem do monitor. Esta revisão altera a apresentação e o comportamento das janelas; preserva as equações e os parâmetros físicos.

## Como a janela se adapta

Polegadas não determinam o espaço disponível: importam resolução lógica e escala de exibição do sistema (por exemplo, 125%, 150% ou 200%). A interface consulta as dimensões em pixels usadas pelo MATLAB, sem assumir densidade física do monitor.

`posicao_janela_dinamica` seleciona o monitor onde está o ponteiro no momento da abertura, aceita coordenadas negativas em instalações com vários monitores e centraliza a janela nele. Se a propriedade de vários monitores não estiver disponível, usa `ScreenSize` como alternativa.

O tamanho inicial é limitado a **1240 x 800 pixels**, reduzido quando necessário para deixar margens totais de 80 pixels na largura e 120 na altura do monitor. Essas margens reservam espaço para bordas, título e barras do sistema; não substituem uma consulta à área útil de cada gerenciador de janelas. Barras de tarefas de tamanho excepcional ou diferenças de escala entre monitores podem exigir ajuste manual.

O conteúdo tem uma área mínima de **1200 x 800** para manter campos e fontes legíveis. Quando a janela é menor, aparecem barras de rolagem horizontal e/ou vertical. A abertura mostra o topo à esquerda. Para chegar aos botões de cálculo/exportação em uma tela baixa, role para baixo; para resultados à direita em uma tela estreita, role horizontalmente. As tabelas mantêm suas próprias barras de rolagem para linhas/colunas.

Em uma janela grande, o conteúdo cresce apenas até **1280 x 850**, ficando centralizado depois disso. Assim, uma tela 4K não transforma as abas e tabelas em painéis enormes. As abas trocam o conteúdo no mesmo painel: não abrem novas janelas. O botão da Stewart reutiliza a janela dela quando já está aberta, preservando os dados dessa janela.

As fontes não são reduzidas ao redimensionar. A renderização e escala final de fontes dependem do MATLAB e do sistema operacional; a revisão não certifica toda combinação de DPI, sistema e versão. Diálogos nativos de salvar arquivo são dimensionados pelo MATLAB/sistema, fora desse mecanismo de rolagem.

## Verificação

Execute:

```matlab
testar_layout_dinamica
 testar_interface_dinamica
 testar_interface_stewart
```

`testar_layout_dinamica` simula posicionamento em 640x480, 800x600, 1024x600, 1024x768, 1366x768, 1920x1080, 2560x1440 e 3840x2160, além de três monitores com origens diferentes. Também redimensiona as duas interfaces, verifica limites do conteúdo, preservação das fontes, acesso aos extremos da rolagem e reutilização da janela Stewart. São simulações em pixels lógicos, não testes físicos em oito monitores nem certificação de DPI.

Os testes da interface verificam que cálculo, seleção de casos, abas, validação, exportação de dados e conferência dos exemplos permanecem funcionando após a mudança. Os registros desta revisão estão em `resultado_layout_dinamica.txt`. Executados em Octave/Qt; confirmação no MATLAB permanece pendente.

## Correcao de simbolos no MATLAB

Na execucao do usuario, os testes numericos de 3/4/6 GL, Stewart e condicoes especiais passaram no MATLAB. A etapa simbolica encontrou uma colisao entre `ar` e uma funcao instalada, ao declarar simbolos com `syms` dentro de `modelo_cap4`. As declaracoes do projeto passaram a usar atribuicoes explicitas, por exemplo `ar = sym('ar','real');`, mantendo nomes, hipoteses reais e equacoes. A correcao e conferida novamente em Octave; a repeticao da bateria simbolica no MATLAB do usuario permanece necessaria.
