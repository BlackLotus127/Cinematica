> Execução nativa recebida em 30/11: integração e 23/23 baterias aprovadas
> no MATLAB R2026b Update 2, com 95 apontamentos do Code Analyzer.
> [Correções e validação da revisão seguinte](CORRECAO_CODE_ANALYZER.md).
> As pendências nativas abaixo descrevem a auditoria anterior a esse retorno.

# Auditoria geral — 29/11/2026

## Conclusão e alcance

Os recursos do escopo registrado foram localizados nos códigos, com os limites
abaixo. Parser/lint e referências independentes passaram nesta revisão. Isso
**não é aprovação de execução da versão atual no MATLAB** nem certificação de
qualquer enunciado futuro: não há MATLAB/Octave executável neste ambiente.
As execuções MATLAB relatadas anteriormente validam as cópias/casos da época.

Base da conferência: conversa, anotações transcritas das fotos, documentos de
requisitos da cinemática e `CONFERENCIA_INTEGRACAO_PROFESSOR.md`. Não houve
nova consulta a uma rubrica formal ou a PDFs originais que não estão disponíveis.

## Matriz de atendimento

| Área/pedido | Presença e alcance | Verificação correspondente |
|---|---|---|
| Famílias PPP, RPP, RRP, SCARA e RRR | Planejadores/FK e modelos numéricos próprios; GL conforme arquitetura | Suítes cinemáticas, `testar_manipuladores`, `testar_seis_gdl` |
| Referenciais W/0/F e plano inclinado | Transformações, Euler ZYX, normal/direção ou três pontos; conversões SI | Planejadores e referências de frames/Jacobianos |
| Plano separado de superfície | Catálogos disjuntos, seletores e callbacks nas duas famílias | `verificar_regressoes`, `verificar_superficies` |
| Percursos do quadro | 12 percursos planares: reta, polilinhas, curva variável, arco, círculo e figuras regulares, entre outros | `caminho_plano`, suítes cinemáticas |
| Superfícies do quadro | Esfera, calota, livre paramétrica, elipsoide e toroide; trajetória UV | `caminho_superficie`, `verificar_superficies` |
| Pontos por tabela/arquivo/clique | Entrada numérica, readmatrix e marcação no plano | Teste funcional/visual MATLAB ainda necessário |
| Perfis e derivadas | Cúbico, quíntico, sétimo, LSPB; q/dq/ddq, TCP/elos, Jdot | Suítes de planejadores e referências diferenciais |
| Singularidade/alcance/continuidade | Diagnóstico, continuidade de ramo, DLS em rotinas específicas, rejeição e propostas limitadas | `verificar_planejamento_rrr_robusto`, regressões de avisos |
| Unidade angular e eTCP/offsets | Conversão de entrada; tool/wrist/flange distintos no modelo | Casos 45 graus/radianos, FK/J e ponte |
| Espaço de trabalho | Casca/amostras e corte/projeção 2D lado a lado; hipóteses informadas | `verificar_layout_responsivo` e teste visual |
| Layout e avisos | Rolagem, posicionamento limitado ao monitor, avisos persistentes e registros de erro | Contratos de fonte + teste GUI/DPI pendente |
| Cinco exemplos do livro | Euler–Lagrange, respostas de referência e etapas 1/2/3 | `testar_rotina`, `testar_etapas_professor` |
| Energia e dinâmica serial | M por energia, C de Christoffel, H1/H2, G, K/P/L, Rayleigh | Motor numérico, simbólico e Newton–Euler |
| Mesmo robô nas duas aplicações | Snapshot com frames, geometria e estados SI; recusa divergências | `verificar_integracao` para arquiteturas/pulsos |
| Forças/binários em vários corpos | Pontos locais, F/momento em W, trabalho virtual sem duplicar alavanca | Superposição/cargas_dh e ponte |
| Atrito e potenciais | B serial simétrica PSD; Qdis separado; b/k/l0 axiais Stewart | Rayleigh, gradiente P, balanço de potência |
| RRR simbólico 6 GL | Paramétrico fatorado exato; versões DH e integrada XYX distintas | `testar_rrr6_parametrico` **nativo pendente** |
| Stewart inversa/direta | M/C, esforços nas pernas, restrições e KKT | `testar_stewart`, referência Newton–Euler |
| Pernas e atuadores Stewart | Cilindro/haste por perna, CM/tensor completos, montagem U e mu refletida opcionais | `testar_pernas_stewart` **nativo pendente** |
| Dados didáticos identificados | Hipóteses explícitas; exemplo das pernas usa cilindros uniformes e transmissão ideal | `exemplo_pernas_stewart`, editor compartilhado |
| Gráficos/matrizes legíveis | Abas separadas de amostra/trajetória, tabelas por termo e seleção de amostra | `testar_interface_integracao` |
| Exportação e reutilização | MAT com modelo, estado, propriedades, cargas e etapas; recarga verifica geometria | Testes da ponte e interface |
| Auditoria reproduzível | Novo `auditar_projeto`: arquivos, Code Analyzer, suites e opcionais, relatório TXT/MAT | Execução nativa pendente; parser/lint aprovados |

