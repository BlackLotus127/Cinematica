# Auditoria tecnica — cadeia aberta 3/4/6 GL

Data da revisao: 27/10/2026.

## Contratos conferidos no codigo

- Todos os planejadores usam `N = intervalos + 1`; portanto 100 intervalos
  produzem 101 amostras, incluindo inicio e fim.
- Caminhos sao construidos em `{F}` com `z_F = 0` e transformados para
  `{0}` e para a celula `{W}` por matrizes de rotacao ortonormais.
- PPP, RPP, RRP, SCARA e RRR preservam suas sequencias de junta de base
  documentadas nas abas Equacoes e Ajuda.
- A comparacao usa a ponta efetivamente calculada contra a trajetoria
  pedida. Uma IK inviavel, limite de junta ou saida da celula permanece
  registrada em `status` e em `erro_posicao`.
- O Jacobiano usado para velocidade, aceleracao, singularidade e
  condicionamento inclui a geometria da ponta no modo com pulso.

## Pulso 4/6 GL

- PPP e SCARA usam uma articulacao adicional axial `Z` (4 GL).
- O antropomorfico usa `X-Y-X` para o pulso esferico, conforme a
  convencao anotada pelo professor.
- Cilindrico e esferico iniciam em `Z-Y-X`, mas a sequencia e editavel;
  ela deve ser confirmada quando a geometria fisica for fornecida.
- `l_p` vai do centro do pulso a flange e `l_e` da flange a extremidade.
  A IK recua `l_p + l_e` segundo a orientacao terminal para que a ponta,
  e nao somente o centro do pulso, siga a trajetoria solicitada.
- O verificador 4/6 GL confere numericamente `l_p`, `l_e`, a
  excentricidade terminal, posicao, orientacao nao nula do pulso, plano e
  quantidade de amostras nos cinco modelos.

## Singularidade, excentricidade e espaco de trabalho

- Cadeias abertas usam `sigma_min(J)` como indicador principal. A partir
  do limiar configurado, o planejador sinaliza a amostra e aplica DLS nos
  modelos de 3 GL quando resolve velocidade/aceleracao por Jacobiano.
- Os testes incluem configuracoes proximas da extensao total de SCARA e
  RRR, para conferir que a singularidade e sinalizada sem apagar os dados
  de trajetoria ou comparacao.
- `e1`, `e2`, `e3` e `eTCP` do RRR entram na FK, IK, Jacobiano e na nuvem
  do espaco de trabalho; o verificador compara o modelo nominal contra o
  modelo com deslocamentos locais.
- O espaco das versoes 4/6 GL e apresentado como corte translacional com
  a postura do pulso fixa. O espaco completo inclui orientacao e, por
  isso, possui mais de tres dimensoes.

## Correcao aplicada nesta revisao

No modo com pulso, as matrizes `T01`, `T12` e `T23` exibidas na interface
eram reconstruidas pelas diferencas entre pontos. Isso preservava a
posicao, mas omitia as rotacoes. Elas agora sao reconstruidas pelas mesmas
transformacoes cinemáticas do planejador. A matriz `T_PT` exibida e a
matriz terminal calculada pelo planejador.

Os atalhos antigos (`app_antropomorfico`, `app_cadeias_abertas` e
`simulador_6gl`) foram unificados como atalhos da interface atual, evitando
abrir uma GUI antiga com comportamento divergente.

As interfaces passaram a usar uma hierarquia visual comum: botoes de
simulacao, parada e espaco de trabalho possuem cores funcionais moderadas,
e os eixos usam tema explicito de alto contraste para manter a leitura no
MATLAB Desktop e no MATLAB Online.

## Validacao pendente no MATLAB

Esta revisao foi feita sem executar MATLAB neste computador. Antes de usar
em aula, execute na pasta do pacote:

```matlab
verificar_codigo_simulador
verificar_simulador_robotica
```

Esses comandos devem terminar sem apontamentos do `checkcode` e sem erros
de `assert`. Se algum teste falhar, o texto mostrado informa exatamente o
modelo e o contrato que precisa ser revisto.
