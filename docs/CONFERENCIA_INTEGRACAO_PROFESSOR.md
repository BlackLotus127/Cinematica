> Estado atual consolidado: [Auditoria geral](AUDITORIA_GERAL_ATUAL.md).

> Atualização: RRR 6 GL XYX paramétrico implementado em forma fatorada.
> Consulte [documentação atual](RRR6_SIMBOLICO_PARAMETRICO.md).
> Menções abaixo a adiamento registram o estado anterior. Validação nativa pendente.

# Conferência entre cinemática, dinâmica e pedidos registrados

Base: texto inicial do projeto cinemático, fotos do quadro transcritas em
`dinamica/CONFERENCIA_ANOTACOES.md`, `dinamica/NOTAS_DINAMICA.md`,
`dinamica/AUDITORIA_ATUAL_E_ROTEIRO.md`, `dinamica/AUDITORIA_CONDICOES_PROFESSOR.md`
e conversas posteriores. Esta rodada releu essas anotações e os códigos;
não afirma nova consulta dos PDFs originais dos capítulos ausentes aqui.

## Lacunas encontradas e ligadas à interface integrada

| Pedido registrado | Estado anterior | Ajuste nesta revisão |
|---|---|---|
| Etapa 1 sem atrito/carga, etapa 2 com viscoso, etapa 3 com esforços externos | Scripts do livro e termos isolados disponíveis | Aba Etapas do professor compara os três resultados no mesmo estado/robô, sem alterar a trajetória. Exportação inclui etapas. |
| Várias forças/binários em pontos de elos | Motor aceitava; ponte só oferecia carga no TCP | Aba Cargas nos corpos, lista editável de cargas. Pontos locais, F/momento em W. Carga simples TCP permanece e soma uma única vez. |
| Trabalho virtual e sinais | Motor validado, pouco visível na ponte | Serial usa cargas_dh, Stewart reduz o conjunto ao centro da plataforma contando cada braço uma vez. Tests de superposição/potência/NE. |
| Rayleigh e B acoplada | API serial aceitava, tela só diagonal | Aba Atrito e molas oferece B simétrica PSD para seriais; desativada mantém b diagonal. D=B*dq e potência=2*Rayleigh exibidos. |
| Potenciais elásticos da Stewart | Motor aceitava k/l0; ponte fixava zero | Tabela por perna com k e comprimento de repouso. Repouso da mola é distinto do zero L0 do atuador. Valores zero preservam o caso anterior. |
| Energias e conferência independente | Dados parcialmente exportados; inspeção manual do MAT | Aba Energias e conferência: K, P, Rayleigh, dissipação e resíduos. Serial registra Newton–Euler e recuperação de ddq pela direta quando M invertível; Stewart usa referência NE do motor. |
| Reutilizar a mesma descrição física | Precisava redigitar a cada envio | Carregar propriedades de resultado integrado MAT confere eixos, transformações, ferramenta/base/cursos antes de aplicar dados. Trajetória atual não é substituída. |
| Cinco exemplos 4.1–4.5 e simbólico aprovado | Aplicação independente, sem entrada na central integrada | Botão Dinâmica / livro abre a interface original. Identifica modelos independentes; para o robô da cinemática usa-se o envio de resultado. |
| Verificar o programa combinado | Botão central só verificava cinemática | No ambiente integrado o botão chama verificar_integracao(true); em uso cinemático isolado mantém a suíte anterior. |

## Onde usar

- Abrir na raiz com `app_robotica_integrada`.
- Simular; enviar resultado à dinâmica.
- **Dados físicos**: massa, CM, tensor, gravidade, carga simples TCP, Qdis e
  b diagonal. Botão de carregar propriedades do mesmo robô abaixo dos campos.
- **Cargas nos corpos**: Adicionar carga; ativar linha; informar elo, ponto
  local [m], força em W [N], binário adicional em W [N.m]. Na Stewart elo 1
  é a plataforma. Não repetir o peso próprio já em G, nem repetir braço de
  alavanca como momento adicional. Cargas são constantes em W nesta tela.
- **Atrito e molas**: seriais têm B acoplada opcional, no sistema das mesmas
  coordenadas q recebidas. Stewart tem k/repouso por perna, e b continua no
  campo principal; não generalizamos o motor para B acoplada nas pernas.
- **Ver M/C/termos**: consultar também etapas, energias e resíduos por amostra.
- **Exportar resultado** inclui propriedades físicas, cargas, etapas,
  conferências, snapshot cinemático e geometria usados no cálculo.

Dados ausentes continuam em NaN até preenchimento ou hipótese didática
explicitamente aceita. Importação de propriedades é recusada se a geometria
mudar: trocar um elo não autoriza transplantar CM/tensor antigos sem revisão.
Forças em pontos de outros corpos não tornam uma arquitetura diferente
compatível apenas pelo nome da família. Cargas variáveis no tempo não são
inferidas por esta tabela; devem ser modeladas explicitamente.

## O que permanece fora da etapa acordada

- Controle por torque computado, evolução temporal por integração da dinâmica,
  saturação/motores e simulação de stick-slip foram expressamente adiados.
  A animação percorre a trajetória calculada; não é integração da planta.
- RRR 6 GL XYX paramétrico foi implementado em forma fatorada, com consulta
  integrada própria. A execução nativa dessa geração ainda precisa ser conferida.
- Dinâmica rígida das pernas da Stewart implementada com cilindro/haste e
  transmissão equivalente, mediante propriedades explícitas. Flexibilidade,
  folgas, dinâmica hidráulica/elétrica e colisões físicas completas continuam fora.
- Restrições gerais phi/Jphi e multiplicadores permanecem no núcleo existente;
  não há identificação automática de mecanismos fechados a partir de desenhos.
- Molas seriais arbitrárias exigem Pextra no modelo apropriado. Não se inventa
  uma topologia de mola entre elos só por haver um campo k.
- Objeto rigidamente transportado requer massa/CM/inércia combinados pelo
  helper existente agregar_carga_rigida; peso externo não substitui sua inércia.
- Valores comerciais de todas as arquiteturas ainda não foram fornecidos.
  Nenhuma massa/inércia foi declarada real só pela escala geométrica.

## Validação nesta revisão

- Parser/lint dos arquivos MATLAB completos: aprovados.
- Referência independente anterior: 840 configurações de frames/pulsos.
- 120 referências adicionais: cargas/pontos/momentos e trabalho virtual,
  gradiente do potencial elástico, Rayleigh com B acoplada. Diferenças de
  potência menores que 4e-15, gradiente das molas menor que 5e-9.
- Auditoria independente da cinemática repetida.
- Tests MATLAB ampliados: cargas nos elos com superposição, B acoplada,
  energias, direta/inversa, molas/cargas Stewart, recarga e geometria trocada;
  teste gráfico inclui carga adicional no corpo, energias e etapas na consulta.

Não há MATLAB/Octave executável neste ambiente. Estas últimas extensões
precisam de `verificar_integracao(true)` e `testar_interface_integracao` no
MATLAB. As aprovações nativas já recebidas e o MAT Stewart de referência
validam as versões/casos anteriores, não substituem esta reexecução.
