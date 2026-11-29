# Mesmo robô: cinemática → dinâmica

## Como abrir e usar

Na raiz deste repositório, execute:

```matlab
app_robotica_integrada
```

A central cinemática permanece familiar. Nos manipuladores, aba **Atalhos →
Enviar resultado para dinâmica**. Na Stewart, botão **Enviar resultado para
dinâmica** no painel de ações. Simule primeiro. A animação é interrompida
para abrir a consulta dinâmica de um snapshot do resultado efetivo.
Editar os campos da cinemática depois de SIMULAR não muda esse snapshot:
para outra geometria/tarefa, recalcule e envie novamente.

A nova tela mostra massas, CM e tensores de cada corpo. Complete os dados
faltantes (NaN), escolha uma amostra e calcule; depois, se desejado, calcule
a trajetória inteira. Há consulta M/C/termos e exportação MAT incluindo
robô, propriedades físicas, trajetória de origem e resultados dinâmicos.
As telas independentes antigas continuam disponíveis: `app_dinamica` para
os modelos dinâmicos canônicos e `app_simulador_robotica` para cinemática.
A tela canônica da dinâmica não é usada para reinterpretar o snapshot.

## O que é transferido sem reinterpretar

- Família e GL efetivos, sequência do pulso, ordem/sentido de cada eixo.
- Comprimentos, offsets locais e1/e2/e3/eTCP, extensão l_p+l_e e frame TCP.
- Base em W e orientação, transformações por elo e geometria efetiva.
- Tempo realmente calculado (incluindo eventual retemporização), q, dq, ddq
  e validação da tarefa. Estados internos em radianos/metros, não graus
  exibidos. Não se refaz a IK com uma nova semente na transferência.
- Massas informadas nos três elos seriais. CM exibidos são convertidos para
  coordenadas locais e só importados se constantes no frame do corpo ao
  longo da trajetória. Massa móvel da Stewart e seu CM concentrado no centro.
- Snapshot completo preserva também trajetória/superfície, referências e
  informações cinemáticas que não entram diretamente na equação dinâmica.

Os modelos canônicos antigos têm convenções diferentes: SCARA dinâmico
original tem q3 positivo para baixo; RRR original usa outra construção DH;
o esférico original mede a elevação de modo diferente. A ponte NÃO copia
apenas comprimentos para `criar_manipulador`. Ela compõe os mesmos movimentos
e transformações fixas do modelo cinemático. q permanece com seu sinal original.
O núcleo DH ganhou transformações fixas posteriores opcionais. Na ausência
desse campo, seu caminho de cálculo anterior permanece igual.

Antes de cada estado dinâmico serial: comparar posição e orientação TCP e,
quando disponíveis, os três frames do braço com a saída cinemática. Divergência
maior que 1e-8 bloqueia o cálculo. No Stewart: mesmas fixações, cursos e
comprimentos físicos L0+Q, além da rotação da plataforma, são conferidos.
Isso é consistência geométrica, não certificação industrial nem de colisão.

## Propriedades físicas que a cinemática não determina

Comprimento não determina massa, CM, tensor de inércia ou atrito. Os dados
faltantes não são copiados dos padrões de outro robô. Tensor deve estar no
CM e orientado nos eixos locais indicados na tabela; gravidade e carga em W.
Massas de pulso não existentes na cinemática ficam em NaN. Nos pulsos, os
frames adicionais estão no centro esférico com a orientação acumulada das
juntas. Ferramenta/carga rígida pode ser agregada ao último corpo: incluir
massa, CM e tensor equivalentes uma única vez, não também como peso externo.

Alguns CM cinemáticos são pontos médios ilustrativos, variáveis no frame
local de um segmento prismático. Não descrevem um corpo rígido e não são
importados como tal. Defina a distribuição de massa do elemento móvel real.
Alterar massas/CM/tensores na nova tela cria uma hipótese física explícita
para a mesma geometria; o resultado MAT registra essa hipótese. Não altera
silenciosamente o resultado cinemático de origem.

