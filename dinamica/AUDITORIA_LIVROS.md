# Auditoria com os capítulos enviados — 23/11/2026

**Atualização posterior:** Qdis explícito e uma interface matemática de restrições holonômicas foram acrescentados após esta auditoria. Veja [NOTAS_DINAMICA.md](NOTAS_DINAMICA.md). As limitações e equações abaixo registram a versão auditada naquele momento.

## Resultado e alcance

Foram consultados diretamente os PDFs dos **capítulos 1, 2, 3 e 4** enviados nesta conversa, incluindo o capítulo 2 compactado recebido durante a revisão. A cópia não compactada de capítulo 2 excedia o limite de transferência; a compactada foi aberta e permitiu completar a conferência.

Não foram encontrados erros nas equações dinâmicas testadas do núcleo de Lagrange e do motor DH. Foram explicitadas as variantes do cilíndrico e acrescentado o deslocamento lateral do esférico. O padrão RPP original do cilíndrico foi restaurado a pedido do usuário, sem retirar a opção PRP. O exemplo 4.8 do PDF contém uma inconsistência interna de sinais; a implementação preserva os sinais derivados das energias e das equações 4.11–4.12.

Esta conclusão vale para os modelos rígidos seriais descritos pelos parâmetros fornecidos, não substitui a medição/modelagem dos robôs da aula e não equivale a uma execução em MATLAB. Os arquivos .m foram executados em Octave 10.3.0; as derivações usaram Symbolic 3.2.2/SymPy 1.14.0. A execução MATLAB e a exportação por matlabFunction continuam pendentes.

## Referências efetivamente usadas

As páginas abaixo são as **páginas impressas do livro**, não o número de página do visualizador PDF.

| Fonte enviada | Trecho consultado | Conferência no código |
|---|---|---|
| Capítulo 1 | Seções 1.9–1.11, pp. 9–11; figura 1.5 | Juntas R/P, classificação das famílias e distinção entre referenciais |
| Capítulo 2 | Seção 2.9, pp. 50–54; eqs. 2.32–2.36; exemplos 2.16, 2.17 e 2.19 | Posições cartesianas, cilíndricas e esféricas; ordem das coordenadas |
| Capítulo 2 | Seção 2.12, pp. 60–64; eqs. 2.52–2.55 | DH standard, eixo da junta n em z(n−1), produto das transformações |
| Capítulo 2 | Exemplos 2.23–2.24, pp. 64–67; tabela 2.3 | Cadeias com offsets e zeros articulares diferentes; orientação da ponta |
| Capítulo 2 | Exemplo 2.26, pp. 70–71, eq. 2.60 | Esférico/posicionamento do Stanford com deslocamento lateral d2 |
| Capítulo 2 | Figura E.2.31, p. 89 | O SCARA desenhado tem eixo adicional de orientação; o modelo RRP fornecido mantém os três eixos solicitados pelo usuário |
| Capítulo 3 | Seções 3.9–3.10, pp. 104–106 | Jacobianos lineares e angulares, juntas prismáticas e referenciais de expressão |
| Capítulo 4 | Seção 4.2, pp. 120–127; exemplos 4.1–4.5 | Energias, Lagrange, matriz M, termos de velocidade e potencial |
| Capítulo 4 | Seção 4.4, pp. 128–134; eqs. 4.21–4.27 | Dinâmica multieixo, transformação DH e geradores de derivação |
| Capítulo 4 | Exemplo 4.8, pp. 135–137 | Comparação com o exemplo 4.4 e identificação da inconsistência de sinais |
| Capítulo 4 | Seções 4.5–4.6, pp. 138–141; exemplo 4.10 | Trabalho virtual, Qext=Jᵀ*wrench e mudança de origem/referencial de forças e momentos |

As fórmulas de dissipação e os multiplicadores de restrição também foram confrontados com as fotos do quadro, já documentadas em CONFERENCIA_ANOTACOES.md. Cadeia fechada e controle por torque computado não foram acrescentados a esta entrega.

## Ajuste 1 — escolha explícita entre RPP e PRP

O capítulo 1, p. 10, indica **PRP**. O modelo anterior era uma configuração cilíndrica **RPP**. RPP não é uma equação fisicamente inválida, mas não deve ser identificada como a mesma cadeia PRP apenas por trocar os nomes das coordenadas: as massas transportadas por cada junta podem mudar.

Durante a auditoria, PRP foi adotado como padrão. **Posteriormente, a pedido do usuário, o padrão original RPP foi restaurado.** A variante do livro continua disponível com `p.ordem='PRP'`. Para PRP:

```
q = [elevacao; azimute; extensao_radial]
unidades de q = [m; rad; m]
unidades dos esforcos = [N; N*m; N]
```

Para obter o padrão original RPP:

```matlab
p = parametros_manipulador('cilindrico');
p.ordem = 'RPP';
r = criar_manipulador('cilindrico',p);
% q=[azimute; elevacao; extensao_radial]
```

Modelos `r` já salvos com `tipo='RPP'` continuam RPP. Scripts que recriam o modelo recebem RPP por padrão. Quem usa a opção PRP deve declarar `p.ordem='PRP'` explicitamente e manter as propriedades físicas corretas. Ambas as variantes foram testadas.

## Ajuste 2 — deslocamento d2 do esférico

O modelo anterior cobria o esférico ideal com eixos sem deslocamento lateral. A eq. (2.60), p. 71, inclui o d2 do Stanford. Foi acrescentado o campo opcional `p.d2`, padrão zero. Para reproduzir o posicionamento das primeiras três juntas da equação, use h=0, r0=0 e o d2 desejado:

