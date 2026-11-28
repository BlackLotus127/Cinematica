# Auditoria de teoria e condições específicas — 25/11/2026

**Atualizacao:** os templates seriais e a interface agora incluem 4/6 GL. Veja [a expansao e sua validacao](MANIPULADORES_6GDL.md). As referencias a somente 3 GL abaixo descrevem o alcance da revisao anterior.

## Conclusão e mudanças

Não foram encontradas divergências nas equações testadas de M, C/H1/H2, gravidade, Rayleigh, esforços externos e restrições dos modelos implementados. Os cinco exemplos 4.1–4.5 coincidem simbolicamente com suas respostas. Isso valida os modelos e condições descritos abaixo; não significa que qualquer enunciado novo possa ser resolvido sem modelagem.

A auditoria acrescentou:

- Elos seriais idealizados sem massa: aceitos quando o tensor também é nulo e existe ao menos uma massa positiva no sistema. Massas negativas continuam rejeitadas. Uma M singular não admite solução única pela dinâmica direta e é rejeitada por ela.
- Saídas K, P e Rayleigh também no motor DH numérico. A interface passa a mostrar as energias desses manipuladores usando seu tratamento de resultados existente. P usa um zero arbitrário de energia; sua derivada é o que determina G.
- `agregar_carga_rigida`, que combina massa, CM e inércia de dois corpos rigidamente presos pelo teorema dos eixos paralelos, com conferência de equivalência da energia cinética. Não reduz um objeto transportado ao seu peso.
- Testes adicionais com 120 combinações de parâmetros/estados dos seriais e 20 geometrias/parametrizações da Stewart, além da regressão existente e da conferência simbólica dos exercícios.

Os dados iniciais continuam ilustrativos. Não havia MATLAB instalado: a execução foi feita em Octave 10.3/Qt com symbolic 3.2.2/SymPy. Confirmação de execução no MATLAB permanece pendente.

## Referências reconferidas

Foram relidos os arquivos extraídos dos PDFs enviados, disponíveis no ambiente de trabalho em `auditoria_fontes`, e confrontadas as equações com os fontes MATLAB. Páginas abaixo são impressas no livro:

| Material | Uso nesta conferência |
|---|---|
| Cap. 1, pp. 9–11 | Tipos de juntas e famílias, inclusive diferença entre cilíndricos PRP e RPP |
| Cap. 2, pp. 50–54 e 60–71 | Coordenadas, DH standard e offsets; eixo da junta no z do referencial anterior |
| Cap. 3, pp. 104–106 | Jacobianos linear/angular no mesmo referencial das velocidades e cargas |
| Cap. 4, pp. 120–127, eqs. 4.4–4.16 | Euler–Lagrange e cinco exemplos; massas pontuais versus distribuídas |
| Cap. 4, pp. 128–134 | Energia cinética, inércias e acoplamentos entre juntas |
| Cap. 4, pp. 138–141 | Trabalho virtual, transposta do jacobiano, mudança de origem e referencial de forças/momentos |
| Fotos do quadro já enviadas | Rayleigh, Qdis explícito, phi, Jphi, multiplicadores e sistema aumentado |

Permanece a inconsistência já documentada no exemplo 4.8 do livro: não se troca o sinal derivado das energias e das equações 4.11–4.12 para seguir uma matriz impressa inconsistente. A Stewart não tem gabarito específico fornecido; sua referência é a teoria de corpo rígido e cadeia fechada, conferida por Newton–Euler e identidades de energia.

## Fórmulas e verificações

```text
K = soma( m_i*vCM_i'*vCM_i/2 + omega_i'*Iglobal_i*omega_i/2 )
Iglobal_i = R_i*ICM_local_i*R_i'
M = Hessiana de K em dq = soma( m_i*Jv_i'*Jv_i + Jw_i'*Iglobal_i*Jw_i )
G = gradiente de P; Pgrav = -soma(m_i*g'*pCM_i)
h = C*dq = H1 + H2
D = gradiente de Rayleigh em dq; Rayleigh = dq'*B*dq/2
Qext = soma(Jponto'*F + Jangular'*Momento)
tau = M*ddq + h + D + G - Qext - Qdis
```

C usa a convenção de Christoffel, verificada por `dM/dt-2*C` antissimétrica. H1 reúne velocidades ao quadrado e H2 reúne produtos cruzados; esses nomes não devem ser confundidos com uma matriz C única para toda convenção de escrita.

Nos casos sem inércia degenerada, M foi simétrica e positiva, e a dinâmica direta recuperou a aceleração usada na inversa. Newton–Euler verifica esforços sem derivar M. Cargas foram conferidas também por potência/trabalho virtual e diferenciação independente do ponto de aplicação. Gradientes de potencial foram conferidos por diferenças finitas. Forças e momentos externos são esforços aplicados **ao** robô; os esforços que ele aplica ao ambiente têm sentido oposto.

