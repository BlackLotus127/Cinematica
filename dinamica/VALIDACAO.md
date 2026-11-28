# Resultado dos testes executados

Ambiente: GNU Octave 10.3.0, pacote Symbolic 3.2.2, SymPy 1.14.0. Foram executados os próprios arquivos .m do pacote. MATLAB não está instalado neste ambiente.

| Verificação | Resultado |
|---|---|
| M pela Hessiana de K, pelos jacobianos e pelo coeficiente de ddq | Igualdade simbólica nos cinco exemplos |
| Equações de esforço comparadas às respostas do livro | 5 de 5 aprovadas |
| Simetria de M e antissimetria de Mdot−2C | 5 de 5 aprovadas |
| Reconstrução Q=M*ddq+H1+H2+G | 5 de 5 aprovadas |
| M positiva definida em estados com parâmetros físicos positivos | 15 de 15 amostras aprovadas |
| Dinâmica inversa seguida de direta | 15 de 15 amostras recuperaram a aceleração, erro abaixo de 1e-10 |
| Três etapas: sem dissipação/carga, com dissipação, com carga | Executadas para os cinco exemplos |
| Atrito viscoso via Rayleigh e potência das cargas por jacobianos | Identidades simbólicas aprovadas nos cinco exemplos |
| Modelo novo espacial com 3 GDL | M coincide com uma referência analítica; reconstrução aprovada |
| K cúbica em dq, P dependente de dq e M singular | Entradas inválidas rejeitadas |
| Exemplos adicionais `exemplo_modelo_generico` e `exemplo_novo_sistema` | Executados com sucesso |
| Caso numérico do exemplo 4.5 | T = 16.949847501 N*m; F = 4.266 N |

Registros completos:

- `resultado_testes_octave.txt`
- `resultado_cap4_octave.txt`
- `resultado_etapas_octave.txt`
- `resultado_modelos_adicionais_octave.txt`

Os registros podem conter um aviso de depreciação do SymPy sobre matrizes de valores lógicos, emitido pelo pacote Symbolic. Não interrompeu os testes.

## Limites da validação

Octave fornece evidência de execução dos arquivos .m, mas não é o MATLAB. A ramificação que exporta `cap4_ex5_numerico.m` via `matlabFunction` é executada somente no MATLAB e não foi validada aqui. O restante dos scripts indicados foi executado.

A garantia matemática e os testes referem-se às hipóteses documentadas e aos modelos fornecidos. Um mecanismo diferente exige geometria, massas, inércias e cargas corretas. O exemplo adicional demonstra que o algoritmo não depende da seleção dos cinco casos, mas não prova suporte a toda classe possível de mecanismo.

Os scripts Python de validação independente da versão anterior foram preservados como verificação adicional; não são necessários para usar o pacote no MATLAB.

## Cinco familias de manipuladores, 3 GDL

A extensao posterior para SCARA, esferico, cilindrico, antropomorfico e cartesiano foi executada e validada. Veja `VALIDACAO_MANIPULADORES.md` para os 100 casos numericos, as cinco derivacoes simbolicas e os registros de execucao.

## Auditoria com os quatro capitulos enviados

A revisao de 23/11/2026 consultou tambem o capitulo 2 compactado, corrigiu o cilindrico padrao para PRP e incluiu o offset d2 do esferico. As fontes, testes e limites atuais estao em `AUDITORIA_LIVROS.md`, com registros `resultado_auditoria_numerica_octave.txt` e `resultado_auditoria_simbolica_octave.txt`.

O padrao RPP do cilindrico foi restaurado depois da auditoria, mantendo PRP como opcao explicita. Veja `testar_cilindricos` e os registros `resultado_cilindricos_octave.txt` e `resultado_padrao_cilindrico_octave.txt`.

## Atualizacao das novas anotacoes, apenas dinamica

Entradas Qdis explicitas e uma interface de restricoes holonomicas foram acrescentadas com compatibilidade das chamadas anteriores. Os novos testes e a regressao completa passaram; consulte `NOTAS_DINAMICA.md` e os registros `resultado_notas_*.txt`. Nao foi acrescentada visualizacao 3D/CAD.
