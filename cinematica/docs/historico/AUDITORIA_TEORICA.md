# Auditoria teórica — Simulador de Robótica

Revisão baseada nos capítulos 1 a 5 fornecidos para a disciplina e nos arquivos MATLAB deste pacote.

## O que está coerente com a teoria e implementado

- **Referenciais, posição e graus de liberdade:** o programa separa a célula `{W}`, a base `{0}` e o plano de trajetória `{F}`. Nos modelos de cadeia aberta de 3 GL, a trajetória controla a **posição** do ponto terminal; não promete uma orientação arbitrária de 6 GL. A Stewart trata posição e orientação da plataforma por seis variáveis de pose.
- **Cinemática:** há transformações homogêneas, cinemática direta, cinemática inversa compatível com cada arquitetura, limites articulares e excentricidade/ponto terminal. A aba de matrizes apresenta as transformações utilizadas.
- **Velocidades e acelerações:** o planejador calcula `q`, `dq`, `ddq`, velocidades/acelerações lineares e angulares, Jacobianos linear e angular, e `Jdot`. A relação usada é a cinemática diferencial: `v = J_L*dq` e `a = J_L*ddq + Jdot_L*dq`.
- **Singularidade e alcance:** o programa diferencia pose fora do alcance de perda de posto do Jacobiano. Para Jacobianos quadrados, `det(J)=0` é um critério analítico; `cond(J)` e `sigma_min(J)` são indicadores numéricos usados na simulação.
- **Planejamento:** caminho geométrico e perfil temporal são entradas independentes. Os caminhos visíveis são reta, polilinha por pontos, arco por três pontos e circunferência, todos no plano `z_F=0`. Os perfis são cúbico, quíntico, sétimo grau e LSPB (parábola–reta–parábola). O programa usa `N` intervalos para obter `N+1` amostras.
- **Dados por pontos:** a polilinha aceita uma matriz de pontos `[x_F y_F z_F; ...]`, importação de três colunas e seleção por cliques no plano 2D.

## Delimitações importantes para apresentar corretamente

- O Capítulo 4 fundamenta dinâmica, forças, torques e inércias. Neste projeto, massas e centros de massa são dados geométricos/de distribuição de massa; **não** há ainda o modelo dinâmico completo `M(q)*ddq + C(q,dq)*dq + g(q) = tau`, nem dimensionamento de motores.
- O perfil de sétimo grau é uma extensão matemática válida para tornar as condições de contorno mais suaves. Os perfis diretamente alinhados às formas clássicas discutidas no material são cúbico, quíntico e LSPB. Maior ordem não reduz vibração por si só: aumentar o tempo e reduzir descontinuidades de derivadas tende a reduzir picos e excitação do sistema.
- Arcos, circunferências e polilinhas atendem às anotações de aula/enunciado como extensões do planejamento cartesiano. O capítulo de planejamento é a base para percurso e perfil temporal; ele não substitui a definição geométrica específica de cada curva.
- Uma polilinha preserva os pontos e os trechos retos. Em seus vértices, a direção tangente muda de forma descontínua; para suavidade de velocidade entre trechos seria necessário interpolação/"blending" adicional.
- A cinemática direta numérica da Stewart é resolvida internamente por
  iterações de Gauss–Newton amortecidas (DLS), sem depender de `fsolve` ou
  do Optimization Toolbox. Como todo método iterativo, a qualidade da
  recuperação depende da geometria, dos limites e da tolerância
  configurada; ela deve ser verificada pelos gráficos de comparação e
  erro do próprio programa.

## Como verificar antes da apresentação

No Command Window, dentro desta pasta, execute:

```matlab
diagnosticar_compatibilidade
verificar_codigo_simulador
verificar_simulador_robotica
app_simulador_robotica
```

Os dois verificadores são a confirmação executável no MATLAB da instalação que será usada na apresentação.
