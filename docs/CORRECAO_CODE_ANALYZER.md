# Tratamento dos 95 apontamentos nativos

O relatório enviado pelo usuário em 30/11/2026, MATLAB R2026b Update 2,
registrou todas as etapas funcionais aprovadas: integração, 23/23 baterias
numéricas/simbólicas/gráficas e interface integrada. A fase simbólica/gráfica
levou aproximadamente 622 s. O resultado global foi zero devido aos 95
apontamentos do Code Analyzer, e não por falha das equações nos testes.

Nesta revisão os apontamentos foram tratados nos arquivos correspondentes:

- Remoção específica das anotações `%#ok` identificadas como obsoletas pelo
  próprio MATLAB; não houve desativação global de verificações.
- Cleanup da dinâmica independente passou a capturar somente handles e usar
  estado de ocupação na figura. Não depende da variável compartilhada S ao
  destruir o objeto onCleanup; encerra com segurança se a janela já foi fechada.
- Índices de inicialização separados dos índices dos callbacks aninhados,
  no editor de pernas, nos campos físicos e na consulta de matrizes.
- Datas com datetime; verificações escalares com isscalar; testes de texto
  com contains; remoção de atribuições sem uso; zeros quadrada explícita;
  comandos de script terminados, blocos if/try/for legíveis.
- Pré-alocação das definições simbólicas copiáveis e do espaço para valores
  auxiliares no teste da Stewart, preservando sua ordem de dependência.
- Potencial serial usa variável local específica; a expressão continua sendo
  a soma −m*g'*pCM. A matriz M continua vindo de massa_simbolica_composta.
- `verifica_zero` rejeita explicitamente identidades desconhecidas com
  `isAlways(...,'Unknown','false')`, sem emitir o aviso do teste que fornece
  energia inválida propositalmente. Identidades não provadas continuam rejeitadas.

Parser/lint e referências independentes foram executados após as alterações.
Não há MATLAB no ambiente de desenvolvimento. **Ainda não se afirma zero
apontamentos nativos nesta nova revisão**: o usuário deve reexecutar a auditoria,
que continua registrando todos os diagnósticos e bloqueando a aprovação global
quando houver apontamentos. Não foram mudadas tolerâncias nem removidos testes.

```matlab
% Na raiz, apps fechados; após pull e clear functions/rehash:
relatorio = auditar_projeto(true,true);
type relatorio_auditoria_projeto.txt
```

Compatibilidade mínima declarada continua R2019b. A análise nativa enviada é
de R2026b; recomendações do Code Analyzer podem variar entre versões.
