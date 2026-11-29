> Atualização: RRR 6 GL XYX paramétrico implementado em forma fatorada.
> Consulte [documentação atual](../docs/RRR6_SIMBOLICO_PARAMETRICO.md).
> Menções abaixo a adiamento registram o estado anterior. Validação nativa pendente.

# Conferência com as fotos do quadro e do caderno

## Conclusão

O núcleo original está coerente com a etapa 1 das anotações: calcular os cinco exemplos por Euler–Lagrange, sem atrito nem cargas externas adicionais, obtendo a matriz de massa a partir do lagrangiano. As etapas 2 e 3 estavam somente explicadas; agora têm implementação e um script próprio. As fotos são referências do método e do escopo, e não instruções para executar automaticamente tudo o que aparece no quadro.

## Correspondência

| Material do professor | Implementação | Situação |
|---|---|---|
| Velocidade do CM por Jacobiano | `energia_corpos`: v = jacobian(r,q)*dq | Já existia |
| Energia translacional e rotacional | m*v.'*v/2 + omega.'*I*omega/2 | Já existia |
| Inércia no mesmo referencial da velocidade angular | Entrada I de `energia_corpos` | Já existia; em 3D o usuário fornece R*Ilocal*R.' |
| Potencial gravitacional −m*gvetor.'*r e molas | `energia_corpos` e Pextra | Já existia |
| Euler–Lagrange e matriz M | `lagrange_geral` | Já existia |
| H1 com velocidades ao quadrado e H2 com produtos cruzados | Campos s.H1 e s.H2 | Acrescentados |
| Dissipação viscosa nas juntas | `complementar_dinamica`: D = ∂R/∂q̇ | Acrescentada; ver notação inequívoca abaixo |
| Força e momento externos em um ponto | Qext = JL.'*F + JA.'*momento | Acrescentados |
| Restrições e multiplicadores | Sistema aumentado descrito abaixo | Interface matemática genérica acrescentada nas novas notas; ver NOTAS_DINAMICA.md |
| Controle por torque computado | Equação descrita abaixo | Não implementado neste pacote |

Para evitar ambiguidade de notação: **D = ∂R/∂q̇**, com R = q̇ᵀBq̇/2. Não é derivada em relação à aceleração. Para B simétrica semidefinida positiva, D = Bq̇ e a força física de atrito é −D. No código, `dq` é velocidade e `ddq` é aceleração.

## Equação e sinais

A forma adotada, compatível com o quadro para cadeia aberta, é:

**tau + Qext + Qdis = M*ddq + H1 + H2 + D + G.**

Logo, o esforço necessário do atuador é:

**tau = M*ddq + H1 + H2 + D + G − Qext − Qdis.**

Qext é a carga aplicada **ao robô**. Se você especificar a força que o robô exerce no ambiente, inverta o sinal para obter a reação do ambiente sobre o robô. G inclui os termos das molas, além dos gravitacionais, como no quadro. Não inclua o peso novamente em Qext se ele já estiver no potencial.

O momento de uma força aplicada num ponto já entra pelo jacobiano desse ponto. O vetor `momento` é um binário adicional aplicado ao corpo. Somar novamente o braço de alavanca da mesma força contaria sua contribuição duas vezes.

## Como executar as três etapas

Primeiro execute `executar_cap4`, que verifica as respostas do livro. Depois execute `executar_etapas_professor`, que mostra para cada exemplo:

1. Esforço sem atrito e sem carga externa adicional.
2. Esforço com atrito viscoso nas coordenadas generalizadas.
3. Esforço com atrito e força/momento no ponto escolhido.

Os coeficientes b1, b2 e as cargas ficam simbólicos. As fórmulas do livro são recuperadas zerando o atrito e as cargas. O ponto padrão pode ser alterado em `modelo_cap4` ou substituído ao montar a estrutura `carga`. No exemplo 4.5, o ponto de aplicação padrão está na ponta, a uma distância r+l2/2; o centro de massa permanece a uma distância r.