A opção **Hipótese didática explícita** exige confirmação: usa corpos
esféricos de raio 2 cm nas origens locais, preserva massas conhecidas e
atribui 0,1 kg somente aos corpos sem massa informada. É demonstração,
não identificação de fabricante. Para análise física, preencher dados reais.

Gravidade inicial [0 0 -9.81] m/s², amortecimento/cargas/Qdis inicialmente
zero são hipóteses visíveis e editáveis. Amortecimento é diagonal nesta tela;
Qdis é esforço adicional aplicado, fora de Rayleigh. Carga externa é força
e binário aplicados ao TCP em W. Mudar um valor depois do cálculo não altera
o resultado anterior: recalcular e exportar o snapshot usado.

Equação serial preservada:

`tau = M*ddq + H1 + H2 + D + G - Qext - Qdis`.

## Stewart: coordenadas e hipóteses

A cinemática fornece twist/aceleração do TCP; a dinâmica reduzida usa
q=[posição da plataforma; roll; pitch; yaw]. Não confundir comprimentos das
pernas com essas coordenadas, nem omega com derivadas de Euler.

Para r=R*e, a ponte usa:

- v_plataforma = v_TCP - omega × r;
- a_plataforma = a_TCP - alpha × r - omega × (omega × r);
- taxas_Euler = E\omega;
- aceleracoes_Euler = E\(alpha - Edot*taxas_Euler).

Gravidade/forças/momentos em W são transformados para a base 0. Fixações
superiores são locais à plataforma, e inferiores são as mesmas B da
cinemática. O motor calcula forças nas pernas e mantém a conferência por
Newton–Euler. Na aba **Pernas e atuadores**, habilite dois corpos por perna
e a inércia refletida da transmissão. [Hipóteses e uso](STEWART_PERNAS_INERCIA.md).
O CM/tensor de Dados físicos refere-se à plataforma; cilindros/hastes têm
suas próprias tabelas. O padrão e MATs antigos usam pernas ideais sem massa.
Gimbal lock de Euler, Jacobiano mecânico singular ou singularidade da
montagem universal bloqueiam o cálculo. Não há certificação de colisões
ou de limites angulares passivos.

## Segurança de consistência e funcionamento

Resultados cinemáticos reprovados e estados não finitos são rejeitados.
Trechos 3 GL marcados como singulares com derivadas diferenciais amortecidas
são bloqueados: estas estimativas não certificam as derivadas da trajetória
articular. É necessário validar/replanejar os estados antes de inferir esforços.
Alertas de condicionamento permanecem no snapshot: uma curva geométrica
válida pode exigir grandes esforços. Cálculo de esforços não garante que
um motor real tenha capacidade; limites físicos ainda devem ser fornecidos.
Falha de cálculo invalida o resultado atual na nova tela. Fechar a janela
cancela a avaliação da trajetória, sem publicar um resultado parcial.

Não usar `addpath(genpath(...))`: há entradas antigas `app_stewart` nas duas
famílias. A abertura integrada configura precedência e muda para a raiz.
A interface dinâmica Stewart ganhou nome único `app_stewart_dinamica`;
a entrada antiga permanece como wrapper na pasta dinâmica. Isso preserva
os dois modos independentes e evita abrir o Stewart errado pela dinâmica.

## Testes e estado de validação

```matlab
% Na raiz, apps fechados:
verificar_integracao(false)  % ponte: 10 modos seriais + Stewart + sequências
verificar_integracao(true)   % também suítes numéricas antigas das duas famílias

% Opcional, uma figura mínima oculta:
testar_interface_integracao
```

A suíte nova verifica geometria/frames, massas/inércias válidas, energia,
termos dinâmicos, identidade de potência e Newton–Euler, além de adulteração
geométrica, falta de dados e rejeição de tarefas inválidas. Stewart verifica
conversão de twist com ferramenta excêntrica e base rotacionada.

