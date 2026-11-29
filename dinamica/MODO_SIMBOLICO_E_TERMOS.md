> Atualização: RRR 6 GL XYX paramétrico implementado em forma fatorada.
> Consulte [documentação atual](../docs/RRR6_SIMBOLICO_PARAMETRICO.md).
> Menções abaixo a adiamento registram o estado anterior. Validação nativa pendente.

# Resolução numérica, simbólica e explicações dos termos

## Dois botões, sem misturar resultados

`app_dinamica` tem três ações de consulta/cálculo:

- **Resolução numérica:** usa os números das tabelas e mantém o cálculo anterior, inclusive conferência e exportação MAT.
- **Resolução simbólica:** abre outra janela com equações e parâmetros livres. Não substitui os números demonstrativos nem exige digitar letras nas tabelas.
- **Entenda os termos:** abre um dicionário com significado, unidades e interpretação física das parcelas.

Os resultados numéricos já calculados não são substituídos pelas expressões simbólicas. As tabelas do painel principal continuam sendo entradas numéricas. Selecionar outro exemplo/família/GL continua carregando uma configuração inicial, como antes.

A resolução simbólica requer **Symbolic Math Toolbox**. A resolução numérica dos manipuladores e da Stewart continua sem essa dependência. Os exemplos do livro no modo numérico já usavam a toolbox para derivar seu modelo.

## Primeiro exemplo: carrinho e mola (4.1)

1. Selecione **Exemplos do capítulo 4 → 4.1 — Carrinho e mola**.
2. Clique **Resolução simbólica**.
3. Na janela nova, consulte **Equação base (livro/modelo)**.

A expressão será equivalente a:

```text
F = m*ax + k*x
```

`ax` representa a segunda derivada de x; `vx`, a primeira. A ordem dos produtos/somas pode ser diferente, por exemplo `ax*m + k*x`, sem mudar a equação.

**m e k permanecem letras.** Os números m=2, k=12, x=0.1 etc. usados na demonstração numérica não são inseridos nessa expressão. Frações como 1/2 ou 1/12 e ângulos estruturais como pi/2 podem aparecer: são coeficientes da teoria/geometria, não parâmetros demonstrativos.

A seção **Equação completa (acréscimos)** apresenta uma extensão separada:

```text
F = m*ax + k*x + b_1*vx - Fext_1 - Qdis_1
```

Assim é possível ver a resposta pura do livro e também o efeito de atrito/cargas sem confundir as duas. Componentes externas que não realizam trabalho no movimento permitido não aparecem no esforço, como a força vertical no carrinho horizontal ideal.

## Consulta das equações

A janela contém um seletor de parcelas:

- Equação base e equação completa;
- M, C, H1/H2, G, D, Qext e Qdis;
- Jacobianos do ponto da carga;
- K, P, M*ddq, L e Rayleigh;
- Parâmetros e **Como ler**, com as variáveis de estado e suas unidades.

Use **Linha** e **Coluna** para consultar componentes. O índice **0** significa todas as linhas/colunas. Modelos com mais de três coordenadas começam mostrando um elemento de M para evitar abrir imediatamente uma expressão muito extensa. O texto pode ser selecionado e copiado; alterações nesse campo de consulta não alteram o modelo.

**Exportar equação .TXT / .TEX** salva o termo/componente selecionado. `.tex` é um fragmento de equação LaTeX, não um PDF nem um documento completo. A exportação numérica MAT permanece no painel original.

## Manipuladores seriais

Os modelos simbólicos usam a mesma família, número de GL, ordem RPP/PRP e convenção de punho selecionados. Geometria, massas, CM, tensores, gravidade, coeficientes viscosos e esforços adicionais são parâmetros livres. Exemplos de nomes:

| Símbolo | Significado |
|---|---|
| q1, dq1, ddq1 etc. | Estado generalizado; os nomes exatos são listados em Como ler |
| L1, L2, h, r0, d2 | Geometria da família, conforme aplicável |
| m_1, m_2 etc. | Massa de cada corpo |
| c1_1, c1_2, c1_3 | Coordenadas do CM do corpo 1 nos seus eixos DH |
| I1_xx, I1_xy etc. | Elementos do tensor do corpo 1, no CM e nos eixos DH |
| g_1, g_2, g_3 | Componentes da gravidade no referencial canônico |
| pe_1, pe_2, pe_3 | Ponto simbólico da carga, local ao corpo final |
| Fext_1 etc. | Componentes da força externa nesse referencial fixo |
| Mext_1 etc. | Componentes do momento livre externo |
| b_1 e Qdis_1 | Coeficiente viscoso e esforço adicional aplicado |

**Alcance:** essa janela deriva a família canônica parametrizada, não uma cópia numérica da base, ferramenta, massas, cargas ou pontos digitados nas tabelas. A gravidade e as forças simbólicas são expressas no referencial fixo canônico; o ponto pe é local ao último corpo. Configurações externas com outra base precisam de conversão de referenciais ao fazer a substituição. A seleção de cargas numéricas não é transferida para esse modelo simbólico: a extensão mostrada tem uma carga simbólica no ponto declarado. Isso fica explícito no cabeçalho.

Os exemplos 4.4 e 4.5 seguem as barras uniformes do gabarito, Icm=m*l²/12. Para inércias independentes desses exemplos, o núcleo `modelo_cap4` continua disponível com I1/I2 livres.

As letras são reais, mas massas, inércias, comprimentos e coeficientes ainda precisam satisfazer as condições físicas quando receberem valores. Uma expressão paramétrica não autoriza massas negativas ou tensores impossíveis.

