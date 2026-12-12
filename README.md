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

**Fluxo:** configure geometria/limites → primeiro **SIMULAR** mostra o workspace
→ examine-o e defina a trajetória → segundo **SIMULAR** executa o percurso.
Mudanças de geometria exigem novo workspace.

O simulador inclui PPP, cilíndrico, esférico, SCARA e antropomórfico, sem pulso
(3 GL) ou com pulso (4/6 GL), além da cinemática da plataforma de Stewart.
No modo com pulso, **Orientação da ferramenta → Superfície: normal + tangente**
alinha a ferramenta à superfície, desde que a orientação seja alcançável.

| Pasta | Uso |
|---|---|
| `cinematica/codigo/` | Implementação e testes MATLAB. Não precisa abrir todos os arquivos. |
| `cinematica/docs/GUIA_APRESENTACAO.md` | Único documento para estudar e apresentar. |
| Referências | Reunidas ao final do guia, para o relatório. |

Para executar as verificações numéricas no MATLAB:

```matlab
addpath(fullfile('cinematica','codigo'))
verificar_simulador_robotica
```

No mesmo verificador, o modo `'geometria'` confere o desenho dos elos, os cortes e a ferramenta. O modo `'ensaios'` percorre o plano inclinado, o elipsoide e a superfície livre com o antropomórfico e a Stewart. O modo `'interface'` acrescenta as verificações das janelas no MATLAB.

Para consultar o roteiro durante a demonstração, use **Guia de apresentação** na central. A conferência visual em MATLAB Online está pendente.
