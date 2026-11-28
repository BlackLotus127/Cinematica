# Dinâmica serial com 3, 4 e 6 GL

## O que foi acrescentado

Os cinco modelos seriais agora têm opções de **3, 4 e 6 graus de liberdade**. Os modelos de três juntas e as chamadas antigas continuam sendo o padrão. A Stewart permanece separada, com sua formulação de cadeia fechada. Esta etapa não integra nem importa o projeto de cinemática.

| Família | 3 GL | 4 GL: punho axial | 6 GL: punho esférico |
|---|---|---|---|
| Cartesiano | PPP | PPPR | PPPRRR, ZYZ |
| Cilíndrico padrão | RPP | RPPR | RPPRRR, ZYZ |
| Cilíndrico alternativo | PRP | PRPR | PRPRRR, ZYZ |
| Esférico | RRP | RRPR | RRPRRR, ZYZ |
| SCARA | RRP | RRPR | RRPRRR, ZYZ |
| Antropomórfico | RRR | RRRR | RRRRRR, XYX |

São arranjos dinâmicos acadêmicos definidos nesta rotina. Em particular, SCARA/PPP com três eixos de punho são extensões desses posicionadores; não se afirma que sejam configurações comerciais padronizadas. A equivalência com os eixos, offsets e excentricidades do outro projeto deverá ser conferida na futura integração.

O punho de 6 GL tem três eixos rotativos que se cruzam na origem do último elo do posicionador. Seu offset geométrico entre juntas é zero neste template, mas cada corpo do punho tem massa, centro de massa e tensor próprios. O punho não é um conjunto de colunas de zeros acrescentadas à matriz de massa: sua energia e suas cargas alteram também os esforços no braço.

Todos os cálculos existentes permanecem: M, C, H1/H2, G, Rayleigh/D, Qext, Qdis, esforços inversos, dinâmica direta, K/P e comparação com Newton–Euler. A matriz de massa de um modelo de 6 GL é 6 x 6. As coordenadas continuam sendo articulares: as três últimas são ângulos de juntas do punho, não ângulos Euler da pose da Stewart.

## Interface

Execute `app_dinamica` e escolha **3 GL**, **4 GL** ou **6 GL** no seletor superior, antes de editar os dados. O seletor da família escolhe o posicionador. O cilíndrico mantém RPP/PRP explícito. O tipo de punho padrão é XYX no antropomórfico e ZYZ nos demais modelos de 6 GL.

As tabelas de estado, massas/CM/inércias, matrizes e esforços passam a ter o número de juntas selecionado. Cargas podem ser aplicadas aos corpos 4, 5 ou 6. As tabelas usam rolagem para os dados que não couberem, preservando as regras de tamanho da janela.

Trocar família ou número de GL carrega dados iniciais ilustrativos e descarta as edições ainda não exportadas, como já acontece ao trocar o modelo. **Restaurar dados** mantém a família e o número de GL. O modo livro esconde esse seletor e mantém os cinco exemplos originais.

## Uso em código

```matlab
p = parametros_manipulador('antropomorfico',6);
% Informe dados reais do enunciado para TODOS os seis corpos:
% p.massas: 6 x 1; p.cm: 3 x 6; p.inercias: 3 x 3 x 6; p.B: 6 x 6.
r = criar_manipulador('antropomorfico',p);
q   = [0.3;0.4;0.2;0.2;-0.3;0.15];
dq  = [0.2;-0.1;0.05;0.1;-0.2;0.15];
ddq = [0.1;0.2;-0.1;0.2;0.1;-0.15];
carga = struct('elo',6,'ponto',r.ferramenta(1:3,4), ...
               'forca',[0;0;-10],'momento',[0;0;0.2]);
Qdis = zeros(6,1);
s = dinamica_manipulador(r,q,dq,ddq,carga,Qdis);
s.tau
s.M
aceleracao = dinamica_direta(s.M,s.h,s.G,s.D,s.tau,s.Qext,s.Qdis);
```

Outros exemplos:

```matlab
p = parametros_manipulador('cilindrico',6);
p.ordem = 'PRP';
r = criar_manipulador('cilindrico',p); % PRPRRR

p = parametros_manipulador('scara',4);
r = criar_manipulador('scara',p); % RRPR

cfg = configuracao_dinamica('manipulador','antropomorfico','RPP',6);
app_dinamica(cfg)
```

O terceiro argumento de `configuracao_dinamica` é a ordem do cilíndrico e é ignorado nas outras famílias; o quarto é o número de GL. `parametros_manipulador(nome)` e `configuracao_dinamica()` sem novos argumentos mantêm 3 GL.