A matriz B diagonal no script representa amortecimento nas coordenadas adotadas. Se um amortecedor físico atua numa velocidade relativa que não coincide com uma coordenada, modele R a partir dessa velocidade relativa. Por exemplo R = b*(qdot2−qdot1)^2/2 gera acoplamento entre as duas coordenadas.

Para várias forças, forneça um vetor de estruturas `cargas`. Cada elemento tem `ponto`, `Jangular`, `F` e `momento`. Tudo deve estar no mesmo referencial. Em um corpo puramente translacional, Jangular é zero; um binário então não realiza trabalho nas coordenadas translacionais do modelo.

## O que não deve ser misturado com os cinco exemplos

As fotos de cadeia fechada usam qvetor = [q; alpha; beta], com ângulos absolutos e duas restrições de fechamento. Os exemplos 4.3 e 4.4 usam um segundo ângulo relativo ao primeiro. A velocidade angular do segundo elo nesses exemplos é qdot1+qdot2. Não se deve trocar uma convenção pela outra sem transformar as equações.

Para restrições holonômicas independentes phi(q)=0, a forma do quadro é:

```
[ M    Jphi.' ] [ddq  ] = [tau + Qext + Qdis - H1 - H2 - D - G]
[ Jphi   0    ] [lambda]   [            -Jphidot*dq            ]
```

Jphi = jacobian(phi,q), e Jphidot é sua derivada temporal. Essa forma pressupõe restrições sem dependência explícita do tempo. Deve-se respeitar as condições iniciais phi=0 e Jphi*dq=0 e tratar configurações singulares e deriva numérica antes de simular. A interface matemática `dinamica_com_restricoes` agora resolve esse sistema quando a geometria e as energias corretas são fornecidas; não há um modelo pronto de mecanismo real ou integração DAE. Veja NOTAS_DINAMICA.md.

Há uma inconsistência de sinal legível em uma das fotos: para phi1 = l1*cos(q)+l2*cos(alpha)−l3*cos(beta)−l4, temos dphi1/dbeta = **+l3*sin(beta)**. Já para phi2 = l1*sin(q)+l2*sin(alpha)−l3*sin(beta)−l5, temos dphi2/dbeta = **−l3*cos(beta)**. O jacobiano deve ser obtido diretamente das restrições, e não copiado manualmente da foto.

## Conexão com torque computado

Para o sistema de cadeia aberta totalmente atuado, o modelo permite montar:

```
e = qd - q;
de = dqd - dq;
v = ddqd + Kd*de + Kp*e;
tau_c = M*v + H1 + H2 + D + G - Qext - Qdis;
```

Com compensação exata, sem saturação e com M invertível, resulta eddot+Kd*edot+Kp*e=0. Para ganhos diagonais, Kp = diag(wn.^2) e Kd = diag(2*zeta.*wn); zeta=1 dá amortecimento crítico em cada canal ideal. Isso é uma etapa posterior de controle, não uma hipótese necessária para derivar os cinco exemplos. Juntas passivas e cadeias fechadas exigem tratamento específico; não se aplica essa lei de forma direta a elas.

## Verificações realizadas

Reexecutei a validação independente em SymPy dos cinco modelos: todos coincidiram com as respostas do capítulo. Também verifiquei em SymPy a decomposição H1/H2, a derivada da função de Rayleigh e a identidade de potência Qext.'*dq = F.'*velocidade_do_ponto + momento.'*omega para os cinco modelos. O script MATLAB contém verificações equivalentes das extensões.

Na revisão posterior, foi preparado um GNU Octave local e os arquivos .m foram executados com sucesso. Veja VALIDACAO.md e REVISAO_MATRIZ_MASSA.md. A execução no MATLAB e a exportação matlabFunction continuam pendentes.

## Notas adicionais

A nova observacao sobre Qdis estatico foi incorporada como entrada separada de Rayleigh. Veja `NOTAS_DINAMICA.md` para o tratamento do atrito estatico por equilibrio e os testes. A parte 3D foi expressamente deixada para outra etapa.
