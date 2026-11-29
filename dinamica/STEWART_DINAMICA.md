# Dinâmica da plataforma de Stewart

## Modelo e uso

Esta é uma rotina numérica de dinâmica para uma Stewart ideal **6-UPS**, com seis atuadores axiais e seis graus de liberdade da plataforma. Os pontos de fixação são configuráveis, inclusive fora de planos. Como não foram fornecidos dados reais, `parametros_stewart` contém uma geometria ilustrativa.

**Hipóteses:** plataforma e corpos das pernas rígidos; articulações ideais. O padrão mantém pernas sem massa. A opção **Atuadores → Massas e inércias das pernas** acrescenta cilindro, haste e inércia refletida da transmissão por perna. [Modelo ampliado, parâmetros e exemplo didático](../docs/STEWART_PERNAS_INERCIA.md). Os dados do corpo principal continuam sendo somente da plataforma/carga rígida; não some a massa das pernas nesse campo.

Abra pelo botão **Stewart (6 GDL)** em `app_dinamica`, ou execute:

```matlab
app_stewart
```

![Interface da Stewart](interface_stewart.png)

Não exige toolboxes nem modelo 3D. A janela principal usa controles tradicionais; o editor de pernas usa uifigure. A tela divide **entradas** e **resultados**:

- **Estado:** pose, velocidades e acelerações da plataforma; forças axiais para o modo direto. A coluna não usada pelo modo fica bloqueada para edição.
- **Fixações:** cada linha liga um ponto da base a um ponto local da plataforma.
- **Corpo:** massa, centro de massa, tensor no CM e gravidade.
- **Cargas:** uma força e um momento livre externos, com ponto de aplicação local editável.
- **Atuadores:** atrito viscoso, molas, esforços Qdis, limites de comprimento e editor das propriedades das pernas.

**Inversa** calcula as seis forças para o movimento informado. **Direta** calcula a aceleração para as seis forças informadas. Os resultados aparecem em **Resumo**; matrizes M e C, parcelas das forças e conferência da cadeia fechada têm abas próprias. Uma edição apaga resultados anteriores e bloqueia exportação até novo cálculo. Arraste divisórias ou use a rolagem das tabelas para ampliar valores.

`Exportar .MAT` salva `resultado` e `configuracao`, sem expressões simbólicas:

```matlab
load('resultado_stewart.mat','configuracao','resultado')
app_stewart(configuracao)
```

## Convenções e parâmetros

Unidades SI. Pose `q=[x;y;z;roll;pitch;yaw]`, ângulos em radianos, orientação `R=Rz(yaw)*Ry(pitch)*Rx(roll)`. As três últimas componentes de `dq` são derivadas desses ângulos, **não** componentes da velocidade angular. O código constrói `omega=E*dq(4:6)`.

`p.base` e `p.plataforma` são matrizes 3 x 6, um ponto por coluna, nos eixos da base e da plataforma respectivamente. O usuário define o pareamento por colunas. `q(1:3)` posiciona a origem da plataforma na base; `p.cm` é local à plataforma.

`p.inercia` é o tensor 3 x 3 em relação ao CM, expresso nos eixos locais da plataforma. Os termos fora da diagonal são elementos do tensor, incluindo seus sinais. É transformado para o referencial global com `R*I*R'`. Não é calculado automaticamente ao mudar geometria, massa ou centro de massa.

A carga tem `forca` e `momento` globais, e `ponto` local à plataforma, todos vetores coluna 3 x 1. O momento é um binário livre adicional ao momento gerado pela força no ponto indicado. Uma carga rígida transportada pode ser incorporada à massa/CM/inércia; não duplique seu peso também como força externa.

`f_i>0` empurra a plataforma, na direção da base para a fixação superior. Qdis tem a mesma convenção de esforço aplicado ao atuador. Um esforço resistivo satisfaz `Qdis_i*dl_i<=0`. Atrito estático/Coulomb pode ser fornecido explicitamente em Qdis; a rotina não resolve automaticamente aderência. O viscoso `b_i*dl_i` é tratado separadamente. A mola usa energia `k_i*(l_i-l0_i)^2/2`, sem pré-carga adicional. Limites são de comprimento absoluto, não extensão relativa.

## Formulação

Para a perna i, com fixações B e A:

```text
v_i = posicao + R*A_i - B_i
l_i = ||v_i||; u_i = v_i/l_i
dl = J*dq; ddl = J*ddq + dJ*dq
```

Se `Jc` é o jacobiano da velocidade do CM e `W=[0 E]`, a matriz de massa é:

```text
M = m*Jc'*Jc + W'*(R*Icm*R')*W
K = dq'*M*dq/2
P = -m*g'*pCM + soma(k_i*(l_i-l0_i)^2/2)
G = gradiente(P)
h = C*dq = H1 + H2
```

