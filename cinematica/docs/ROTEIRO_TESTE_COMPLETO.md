# Roteiro de aceitação do simulador de cinemática

Este roteiro verifica os casos escolhidos; não prova ausência universal de
bugs nem viabilidade de toda tarefa. Não mudar tolerâncias para aprovar.

## 1. Conferência automática sem abrir os apps

Fechar primeiro as janelas do simulador e do workspace. Na pasta do projeto:

```matlab
clear functions
rehash
diary(fullfile(pwd,'conferencia_matlab.txt'))
try
    diagnosticar_compatibilidade
    verificar_codigo_simulador
    verificar_simulador_robotica
    verificar_layout_responsivo
catch ME
    fprintf(2,'%s\n',getReport(ME,'extended','hyperlinks','off'));
    diary off
    rethrow(ME)
end
diary off
```

Esperado: checkcode sem apontamentos; verificação global concluída; contratos
de layout conferidos. O layout padrão não abre aplicativos nem valida o
renderer. Se falhar, preservar log e MAT do caso; não executar o restante
como se estivesse aprovado. Nome do log pode ser alterado para não anexar
várias sessões no mesmo arquivo.

## 2. Passagem pelos 11 modos da interface

Abrir `app_simulador_robotica`. Testar um app por vez e fechar o anterior
antes do seguinte. Para restaurar geometria serial padrão, selecionar outro
tipo e voltar ao desejado; “Restaurar padrão deste robô” no modo com pulso
restaura parâmetros do pulso, não todos os dados. Selecionar explicitamente
Tipo de tarefa = No plano e percurso Reta; conferir também o plano e os pontos.
Trocar o modelo não deve ser confundido com restaurar toda a tarefa.

| Família | Sem pulso | Com pulso |
|---|---|---|
| PPP | 3 GL | 4 GL, somente yaw solicitado |
| Cilíndrico RPP | 3 GL | 6 GL |
| Esférico RRP | 3 GL | 6 GL |
| SCARA | 3 GL | 4 GL, somente yaw solicitado |
| Antropomórfico RRR | 3 GL | 6 GL XYX |
| Stewart | — | 6-UPS, 6 GL |

Usar tarefa padrão correspondente a cada modelo. Nas cadeias abertas,
começar com quíntico, 20 s e 200 intervalos. Na Stewart, 20 s e 201 amostras
produzem a mesma resolução temporal. Desativar ajuste automático de duração
para comparar tempos; se habilitado, registrar o tempo efetivo do Resumo.
No RRR, testar também “Exemplo afastado da base” e o atalho “RRR compacto:
escala UR3e + exemplo”. Estes substituem explicitamente plano e percurso;
não são apenas uma mudança de câmera.

Para cada execução:

- Conferir GL, unidades, pose/ramo, número de pontos e mensagem final.
- Comparação desejada × FK; erros de posição e orientação no modo com pulso.
  Em 3 GL, orientação exibida não é referência 6D controlada.
- q/dq/ddq sem saltos no caso regular de reta quíntica; início/fim de dq e
  ddq próximos de zero, admitindo erro de diferenciação numérica.
- Erros não precisam ser 1e-16 em todos os solvers: os testes usam tolerâncias
  explícitas por caso. No log nativo recebido PPP/RPP com pulso tiveram erros
  da ordem de 1e-6 m. Verificar em conjunto com limites, status e Jacobiano.
- Singularidade: mínimo de sigma, máximo de condição e eventuais alertas;
  checar também centro do pulso, não apenas TCP. Não aprovar automaticamente
  uma curva suave que exija velocidades muito grandes.
- Matrizes, Jacobianos, elos/pontos, centros de massa e Resumo sem erro ao abrir.
- Salvar um MAT de referência serial; carregar e recalcular. Na Stewart,
  verificar Exportar MAT, sem presumir botão de importação equivalente.

## 3. Percursos, superfícies e referenciais

