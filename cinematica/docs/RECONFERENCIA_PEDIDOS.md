# Reconferencia dos pedidos — 24/11/2026

> **Estado consolidado nesta conversa:** a usuária executou o checkcode completo
> e a suíte numérica até “todos os robôs passaram”, após a restauração do arquivo
> serial. A auditoria independente e o parser/lint dos 53 M foram repetidos.
> Para o estado atual, consulte [AUDITORIA_CONSOLIDADA.md](AUDITORIA_CONSOLIDADA.md)
> e [ROTEIRO_TESTE_COMPLETO.md](ROTEIRO_TESTE_COMPLETO.md).
> As seções abaixo preservam registros anteriores e suas pendências da época;
> não significam que a última execução numérica ainda esteja pendente.
> Inspeção visual permanece necessária; jerk de juntas/TCP e convenção de
> intervalos na Stewart são interpretações a confirmar.


> Revisao de 25/11/2026: correcoes diferenciais/continuidade 3 GL, orientacao
> e referencia mundial Stewart, avisos globais persistentes e teto de recursos.
> Ver AUDITORIA_CALCULOS_E_AVISOS.md. 53 M; execucao MATLAB ainda pendente.


> Atualizacao posterior em 24/11/2026: ajuste temporal uniforme, limites
> amostrados informados, busca limitada de alternativas com escolha explicita,
> comparacao/restauracao do pedido original e recorte Stewart implementados.
> Veja ASSISTENCIA_PLANEJAMENTO.md para uso, limites e testes. 51 arquivos M.
> Escalas PPP/SCARA receberam fontes oficiais; RPP/RRP/Stewart continuam
> didaticos. Execucao MATLAB/GUI e benchmark ainda pendentes.


Versao de codigo examinada: 6eca3cb, Robotica_cinematica. Base: notas
originais em Notas_conversa_antiga.txt, fotos e pedidos posteriores da
conversa, matriz CONFERENCIA_REQUISITOS.md e codigo atual. Esta conferencia
nao significa execucao de todos os arquivos no MATLAB. Nao ha MATLAB neste
ambiente; os PDFs dos cinco capitulos nao estao no checkout atual. Foram
consultadas as revisoes registradas, nao relidos os cinco PDFs nesta rodada.

## Pedidos localizados na fonte

