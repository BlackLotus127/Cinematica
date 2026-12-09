# Primeiro trabalho: cinemática direta e inversa

## Escopo e evidência

Esta entrega retira dinâmica e integração, conforme o recorte informado pelo aluno.
O plano v2, páginas 1 e 3, exige direta/inversa e relatório para os manipuladores
simples e prioriza a orientação diferencial da ferramenta. As etapas de dinâmica,
controle e Simulink de Stewart/antropomórfico pertencem a outro escopo.
Os documentos antigos desta pasta registram revisões anteriores; não são um
certificado de execução da versão atual.

## Convenção comum

Vetores coluna; transformações homogêneas T_AB levam coordenadas de B para A.
T_WT=T_W0*T_03*T_3pulso*T_pulsoT. A ferramenta com pulso possui deslocamento
local d=[l_p+l_e;0;0]+e_TCP. Logo p_T=p_3+R_T*d e o centro desejado é
p_3d=p_Td-R_Td*d. O alvo não deve ser usado diretamente como centro do pulso.
R_y positivo inclina o eixo x para z negativo. Esse sinal é parte da convenção,
não um defeito a corrigir apenas porque o braço aparenta subir ao contrário.
As excentricidades e1/e2/e3 pertencem aos referenciais locais dos respectivos elos.

## Cadeias nominais, sem excentricidades

Use l0 para a altura, a/b para comprimentos horizontais e r para alcance radial.
Os nomes correspondem aos valores de `cfg.l`, conforme a arquitetura.

| Modelo | Transformação até o fim do braço | Posição |
|---|---|---|
| PPP | Tx(q1) Ty(q2) Tz(q3) | [q1,q2,q3] |
| Cilíndrico | Rz(q1) Tz(l0+q2) Tx(q3) | [q3 cos(q1),q3 sin(q1),l0+q2] |
| Esférico | Rz(q1) Tz(l0) Ry(q2) Tx(a+q3) | [r cos(q1)cos(q2),r sin(q1)cos(q2),l0-r sin(q2)] |
| SCARA | Rz(q1) Tz(l0) Tx(a) Rz(q2) Tx(b) Tz(q3) | [a cos(q1)+b cos(q1+q2),a sin(q1)+b sin(q1+q2),l0+q3] |
| RRR | Rz(q1) Tz(l0) Ry(q2) Tx(a) Ry(q3) Tx(b) | [cos(q1)rho,sin(q1)rho,l0-a sin(q2)-b sin(q2+q3)] |

No RRR, rho=a cos(q2)+b cos(q2+q3). Os eixos móveis são X/Y/Z
prismáticos no PPP; Z rotativo e Z/X prismáticos no cilíndrico; Z/Y rotativos
e X prismático no esférico; Z/Z rotativos e Z prismático no SCARA; Z/Y/Y
rotativos no RRR. Eixos locais transformados para a base mudam com as juntas
anteriores. A tríade na extremidade do elo não implica que toda junta gire em z.

## Inversa nominal e ramos

Aplicar primeiro o recuo da ferramenta no modo com pulso.

- PPP: q=p.
- Cilíndrico: q1=atan2(y,x), q2=z-l0, q3=hypot(x,y), no ramo radial positivo.
- Esférico: h=hypot(x,y), v=l0-z; q1=atan2(y,x),
  q2=atan2(v,h), q3=hypot(h,v)-a, no ramo radial positivo.
- SCARA: c2=(x²+y²-a²-b²)/(2ab); q2=±acos(c2),
  q1=atan2(y,x)-atan2(b sin(q2),a+b cos(q2)); q3=z-l0.
- RRR: para cada ramo de ombro, escolher rho=±hypot(x,y) e q1 coerente;
  v=l0-z; c3=(rho²+v²-a²-b²)/(2ab); q3=±acos(c3),
  q2=atan2(v,rho)-atan2(b sin(q3),a+b cos(q3)).

Rejeitar |c|>1 além da tolerância numérica. Nas singularidades, conservar a
coordenada livre anterior quando possível. Não trocar de ramo para esconder
uma falha. Para offsets não nulos, conferir a inversa contra a direta completa;
as fórmulas acima são referências nominais, não soluções gerais com offsets.
No pulso, resolver R_3T=R_03' R_0Td na sequência física configurada (RRR: XYX).
PPP/SCARA possuem só um eixo adicional Z e não realizam qualquer rotação 3D.

## Referencial da tarefa e da ferramenta

No modo Superficie, a derivada geométrica dp/ds fornece a tangente, inclusive
quando ds/dt=0 no início/fim. Com normal unitária n, definir:

```
x_T = -n
z_T = normalize(t - x_T*(x_T' * t))
y_T = normalize(cross(z_T,x_T))
z_T = cross(x_T,y_T)
R_0Td = [x_T y_T z_T]
```

A escolha de x para aproximação respeita o eixo de extensão já usado pelo modelo.
Assim a haste não fica tangente quando deveria aproximar-se normalmente da superfície.
Não confundir a tríade da trajetória com a tríade física: uma montagem real em outro
eixo exigiria transformação fixa calibrada entre flange e ferramenta.
Normal e tangente são transformadas de F para 0 antes de formar R.
Em paradas geométricas, consulta-se a tangente unilateral do percurso; se ela
não existir, conserva-se a tangente anterior projetada quando possível ou rejeita-se.
Cantos podem exigir mudança abrupta de orientação: o limite de passo articular
continua ativo. Para movimento suave, usar caminho suave ou tratar a transição
explicitamente; refinar amostras não torna um canto geometricamente suave.

## Desenho, movimento e limites

O SCARA agora inclui o pedestal vertical antes do primeiro braço horizontal.
Isso corrige uma ligação diagonal no desenho sem adulterar a direta/inversa.
Os marcadores das juntas continuam nos pontos calculados, não no novo vértice visual.
As tríades TCP e Desejado usam transformações distintas; em 3 GL não se desenha
uma orientação desejada que o planejador não controla.

Comprimentos rígidos, cursos prismáticos, limites rotativos e continuidade são
restrições cinemáticas. Poses rejeitadas mantêm a configuração anterior e registram
erro; não representam uma trajetória executável. A animação é de elos simplificados,
não de um CAD com juntas, carenagens, colisões e atuadores certificados.
Não foram alterados eixos de juntas sem evidência de erro na convenção matemática.

## Relatório e validação a concluir no MATLAB

Para cada arquitetura, incluir diagrama dos eixos, medidas e limites; deduzir as
matrizes acima; desenvolver todos os ramos da inversa; explicar singularidades;
apresentar um caso válido, um fora do alcance e um próximo de singularidade.
Comparar direta(inversa(alvo)) com posição e orientação pedidas. Mostrar q(t),
erros, comprimentos dos elos e ausência de saltos. Para 3/4 GL explicar quais
componentes de orientação não são controladas. Esses resultados devem vir da
execução, não de uma afirmação de que todo manipulador já foi validado.

Nesta revisão, o parser/lint MATLAB foi executado nos arquivos alterados.
A função de construção do referencial recebe teste nativo sem GUI integrado em
`verificar_simulador_robotica`. A suíte completa e a animação 2D/3D precisam ser
executadas em MATLAB R2019b+; este ambiente não possui MATLAB/Octave instalado.