```matlab
p = parametros_manipulador('esferico');
p.h = 0; p.r0 = 0; p.d2 = 0.15;
r = criar_manipulador('esferico',p);
% q=[azimute; inclinacao_a_partir_da_vertical; extensao]
```

A posição passa a ser:

```
x = (r0+q3)*sin(q2)*cos(q1) - d2*sin(q1)
y = (r0+q3)*sin(q2)*sin(q1) + d2*cos(q1)
z = h + (r0+q3)*cos(q2)
```

As energias, M, h e G são recalculados a partir da nova geometria; não há correção manual de torque. O caso d2=0 continua disponível. Isto representa os três eixos de posicionamento, não o punho completo de seis eixos do Stanford.

## Conferência da matriz de massa e do potencial

O código mantém:

```
K = soma(m*v_CM.'*v_CM/2 + omega.'*I_CM_fixo*omega/2)
M = Hessiana de K em dq
M = soma(m*Jv.'*Jv + Jw.'*I_CM_fixo*Jw)
M = coeficiente de ddq em Euler-Lagrange
Pgrav = -soma(m*gravidade.'*pos_CM)
G = gradiente de P
```

As três expressões de M coincidem no caminho simbólico. A inércia é em torno do CM; a translação do CM já entra na energia translacional. Não se soma novamente a inércia em torno da articulação. No exemplo 4.4, I_CM=m*l²/12 e a contribuição em torno da articulação do primeiro elo resulta em m*l²/3. No exemplo 4.5, r continua sendo a distância ao **centro de massa do elo exterior**; a ponta para aplicação de carga fica em r+l2/2.

`robo.inercias(:,:,i)` é um tensor de inércia 3×3 no CM, e não a pseudoinércia 4×4 J_i da formulação por traços apresentada na seção 4.4 do livro. Os elementos fora da diagonal devem ser os elementos do tensor, não produtos de inércia crus com outra convenção de sinais.

O núcleo simbólico admite molas em `Pextra`. O motor DH numérico fornece a dinâmica rígida com gravidade, atrito viscoso e cargas; ele não acrescenta molas automaticamente. Nos testes de 4.1 e 4.2, a contribuição k*x foi identificada e somada explicitamente, e o núcleo simbólico original continua conferindo a equação completa com a mola.

## Inconsistência impressa do exemplo 4.8

Na p. 137, o livro dá D122=−m2*l²*sin(theta2)/2 e D112=D121=−m2*l²*sin(theta2)/2. Isso exige termos negativos de velocidade em T1. Porém, a expressão final de T1 na mesma página imprime esses termos positivos. Na p. 126, a eq. (4.11) do exemplo 4.4 usa os sinais negativos, compatíveis com a energia e os coeficientes.

Para comprimentos iguais, a referência usada pelo código é:

```
h1 = -m2*l²*sin(theta2)*dq1*dq2 - (m2*l²/2)*sin(theta2)*dq2²
h2 = +(m2*l²/2)*sin(theta2)*dq1²
```

Não foi alterado o solver para copiar a expressão final inconsistente de 4.8. A decisão está baseada em uma contradição interna observada no PDF, não em uma errata oficial consultada.

## Testes repetidos e acrescentados

- `testar_rotina`: os cinco exemplos simbólicos contra as respostas, identidades de energia e 15 estados de dinâmica direta/inversa.
- `testar_manipuladores`: 100 conjuntos de parâmetros/estados das cinco famílias, incluindo PRP e o offset d2 na família esférica, contra Newton–Euler e verificações de jacobianos/energia/cargas.
- `testar_simbolico_manipuladores`: cinco derivações simbólicas e dez estados comparados com o motor numérico; esférico agora com d2=0.1.
- `testar_revisao_livros`: 50 conjuntos de valores contra as equações impressas de 4.1–4.5, 20 estados da variante cilíndrica RPP, gravidade nula, queda livre e transformação de carga de 4.10.
- `testar_capitulo2`: matriz DH e geradores de derivação em 20 casos, exemplos 2.16/2.17/2.19, 20 casos de esférico com d2 e o posicionamento/orientação de repouso da tabela 2.3.

Registros da auditoria:

- `resultado_auditoria_numerica_octave.txt`
- `resultado_auditoria_simbolica_octave.txt`
- `resultado_revisao_livros_octave.txt`

Os registros anteriores permanecem no repositório como histórico; estes são os registros da revisão atual. Não foram enviados os PDFs do livro para o GitHub.

## Limites mantidos

São modelos seriais de corpos rígidos com base fixa e coordenadas independentes. Dados físicos, unidades e referenciais precisam corresponder ao robô. Um nome de família não determina sozinho todos os offsets, centros de massa e tensores. É possível editar a descrição DH para outras variantes, como no teste da tabela 2.3; isso não significa que o template antropomórfico padrão seja exatamente aquele desenho.

Não estão incluídos automaticamente modelos de 6 GDL, dinâmica de cadeia fechada, redutores, inércias refletidas dos motores, elasticidade dos elos, folgas, atrito seco ou controle por torque computado. Os exemplos e diagramas do livro que têm mais eixos não foram renomeados como modelos de três eixos sem explicitar a simplificação.

## Atualizacao do padrao apos a auditoria

RPP foi restaurado como padrao a pedido do usuario. PRP e RPP sao calculados pelo mesmo motor DH, com a ordem declarada no modelo. Foram repetidos os testes dos manipuladores, do capitulo 2 e da revisao dos livros, com PRP explicito quando necessario. `testar_cilindricos(true)` cobre ambas as variantes, incluindo a diferenca nas massas transportadas pela elevacao; nao trata a troca de ordem como mera permutacao das mesmas equacoes.
