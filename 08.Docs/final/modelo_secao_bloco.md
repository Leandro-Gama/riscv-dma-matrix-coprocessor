# Modelo da seção de cada bloco no relatório final e dos slides do bloco

Este modelo vale para os blocos CPU, DMA e acelerador. O relatório final é **um único PDF**. Ele tem uma seção por bloco, escrita pelo dono do bloco, e o Leandro junta tudo num documento só. Os slides seguem a mesma lógica: cada um faz os slides do próprio bloco e os apresenta.

**Prazo: terça 15/12, 20h.** Seção do relatório, slides e números de síntese.

## Como entregar

- **Texto:** um arquivo Markdown por bloco, `08.Docs/final/secao_cpu.md`, `secao_dma.md` ou `secao_acelerador.md`. Pode ser por pull request ou mandando o arquivo direto para o Leandro. Também serve Word ou Google Docs: o conteúdo importa mais que o formato.
- **Figuras:** em `08.Docs/final/figuras/`, como PNG ou SVG. Diagramas são imagem, desenhados no draw.io, no PowerPoint ou à mão e escaneados. Um `.drawio` precisa ir junto com o PNG exportado dele.
- **Slides:** um `.pptx` com os 6 a 8 slides do bloco, feito a partir do modelo do projeto (explicado no fim deste arquivo).
- **Tamanho:** de 2 a 4 páginas de texto, mais as figuras.

## O que a seção precisa ter

A ordem é: primeiro o que o bloco faz, depois como faz por dentro, depois os números. Quem lê é o avaliador, que não viu o projeto ser feito.

### 1. O que o bloco faz

Um parágrafo concreto. Ele responde a três perguntas:
- o que entra no bloco e o que sai dele;
- quem fala com ele;
- o que ele faz numa multiplicação C = A × B.

Exemplo do tom: "O DMA lê os blocos de A e B da memória de dados, carrega o acelerador, dispara o cálculo e grava C de volta. A CPU só escreve os registradores e espera o fim."

### 2. Interface

- **Portas:** tabela com nome, direção, largura e função.
- **Registradores visíveis no barramento**, se o bloco tiver: endereço, nome, acesso e significado de cada bit.
- **Protocolo:** quem inicia, em que ordem as coisas acontecem e como o fim é sinalizado.

Se algo difere da especificação da primeira entrega (`08.Docs/e1_especificacao.md`), diga o que mudou e por quê.

### 3. Microarquitetura

- **Diagrama de blocos interno**, em figura com legenda.
- **Máquina de estados em figura:**
  - um círculo por estado;
  - setas com a condição de cada transição;
  - uma tabela curta dizendo o que o bloco faz em cada estado.
- **Parâmetros e larguras:** cada largura com o motivo. Exemplo: "o acumulador tem 2 × DATA_WIDTH + log2(N) bits para a soma de N produtos nunca estourar".
- **Latência em ciclos**, em função dos parâmetros. Exemplo: "o cálculo leva 3N − 2 ciclos depois do START".

### 4. Como foi verificado

- **O testbench:**
  - o que ele faz;
  - contra o que compara (o modelo de referência em Python, o golden model);
  - quais configurações roda.
- **Os números:** quantos casos, quantas configurações e quantas seeds. Escreva cada número com o que ele significa, por exemplo "99 multiplicações por seed, todas iguais ao modelo de referência".
- **O comando que roda o teste**, a partir da raiz do repositório, e a linha do log que mostra o veredito.
- **O que não foi testado.**

### 5. Síntese

- **Configuração:** a biblioteca (gsclib045, a mesma do sistema), o período pedido e os parâmetros (N, DATA_WIDTH).
- **Resultados:**
  - área total, em µm² e em número de células;
  - frequência máxima;
  - caminho crítico: de onde sai, onde chega e por que ele é o mais lento.
- **Para o acelerador:** as 3 malhas (2, 4 e 8) lado a lado, e como a área cresce com N.

A síntese do sistema inteiro, feita pelo Leandro, também mostra a área de cada bloco dentro do sistema. Vale comparar com o seu número isolado: se a diferença for grande, explique de onde ela vem.

