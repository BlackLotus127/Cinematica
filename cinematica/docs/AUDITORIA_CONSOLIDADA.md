# Auditoria consolidada do escopo de cinemática

Referência de código: `30b5b4a`, revista nesta conversa em 25/11/2026.
Este documento prevalece sobre os estados históricos “MATLAB pendente”
das auditorias anteriores para a cópia efetivamente testada pela usuária.
Não substitui uma rubrica diferente ainda não fornecida pelo professor.

## Base e conclusão

Confrontados o texto `Notas_conversa_antiga.txt` (“PROJETO MATLAB — SIMULADOR
DE ROBÓTICA”), as duas fotos do quadro e os pedidos posteriores da conversa
com os 53 arquivos MATLAB, os verificadores e as evidências independentes.
Os capítulos antigos não foram relidos nesta rodada: não estavam acessíveis
para nova consulta. Não se atribui a eles uma verificação que não ocorreu.

Os recursos principais do escopo conhecido estão implementados e a última
saída enviada pela usuária termina com “Verificacao global concluida:
todos os robos passaram.” Não há prova de ausência de erros em qualquer
combinação de parâmetros; restam inspeção visual/operacional e as duas
ambiguidades de requisito explicitadas abaixo. Nesta rodada não foi
necessária outra alteração dos cálculos ou da interface.

## Matriz de requisitos e evidências

| Pedido conhecido | Implementação localizada | Verificação e limite |
|---|---|---|
| Cinco modelos sem pulso | `fk_cadeia_aberta`, planejadores genérico e RRR | PPP PxPyPz, RPP RzPzPr, RRP RzRyPr, SCARA RzRzPz, RRR RzRyRy. Suíte nativa passou. |
| Versões com pulso | `planejar_manipuladores_6gl` | PPP/SCARA 4 GL axial Z; RPP/RRP 6 GL com sequências configuráveis; RRR 6 GL XYX. Não se exige pose arbitrária nos modelos 3/4 GL. |
| Stewart 6-UPS | `funcoes_stewart`, `resolver_direta_stewart`, `app_stewart` | IK, Jacobiano, FK recuperada das pernas, ferramenta excêntrica e referenciais testados. Modelo ideal, sem todas as restrições das juntas passivas. |
| Referenciais W, 0 e F | Planejadores e interfaces | Transformações, base deslocada/rotacionada, Euler ZYX em [roll pitch yaw], plano inclinado e unidades testados. |
| Definição do plano | Interfaces | Normal + x, Euler ou três pontos; ortogonalização e rejeição de degeneração. |
| Reta, várias retas, arco e círculo | `catalogo_trajetorias`, `caminho_plano` | Catálogo compartilhado nas duas famílias, com testes de geometria e planos inclinados. |
| Variável, pontos por mouse/tabela e figuras fechadas regulares | Spline C2, lista/importação, polilinha com paradas; triângulo, quadrado, hexágono | Matemática testada; cliques, importação real e fluxo de GUI requerem inspeção. Número arbitrário de lados não foi explicitamente exigido nem implementado. |
| Esfera, calota, superfície qualquer, elipsoide, toroide | `caminho_superficie`, `painel_superficie` | Cinco superfícies com curva UV, derivadas e normais; superfície livre parametrizada. Separadas do seletor de percursos planares e da casca do workspace. |
| Perfis cúbico, quíntico, sétimo e LSPB | Planejadores | Extremos e derivadas testados. Quinas de polilinha e LSPB não têm a mesma suavidade de uma reta quíntica regular. |
| Arranque/jerk | Perfil temporal | Exibe derivada terceira de s(t), em 1/s³. Não calcula automaticamente jerk de cada junta ou do TCP; confirmar se o professor pretendia estes últimos. |
| Discretização | Interfaces e planejadores | Cadeias abertas: N intervalos → N+1 amostras. Stewart: campo explicitamente “Amostras”, d.N pontos. Confirmar se a mesma convenção de intervalos é obrigatória para a Stewart; não alterada silenciosamente. |
| Posição, velocidade e aceleração | Juntas, TCP, elos/pontos e CM | q/dq/ddq, componentes lineares/angulares, J e Jdot; testes de identidades e referências independentes. Próximo de singularidade, DLS dá estimativas amortecidas, não uma garantia de rastreamento dinâmico. |
| Matrizes e equações | Abas Matrizes, Jacobianos e Equações | T01/T12/T23/T03/TTCP/TW0/TWF nos modelos seriais; transformações próprias da plataforma na Stewart. Expressões nominais em texto, sem depender de Symbolic Toolbox. |
| Ombro, cotovelo e excentricidades | IK RRR 3/6 GL e camada robusta | Quatro ramos, cursos, e1/e2/e3/eTCP locais e equivalentes angulares. Excentricidades são translações, não desalinhamento angular genérico. |
| Flange, pulso e ferramenta | FK/IK com recuo terminal orientado | Centro do pulso não precisa estar na reta do TCP. Comprimentos e pontos exportados são distintos. |
| Singularidades, alcance e continuidade | Sigma/condição, DLS, diagnóstico de alcance, camada robusta RRR | Vazio interno, eixo da base, XYX degenerado, limites, refinamento e rejeição testados. Não cria alcance nem garante atravessar toda singularidade. |
| Avisos e trajetórias inviáveis | `resumo_validacao`, status, logs e trilha com NaN | Rejeição conserva pose/erro para análise, não liga trilha inválida. Alertas globais preservados no término. Testar visualmente texto e pausa/reinício. |
| Comparação desejada × realizada | FK serial e direta independente Stewart | Erros de posição/orientação separados. Precisão numérica não certifica colisões ou um robô físico. |
| Workspace | Amostragem FK, cascas e cortes/projeções | Considera cursos/offsets sob hipóteses declaradas. Pulso fixo e Stewart representam cortes translacionais, não todo o espaço de poses 6D. Vistas lado a lado em janela comum. |
| Interface, controles e desempenho | Grids, rolagem, timers e handles reutilizados | Simular, pausar/continuar, reiniciar, foco, câmera e fechamento protegidos. Sem garantia para todo monitor/versão; mínimo base R2019b com diagnóstico de recursos. Benchmark visual real ainda pendente. |
| Salvamento e dados do professor | MAT serial/exportação Stewart, `ler_mat_professor` | Esquema do app conhecido; importação externa tolerante não garante interpretar qualquer MAT sem nomes/unidades. Testar arquivo real quando disponível. |
| Dimensões realistas | Referências UR5e/UR3e, Yamaha SCARA, cursos igus PPP | RRR compacto é opcional. RPP/RRP/Stewart mantêm hipóteses didáticas identificadas; faltam modelos comerciais compatíveis confirmados para esses três. Não são réplicas industriais. |

