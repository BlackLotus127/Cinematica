# Validação das cinco famílias com 3 GDL

Arquivos .m executados em GNU Octave 10.3.0, com Symbolic 3.2.2 e SymPy 1.14.0 na parte simbólica. MATLAB não está instalado neste ambiente.

## Testes numéricos

`testar_manipuladores` executou 20 conjuntos de parâmetros e estados por família, totalizando **100 casos**. Foram variados comprimentos, alturas, extensões iniciais, massas, centros de massa, tensores de inércia com produtos não nulos, base rotacionada/transladada, gravidade oblíqua e amortecimento.

| Família | GDL | Sequência | Casos numéricos |
|---|---|---|---|
| SCARA | 3 | RRP | 20 aprovados |
| Esférico | 3 | RRP | 20 aprovados |
| Cilíndrico padrão | 3 | RPP | 20 aprovados |
| Antropomórfico | 3 | RRR | 20 aprovados |
| Cartesiano | 3 | PPP | 20 aprovados |

Em todos esses casos passaram:

- Esforços de Lagrange/Christoffel contra um cálculo independente de Newton–Euler, sem derivadas de energia ou de M na referência.
- Simetria e positividade de M.
- Antissimetria de Mdot−2C.
- Reconstrução h=H1+H2.
- Dinâmica inversa seguida de direta, recuperando as acelerações escolhidas.
- Jacobianos lineares contra derivadas dos centros de massa.
- Jacobianos angulares contra Rdot*Rᵀ.
- Identidade de potência de uma força e um momento num elo intermediário.
- Sinal da contribuição da carga externa ao esforço do atuador.

A tolerância relativa usual foi 1e-10 (1e-9 para dinâmica direta e 1e-12 para algumas identidades).

Para um caso de cada família, M também foi conferida contra acelerações unitárias por Newton–Euler e G contra o caso estático. Foram aprovadas as referências analíticas das posições das cinco pontas e uma referência analítica de M e G do cartesiano. Para o cartesiano padrão, M=diag(m1+m2+m3,m2+m3,m3), h=0 e G=[0;0;m3*g].

Um arranjo DH adicional PRP, com offsets, twists não ortogonais e sinais de junta diferentes dos modelos fornecidos, também passou na comparação com Newton–Euler. Entradas com massa negativa e nome de família inexistente foram rejeitadas.

## Testes simbólicos

`testar_simbolico_manipuladores` reconstruiu as energias dos cinco modelos no núcleo simbólico original. Para cada família:

- M pela Hessiana de K coincide com M pelos jacobianos.
- A reconstrução das equações de Lagrange tem resíduo zero.
- Em dois estados, M, h, G e tau coincidem com o motor numérico, com erro absoluto abaixo de 1e-9.

Total: **cinco derivações simbólicas e dez comparações de estado aprovadas**. Os parâmetros físicos dessas derivações foram os valores ilustrativos dos modelos; q, dq e ddq ficaram simbólicos. A variação ampla dos parâmetros foi coberta pelos testes numéricos independentes.

## Registros

- `resultado_manipuladores_octave.txt`: testes numéricos.
- `resultado_manipuladores_simbolico_octave.txt`: derivação simbólica e comparação com a rotina numérica.
- `resultado_demo_manipuladores_octave.txt`: execução de `executar_manipuladores` para as cinco famílias.

Um aviso de depreciação do SymPy sobre matrizes de valores lógicos pode aparecer no registro simbólico. Não interrompeu os testes.

## Interpretação

Os testes dão evidência de implementação para as cinco famílias e as hipóteses documentadas. A estrutura matemática recebe parâmetros em vez de embutir valores físicos nos esforços; não é necessário editar fórmulas de torque ao mudar massas ou comprimentos. Isso não torna válidos parâmetros impossíveis, unidades inconsistentes, convenções de eixos erradas ou um mecanismo diferente da descrição DH.

A execução foi feita no Octave. Os arquivos usam sintaxe MATLAB e operações padrão, mas a execução em MATLAB continua pendente. Os modelos de 6 GDL não fazem parte desta entrega; serão tratados na etapa seguinte solicitada pelo usuário.

## Auditoria com os PDFs

Na auditoria anterior, a execucao incluiu o cilindrico PRP conforme o capitulo 1 e mais 20 estados da variante RPP em `testar_revisao_livros`. Foram acrescentados 50 conjuntos de valores comparados diretamente com as equacoes dos exemplos 4.1 a 4.5 e a equivalencia de forcas/momentos de 4.10. A repeticao simbolica da versao PRP esta registrada em `resultado_auditoria_simbolica_octave.txt`. Consulte `AUDITORIA_LIVROS.md` para referencias, convencoes, limites e a inconsistência impressa em 4.8. Os registros simbolicos anteriores foram preservados como historico.

O capitulo 2 compactado foi recebido e conferido diretamente. A auditoria acrescentou `p.d2` ao esferico e testes da eq. (2.60), da matriz DH e dos exemplos 2.16/2.17/2.19. O teste simbolico atual usa d2=0.1. A versao atual e seus registros estao descritos em `AUDITORIA_LIVROS.md`.

## Padrao cilindrico restaurado

A pedido do usuario, RPP voltou a ser o padrao; PRP permanece uma opcao explicita. `testar_cilindricos(true)` verificou 25 casos numericos por variante e ambas as derivacoes simbolicas. Os registros atuais sao `resultado_cilindricos_octave.txt` e `resultado_padrao_cilindrico_octave.txt`; os registros da auditoria anterior continuam como historico. A rotina de dinamica recebe o modelo DH e nao depende de um cilindrico fixo.
