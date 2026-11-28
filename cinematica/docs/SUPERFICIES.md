# Superficies da tarefa

A foto do quadro fornecida pela usuaria confirma cinco casos: esfera,
calota, superficie qualquer, elipsoide e toroide. Foram integrados como
**curvas parametrizadas sobre superficies**, nas cadeias abertas 3/4/6 GL
e na Stewart, preservando os caminhos planares.

## Uso

1. No seletor **Tipo de tarefa**, acima das abas de entrada, escolha
   **Sobre superficie**. O percurso planar fica inativo.
2. Na aba **Superficies**, escolha **Tipo de superficie** e configure os
   parametros. Esse seletor contem somente os cinco casos; os controles sao criados
   somente ao abrir essa aba, preservando o fluxo de abertura anterior.
3. Configure o referencial {F}, geometria/limites do robo, orientacao
   desejada, perfil temporal e tempo como antes. Agora {F} e o referencial
   de suporte da superficie: sua normal de origem nao precisa coincidir
   com a normal local da superficie.
4. Execute **SIMULAR**. A curva inteira amostrada passa pela IK, limites,
   excentricidades, alcance, celula e indicadores de singularidade existentes.

Pi/Pf/C dos caminhos planares nao definem a nova curva. A curva e
`p_F(s)=S(u(s),v(s))`, com `UV(s)=UV_inicial+s*(UV_final-UV_inicial)`.
Valores angulares sao radianos. Nao escreva `pi` nos campos numericos:
use seu valor numerico. `pi` e permitido dentro das expressoes livres.
Aumentar u por varias voltas pode gerar uma helice/espiral sobre a superficie;
essa curva nao cobre automaticamente toda a area nem promete espacamento
uniforme entre passadas. u,v lineares tambem nao garantem velocidade linear
constante do TCP. O perfil temporal continua independente.

## Parametrizacoes em {F}, relativas ao centro C

| Caso | Equacao S(u,v)-C | Dimensoes e intervalo |
|---|---|---|
| Esfera | `[r*sin(v)*cos(u); r*sin(v)*sin(u); r*cos(v)]` | Primeiro raio r; u periodico, v em [0,pi]. v e colatitude, medida a partir de +z_F. |
| Calota | Mesma esfera, restrita em v | Raio r; abertura alpha em (0,pi]; v em [0,alpha]. Altura correspondente h=r*(1-cos(alpha)). |
| Elipsoide | `[a*sin(v)*cos(u); b*sin(v)*sin(u); c*cos(v)]` | Tres semieixos positivos a,b,c; v em [0,pi]. |
| Toroide | `[(R+r*cos(v))*cos(u); (R+r*cos(v))*sin(u); r*sin(v)]` | Primeiro raio R maior que segundo raio r, ambos positivos; u,v periodicos. Toro de anel, sem autointersecao. |
| Livre | `[x(u,v); y(u,v); z(u,v)]` | Expressoes editaveis relativas ao centro; dominio UV finito e ordenado. |

Sempre informe tres valores em Raios/semieixos; no toroide o terceiro
nao e usado, e na esfera/calota apenas o primeiro e usado. Todos devem
ser positivos. Centro e dimensoes sao metros; angulos nao acompanham
o seletor de unidade angular das juntas, pois os campos dizem radianos.
Na superficie livre o dominio e `[umin umax vmin vmax]`. Seus parametros
podem ter unidades proprias, conforme a parametrizacao escolhida.

A superficie livre aceita aritmetica e `sin`, `cos`, `tan`, `asin`, `acos`,
`atan`, `atan2`, `sqrt`, `abs`, `exp`, `log`, `sinh`, `cosh`, `tanh`, `min`,
`max`, com u,v escalares e pi. Nomes externos, comandos, atribuicoes e
valores complexos/nao finitos sao rejeitados. A superficie deve ser regular
e suficientemente suave no percurso; aceitar a expressao nao comprova
suavidade global. Normais degeneradas ao longo da curva sao rejeitadas.

## Exemplo editavel de superficie livre

Centro `[0.30 0 0]`, dominio `[0 1 0 1]`, UV inicial `[0 0]`, final `[1 1]`:

```text
x(u,v) = 0.04*u
y(u,v) = 0.04*v
z(u,v) = 0.01*sin(pi*u)*sin(pi*v)
```

Isso define uma pequena superficie ondulada e um percurso diagonal sobre
ela. Para Stewart, o centro inicial do painel e `[0 0 0]`, relativo a
O_F, para manter o exemplo junto da pose central da plataforma. Centro
inicial e exemplos nao sao certificados para toda geometria modificada.

## Derivadas, normais e orientacao

Esfera/calota/elipsoide/toroide usam derivadas analiticas. Superficie livre
usa formulas de cinco pontos, inclusive unilaterais nas bordas, dentro do
dominio informado. A precisao depende da escala, frequencia e suavidade
das expressoes. A normal livre e orientada por `S_u x S_v`. As outras
quatro usam a normal geometrica externa, inclusive nos polos da esfera.

`v_0=R_0F*p_s*s_dot` e
`a_0=R_0F*(p_ss*s_dot^2+p_s*s_ddot)` preservam a regra da cadeia usada pelos
planejadores. Saidas `normal_superficie_F`, `normal_superficie_0` e
`normal_superficie_W` guardam as normais locais. Tangente e normal nos
extremos aparecem na documentacao da cadeia aberta.

**A orientacao do TCP e independente:** continua controlada pelos campos
Euler e pelo pulso ja existentes; seguir a superficie nao alinha
automaticamente uma ferramenta a normal. Robos de 3 GL continuam sem
controle arbitrario de orientacao. Um destino fora do alcance nao se torna
possivel por estar numa superficie, e DLS nao cria alcance.

## Visualizacao e custo

A malha de apoio de 25 x 19 vertices e criada uma vez por simulacao; nao
entra no ciclo de atualizacao dos quadros. Ela nao e a casca de workspace
nem um obstaculo de colisao. As vistas 2D sao projecoes e podem sobrepor
pontos diferentes de uma curva 3D. A classificacao cinemática refere-se as
amostras da curva; nao certifica todos os pontos da malha ou entre amostras.

## Verificacao e estado real

`verificar_superficies` integra a suite global e cobre as cinco geometrias,
derivadas, normais, fechamento periodico, malhas, expressoes/parametros
invalidos, restricao planar anterior e integracao PPP 3/4 GL. Os testes
existentes das cadeias abertas tambem incluem um trecho espacial em cada
uma das cinco arquiteturas, sem e com pulso. Esses testes MATLAB foram
escritos, **mas nao executados neste ambiente sem MATLAB**.

Executados aqui: parser/lint dos 51 M e conferencia de 300 conjuntos de
expressoes de derivadas/normais extraidas da fonte contra derivacao simbolica
em SymPy, alem de pesos de diferencas finitas nas bordas. Isso nao substitui
a execucao dos planejadores ou a validacao visual no MATLAB.

Atualize a pasta completa: ha duas novas funcoes compartilhadas e um novo
verificador; copiar somente a interface deixa dependencias ausentes.