A suíte numérica já cobre os catálogos; o ensaio manual confirma os controles.
Em uma pequena região alcançável do PPP, percorrer os 12 itens do catálogo:
reta, Bézier, reta-parábola-reta, polilinha, spline C2, polilinha com paradas,
arco, círculo, elipse, triângulo, quadrado e hexágono. Testar lista, CSV/XLSX
com unidades em metros e marcação pelo mouse. Não exigir suavidade C2 em
quinas de polilinha ou aceleração contínua em LSPB.

Mudar Tipo de tarefa para Superfície e passar pelas cinco geometrias. Usar
superfícies pequenas em torno de um ponto já alcançado, sem sair dos cursos.
Conferir curva UV sobre a superfície, separação dos seletores, malha/normais
e rejeição de parâmetros inválidos. Repetir a navegação na Stewart dentro
de sua região local; uma superfície grande pode ser corretamente inviável.

Testar plano por normal/x, três pontos e Euler. Em Graus, [0 45 0] significa
inclinação de 45 graus; em Radianos usar [0 pi/4 0] para a mesma orientação.
Conferir z_F=0 nos percursos planares e transformação consistente para W.
Mover/rotacionar a base e conferir plano, robô e erros no mesmo referencial.

## 4. Casos adversos e condições do professor

Guardar a tarefa viável primeiro. Mudar uma condição por vez:

- Segundo elo RRR para 0,20 m: recalcular alcance; se o alvo cair no vazio
  interno, deve reprovar com causa, manter pose de análise e interromper trilha.
- Percurso pelo eixo da base: exigir alerta ou rejeição coerente; não exigir
  aprovação universal nem concluir que DLS foi usado só pela cor do gráfico.
- Limites articulares incompatíveis e destino fora da célula: rejeição persistente.
- Excentricidade local de 1 cm e outra orientação terminal: recalcular; pode
  mudar alcance e ramo. Não chamar toda reprovação de bug.
- Entrada malformada, NaN/Inf, três pontos colineares e superfície inválida:
  mensagem legível sem deixar cálculo preso ou figura impossível de fechar.
- Seletores ombro/cotovelo: ramos explícitos respeitados; automático pode
  escolher outra postura, preservando pose e continuidade quando viável.
- Assistência: com limites positivos informados em SI, ajuste de tempo deve
  preservar a geometria; proposta exige escolha explícita; restaurar retorna
  à tarefa original. Valores de teste não são limites certificados do fabricante.

Voltar à tarefa viável após cada rejeição e verificar que SIMULAR funciona.
Aumentar T não cria alcance nem remove a singularidade geométrica.

## 5. Resolução temporal e controles

No mesmo percurso regular, ajuste temporal automático desligado:

1. 20 s / 100 intervalos; depois 20 s / 200 e, se necessário, 400.
2. Comparar mesmas posições por fração do percurso, erro e picos de derivadas.
3. 40 s / 200 intervalos: q no mesmo s deve coincidir; dq aproximadamente
   metade e ddq aproximadamente um quarto dos valores em 20 s.

Não comparar gráficos apenas pela escala automática. Refinar não garante
solução em alvo inviável. Derivadas amortecidas perto de singularidade podem
não coincidir com diferenças finitas de uma trajetória analítica.

Durante a animação: pausar, continuar, reiniciar, reenquadrar, alternar abas,
modo foco e redimensionar. Fechar durante movimento e reabrir pela central:
sem callbacks em objetos apagados ou timers remanescentes do app fechado.
Se a interface travar, interromper o teste e preservar o log; não apagar
arquivos com figuras abertas.

## 6. Workspace e aceitação

Abrir workspace em cada família, incluindo pulso e Stewart. Vistas 3D/2D
lado a lado; corte e projeção distintos; seleção XY/XZ/YZ; controles e rodapé
acessíveis com rolagem em janela pequena. Alternar casca, amostras e robô;
reenquadrar, redimensionar, fechar e abrir novamente sem aviso SizeChangedFcn.

Aprovação desta rodada = suíte automática concluída + casos manuais registrados
com configuração, resultado, máximos de erro, métricas de singularidade,
limites, screenshot e MAT quando houver. Uma rejeição corretamente explicada
é sucesso no teste adverso; não deve ser forçada a virar trajetória aprovada.
