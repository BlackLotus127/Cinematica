# Stewart: pernas com massa e inércia

O modelo numérico 6-UPS agora permite plataforma rígida + **12 corpos rígidos**
(seis cilindros e seis hastes), além da inércia equivalente das transmissões.
O modelo ideal anterior continua sendo o padrão e o fallback de MATs antigos.
Não houve alteração na trajetória nem nas fixações transmitidas pela cinemática.

## Usar sem dados reais

Na dinâmica integrada da Stewart:

1. Em **Dados físicos**, informe massa/CM/tensor da plataforma ou aplique a
   **Hipótese didática explícita**. Para Stewart, essa hipótese é disco fino
   uniforme: raio = maior norma dos pontos locais de fixação; CM na origem.
2. Na aba **Pernas e atuadores**, clique **Preencher exemplo DIDÁTICO**.
3. Volte a Dados físicos e calcule amostra ou trajetória inteira.
4. Consulte esforços, M/C, energia e erro Newton–Euler; exporte o MAT.

Na dinâmica independente: **Atuadores → Massas e inércias das pernas…**;
aplique as propriedades no editor e recalcule. A consulta simbólica da Stewart
continua sendo do modelo **com pernas ideais**, indicada no botão; não inclui
os novos corpos e não é uma equação simbólica do modelo ampliado.

O exemplo é uma hipótese explícita, não uma máquina comercial identificada:

| Corpo por perna | Massa | Raio | Comprimento | CM axial local |
|---|---:|---:|---:|---:|
| Cilindro inferior uniforme maciço | 0,45 kg | 18 mm | 0,55 × l inicial | +L/2 |
| Haste superior uniforme maciça | 0,25 kg | 10 mm | 0,55 × l inicial | −L/2 |

Para cada corpo: Ixx=Iyy=m(3r²+L²)/12; Izz=mr²/2. O cilindro inferior se
posiciona a partir da fixação na base; a haste a partir da fixação superior.
A referência z de ambos aponta da base ao topo. A superposição inicial de
10% é geométrica ilustrativa; não certifica o encaixe físico para todo o curso.
O usuário deve revisar cursos/segmentos e montar seu mecanismo quando houver
especificações reais. Não se redimensiona CM/tensor quando a perna se estende.

A transmissão didática usa Jmotor=2e−6 kg·m² e avanço de fuso=0,01 m/volta:
mu=Jmotor(2pi/avanço)² ≈ 0,789568 kg por atuador. Isso é **inércia refletida**,
não massa gravitacional: não acrescentar seu peso em G. Rotores/engrenagens
físicos que precisem de peso devem estar incluídos nos corpos apropriados.
O exemplo não reproduz fabricante; valores podem ser substituídos integralmente.

## Mecânica e dados

`p.pernas` / `resultado.fisica.pernas` contém:

- `ativo`: logical; false corresponde ao modelo ideal.
- `massas`: 6×2 kg (colunas cilindro, haste).
- `cm`: 3×6×2 m, eixos locais dos corpos.
- `inercias`: 3×3×6×2 kg·m², tensores completos e constantes no CM.
- `referenciasU`: 3×3×6, rotações fixas de montagem das universais em {0}.
- `massaRefletida`: 6×1 kg; zero para transmissão sem inércia equivalente.
- `descricao`: origem/hipótese dos dados, preservada na exportação.

A interface permite editar os tensores completos e usa Euler ZYX **radianos**
para as referências fixas U. Não confundir esses ângulos com a orientação
variável da perna ou com os ângulos da plataforma.

A universal é definida por Rleg=Rref Rx(alpha) Ry(beta), com z alinhado à perna.
A prismática não permite rotação relativa entre haste e cilindro; a esférica
superior é ideal. A velocidade angular inclui as duas rotações da universal,
inclusive sua componente ao longo da perna: não se aproxima simplesmente por
u×du. O chart é singular quando o eixo da perna se alinha ao primeiro eixo da
montagem U; esse caso gera erro explícito, sem continuar com forças inválidas.

Para A_i=p+R P_i e B_i fixo:

- u=(A−B)/l; Ju=(I−uuᵀ)JA/l.
- CM inferior=B+Rleg c_inf; CM superior=A+Rleg c_sup.
- Cada corpo acrescenta m JcmᵀJcm + Wᵀ Iglobal W a M, e −Jcmᵀ m g a G.
- A transmissão acrescenta Jᵀ diag(mu) J a M e ½ sum(mu dl²) a K.
- C/H1/H2 são derivados da M total por Christoffel; P inclui gravidade de
  todos os corpos e molas axiais.
- As forças resolvem Jᵀ f=M ddq+h+G+D−Qext−Qdis, na mesma convenção anterior.

M/C continuam nas seis coordenadas reduzidas da plataforma. Na formulação
redundante [q;l], M dos corpos já está em q; não se duplica a energia em l.
A conferência Newton–Euler soma forças/momentos dos 13 corpos e a contribuição
Jᵀ(mu ddl) da transmissão. A dinâmica direta usa a mesma M e restrições.

É uma modelagem mecânica rígida com transmissão escalar ideal. Não inclui
flexibilidade, folgas, dinâmica elétrica/hidráulica, giroscopia de rotor de
alta rotação, colisões, saturação ou limites angulares passivos. A inclusão
de massa não permite afirmar fidelidade a qualquer Stewart comercial.

## Verificação

```matlab
% Na raiz do repositorio:
addpath(fullfile(pwd,'dinamica'),fullfile(pwd,'integracao'),fullfile(pwd,'cinematica'))
testar_pernas_stewart
testar_interface_pernas_stewart
verificar_integracao(false)
```

O teste mecânico cobre: limite ideal/compatibilidade com MAT antigo, Newton–Euler
por corpo versus Christoffel, M positiva/simétrica, gradiente do potencial,
balanço de potência, transmissão isolada, inversa/direta KKT, corpos assimétricos,
CM fora do eixo, tensores não diagonais e rejeições de parâmetros/singularidade U.
A suíte da ponte verifica que as propriedades chegam ao motor e sobrevivem à
recarga do resultado exportado. O teste de interface confere o editor compartilhado.

No desenvolvimento não havia MATLAB/Octave: os testes nativos acima **ainda
precisam ser executados pelo usuário**. Parser/lint passaram. A referência
independente Python (`scripts/conferir_pernas_stewart.py`) avaliou 24 estados
assimétricos: Jacobianos versus derivação de transformações rígidas, M por
energia, G versus gradiente de P, Newton–Euler versus Christoffel e identidade
energética de C. Resíduos registrados em
[evidência](evidencias/pernas_stewart_independente.json); isso não executa MATLAB.