Para uma convenção alternativa de punho, a API aceita `p.punho='XYX'` ou `'ZYZ'` em 6 GL antes de chamar `criar_manipulador`. A interface oferece os padrões da tabela. Não converta um conjunto de parâmetros de 3 GL apenas mudando `p.gl`: gere o conjunto de 6 GL e preencha todas as propriedades físicas necessárias.

## Eixos, referenciais e ferramenta

Se R3 é a orientação do posicionador de três juntas, a orientação antes da ferramenta é:

```text
4 GL: R3 * Rz(q4)
6 GL ZYZ: R3 * Rz(q4) * Ry(q5) * Rz(q6)
6 GL XYX: R3 * Rx(q4) * Ry(q5) * Rx(q6)
```

No XYX é necessária uma mudança fixa de referencial para orientar o primeiro eixo em x. A descrição numérica passou a admitir o campo opcional **`pre_rotacoes(:,:,i)`**, uma rotação própria 3 x 3 antes da junta i. Não admite translação nesse campo. O passo é:

```text
T = T_anterior * diag_homogenea(pre_rotacoes(:,:,i)) * A_DH_i(q_i)
```

Aqui `diag_homogenea(R)` significa a transformação homogênea de rotação R, com translação zero. Não é a função MATLAB `diag`.

Os modelos antigos usam identidade em todas as pré-rotações. Modelos DH externos sem esse campo continuam válidos. No XYX, somente a junta 4 tem a pré-rotação fixa `Ry(pi/2)`. As linhas 4–6 de DH têm alpha = [-pi/2, pi/2, 0]. A transformação final é compensada no campo `r.ferramenta` para obter a orientação XYX indicada acima.

Consequentemente, **p.ferramenta é a ferramenta do usuário após a orientação do punho**; `r.ferramenta` contém também essa compensação interna. Use `r.ferramenta` para obter um ponto do TCP expresso no último referencial DH. Não acrescente a compensação novamente. Um ponto de carga manual em `carga.ponto` é sempre local ao corpo DH indicado, e F/momento são globais.

Os CM e tensores dos corpos do punho também são expressos nos seus respectivos referenciais de corpo, após a transformação DH. Se o tensor foi fornecido nos eixos de outra peça ou em torno de uma junta, transforme-o antes; a rotina não infere essa correspondência. A massa da ferramenta não é acrescentada pela transformação geométrica: use as propriedades equivalentes do corpo final ou `agregar_carga_rigida`.

## Validação e limites

Execute:

```matlab
testar_seis_gdl
 testar_interface_seis_gdl
% Com Symbolic Math Toolbox:
testar_simbolico_seis_gdl
```

Passaram no Octave 10.3/Qt:

- 12 combinações de parâmetros/estados para cada uma das cinco famílias em 4 e 6 GL: **120 casos dinâmicos**. Incluem corpos com CM arbitrários e tensores não diagonais, B acoplada, base girada, gravidade nula/inclinada, cargas em corpos do punho e Qdis.
- Orientações XYX/ZYZ e axial conferidas com produtos de rotações independentes, inclusive ferramenta deslocada e girada.
- Newton–Euler versus Lagrange, M simétrica/positiva, identidade de energia, trabalho virtual e dinâmica direta/inversa.
- Limite de massa/inércia nulas nos corpos do punho recuperando exatamente a dinâmica anterior de 3 GL, sem afirmar inversibilidade da matriz degenerada de 6 GL nesse limite.
- Interface com 3/4/6 GL, matrizes/corpos/cargas com dimensões correspondentes, restauração, ordem PRP e regras de rolagem/tamanho.
- Caso simbólico de 6 GL PPP+XYX com rotores isotrópicos: M comparada a uma expressão analítica independente, e esforços ao motor numérico.
- Regressão dos cinco modelos de 3 GL, dos exercícios dos capítulos e da Stewart.

Registros: `resultado_seis_gdl.txt`, `resultado_interface_seis_gdl.txt`, `resultado_simbolico_seis_gdl.txt`, `regressao_expansao_seis_gdl.txt`.

Os modelos numéricos não exigem toolboxes. A derivação simbólica exige Symbolic Math Toolbox e pode crescer muito em um robô completo de 6 GL. Não havia MATLAB instalado para confirmar a execução nele; os testes foram em Octave/Qt. As hipóteses de corpos rígidos, base fixa, juntas ideais e dados SI permanecem. Não foram adicionados controlador, trajetória, motores/redutores ou importação do programa de cinemática. A hipótese de pernas sem massa na Stewart permanece a mesma.
