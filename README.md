# Cinemática Robótica — primeiro trabalho

Cinemática direta e inversa dos manipuladores PPP, cilíndrico RPP, esférico RRP,
SCARA RRP e antropomórfico RRR, com versões de 3 GL e com pulso de 4/6 GL.
A plataforma de Stewart permanece disponível para estudo cinemático.

Na raiz, no MATLAB R2019b ou posterior:

```matlab
app_robotica_cinematica
```

O comando anterior `app_robotica_integrada` também abre somente a cinemática.
Não é necessário adicionar pastas de dinâmica nem usar `genpath`.
Os arquivos de dinâmica e integração foram retirados desta entrega; continuam
recuperáveis no histórico Git anterior à atualização.

## Ferramenta e movimento

Na aba de planejamento, **Orientacao da ferramenta** permite escolher:

- **Manual:** orientação inicial/final por Euler, interpolada em SO(3).
- **Superficie:** eixo x do TCP contra a normal e eixo z tangente ao percurso.
  O eixo y completa a base ortonormal. Esta escolha respeita a extensão física
  da ferramenta ao longo de x; não altera a geometria nem os eixos das juntas.

As tríades TCP e Desejado acompanham a animação 2D/3D. Em 3 GL, só a tríade
real do TCP é mostrada, pois a tarefa controla posição, não orientação livre.
O SCARA mostra separadamente sua coluna vertical e o primeiro braço horizontal.

4 GL não permitem orientação espacial arbitrária. Uma tarefa incompatível é
rejeitada, assim como alvos fora do alcance, limites e saltos entre amostras.
Isso é um simulador cinemático de mecanismos didáticos: não certifica colisões,
esforços, controle, nem reprodução de um robô industrial específico.

## Verificação e relatório

```matlab
addpath('cinematica')
verificar_simulador_robotica
```

A suíte inclui `verificar_referencial_ferramenta` para a convenção normal/tangente.
O roteiro matemático e as limitações desta revisão estão em
[cinematica/docs/ENTREGA_CINEMATICA.md](cinematica/docs/ENTREGA_CINEMATICA.md).
A validação nativa das interfaces e da suíte completa no MATLAB ainda é necessária.