## Alcance por caso

| Caso | O que está validado e pode mudar |
|---|---|
| SCARA RRP, 3 GDL | Comprimentos, massas, CM, tensor completo, estados, cargas, gravidade e base. Terceira coordenada positiva para baixo no modelo padrão. |
| Esférico RRP, 3 GDL | Mesmas propriedades, extensão radial, offset lateral d2. Segunda coordenada medida a partir da vertical. |
| Cilíndrico RPP/PRP, 3 GDL | Ambas as cadeias, selecionadas explicitamente; massas transportadas e ordem das coordenadas verificadas. Não são apenas uma renomeação entre si. |
| Antropomórfico RRR, 3 GDL | Elos rígidos, CM deslocados e tensores não diagonais. Inclui testes de base girada e gravidade inclinada. |
| Cartesiano PPP, 3 GDL | Matriz de massa analítica das massas transportadas, ausência de termos de velocidade no modelo padrão, gravidade e queda livre. |
| Livro 4.1 | Carrinho e mola, F=m*ddx+k*x. |
| Livro 4.2 | Carrinho e massa pendular, acoplamento de acelerações, termo centrífugo, gravidade e mola. |
| Livro 4.3 | Duas massas nas pontas; ângulos com zero vertical; termos de velocidade e gravidade. |
| Livro 4.4 | Elos distribuídos; ângulos com zero horizontal. A interface compara barras uniformes, Icm=m*l²/12. |
| Livro 4.5 | Braço polar, r é a distância ao CM do segundo corpo, não o comprimento até sua ponta; ponta padrão r+l2/2. |
| Stewart 6-UPS | Seis forças, M/C, energia, gravidade, molas axiais, atrito, carga e restrições. Plataforma rígida e pernas **ideais sem massa**. Geometria, massa/CM/tensor da plataforma são editáveis. |

Uma singularidade cinemática da ferramenta de um serial não implica necessariamente M singular: esforços nas juntas continuam calculáveis em configurações estendidas testadas. Na Stewart, J é usado para distribuir forças: geometria singular/mal condicionada é rejeitada. A parametrização de orientação também rejeita a singularidade dos ângulos de Euler.

## Condições que podem aparecer na hora

| Condição do enunciado | Como tratar |
|---|---|
| Novos valores numéricos de q, dq, ddq, massa, CM ou inércia | Editar a interface ou o modelo numérico, mantendo unidades e referenciais corretos. |
| Equilíbrio estático | Usar dq=0 e ddq=0; gravidade e cargas continuam presentes. |
| Gravidade nula/inclinada | Editar vetor g. Gravidade nula não remove inércia. |
| Várias forças/momentos nos elos | Interface serial: até três cargas; API `cargas_dh`: vetor de estruturas com mais cargas. |
| Carga na ferramenta | Ponto em coordenadas do elo DH; transformar o ponto da ferramenta antes quando necessário. F e momento permanecem globais. |
| Objeto rigidamente transportado | Recalcular massa, CM e tensor pelo helper abaixo. Não adicionar outra vez o seu peso como força externa. |
| Elo sem massa | Motor serial aceita massa=0 com tensor=0; conferir se M permanece invertível quando pedir dinâmica direta. Os exemplos do livro na interface continuam usando massas positivas. |
| Torque conhecido e aceleração desconhecida | Seriais: chamar `dinamica_direta` com M,h,G,D,Qext,Qdis avaliados no estado. A interface serial é de dinâmica inversa. Stewart tem os dois modos na tela. |
| Atrito viscoso por junta | Editar b. Para B acoplada, fornecer B simétrica PSD pela API do motor DH; a interface usa somente b diagonal. |
| Atrito seco/estático | Informar Qdis; `atrito_coulomb` auxilia. No repouso, precisa do esforço de equilíbrio, não sign(0). Não há seleção automática de modo nem simulação de stick-slip. |
| Outra inércia nos exemplos 4.4/4.5 | Usar `modelo_cap4` e substituir I1/I2 explicitamente. A tela do gabarito mantém a hipótese de barras uniformes. |
| Mola adicional em um serial | Incluir sua energia em Pextra no modelo simbólico `resolver_dinamica`; não há mola serial genérica automática no motor DH. Stewart já tem k e l0 axiais. |
| Outra geometria/ordem de eixos | Fornecer uma descrição DH correta e propriedades por elo ao motor; não basta selecionar uma família parecida. |
| Cadeia fechada diferente da Stewart | Fornecer phi e jacobianos coerentes ao núcleo de restrições; o programa não deduz o mecanismo de um desenho. Posição/velocidade iniciais precisam satisfazer as restrições. |
| Massa/inércia dos motores, redutor, elos flexíveis, base móvel ou pernas reais da Stewart | Exige extensão da modelagem. Não estão automaticamente representados nos modelos atuais. |
| Trajetória, integração temporal ou controlador | A rotina avalia o estado informado; não simula a evolução temporal nem implementa o controlador nesta etapa. |
| Incógnita simbólica ou identificação de parâmetro | Usar o núcleo simbólico e formular as equações do enunciado. As interfaces recebem dados numéricos. |

