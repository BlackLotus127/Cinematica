# Cinemática Robótica — comece aqui

**Para apresentar ao professor, mantenha aberto apenas o
[Guia de apresentação](cinematica/docs/GUIA_APRESENTACAO.md).**
Ele reúne roteiro de demonstração, explicações, fórmulas e o mapa das funções.

Na raiz do projeto, no MATLAB R2019b ou posterior:

```matlab
app_robotica_cinematica
```

Esta é a única entrada principal. O arquivo `app_robotica_integrada.m` foi
removido para evitar confusão. Não é necessário usar `genpath`.

O simulador inclui PPP, cilíndrico, esférico, SCARA e antropomórfico, sem pulso
(3 GL) ou com pulso (4/6 GL), além da cinemática da plataforma de Stewart.
No modo com pulso, **Orientação da ferramenta → Superfície: normal + tangente**
alinha a ferramenta à superfície, desde que a orientação seja alcançável.

| Pasta | Uso |
|---|---|
| `cinematica/codigo/` | Implementação e testes MATLAB. Não precisa abrir todos os arquivos. |
| `cinematica/docs/GUIA_APRESENTACAO.md` | Único documento para estudar e apresentar. |
| `cinematica/docs/fontes/` | PDFs técnicos de consulta. |
| `cinematica/docs/historico/` | Notas antigas consolidadas e evidências de versões anteriores. |

Para executar as verificações numéricas no MATLAB:

```matlab
addpath(fullfile('cinematica','codigo'))
verificar_simulador_robotica
```

A análise de sintaxe foi executada; a suíte completa e as interfaces desta versão
ainda precisam de validação nativa no MATLAB. Dinâmica e integração foram
retiradas desta entrega e permanecem recuperáveis no histórico Git.
