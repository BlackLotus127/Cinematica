# Dinâmica de robôs em MATLAB

## Resolucao simbolica e explicacao dos termos

A interface agora separa **Resolucao numerica** e **Resolucao simbolica**, com parametros livres, consulta de equacoes e exportacao TXT/LaTeX. **Entenda os termos** explica significados, unidades, sinais e indices. Os resultados numericos e sua exportacao MAT sao preservados. Veja [o guia dos modos e termos](MODO_SIMBOLICO_E_TERMOS.md).

## Manipuladores com 3, 4 e 6 GL

Execute `app_dinamica` e selecione o numero de GL no topo. Os cinco posicionadores agora admitem punho axial (4 GL) ou punho de tres juntas (6 GL), com XYX no antropomorfico e ZYZ nos demais. Veja [modelos, convencoes, exemplos e testes](MANIPULADORES_6GDL.md). O padrao antigo de 3 GL e a Stewart foram preservados; esta etapa nao integra o programa de cinematica.

## Auditoria de condições específicas

Veja [teoria, condições suportadas e roteiro para dados do professor](AUDITORIA_CONDICOES_PROFESSOR.md). Foram conferidos os cinco exemplos e manipuladores, atrito, cargas e restrições, além de 120 casos adicionais. O motor serial aceita elos idealizados sem massa com tensor nulo; retorna K/P/Rayleigh; `agregar_carga_rigida` combina massa/CM/inércia de um objeto preso. As hipóteses da Stewart e as condições que exigem outro modelo estão explícitas no guia.

## Telas e versões do MATLAB

As duas interfaces abrem com tamanho limitado ao monitor e usam rolagem em telas pequenas. As abas ficam na mesma janela; a Stewart é reutilizada quando já está aberta. Veja [compatibilidade, limites e testes](COMPATIBILIDADE_INTERFACE.md). Alvo: MATLAB R2016b ou posterior; testes executados em Octave/Qt, sem certificação de todas as versões do MATLAB.

## Plataforma de Stewart

Execute `app_stewart` ou use o botão **Stewart (6 GDL)** em `app_dinamica`. [Modelo, hipóteses, interface e testes](STEWART_DINAMICA.md): dinâmica direta/inversa, M/C, potenciais, atrito, cargas e restrições de cadeia fechada. Pernas ideais por padrão; cilindros/hastes e inércia refletida opcionais. Dados iniciais ilustrativos.

## Interface de dinâmica

Execute `app_dinamica` para editar os dados dos cinco manipuladores ou dos cinco exemplos, consultar matrizes e esforços e exportar resultados MAT. Veja o [guia da interface](INTERFACE_DINAMICA.md), com unidades, convenções e testes. Sem visualização 3D.

## Atualização das novas anotações — dinâmica

[Qdis, atrito estático/Coulomb e restrições geométricas](NOTAS_DINAMICA.md). Foram acrescentadas entradas opcionais para Qdis e uma interface matemática para restrições holonômicas; as chamadas anteriores continuam válidas com Qdis=0. Execute `testar_notas_dinamica` e, com toolbox simbólica, `testar_notas_dinamica_simbolica`. O cilíndrico RPP continua padrão. Esta etapa não inclui visualização 3D/CAD.

## Auditoria final

[Resultado da auditoria com o quadro, os exercícios e os cinco manipuladores](AUDITORIA_FINAL.md). As três etapas do caderno passaram: exemplos, atrito viscoso e forças/momentos externos. Para a checagem simbólica dessas etapas, execute `testar_etapas_professor`. O cilíndrico permanece RPP por padrão.

## Auditoria com os livros

Veja [a revisão dos capítulos 1, 2, 3 e 4](AUDITORIA_LIVROS.md) e execute `testar_capitulo2` e `testar_revisao_livros`.
O esférico agora admite o deslocamento lateral `p.d2` da equação (2.60); o valor padrão é zero.
**Cilíndrico:** o padrão original **RPP** foi restaurado: q=[azimute; elevação; extensão radial]. A versão **PRP** do livro é selecionada com `p.ordem='PRP'`. Ambas usam `dinamica_manipulador`, a partir da descrição DH e das propriedades físicas. Execute `testar_cilindricos` (ou `testar_cilindricos(true)` para incluir a derivação simbólica).

## Cinco manipuladores com 3 graus de liberdade

A rotina agora inclui **SCARA (RRP), esférico (RRP), cilíndrico (RPP), antropomórfico (RRR) e cartesiano (PPP)**. Todos usam o mesmo motor de dinâmica; os comprimentos, massas, centros de massa e inércias são entradas editáveis.

```matlab
testar_manipuladores        % testes numericos das cinco familias
executar_manipuladores     % demonstra M, h, G e esforcos
```

Uso com seus dados:

