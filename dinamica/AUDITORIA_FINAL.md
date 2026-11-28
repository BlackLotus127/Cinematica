# Auditoria final — exercícios, quadro e cinco manipuladores

**Atualização posterior:** Qdis explícito e uma interface matemática de restrições holonômicas foram acrescentados após esta auditoria. Veja [NOTAS_DINAMICA.md](NOTAS_DINAMICA.md). As limitações e equações abaixo registram a versão auditada naquele momento.

Data de referência: 23/11/2026. Código de produção auditado: commit `bf7910dc0176ce0febf7c56e0ae7647a4cbd4813` da branch main. Antes dos testes, os arquivos locais foram conferidos contra os arquivos desse commit. Esta publicação acrescenta testes, registros e documentação; não altera as equações do motor nem os padrões dos manipuladores.

## Parecer

**As três etapas indicadas no caderno estão implementadas e passaram na auditoria. Os cinco exemplos 4.1 a 4.5 coincidem simbolicamente com o gabarito sob as hipóteses do livro. A rotina é funcional para os cinco modelos seriais de 3 GDL descritos no repositório, com parâmetros físicos configuráveis.**

O cilíndrico continua **RPP por padrão**; PRP é uma opção explícita. Nenhuma convenção foi trocada nesta auditoria.

A execução foi dos arquivos .m em GNU Octave 10.3.0. O caminho simbólico usou Symbolic 3.2.2 e SymPy 1.14.0. MATLAB não está instalado neste ambiente: a execução em MATLAB e a exportação específica por matlabFunction permanecem pendentes.

## O que as fotos efetivamente pedem e o que foi verificado

As páginas manuscritas enviadas dizem, em síntese: rotina para os cinco exemplos, depois dissipação/atrito nas juntas e depois uma força externa/momento num ponto. A última observação liga esse modelo a um cálculo posterior do torque do controlador.

| Etapa do caderno | Verificação nesta execução | Resultado |
|---|---|---|
| 1. Cinco exemplos sem atrito e sem cargas externas adicionais | Euler–Lagrange contra as respostas do capítulo 4 | 5/5 aprovados |
| 2. Acrescentar dissipação nas juntas | R=dqᵀB*dq/2, D=∂R/∂dq=B*dq e esforço livro+D | 5/5 aprovados |
| 3. Força e momento em um ponto | Qext contra fórmulas analíticas do ponto e esforço livro+D−Qext | 5/5 aprovados |

O termo "sem forças externas" nessa etapa não elimina o esforço do atuador que o livro pede para calcular. Significa Qext=0 para as cargas adicionais; F, T, T1 e T2 são as incógnitas de atuação dos exemplos.

A equação mantida é:

```
tau + Qext = M*ddq + H1 + H2 + D + G
```

Atrito nesta implementação é **viscoso**, como a função dissipativa do quadro. O teste novo `testar_etapas_professor` usa cargas generalizadas analíticas para cada um dos cinco mecanismos, além das verificações já existentes por jacobiano. Zerar os coeficientes de atrito e as cargas recupera exatamente as equações originais.

## Gabarito do capítulo 4

Foram reconsultados os PDFs dos capítulos 1, 2, 3 e 4, incluindo o capítulo 2 compactado. As referências detalhadas de DH, jacobianos e transformações estão em [AUDITORIA_LIVROS.md](AUDITORIA_LIVROS.md).

| Exemplo | Páginas impressas | Modelo e hipótese relevante | Resultado simbólico |
|---|---|---|---|
| 4.1 | 120–121 | Carrinho com mola; rodas com inércia desprezível | F=m*xdd+k*x: coincide |
| 4.2 | 121–122 | Carrinho-pêndulo com mola; ângulo a partir da vertical para baixo | Duas equações: coincidem |
| 4.3 | 123–124 | Dois elos sem massa e massas pontuais nas pontas; segundo ângulo relativo | M, termos de velocidade e gravidade: coincidem |
| 4.4 | 124–126 | Elos com massa distribuída; CM no meio e inércias de barras uniformes para o gabarito | Equações 4.11–4.13: coincidem |
| 4.5 | 126–127 | Braço polar; r medido até o CM exterior | Equações 4.14–4.16: coincidem |

