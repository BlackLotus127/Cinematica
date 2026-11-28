# Auditoria da etapa de dinâmica e roteiro de conferência

## Conclusão e escopo

A revisão não identificou divergências nas equações do motor nos casos executados. Não foi necessário alterar os cálculos existentes. Foram acrescentados `auditar_programa` (organiza as baterias e retorna um relatório) e `conferir_rrr` (referência reproduzível com contas independentes).

A conferência usa os capítulos 1–4 enviados, as transcrições independentes do gabarito e as fotos do quadro/caderno. As fotos orientam método e escopo; não transformam a etapa atual em um projeto de controle/3D. Os arquivos antigos de auditoria registram etapas anteriores; este roteiro descreve a revisão atual.

| Pedido de dinâmica | Onde está e o que foi conferido |
|---|---|
| Cinco exemplos 4.1–4.5 e gabarito | `modelo_cap4`, `resposta_livro`, `testar_rotina`, `testar_revisao_livros`: identidades simbólicas, energias e conjuntos numéricos independentes |
| Matriz de massa derivada da energia | `lagrange_geral`: Hessiana de K e coeficiente das acelerações de Euler–Lagrange; nos seriais numéricos, soma dos Jacobianos/inércias |
| Energias, CM e tensor no referencial correto | `energia_corpos`, `massa_gravidade_dh`, Newton–Euler e referências analíticas |
| H1, H2 e gravidade/potenciais | Decomposição, reconstrução, gradientes de potencial e identidades de energia |
| Etapa 1 sem atrito/carga, etapa 2 com atrito, etapa 3 com força/momento | `testar_etapas_professor`: 15 combinações exemplo/etapa |
| Atrito viscoso | Rayleigh, B diagonal na interface, B acoplada simétrica PSD pela API |
| Qdis não derivável/estático | Entrada separada; `atrito_coulomb`, equilíbrio e limite estático testados. Não há simulação automática de stick-slip |
| Força/momento em um ponto | Jacobiano do ponto e angular, sinais e identidade de potência; várias cargas |
| Cinco famílias e diferentes propriedades | Modelos 3/4/6 GL, CM e tensores completos; cilíndrico RPP/PRP; direta/inversa e dados inválidos |
| Cadeia fechada | `dinamica_com_restricoes`: Jphi, sua derivada, multiplicadores, sinais e compatibilidade inicial; quatro-barras e Stewart |
| Stewart | Modelo de plataforma rígida com pernas ideais sem massa; forças, energias, molas, atrito, cargas e sistema aumentado |
| Equações com letras e explicação dos termos | Consulta simbólica, exportação TXT/TEX e dicionário; resultado numérico preservado |
| Interface legível e limitada à tela | Callbacks, edição/invalidação, exportação MAT, fontes e regras de tamanho/rolagem |

O controlador por torque computado e a integração temporal aparecem nas fotos, mas são uma etapa posterior: a rotina fornece os esforços/termos em um estado, não implementa uma simulação de controle. Visualização 3D e integração com a cinemática permanecem fora desta etapa, conforme pedido.

O antropomórfico totalmente paramétrico de 6 GL foi adiado pelo usuário e não entra nesta auditoria. O teste `testar_simbolico_seis_gdl` incluído usa outro caso analítico PPP+XYX; sua aprovação não significa aprovação daquele caso adiado. O motor numérico de 6 GL foi conferido.

## Como repetir

Feche as janelas do aplicativo antes dos testes de interface. Na pasta do programa:

```matlab
% Primeiro, apenas cálculo numérico, sem Symbolic Math Toolbox:
diary('minha_auditoria.txt')
relatorio = auditar_programa(false,false);
save('minha_auditoria.mat','relatorio')
diary off
assert(relatorio.aprovado,'Ha falhas: consulte relatorio.testes.')
```

Para incluir as equações simbólicas e as interfaces:

```matlab
diary('minha_auditoria_completa.txt')
relatorio = auditar_programa(true,true);
save('minha_auditoria_completa.mat','relatorio')
diary off
assert(relatorio.aprovado,'Ha falhas: consulte relatorio.testes.')
```

A segunda opção exige Symbolic Math Toolbox no MATLAB e pode levar vários minutos. Ela inclui os cinco modelos paramétricos de 3 GL e a Stewart; não inclui o antropomórfico simbólico livre de 6 GL. Uma falha é registrada com a mensagem e o restante da bateria continua. A mensagem de aprovação vale para o escopo explicitamente executado, não para entradas/modelos físicos arbitrários.

Os testes numéricos, do livro, da interface e dos modelos paramétricos de 3 GL/Stewart foram reexecutados em Octave/Qt com symbolic nesta revisão. A confirmação específica no MATLAB fica para o usuário. Testes de layout verificam regras e componentes no ambiente disponível, não garantem qualquer versão do MATLAB, tema ou monitor existente.

Os registros desta revisão estão em `resultado_auditoria_atual_*.txt`.

## RRR com resposta calculável à mão

Na interface, escolha Antropomórfico, 3 GL e Restaurar dados. Preserve CM e tensores padrão. Geometria L1=.4 m, L2=.3 m, h=.2 m; massas [2;1.5;.8] kg; base identidade, g=[0;0;-9.81]. Sem cargas, b=0 e Qdis=0.

Com q=dq=ddq=[0;0;0], os braços estão horizontais:

```text
G2 = 9.81*(1.5*.2 + .8*(.4+.15)) = 7.2594 N*m
G3 = 9.81*.8*.15                 = 1.1772 N*m
tau = [0; 7.2594; 1.1772] N*m
```

Mantendo q=dq=0 e colocando ddq=[1;1;1] rad/s²:

```text
M = [.3235 0 0; 0 .3158 .0708; 0 .0708 .0228]
M*ddq = [.3235; .3866; .0936]
tau = [.3235; 7.6460; 1.2708] N*m
```

H1/H2 são zero nesses dois casos. O produto usa as linhas completas de M, incluindo o acoplamento .0708. Valores da ordem de 1e-17 representam arredondamento numérico, não um torque significativo.

Um terceiro teste: volte ddq=0 e aplique uma força global [0;0;-2] N no elo 3, ponto local [0;0;0], sem momento adicional. É a ponta padrão, com braços de alavanca .7 e .3 m:

```text
tau = [0; 7.2594+2*.7; 1.1772+2*.3]
    = [0; 8.6594; 1.7772] N*m
```

A força é aplicada ao robô, para baixo. O atuador precisa de mais torque para sustentá-la. Não inclua novamente o peso próprio na carga externa.

Para executar automaticamente os três casos:

```matlab
resultados_rrr = conferir_rrr;
```

Depois teste o movimento em uma postura não trivial, por exemplo q=[.3;.4;-.2], dq=[.2;-.1;.3], ddq=[.1;.2;-.1]. Nesse caso use as verificações independentes da bateria (Newton–Euler, energia, potência e direta/inversa), pois a tabela de números acima só vale na postura e condições declaradas. Dobrar dq, mantendo q, deve quadruplicar h=H1+H2; o atrito viscoso dobra. Zerar a gravidade elimina G gravitacional, mas não elimina M.