## Correção desta auditoria

`testar_rrr6_parametrico` agora adiciona temporariamente `integracao/` e restaura
o path ao terminar. Antes, sua parte integrada dependia de iniciar a central ou
configurar o path manualmente; a auditoria simbólica chamada a partir de
`dinamica/` poderia falhar por falta de função, sem erro nas equações.

Foi acrescentada uma entrada única de auditoria. Não chama itens não executados
de aprovados. Apontamentos do Code Analyzer são gravados por arquivo e linha;
não são automaticamente classificados como erros de cálculo nem ocultados.
A inspeção de fonte verifica 20 pontos de rastreabilidade e registra SHA-256
para identificar exatamente os 151 arquivos conferidos nesta revisão.
A única duplicata intencional de função primária é `app_stewart`: central e
suítes configuram cwd/path para distinguir cinemática e wrapper da dinâmica.

## Evidências executadas aqui

- Parser/lint MISS_HIT, sintaxe alvo MATLAB R2019b: **151 arquivos, sem apontamentos**.
  Isso não é o `checkcode` nativo do MATLAB.
- Auditoria independente cinemática: 54 arquivos de cinemática cobertos pelo
  verificador, 34 contratos de fonte; referências para perfis, offsets,
  superfícies, Jacobianos/acelerações, continuidade, avisos e layout geométrico.
- Ponte: 840 configurações de frames/TCP; erro máximo 4.45e−16 nas matrizes.
  120 referências de cargas/trabalho virtual, molas e Rayleigh.
- RRR 6 GL: 50 casos, recorrência versus energia/Christoffel; erro máximo 1.38e−9.
- Stewart com pernas: 24 casos, derivadas de transformações versus Jacobianos,
  energia, G/gradiente P, NE/Christoffel; erro NE máximo 3.10e−11.

Scripts e dados reproduzíveis em `scripts/` e `docs/evidencias/`.
Referências Python/SymPy/NumPy/SciPy **não executam os motores MATLAB**.
Não foi feita nova inspeção visual do renderer MATLAB nem medição de desempenho.

## Pendências e fronteiras reais

1. **Executar a versão atual no MATLAB**, incluindo os novos RRR simbólico e
   pernas inerciais. Avaliar tempo/memória do simbólico e os relatórios de erro.
2. **Conferência visual manual**: temas, rolagem, DPI/zoom, redimensionamento,
   workspace, pausa/retomada/fechamento e troca plano/superfície. R2019b é o
   mínimo declarado; não existe garantia para toda versão ou monitor.
3. **Stewart simbólica ainda usa pernas ideais**. A extensão inercial das pernas
   e transmissão é numérica e fica explicitamente separada dessa consulta.
4. **Jerk exposto é do perfil temporal**; não certifica jerk cartesiano ou de
   todas as juntas. Stewart recebe número de amostras; seriais recebem intervalos.
5. **Controle e integração temporal da planta** continuam adiados. Calcular a
   dinâmica inversa ao longo de uma trajetória não simula a resposta a torques.
6. **Colisões volumétricas, flexibilidade, folgas, limites angulares passivos,
   saturações e dinâmica hidráulica/elétrica** não fazem parte do modelo.
   Mu é inércia equivalente de transmissão ideal, não modelo elétrico do motor.
7. **Condições específicas** podem exigir outra topologia, cargas variáveis,
   molas entre corpos ou identificação física. Uma família com nome semelhante
   não substitui a modelagem correta; a atual rubrica completa não foi fornecida.
8. **Dados numéricos são didáticos**, não identificação de fabricante. DLS não
   torna pontos fora de alcance viáveis e não garante contornar singularidades.

## Comandos para a auditoria nativa

Na raiz, com os aplicativos fechados:

```matlab
relatorio = auditar_projeto; % numerico, sem GUI/simbolico
```

Para incluir Symbolic Math Toolbox e testes gráficos (pode levar vários minutos):

```matlab
relatorio = auditar_projeto(true,true);
```

São gerados `relatorio_auditoria_projeto.txt` e `.mat` na raiz. Os campos
`aprovadoNoEscopoExecutado` e `auditoriaCompletaAprovada` se referem aos testes
programados, não a uma certificação física/visual universal. Etapas ignoradas
ficam `nao_executado`; falhas ficam `falhou`; diagnósticos do Code Analyzer
ficam `com_apontamentos`, com mensagens individuais no relatório.