## Stewart

`app_stewart` também oferece **Resolução simbólica** e **Entenda os termos**. O modelo mantém as hipóteses anteriores: plataforma rígida, seis pernas ideais sem massa, molas/atrito axiais opcionais. Fixações A/B, massa, CM, tensor, gravidade e cargas são simbólicos.

Na formulação da plataforma:

```text
dl = J*dq
J'*f = Q_requerido
Q_requerido = M*ddq + H1 + H2 + D + G - Qext - Qdis
Jphi = [J -I]
```

A janela apresenta o **sistema linear simbólico** que determina as seis forças f. Não tenta expandir a inversa de uma matriz 6 x 6 com toda a geometria livre, o que geraria expressões enormes. Portanto Q_1,...,Q_6 no relatório são esforços nas coordenadas da plataforma, não as seis forças axiais já isoladas. A resolução numérica continua calculando f normalmente. O sistema precisa ser não singular para determinar forças únicas.

Na Stewart, r, ell e u são abreviações das fixações relativas, comprimentos e direções das pernas. Suas expressões exatas aparecem em **Definições auxiliares** e acompanham a exportação. Não são parâmetros independentes: dependem da pose e da geometria. Antes de diferenciar uma expressão que as contenha em relação a q, resolva as definições com `expandir_definicoes_simbolicas(out,expr)`. Essa fatoração evita repetir raízes e rotações extensas em todas as parcelas, sem inserir valores numéricos.

A pose é q=[x;y;z;roll;pitch;yaw], com R=Rz*Ry*Rx. As derivadas desses ângulos não são diretamente omega. Os jacobianos Jv/Jw da carga e J das pernas têm papéis diferentes, descritos na ajuda.

## Geração, fatoração e desempenho

**Limite desta entrega:** a validação paramétrica terminou para os cinco exemplos, as cinco famílias de 3 GL, o cartesiano de 6 GL e a Stewart. O teste do antropomórfico de 6 GL foi interrompido após cerca de 14 minutos por crescimento de memória (aproximadamente 5,7 GB no processo Octave). Esse caso totalmente paramétrico permanece sem aprovação nesta atualização. Isso não se refere ao motor numérico de 6 GL, cuja regressão passou. Para começar, use os exemplos do livro ou os modelos de 3 GL; não considere a opção simbólica de 6 GL adequada para uma resposta imediata em sala.

Na primeira abertura de um caso, o programa deriva e organiza as expressões. Elas ficam em cache na sessão por família/GL/punho ou exemplo. Em 6 GL totalmente paramétricos o cálculo pode demorar e consumir memória; prefira consultar componentes e evite pedir uma matriz enorme inteira sem necessidade. A janela informa a etapa de geração. Ctrl+C no MATLAB pode interromper uma derivação demorada; os dados numéricos originais não são convertidos nem apagados por ela.

Não se aplica uma expansão/simplificação global custosa aos manipuladores grandes. M é construída pelo algoritmo de inércias compostas em eixos locais, equivalente à soma das energias/jacobianos; h/G usam o balanço Newton–Euler equivalente, conservando produtos fatorados. C usa `jacobian(h,dq)/2`, equivalente aos coeficientes simétricos de Christoffel para h quadrático em dq. H1 contém quadrados e H2 produtos cruzados. As fórmulas são comparadas ao motor numérico, que obtém C por derivadas da matriz M.

O cache pode ser liberado fechando a consulta e executando `clear calcular_simbolico_dinamica`. Isso não modifica arquivos nem preferências globais do MATLAB.

## O que significa J?

A interface passou a escrever **Junta 1**, **Junta 2** etc. nos índices. Isso evita três ambiguidades:

- Junta 1 identifica uma coordenada/linha da tabela;
- J, Jv, Jw e Jphi são jacobianos conforme o contexto;
- J na unidade de K/P significa **joule**.

A ajuda também explica produto matricial M*ddq, unidades mistas de M/C, potenciais elásticos em G, sinais de -Qext/-Qdis, CM/inércia, forças versus momentos, omega/E, Rayleigh e multiplicadores de restrição. Rayleigh tem unidade de potência; não é a energia armazenada.

## Uso sem janela

```matlab
cfg=configuracao_dinamica('livro',1);
out=calcular_simbolico_dinamica(cfg);
out.s.Q       % resposta base, sem substituir valores
out.s.tau     % extensao com b, carga e Qdis simbolicos
out.s.M
latex(out.s.Q)

app_equacoes_dinamica(cfg)
app_ajuda_dinamica
```

## Verificação

```matlab
testar_simbolico_parametrico
 testar_simbolico_stewart
 testar_interface_simbolica
```

Os testes comparam os cinco exemplos ao gabarito e avaliam as expressões paramétricas com dados de teste contra o motor numérico. Incluem M/C, h, G, cargas, atrito, esforços, energias e Stewart. A interface é verificada quanto a parâmetros livres (sem inserir valores demonstrativos), consulta/exportação e preservação do resultado numérico, com regressão das janelas de 3/4/6 GL e regras de tamanho/rolagem.

Os testes desta atualização são executados em Octave/Qt com symbolic; a execução desta nova interface no MATLAB do usuário ainda deve ser confirmada. As baterias anteriores já passaram no MATLAB do usuário. Registros desta etapa: `resultado_simbolico_parametrico.txt`, `resultado_simbolico_stewart.txt` e `resultado_interface_simbolica.txt`.
