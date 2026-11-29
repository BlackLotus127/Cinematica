# RRR 6 GL XYX: simbólico paramétrico

Implementação em `dinamica/rrr6_simbolico_parametrico.m`, sem fixar valores
numéricos de comprimentos, massas, CM, tensores ou cargas. Requer Symbolic Math Toolbox.
O modelo assume corpos rígidos e base fixa; não representa flexibilidade nem controle.

## Abertura

Na abertura integrada (`app_robotica_integrada`), escolha Antropomórfico RRR
com pulso X-Y-X, simule e envie para dinâmica. Em **Dados físicos**, o botão
**Equações RRR 6 GL com parâmetros livres** abre uma janela independente.
Não é preciso preencher os tensores numéricos para consultar as equações.
A lista de cargas nos corpos determina apenas quais elos recebem cargas; seus
pontos, forças e momentos permanecem simbólicos. Ao mudar essa topologia,
abra novamente a consulta. A janela conserva o snapshot da abertura.

O botão simbólico do painel independente da dinâmica usa o modelo canônico DH.
Esse modelo e o integrado possuem frames diferentes: não intercambie diretamente
os CM/tensores. A opção integrada preserva Rz–Ry–Ry + XYX, base em W, offsets
locais e ferramenta do app cinemático, todos livres nas equações.

## Parcelas e convenções

Disponíveis M, C, H1, H2, G, D, Qext, Qdis, tau, K, P, L, Rayleigh, Jv/Jw.
`Q = M*ddq + H1 + H2 + G`; `tau = Q + D - Qext - Qdis`.
H1 contém quadrados das velocidades; H2 contém produtos entre velocidades
distintas. C usa a convenção simétrica de Christoffel, e C*dq = H1+H2.
O tensor simétrico completo é no CM de cada corpo, nos eixos locais. Cargas
e gravidade são em W no modelo integrado; os pontos de aplicação são locais.
Na versão integrada, B é uma matriz simétrica livre; escolha B positiva
semidefinida na substituição física para garantir dissipação.

A fatoração é um grafo de definições auxiliares exatas, não uma aproximação.
M é construída pela energia; os 21 coeficientes quadráticos do bias são
obtidos por recorrência local de acelerações/forças/momentos e fornecem C/H1/H2.
Não se expande globalmente a trigonometria. Cada auxiliar depende de q e dos
parâmetros: ao derivar, aplique a regra da cadeia. Tratar auxiliares como
constantes em `diff` produz resultados errados.

A consulta abre M(1,1); selecione linha/coluna. Em **Definições auxiliares**,
a linha escolhe uma definição (0 mostra todas). A exportação TXT/TEX inclui
as definições necessárias por meio da lista completa e em ordem de dependência.
Não se promete uma única expressão global expandida utilizável.

## Verificação nativa

Na raiz, configure os paths pela abertura integrada e feche as janelas antes
de executar:

```matlab
addpath(fullfile(pwd,'dinamica'),fullfile(pwd,'integracao'),fullfile(pwd,'cinematica'))
testar_rrr6_parametrico
```

Esperado: `RRR6_PARAMETRICO_APROVADO_NO_ESCOPO_EXECUTADO`.
O teste inclui as famílias simbólicas anteriores, RRR 6 DH e o integrado,
substituições com tensor não diagonal, CM deslocado, base rotacionada,
offsets, cargas em dois elos e B acoplada. Compara parcelas com o motor
numérico, esforços com Newton–Euler, Rayleigh, Christoffel por diferenças
finitas e uma segunda geometria no mesmo grafo. Pode levar vários minutos.
`auditar_programa(true,false)` inclui esse teste; as suítes somente numéricas
não iniciam cálculos simbólicos.

Para avaliação explícita de um snapshot integrado:

```matlab
% resultado: estrutura exportada pela ponte, já carregada no workspace.
origem = struct('cfg',resultado.pacote.origem.cfg,'fisica',resultado.fisica);
simbolico = rrr6_simbolico_parametrico('integrado',origem);
valores = parametros_rrr6_integrados(simbolico,origem);
estado = resultado.estados(:,:,1); % colunas q, dq, ddq; SI
numerico = avaliar_rrr6_parametrico(simbolico,estado(:,1),estado(:,2),estado(:,3),valores);
```

A avaliação compila e resolve cada bloco uma vez, sem expansão global; novas
substituições reutilizam a compilação, sem reutilizar valores físicos antigos.

## Evidência e limite atual

No ambiente de desenvolvimento: parser/lint MATLAB e referência numérica
independente em Python, 50 casos canônicos/integrados, comparando a recorrência
com energia global e Christoffel por diferenças finitas (erro máximo 1.38e-9).
Isso valida a formulação, mas **não executa os arquivos MATLAB**. Não havia
MATLAB/Octave neste ambiente; geração, tempo, memória, avaliação simbólica e
interface precisam passar pelo teste nativo acima antes de considerar a
implementação aprovada no MATLAB. Aprovações numéricas anteriores não cobrem
esta nova geração simbólica.