Nesta implementação, parser dos 134 arquivos MATLAB
passou e lint dos arquivos alterados/novos passou. A auditoria independente
cinemática anterior também foi repetida. Referência Python/SciPy da ponte:
840 configurações, maior diferença de frames/TCP 4,44e-16; o ErroRRR.mat da
usuária coincidiu até 8,88e-16. Conversão de twist: erro de velocidade abaixo
de 8e-12, aceleração por diferença finita abaixo de 4e-6.

Esses testes independentes NÃO executam o MATLAB/Octave, os novos callbacks
ou a suíte nativa. O ambiente não tem runtime MATLAB/Octave disponível.
Execução das suítes e inspeção da nova tela no MATLAB são pendências reais.
As aprovações nativas anteriores pertencem aos programas antes da integração.
Não foi retomado o simbólico totalmente paramétrico RRR 6 GL adiado.


## Evidência nativa recebida e limpeza do teste gráfico

A usuária executou `verificar_integracao(true)` no MATLAB R2026b Update 2:
ponte aprovada nos 10 modos seriais e Stewart; suíte cinemática completa e
10/10 baterias numéricas da dinâmica aprovadas. Isso não incluiu simbólico
nem interfaces. `testar_interface_integracao` aprovou controles, cálculo PPP
e invalidação por NaN, mas o destructor de limpeza tentou resolver
fechar_janela_segura após outro onCleanup restaurar o path.

Correção: uma única rotina de limpeza fecha a figura antes de restaurar o
path; chamada explícita, repetição idempotente e asserção de figura apagada
+ caminho restaurado antes da mensagem de aprovação. Sem mudanças nos
cálculos. Reexecução nativa deste ajuste ainda necessária.

## Revisão de consistência e resultados antigos — 28/11/2026

Após a usuária confirmar também o teste gráfico sem avisos, nova revisão
identificou duas proteções incompletas:

1. Stewart conferia comprimentos e rotação da plataforma, mas não posição
   completa/TCP/base W. Agora compara centros da plataforma e TCP, ambas as
   rotações e, quando disponível, a base W. Alterar e após congelar o snapshot
   não pode mais modificar a conversão de twist sem ser detectado. Validação
   de dimensões, família, índice real e tamanho/valores de Qdis reforçada.
2. Editar dados físicos na nova tela não invalidava imediatamente um cálculo
   anterior. Edição efetiva agora limpa o resultado e gráfico e impede consulta
   ou exportação até recalcular. Campos ficam bloqueados durante o cálculo,
   sendo liberados pelo mesmo cleanup que já protege o fechamento.

Testes novos: adulterar ferramenta, posição da plataforma ou origem mundial;
Qdis não finito; editar massa depois de um cálculo bem-sucedido. As equações
M/C/G, sinais de forças, estados e trajetórias não foram alterados.

Parser dos 134 M, lint dos arquivos da ponte e referência independente de
840 configurações repetidos. Não houve execução nativa destas últimas
asserções/callbacks neste ambiente. Repetir verificar_integracao(true) e
testar_interface_integracao no MATLAB para validar a revisão atual.

## Correção da orientação por amostra no app Stewart — 28/11/2026

Relato real: primeira amostra válida, mas trajetória completa rejeitada com
“Geometria Stewart diverge da cinemática”. Causa no app cinemático: dentro do
laço k, `rotZYX(Xtcp(4),Xtcp(5),Xtcp(6))` usava indexação linear, mantendo a
rotação da primeira coluna em todas as amostras. Com ferramenta excêntrica,
a posição recuada da plataforma também podia ser incorreta; os pontos de
fixação exportados eram afetados mesmo sem offset. A IK recebia os ângulos
atuais, deixando campos do mesmo resultado inconsistentes entre si.

