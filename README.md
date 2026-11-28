# Dinâmica e Cinemática Robótica

Arquivos importados dos dois ZIPs enviados, organizados em projetos separados:

- `dinamica/`: conteúdo de `Robotica_dinamica-main.zip` — 138 arquivos.
- `cinematica/`: conteúdo de `Robotica_cinematica_git_20261125_163759.zip` — 88 arquivos.

Os arquivos foram preservados byte a byte, inclusive PDFs, imagens, dados MAT e registros. Somente as pastas internas `.git` dos projetos antigos foram omitidas: este repositório possui seu próprio histórico Git.

## MATLAB

Para a dinâmica, abra a pasta `dinamica` e execute:

```matlab
app_dinamica
```

Para a cinemática, abra a pasta `cinematica` e execute:

```matlab
app_simulador_robotica
```

Os projetos ainda são independentes. Evite adicionar as duas pastas simultaneamente ao path com `genpath`: existem funções de mesmo nome, como `app_stewart`. Ao alternar, feche o aplicativo anterior, remova do path a pasta do outro projeto caso a tenha adicionado, troque a pasta atual e execute `clear functions`.

Consulte também os documentos e instruções originais dentro de cada pasta. Esta importação não modifica nem integra os cálculos dos dois programas.