```matlab
nome = 'scara'; % ou 'esferico', 'cilindrico', 'antropomorfico', 'cartesiano'
p = parametros_manipulador(nome);
% Edite p.L, p.h, p.r0, p.massas, p.cm, p.inercias, p.B etc.
r = criar_manipulador(nome, p);
q = [0.3; 0.4; 0.15];
dq = [0.2; -0.1; 0.05];
ddq = [0.1; 0.2; -0.1];
s = dinamica_manipulador(r, q, dq, ddq);
disp(s.M)
disp(s.tau) % juntas R: N*m; juntas P: N
```

A rotina numérica **não requer toolboxes**. Para derivar e conferir as equações simbolicamente, com Symbolic Math Toolbox:

```matlab
[simb, modelo] = dinamica_simbolica_dh(r);
testar_simbolico_manipuladores
```

Os dados iniciais de `parametros_manipulador` são exemplos ilustrativos, não dados do seu robô. Use dados físicos consistentes. Esta entrega valida modelos de **3 GDL**, conforme solicitado; a etapa de 6 GDL fica para depois.

Veja [o guia dos manipuladores](MANIPULADORES_3GDL.md) e [os resultados dos testes](VALIDACAO_MANIPULADORES.md).

---

## Exemplos do capítulo 4 e núcleo simbólico original

Rotina de Euler–Lagrange para os exemplos **4.1 a 4.5 do capítulo 4 de Niku**, com uma interface comum para cadastrar outros mecanismos.

## Requisitos

- MATLAB R2016b ou posterior.
- Symbolic Math Toolbox.
- Não requer Robotics System Toolbox.

## Começar

Baixe o repositório e selecione sua pasta no **Current Folder** do MATLAB. Execute:

```matlab
testar_rotina
executar_cap4
executar_etapas_professor
```

- `testar_rotina`: confere a matriz de massa, as respostas do livro, as identidades de energia e os testes numéricos.
- `executar_cap4`: resolve os cinco exemplos, mostra energias e esforços e, no MATLAB, exporta a função numérica do exemplo 4.5.
- `executar_etapas_professor`: apresenta os cinco modelos sem atrito/cargas adicionais, com atrito viscoso e com força/momento externos.

As inércias dos exemplos 4.4 e 4.5 são inicialmente gerais. A comparação com o livro usa barras uniformes.

## Rotina comum

```matlab
base = modelo_cap4(4);           % escolha 1, 2, 3, 4 ou 5
s = resolver_dinamica(base.entrada);
disp(s.M)                      % matriz de massa
disp(s.tau)                    % esforços necessários
```

A matriz de massa é calculada pela Hessiana da energia cinética e conferida por jacobianos e pelo coeficiente das acelerações em Euler–Lagrange. A equação é:

```
tau = M*ddq + H1 + H2 + D + G - Qext - Qdis
```

Para cadastrar um mecanismo novo, veja:

```matlab
[s, modelo] = exemplo_modelo_generico();
```

É necessário informar coordenadas independentes, posições dos centros de massa, massas, velocidades angulares, inércias e gravidade. O algoritmo é comum; a cinemática é específica do mecanismo. Restrições holonômicas têm uma interface matemática opcional, descrita em NOTAS_DINAMICA.md. Não há um modelo pronto de Stewart nem controlador por torque computado.

## Documentação

- [Guia e resolução dos cinco exemplos](LEIA_ME.md)
- [Revisão a partir da matriz de massa e entrada genérica](REVISAO_MATRIZ_MASSA.md)
- [Conferência com as anotações do professor](CONFERENCIA_ANOTACOES.md)
- [Resultados e limites da validação](VALIDACAO.md)

## Validação

Os próprios arquivos `.m` foram executados em **GNU Octave 10.3.0 com Symbolic 3.2.2**. Passaram os cinco exemplos, os 15 estados numéricos, as etapas com dissipação/cargas e um modelo espacial adicional. Os registros estão nos arquivos `resultado_*_octave.txt`.

A execução em MATLAB e a exportação específica por `matlabFunction` ainda precisam ser conferidas no MATLAB. Os scripts Python são verificações independentes opcionais e não são necessários para usar a rotina no MATLAB.


O modo totalmente simbólico de 6 GL pode exigir muita memória. A conferência do antropomórfico de 6 GL ficou pendente por esse custo; consulte os limites em [MODO_SIMBOLICO_E_TERMOS.md](MODO_SIMBOLICO_E_TERMOS.md). O cálculo numérico de 6 GL permanece separado.

Para a conferência final desta etapa, veja [auditoria e roteiro RRR](AUDITORIA_ATUAL_E_ROTEIRO.md). Execute `auditar_programa(false,false)` para a bateria numérica ou `auditar_programa(true,true)` para incluir simbólico e interface; `conferir_rrr` mostra três casos com resposta independente.