Agora `pose_plataforma_stewart(Xtcp(:,k),d.e)` retorna pose e transformações
coerentes da amostra atual e fornece a rotação usada nas fixações. A mesma
rotina de produção é exercitada no teste de histórico de 31 poses e na
fixture da ponte com orientação/offset variáveis. Antes, a fixture montava
as matrizes diretamente e não exercitava esse trecho interno do app.
O contrato de fonte protege o uso da coluna atual no aplicativo.

Mantida a tolerância de 1e-8. O diagnóstico da ponte passa a informar tempo
e diferenças posicional/rotacional. Parser/lint e referências independentes
passaram; repetir suíte e o caso real no MATLAB. É necessário SIMULAR de
novo e enviar um resultado novo: um snapshot/exportação anterior continua
inconsistente e não deve ser reaproveitado como se tivesse sido corrigido.

## Gráficos em abas próprias — 28/11/2026

A nova tela dinâmica fica organizada em Dados físicos, Esforços por amostra
e Esforços da trajetória. Os campos físicos não compartilham mais altura
com o gráfico. Os eixos ocupam a área da própria aba, redimensionada pelo
grid; dados continuam roláveis em telas menores e o rodapé mantém status,
exportação e consulta de matrizes acessíveis.

Calcular esta amostra seleciona a aba de amostra e mostra esforços por
junta/perna em barras, com índice, tempo e unidades. Calcular trajetória
inteira seleciona a aba de curvas temporais, com legenda por junta/perna.
Uma consulta por amostra não apaga o gráfico da trajetória e vice-versa.
Editar propriedades físicas invalida os dois resultados. Recalcular um modo
substitui somente o resultado desse modo; falha não publica resultado parcial.

Exportação e consulta M/C/termos usam o resultado da aba de esforços
selecionada. Na aba Dados físicos usam o último modo calculado. Nenhuma
alteração do backend numérico, da hipótese física ou da trajetória de origem.

O teste testar_interface_integracao agora verifica seleção automática,
eixos separados, preservação ao alternar resultados e invalidação das duas
abas após editar os dados. Parser/lint dos arquivos alterados aprovados;
execução dos novos passos de interface no MATLAB ainda pendente.

## Consulta de matrizes legível — 28/11/2026

A janela de texto corrido foi substituída por uma consulta somente leitura
com abas M, C, parcelas dos esforços, estado q/dq/ddq e texto copiável.
Tabelas possuem rótulos de linhas/colunas e unidades das coordenadas/esforços.
Seletor de amostras calculadas, tempo e botões anterior/próxima atualizam
as tabelas sem executar novamente a dinâmica. O texto copiável preserva
17 dígitos e sintaxe matricial MATLAB, sem exigir leitura de vetores longos
para entender os resultados. Tamanho inicial limitado ao monitor.

Na Stewart, M/C são explicitamente identificadas nas coordenadas da
plataforma em {0}, incluindo esforços generalizados de Euler. As parcelas
são identificadas separadamente como forças nas pernas em N. O total
calculado aparece ao lado das sete parcelas e seu resíduo é informado.
Não se chamam as linhas angulares de M de forças das pernas nem de momentos
cartesianos diretos.

Teste gráfico ampliado: tabelas iguais aos dados originais, mudança de
amostra atualiza termos/estado e matrizes não editáveis. Parser/lint dos
arquivos alterados aprovados. Nenhuma mudança de equações ou exportação MAT;
execução desta nova consulta no MATLAB ainda pendente.

## Complementação conforme anotações do professor

A revisão atual está em `CONFERENCIA_INTEGRACAO_PROFESSOR.md`. Ela liga à
ponte cargas em corpos/pontos, B acoplada serial, molas nas pernas Stewart,
comparação das três etapas do professor, energias e conferências, recarga
de propriedades MAT para a mesma geometria e acesso aos exemplos do livro.
As afirmações anteriores de que a ponte só oferece carga TCP/atrito diagonal
ou fixa molas em zero descrevem a implementação anterior.
Os motores físicos existentes foram reutilizados; controle e simbólico
RRR 6 GL paramétrico continuam adiados. Nova execução MATLAB pendente.