| Pedido | Evidencia atual | Situacao e limite |
|---|---|---|
| Cinco cadeias abertas 3 GL, pulsos 4/6 GL e Stewart | tres planejadores, fk_cadeia_aberta, funcoes_stewart e interfaces | Presente; validacao da ultima copia no MATLAB pendente. |
| Plano por vetores, Euler, tres pontos, unidades e transformacoes W/0/F | interfaces, planejadores, testes de plano/Euler | Presente; convencao vertical adicional da cadeia aberta explicitada em CONTINUIDADE_RRR_3GL.md. |
| Separar reta/parabola de esfera/toroide | catalogo_trajetorias, dois seletores TipoTarefa e painel_superficie | Presente nas duas interfaces; 12 percursos e cinco superficies disjuntos. |
| Reta, varias retas, arco, circulo, variavel, figuras regulares; tabela/mouse | caminho_plano, lista/readmatrix/ginput nas duas interfaces | Presente; figuras regulares restritas a tres numeros de lados e spline livre nao periodica. |
| Esfera, calota, livre, elipsoide, toroide | caminho_superficie e painel_superficie | Curvas UV e malha de apoio presentes; nao cobre toda a superficie nem orienta automaticamente pela normal. |
| Mudar comprimentos e ombro/cotovelo no RRR 6 GL | seletores, planejar_rrr_robusto e planejar_manipuladores_6gl | Presente; ramo, alcance e limites podem impedir a tarefa. Comprimentos nao devem mover o caminho silenciosamente. |
| Singularidades, quadrantes, continuidade e excentricidades | atan2/candidatos, equivalentes limitados, SVD/DLS, offsets FK/J e testes | Presente com busca limitada; nao garante atravessar toda singularidade nem considera desalinhamentos angulares. |
| Colapso 3 GL com Euler [0 45 0] | planejar_antropomorfico_plano, testes e referencia Python | Correcao presente; execucao real do solver MATLAB e inspecao visual pendentes. |
| Reprovar vazio interno sem salto/trilha falsa | diagnosticar_alcance_rrr, pose anterior, NaN na trilha, status/log | Presente; falha da busca numerica nao prova inviabilidade global para offsets arbitrarios. |
| Propor alternativa para caso inviavel | aplicarCaminhoAfastado, diagnostico e busca de ramos | Parcial: atalho fixo/manual; nao ha gerador automatico de desvio ou de outra orientacao. |
| Reduzir velocidade proximo de singularidade | perfil temporal e inversoes examinados | Nao ha retiming automatico por condicionamento ou limites fisicos. Mudar velocidade de reproducao nao implementa esse recurso. |
| Casca apropriada por arquitetura e vistas 2D | superficies_workspace, visualizar_workspace, corte_malha_workspace | Presente: caixa/cilindro/anel/esfera quando hipoteses permitem; demais envoltorias amostradas. Stewart local com orientacao fixa. |
| Recortar plano na celula e contorno completo | desenharPlano usa poligono_plano_celula nas cadeias abertas | Parcial na familia completa: Stewart ainda desenha retangulo sem usar esse recorte. Conferir tambem enquadramento visual. |
| Referenciais que desapareceram, TCP/PPP final | seletor essenciais/completos, FK/transformacoes e referencia PPP | Estrutura presente; PPP final e sobreposicoes exigem conferencia visual. |
| Comparacao 3 GL/Stewart | enquadrar_comparacao e resolver_direta_stewart | Presente; Stewart recupera pose pelas pernas, nao so copia alvo. Testes reais pendentes. |
| Equacoes/Resumo/Ajuda organizados e aviso completo | painel_documentacao, areas rolaveis, formatacao de vetores e status | Presente estruturalmente; recorte em DPI/zoom real ainda precisa ser testado. |
| Fechar/pausar/reiniciar sem callbacks de objetos apagados | fechar_janela_segura, objeto_grafico_ativo e guardas/timers | Protecoes presentes; nao certificar ausencia de corrida sem runtime MATLAB. |
| Abertura/movimento leves e sem janela parcial | Visible off ate montagem, abas sob demanda, handles/cache e salto de quadros | Otimizacoes presentes; sem benchmark na instalacao da usuaria. |
| Reduzir arquivos sem perder recursos | 48 M, catalogo/painel/matematica/testes compartilhados | Nao removidos arquivos por contagem; nao ha evidencia de que mesclar arquivos melhore desempenho. |
| Dimensoes apoiadas em datasheets | referencias_bancada e referencia_dimensional_rrr | Parcial: escala UR5e referenciada; outros modelos sao hipoteses didaticas identificadas. Nao sao todos modelos comerciais. |
| Cinematica separada de dinamica | checkout Robotica_cinematica | Nenhuma migracao de arquivos feita nesta revisao. Dinamica/torques nao fazem parte deste programa. |

## Resultados repetidos aqui

- Parser MISS_HIT e lint: 48 arquivos, sem apontamentos dessas ferramentas.
- Auditoria independente: 28 contratos de fonte, 1000 casos RPR, 200
  referencias de offsets/J, 101 poses Stewart, 300 referencias de derivadas
  superficiais, PPP, agendamento visual de referencia e dois casos RRR Euler.
- Catalogos e implementacoes de percursos conferidos na fonte.
- Nao executados: checkcode, suite MATLAB, fluxo GUI, timers reais ou benchmark.

## Pendencias de implementacao, distintas de testes

1. Alternativa automatica de caminho/orientacao e retiming automatico nao
   estao implementados. A descricao anterior como estrategia foi proposta,
   nao confirmacao de que ja funcionavam no programa.
2. Recorte do plano na celula ainda nao foi uniformizado na Stewart.
3. Stewart usa N amostras, cadeias abertas N intervalos; jerk e do perfil,
   nao automaticamente cartesiano/articular.
4. Biblioteca industrial de todas as arquiteturas, restricoes passivas
   completas, colisao e limites fisicos de velocidade/aceleracao ausentes.
5. Figuras com numero arbitrario de lados, curva livre periodica, cobertura
   de area e orientacao automatica pela normal sao extensoes ausentes;
   nao estao demonstradas como exigencias adicionais do professor.

Conclusao: ha cobertura ampla dos pedidos, mas nao cobertura integral nem
aprovacao da versao atual no MATLAB. Os pontos acima nao devem ser ocultados
por mensagens de verificadores ou pela aprovacao de uma copia anterior.
