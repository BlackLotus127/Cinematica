# Interface para dinâmica

Abra a pasta do projeto no MATLAB e execute:

```matlab
app_dinamica
```

A janela reúne os cinco manipuladores com escolha de 3, 4 ou 6 GDL e os exemplos 4.1 a 4.5 do livro. Não inclui 3D. Usa controles tradicionais do MATLAB, sem depender do App Designer. Recomenda-se MATLAB R2016b ou posterior. Os manipuladores usam cálculo numérico sem toolboxes; os exemplos exigem Symbolic Math Toolbox. O primeiro cálculo simbólico pode demorar; os modelos são mantidos em cache na sessão.

![Janela de dinâmica](interface_dinamica.png)

## Entradas e resultados

1. Selecione manipulador ou exemplo. Nos manipuladores, escolha 3/4/6 GL no seletor superior antes de editar os dados. Veja [convencoes dos punhos e validacao](MANIPULADORES_6GDL.md). Para o cilíndrico, escolha RPP (padrão) ou PRP.
2. Em **Estado**, informe q, dq, ddq, coeficientes viscosos b e esforços adicionais Qdis. Use números decimais, não expressões como pi/6. Ângulos em radianos; deslocamentos em metros; massas em kg.
3. Em **Geometria** e **Corpos**, informe os dados físicos. Nos manipuladores, centros de massa e tensores de inércia são dados locais do elo, com inércia em relação ao seu centro de massa. Alterar comprimento não recalcula automaticamente massa, centro de massa ou inércia: forneça dados coerentes. Nos exemplos do livro, as massas e inércias derivadas são atualizadas ao calcular; nos exemplos 4.4 e 4.5 são usadas barras uniformes, Icm = m*l²/12.
4. Em **Cargas**, ative até três forças/momentos. Forças e momentos são expressos no referencial global. O ponto de aplicação é local ao elo DH nos manipuladores. Nos exemplos, é relativo ao centro de massa, com x ao longo da barra e z normal ao plano (corpos sem rotação usam eixos fixos). O ponto inicial dos exemplos 4.1 a 4.3 é o centro de massa; nos 4.4 e 4.5 é a ponta do segundo corpo, x=l2/2. Essa coordenada inicial é editável e não acompanha mudanças posteriores de comprimento.
5. **Base** permite editar as transformações homogêneas da base e ferramenta dos manipuladores.
6. Clique **Resolução numérica**. Consulte esforços, matriz M, matriz C e conferência. Arraste divisórias de colunas para ampliar valores longos. A exportação guarda a precisão numérica completa.

A decomposição usa:

```text
tau = M*ddq + H1 + H2 + D + G - Qext - Qdis
D = diag(b)*dq
```

Qdis é esforço aplicado ao mecanismo, separado do atrito viscoso. Um esforço que resiste ao movimento satisfaz Qdis'*dq <= 0. A interface aceita esse esforço explicitamente; não decide automaticamente aderência ou transição de atrito estático/Coulomb.

A aba **Conferência** compara a parcela sem atrito e sem cargas adicionais com Newton–Euler para os manipuladores, ou com as expressões do gabarito para os exemplos. A coluna de esforço total inclui todos os termos. Uma conferência aprovada não valida os parâmetros físicos escolhidos pelo usuário.

Qualquer edição invalida o resultado e desabilita a exportação até novo cálculo. Trocar a seleção ou restaurar dados carrega uma configuração inicial; preserve seus dados por exportação antes disso.

## Salvar e reutilizar

**Exportar resultado .MAT** salva `resultado` e `configuracao`, com dados numéricos e estruturas:

```matlab
load('resultado_dinamica.mat','configuracao','resultado')
app_dinamica(configuracao)
novo_resultado = calcular_painel_dinamica(configuracao);

% Outras configurações iniciais:
app_dinamica(configuracao_dinamica('livro',5))
app_dinamica(configuracao_dinamica('manipulador','cilindrico','PRP'))
```

Os valores iniciais são ilustrativos. As equações dos exemplos são comparadas ao gabarito com esses valores, sem substituir as equações por respostas fixas. O motor existente de dinâmica permanece independente da janela.

## Verificação

```matlab
testar_painel_dinamica
 testar_interface_dinamica
```

Os testes passaram em Octave 10.3 com pacote symbolic e interface Qt: cinco famílias, ambas as ordens do cilíndrico, cinco exemplos, cargas, atrito, Qdis, comparação ao gabarito, validação de entradas, exportação/releitura MAT e callbacks da janela. Também foram verificados atualização de tabelas, invalidação de resultados e dois tamanhos de janela. Os registros estão em `resultado_interface_calculos.txt` e `resultado_interface_grafica.txt`.

Não havia MATLAB disponível neste ambiente; a execução nele ainda precisa ser confirmada. O seletor nativo de arquivo não foi automatizado; o conteúdo MAT foi testado por gravação e releitura. Esta etapa trata cálculos de dinâmica em estados informados, sem simulação de trajetória, controle ou CAD.

## Monitores e tamanho da janela

A janela abre limitada ao monitor e usa rolagem quando o conteudo nao cabe, preservando o tamanho das fontes. As abas nao abrem janelas adicionais. Veja [compatibilidade e resolucoes verificadas](COMPATIBILIDADE_INTERFACE.md).

## Condicoes de exercicios

Veja [o roteiro de dados do professor](AUDITORIA_CONDICOES_PROFESSOR.md). As energias K/P tambem sao exibidas para os manipuladores numericos. Para idealizar um elo sem massa, informe massa=0 e todos os elementos do tensor=0; outro elo deve ter massa positiva. A aceitacao desses dados nao garante M invertivel.

## Contraste das tabelas

As duas interfaces definem explicitamente texto escuro e linhas claras alternadas nas tabelas, incluindo campos editaveis e resultados. Botoes, seletores e titulos dos paineis tambem recebem cores explicitas para evitar herdar letras claras do tema escuro sobre o fundo claro do app. As preferencias globais do MATLAB nao sao alteradas. Cabecalhos e selecao nativos ainda podem variar com a versao/sistema. A verificacao em Octave/Qt incluiu defaults de texto claro; o resultado no tema escuro do MATLAB do usuario precisa ser conferido apos atualizar e reabrir a janela.

## Equacoes com letras e ajuda

Use **Resolucao numerica** para os valores das tabelas ou **Resolucao simbolica** para abrir equacoes parametricas em outra janela. O botao **Entenda os termos** explica cada parcela. Nao e necessario apagar numeros nem digitar letras nas tabelas. Consulte [modos, convencoes e limites](MODO_SIMBOLICO_E_TERMOS.md). Os antigos indices J1/J2 passaram a Junta 1/Junta 2.