Nos exemplos 4.4 e 4.5, o programa mantém I1/I2 gerais e só substitui I_CM=m*l²/12 para comparar com as barras uniformes do livro. Não se conta a inércia de translação duas vezes. No 4.5, o ponto de aplicação na ponta está em r+l2/2, e não no CM.

O motor DH numérico também foi conferido contra as equações de 4.1–4.5 em 50 conjuntos de valores. Ele não acrescenta molas automaticamente: nos exemplos 4.1/4.2, a parcela k*x foi somada explicitamente nesse teste de ligação entre motores. O núcleo simbólico original incorpora a mola em Pextra e confere o gabarito completo diretamente.

O trecho final do **exemplo 4.8**, p. 137, continua sendo uma exceção editorial do PDF: os sinais de velocidade de T1 contradizem os coeficientes D apresentados acima e a eq. 4.11. A rotina usa os sinais derivados da energia e da eq. 4.11. Isso não compromete a coincidência com os cinco exemplos solicitados (4.1–4.5); não se afirma que exista uma errata oficial consultada.

## Funcionalidade dos cinco manipuladores

| Família | Modelo de 3 GDL | Dinâmica numérica | Comparação simbólica |
|---|---|---|---|
| SCARA | RRP | Aprovada | Aprovada |
| Esférico | RRP, incluindo deslocamento d2 | Aprovada | Aprovada, com d2=0.1 |
| Cilíndrico | RPP padrão | Aprovada | Aprovada |
| Antropomórfico | RRR | Aprovada | Aprovada |
| Cartesiano | PPP | Aprovada | Aprovada |
| Cilíndrico opcional | PRP | Aprovada | Aprovada |

`dinamica_manipulador` recebe a descrição DH e as propriedades dos corpos. Os nomes das famílias escolhem modelos geométricos; não selecionam fórmulas de torque com massas/comprimentos fixos. Outros arranjos requerem a descrição DH e propriedades correspondentes.

Foram repetidos:

- 100 conjuntos de parâmetros/estados nas cinco famílias, variando dimensões, massas, CM, tensores completos, base, gravidade e amortecimento.
- Comparação dos esforços com Newton–Euler independente das derivadas de M.
- Simetria/positividade de M, identidade de energia, jacobianos, potência das cargas e dinâmica direta/inversa.
- Cinco derivações simbólicas e dez estados comparados com o motor numérico.
- Teste específico do cilíndrico: 25 casos por variante e ambas as derivações simbólicas, incluindo a diferença nas massas transportadas pela junta de elevação.
- Conferências do capítulo 2 e da matriz DH, incluindo o offset d2 do Stanford, além dos testes do capítulo 4.

Os testes específicos podem repetir estados determinísticos entre suítes; não se deve somar todas as quantidades como se fossem casos únicos independentes.

## O que ainda não está implementado

As fotos do quadro também mostram **cadeia fechada com multiplicadores de Lagrange** e **controlador por torque computado**. Essas duas partes **não estão implementadas**. O modelo fornece a dinâmica necessária para um controlador futuro, mas não se afirma que já exista controle ou simulação da cadeia fechada.

Também não foram acrescentados modelos de 6 GDL, elasticidade dos elos, folgas, redutores/inércias dos motores, atrito seco ou limites mecânicos. O escopo conferido é a dinâmica rígida serial de 3 GDL, com base fixa, parâmetros físicos consistentes, atrito viscoso e cargas externas. Os dados de exemplo não substituem os dados reais dos robôs da aula.

## Reproduzir a auditoria

Parte numérica, sem toolboxes:

```matlab
testar_manipuladores
testar_capitulo2
testar_revisao_livros
testar_cilindricos
```

Parte simbólica, com Symbolic Math Toolbox:

```matlab
testar_rotina
testar_etapas_professor
testar_simbolico_manipuladores
testar_cilindricos(true)
```

Registros desta execução:

- [Exemplos originais](auditoria_final_exemplos.txt)
- [Três etapas do professor](auditoria_final_etapas_professor.txt)
- [Manipuladores e referências numéricas dos livros](auditoria_final_numerica.txt)
- [Manipuladores simbólicos e duas variantes cilíndricas](auditoria_final_simbolica_manipuladores.txt)

O registro dos exemplos contém o trecho aprovado de `testar_rotina`; a etapa adicional tem seu próprio registro. Avisos de depreciação do SymPy podem aparecer, sem falha das verificações. Não foi necessário alterar o núcleo de produção após esta auditoria.