## Roteiro curto para um caso novo

1. Identifique o mecanismo e a ordem das coordenadas; escolha família apenas se os eixos e corpos forem os mesmos.
2. Converta para SI e radianos. Identifique se cada inércia é no CM ou em uma junta. Não use inércia de junta como se fosse de CM.
3. Informe CM e tensor no referencial indicado pelo modelo; rotacione o tensor quando os eixos forem diferentes.
4. Escolha o que é dado e o que é incógnita: esforço (inversa) ou aceleração (direta).
5. Acrescente cada força/momento uma vez e separe atrito viscoso de Qdis.
6. Confira resíduos e referências; uma comparação aprovada não verifica se os dados do enunciado foram transcritos corretamente.

### Exemplo numérico serial: esforço e aceleração

```matlab
p = parametros_manipulador('antropomorfico');
p.massas = [2;1.2;0.6];
% Atualize tambem CM/inercia conforme o enunciado: mudar massa nao os recalcula.
r = criar_manipulador('antropomorfico',p);
q=[0.2;0.4;-0.1]; dq=[0.1;0;0.2]; ddq=[0;0.3;0];
carga=struct('elo',3,'ponto',[0.1;0;0], ...
             'forca',[0;0;-8],'momento',[0;0;0.2]);
Qdis=zeros(3,1);
s=dinamica_manipulador(r,q,dq,ddq,carga,Qdis);
tau=s.tau;
a=dinamica_direta(s.M,s.h,s.G,s.D,tau,s.Qext,s.Qdis);
% a coincide com ddq neste teste de ida/volta.
```

### Objeto rigidamente preso ao último elo

Os dois centros de massa precisam estar medidos da mesma origem DH; os dois tensores nos respectivos CM precisam estar expressos nos mesmos eixos DH. Se o objeto foi descrito em seus próprios eixos, rotacione seu tensor antes. O tensor combinado calculado não inclui inércia duplicada pelo CM.

```matlab
elo=3;
mobj=0.5; cmobj=[0.15;0;0.02]; Iobj=diag([0.001 0.002 0.002]);
[mt,ct,It]=agregar_carga_rigida(r.massas(elo),r.cm(:,elo), ...
                              r.inercias(:,:,elo),mobj,cmobj,Iobj);
r.massas(elo)=mt; r.cm(:,elo)=ct; r.inercias(:,:,elo)=It;
s=dinamica_manipulador(r,q,dq,ddq,carga,Qdis);
```

O mesmo helper pode combinar `p.massa`, `p.cm`, `p.inercia` da Stewart com um objeto, usando os eixos locais da plataforma.

### Livro com inércia diferente de barra uniforme

```matlab
s=modelo_cap4(4);
Q_com_inercia_do_enunciado=subs(s.Q,s.inercias,[0.03 0.02]);
% Depois substitua os demais parametros, q, dq e ddq com os dados fornecidos.
```

## Preparacao antes da aula

Execute `testar_condicoes_professor` e confirme o marcador final de aprovacao. Para os exemplos do livro, confirme a disponibilidade de Symbolic Math Toolbox e calcule previamente cada exemplo que pretende usar: a primeira derivacao pode demorar. Os modelos e padroes de corpos carregados ficam em cache durante a sessao; novos padroes de cargas podem exigir outra preparacao simbolica. Nao confunda essa demora inicial com erro da dinamica. Os motores numericos dos cinco manipuladores e da Stewart nao dependem dessa toolbox.

## Evidências desta auditoria

- `auditoria_condicoes_numerica.txt`: regressões das famílias, capítulos, ambas as variantes cilíndricas, Qdis, restrições e Stewart.
- `resultado_condicoes_professor.txt`: 120 casos adicionais dos seriais e 20 da Stewart, massas/CM/tensores variados, três cargas, B acoplada, potenciais, elos sem massa, singularidades, atrito estático e carga rígida.
- `auditoria_condicoes_simbolica.txt`: cinco gabaritos, Hessiana/jacobianos, energias, etapas do professor e restrições simbólicas.
- `auditoria_condicoes_interface.txt`: adaptador, gabarito com acréscimos, energias/elo sem massa, callbacks dos manipuladores e Stewart.

Os testes verificam condições e identidades independentes; não constituem demonstração de todo mecanismo possível nem certificação de um robô físico. Dados impossíveis, configurações incompatíveis com o modelo e singularidades precisam ser corrigidos ou modelados de outra forma, não contornados alterando sinais ou aceitando uma solução arbitrária.