## Evidências efetivamente obtidas

- Nesta rodada: parser e lint MISS_HIT dos 53 M sem apontamentos; cobertura
  dos arquivos pelo checkcode conferida; `git diff --check` limpo.
- Auditoria independente repetida: 34 contratos literais; 1000 referências
  RPR, 200 RRR com offsets, 101 poses Stewart, 300 casos de superfícies,
  500 dilatações temporais, 450 posições de janelas, 800 estados dos modelos
  3 GL e 200 rotações SO3. Resultados em `evidencias/auditoria_independente.json`.
  Referências Python/SciPy/SymPy não executam os solvers ou a GUI MATLAB.
- MATLAB R2026b Update 2 da usuária: checkcode completo limpo e suíte global
  concluída após restaurar o arquivo serial divergente. A saída inclui
  superfícies, 3 GL, 4/6 GL, camada robusta RRR e Stewart. O teste novo dos
  exemplos dimensionados executa antes das mensagens restantes da suíte 6 GL.
- Manual RRR 3 GL: caminho afastado com curvas sem saltos, bom condicionamento
  e erro TCP máximo informado de 2,99e-16 m. Não estender essa evidência a
  outro caminho ou ao modo 6 GL.
- MAT RRR 6 GL investigado: pose correta, mas centro do pulso próximo ao eixo,
  condicionamento desfavorável e alta velocidade. Motivou exemplo novo com
  conferência prévia e opção compacta, não afrouxamento dos critérios.

## Pendências reais e fronteira do escopo

1. Executar o roteiro visual `ROTEIRO_TESTE_COMPLETO.md`, incluindo os dois
   exemplos RRR, workspace lado a lado, avisos e fechar durante movimento.
2. Confirmar a interpretação de jerk e de intervalos/amostras na Stewart.
3. Confirmar arquitetura e dimensões comerciais se o professor pedir um robô
   industrial específico; não confundir geometria didática com calibração.
4. Um MAT real do professor e outras anotações podem revelar requisitos
   adicionais; não foram presumidos como atendidos.

Colisões volumétricas, dinâmica/torques/motores, DH arbitrário editável,
orientação automática pela normal e desvio universal não estão implementados.
Não foram identificados como exigências explícitas do escopo de cinemática
fornecido. Não são adicionados como novas obrigações nesta auditoria.