C é obtida pelos símbolos de Christoffel da matriz M. H1 reúne velocidades ao quadrado; H2 reúne produtos cruzados. As derivadas de M e J usam complex-step num núcleo algébrico analítico; os parâmetros externos devem ser reais. Esta implementação não depende de diferenças finitas para calcular as forças.

```text
M*ddq + h + G = J'*(f - b.*dl + Qdis) + Qext
f = (J')\(M*ddq + h + G - Qext) + b.*dl - Qdis
```

Na aba **Termos**, todas as parcelas são convertidas para as forças das pernas, em N; a soma de cada linha é f_i. M e C são matrizes das coordenadas da plataforma, não do espaço dos comprimentos. M contém unidades mistas: blocos de translação kg, acoplamento kg*m e rotação kg*m².

## Cadeia fechada e quadro do professor

Use coordenadas redundantes `y=[q;l]`:

```text
phi(y) = l_geometrico(q) - l = 0
Jphi = [J -I]
Jphi*dy = 0
Jphi*ddy = -dJphi*dy
```

`restricoes_stewart(p,q,dq,l,dl)` permite verificar comprimentos e velocidades medidos/informados, retornando phi, Jphi, dJphi, velocidade e gamma. No estado construído pelo modelo, os comprimentos são calculados da pose e satisfazem phi por construção; isso não constitui uma medição independente.

`dinamica_direta_stewart` chama o mesmo resolvedor `dinamica_com_restricoes` usado para a formulação do quadro:

```text
[ Mredundante  Jphi' ] [ ddy    ] = [ esforcos - h - D - G ]
[ Jphi        0     ] [ lambda ]   [ -dJphi*dy            ]
```

`Mredundante=blkdiag(M,zeros(6))`: M já inclui a energia das pernas/transmissão quando habilitadas, reduzida às coordenadas q. O bloco zero corresponde a l redundante, cuja energia não deve ser contada novamente. O sistema completo é 18 x 18 e pode ser invertível mesmo com esse bloco de massa singular. Com esta convenção, a força de restrição é `-Jphi'*lambda` e `lambda=-f+b.*dl-Qdis`. As molas foram representadas pelo potencial em q; portanto lambda não é, em geral, o negativo da força de comando f. Não confundir os multiplicadores com as reações completas de juntas reais.

## Uso sem interface

```matlab
p = parametros_stewart();
q = [0;0;0.8;0;0;0];
dq = zeros(6,1); ddq = zeros(6,1);
carga = struct('forca',[0;0;-10], ...
               'momento',[0;0;0], 'ponto',[0.1;0;0]);
Qdis = zeros(6,1);
s = dinamica_stewart(p,q,dq,ddq,carga,Qdis);
s.forcas
s.M
s.C
[a,s_direta,lambda,info] = dinamica_direta_stewart(p,q,dq,s.forcas,carga,Qdis);
c = restricoes_stewart(p,q,dq,s.comprimentos,s.velocidades);
```

Não há cinemática direta iterativa a partir de seis comprimentos: a pose é entrada da dinâmica. Não há integração temporal, correção de deriva, controlador ou trajetória nesta etapa. São rejeitadas singularidades de Euler, geometria com J mal condicionado, tensores inválidos e comprimentos fora do curso. Não são avaliados colisões, limites angulares das juntas, flambagem ou saturação de força. O critério de condicionamento usa as unidades SI da formulação; não é um indicador universal de desempenho.

## Verificação executada

```matlab
testar_stewart
 testar_interface_stewart
```

Passaram no Octave 10.3/Qt: equilíbrio estático por expressão analítica, M simétrica e positiva, comparação com Newton–Euler independente de Christoffel, derivadas de geometria e potencial conferidas por diferenças finitas, identidade de energia, balanço de potência, decomposição de forças, 20 estados adicionais, dinâmica direta/inversa, resíduos do sistema aumentado, verificação de fechamento, rejeição de singularidades/dados inválidos e callbacks/exportação/releitura da interface. Registros em `resultado_stewart.txt` e `resultado_interface_stewart.txt`.

Newton–Euler confere o mesmo modelo reduzido; **não é um gabarito de livro específico da Stewart**. As fotos do quadro fornecem a formulação geral de cadeia fechada, não dados desta plataforma. Não havia MATLAB disponível para executar os testes nele; essa confirmação permanece pendente. O conteúdo MAT foi testado, mas o seletor nativo de arquivo não foi automatizado.

## Monitores e tamanho da janela

A janela abre limitada ao monitor e usa rolagem quando o conteudo nao cabe, preservando o tamanho das fontes. As abas nao abrem janelas adicionais. Veja [compatibilidade e resolucoes verificadas](COMPATIBILIDADE_INTERFACE.md).

## Consulta simbolica e explicacoes

A janela possui **Resolucao simbolica** e **Entenda os termos**. O modo simbolico mostra o sistema J transposto*f=Q_requerido com parametros livres, sem expandir a inversa simbolica da geometria geral. Nao substitui os dados nem as forcas numericas da tela. Veja [o guia dos modos](MODO_SIMBOLICO_E_TERMOS.md).
