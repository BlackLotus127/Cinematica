# Dinâmica e Cinemática Robótica

Os dois programas acadêmicos permanecem nas pastas `cinematica/` e `dinamica/`.
A ponte em `integracao/` envia o mesmo robô e resultado cinemático ao motor
numérico de dinâmica, sem reinterpretá-los como outro modelo canônico.

## MATLAB: abertura integrada

Na raiz deste repositório:

```matlab
app_robotica_integrada
```

Simule na cinemática. Depois use **Atalhos → Enviar resultado para dinâmica**
nos manipuladores, ou o botão de mesmo nome na Stewart. Complete massas,
CM/inércias ausentes, calcule uma amostra ou a trajetória e exporte o pacote.
Na Stewart, **Pernas e atuadores** permite incluir massa/inércia dos cilindros,
hastes e transmissão. [Modelo e exemplo didático](docs/STEWART_PERNAS_INERCIA.md).
Não são inferidos tensores físicos só pelos comprimentos. Hipóteses didáticas
exigem escolha explícita. Forças e gravidade são indicadas no frame W.

[Descrição, convenções e limites](docs/INTEGRACAO_CINEMATICA_DINAMICA.md).
[Conferência com os pedidos do professor e recursos ligados à ponte](docs/CONFERENCIA_INTEGRACAO_PROFESSOR.md).

## Verificar antes de usar

[Auditoria geral atual: atendimento, evidências e pendências](docs/AUDITORIA_GERAL_ATUAL.md).
Auditoria unificada na raiz: `relatorio = auditar_projeto;` (numérico) ou
`relatorio = auditar_projeto(true,true);` (inclui simbólico e interfaces).
Os resultados são gravados em `relatorio_auditoria_projeto.txt` e `.mat`.

Com os aplicativos fechados, na raiz:

```matlab
verificar_integracao(false)  % testes novos da ponte
verificar_integracao(true)   % também suítes numéricas independentes anteriores
% Teste opcional com uma figura oculta:
testar_interface_integracao
```

Parser/lint e referências independentes foram executados no desenvolvimento.
A ponte e as interfaces novas ainda precisam de execução nativa no MATLAB;
aprovações das versões anteriores não certificam esta integração.
O RRR 6 GL XYX simbólico paramétrico está disponível em forma fatorada exata,
com geometria, massas, CM e tensores livres. [Uso e validação](docs/RRR6_SIMBOLICO_PARAMETRICO.md).
Requer Symbolic Math Toolbox; a nova rotina ainda precisa de execução nativa.

## Uso independente

- Na pasta `cinematica`: `app_simulador_robotica`.
- Na pasta `dinamica`: `app_dinamica`.

Não adicionar tudo com `genpath`: as entradas antigas `app_stewart` têm nomes
iguais. A abertura integrada configura o path e o diretório; a interface
Stewart da dinâmica usa agora o nome único `app_stewart_dinamica`, com wrapper
para compatibilidade de uso independente.

A importação inicial preservou os ZIPs (exceto `.git` internos). Alterações de
integração posteriores estão registradas no histórico deste repositório;
os repositórios originais não foram modificados por esta integração.