### 6. Limitações

O que o bloco não faz, o que ficou simplificado e o que vocês fariam com mais tempo. Dizer as limitações com franqueza conta a favor.

## O que cada bloco não pode deixar de fora

O enunciado cobra alguns pontos de forma explícita. Eles precisam estar na seção.

| Bloco | Ponto obrigatório |
|---|---|
| CPU | as instruções suportadas; como o core espera o barramento, ou seja, o que acontece com o programa enquanto um acesso à memória ou a um registrador não termina; o que acontece num erro de barramento; a interrupção, implementada ou não, e como o fim da operação é detectado; o firmware passo a passo (o que ele escreve em cada registrador do DMA e como espera o fim) |
| DMA | **a máquina de estados descrita estado por estado** (o enunciado pede isso no relatório); os registradores; a ordem em que os blocos de A, B e C são percorridos; o tratamento das bordas, quando a matriz não é múltipla do tamanho da malha; a soma das parciais de K; quantos ciclos leva cada elemento transferido |
| Acelerador | o fluxo de dados (pesos fixos nos elementos de processamento, com as entradas atravessando a malha), em figura; a unidade MAC; **a largura dos operandos e do acumulador, com a justificativa** (o enunciado pede isso explicitamente) e o que acontece com os bits além de DATA_WIDTH na saída; a latência de LOAD e de START em função de N; os buffers DATA_IN e DATA_OUT |

## Regras de escrita

- **Frases curtas, voz ativa.** "O DMA grava C", e não "a gravação de C é realizada pelo DMA".
- **Termo novo explicado no primeiro uso:** tiling, weight-stationary, PE, MAC, golden model, fmax, caminho crítico.
- **Número sempre com o que ele significa.** "1560 ciclos, do START ao fim, para multiplicar duas matrizes 8 × 8 na malha 8 × 8", e não só "1560".
- **A seção se lê sozinha.** Nada de "ver seção 3" nem "conforme combinado": diga a coisa por extenso.
- **Figuras com legenda** e citadas no texto ("A Figura 2 mostra…").
- **Nomes de sinais, arquivos e parâmetros** entre crases (`DATA_WIDTH`, `dma_ctrl.sv`). Trechos de código só se forem curtos e indispensáveis.

## Slides do bloco

Use como base `08.Docs/apresentacao_verificacao/slides_verificacao.pptx`, que é o modelo do projeto (tema claro, CI DIGITAL - CEPEDI, formato 16:9):
- duplique um slide do miolo e troque o conteúdo;
- mantenha o rodapé "CI DIGITAL - CEPEDI", o número da página e a posição do título.

A defesa tem 40 minutos, cerca de 10 por pessoa, e cada um apresenta o próprio bloco. Isso dá 6 a 8 slides:

| Slide | Conteúdo |
|---|---|
| 1 | O que o bloco faz e onde ele fica no sistema. Use o diagrama do sistema com o bloco destacado. |
| 2 | A interface: os sinais e registradores que os outros blocos enxergam, e quem conversa com o bloco. |
| 3 | Como funciona por dentro: o diagrama interno ou a máquina de estados. |
| 4 e 5 | O detalhe que vale mostrar. CPU: a espera do barramento e o firmware. DMA: o tiling e as bordas. Acelerador: os dados atravessando a malha e as larguras. |
| 6 | Como foi verificado: número de casos, configurações e o veredito. |
| 7 | Síntese: área, fmax e caminho crítico; para o acelerador, as 3 malhas lado a lado. |
| 8 | Limitações e o que faria com mais tempo. |

**Checklist antes de mandar:**
- [ ] cada slide tem uma ideia só, com um título que diz essa ideia;
- [ ] mais figura que texto, com no máximo 5 linhas de texto por slide;
- [ ] números com unidade e com o que significam;
- [ ] notas do apresentador com o que você vai falar em cada slide;
- [ ] você consegue apresentar o bloco em 10 minutos, cronometrado.
