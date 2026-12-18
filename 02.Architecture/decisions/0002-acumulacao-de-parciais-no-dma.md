# 0002 — Somas parciais de K acumuladas pelo DMA, com C em DATA_WIDTH bits

- **Status:** aceita, como construída
- **Data:** 22/11/2026; aceita em 13/12/2026
- **Blocos afetados:** DMA, Acelerador, Sistema
- **Aprovações:** Sistema (Leandro Gama), 13/12/2026

## Contexto

A primeira versão da especificação deixou em aberto quem somaria os blocos parciais de C e em que ordem o DMA percorreria os blocos. O RTL do acelerador, entregue em 14/11:
- zera as somas parciais a cada START, ou seja, não acumula entre um bloco e outro de K;
- guarda em `DATA_OUT` só os `DATA_WIDTH` bits baixos de cada resultado.

Quando K > `ARRAY_SIZE`, alguém precisa somar os blocos parciais de C. O DMA precisava dessa resposta para fechar a FSM.

## Alternativas

| Alternativa | Prós | Contras |
|---|---|---|
| **DMA soma: lê C, soma o bloco novo e grava de volta** | não muda o acelerador; funciona com qualquer ordem de blocos | mais tráfego de C no barramento (uma leitura a mais por elemento a partir do segundo bloco de K) |
| Acelerador ganha modo de acumulação entre STARTs | menos tráfego; o DMA só grava C no último bloco de K | muda o RTL e o testbench já entregues do acelerador; obriga a percorrer todos os K de um bloco de C antes de passar ao próximo, recarregando os pesos com mais frequência |
| `DATA_OUT` com o acumulador inteiro e C em 32 bits | resultado sem estouro para os casos pequenos | muda o tamanho do buffer de saída, o acelerador e o golden; não resolve a soma entre blocos sozinho |

## Critérios e evidência

- **Não mexer no acelerador, já entregue e verificado.** A primeira alternativa usa o acelerador como está.
- **Fechar com o golden.** `golden/systolic_array.py` já soma bloco a bloco e devolve o resultado com *wrap* em `DATA_WIDTH` bits. Somando no DMA módulo 2^`DATA_WIDTH`, o resultado é o mesmo, sem precisar mudar o golden.
- **Custo medido.** Na malha 8 com elementos de 8 bits, no sistema completo, um bloco só (8 × 8 × 8) leva 1534 ciclos e K = 24 (três blocos de K) leva 5352, 750 a mais que o triplo. Desses, 640 são as duas releituras de C. No testbench do DMA, com uma memória mais rápida e sem CPU, eram 1014 e 3414. A releitura pesa, mas cabe na decisão do [ADR 0001](0001-barramento-axi4-lite.md) de deixar o desempenho para depois.

## Decisão

- O DMA soma as parciais: no primeiro bloco de K grava C direto; nos seguintes, lê C, soma e grava.
- C fica com `DATA_WIDTH` bits por elemento, no mesmo formato de A e B, e a soma dá a volta módulo 2^`DATA_WIDTH`.
- Ordem dos blocos: n por fora, k no meio, m por dentro. O bloco de B (pesos) é carregado uma vez e os blocos de A passam por ele, como no weight-stationary.

## Consequências

- **Contrato de interfaces (ICD):** a primeira versão da especificação dizia "C com 4 bytes (32 bits) por elemento" (provisório). Passou a ser `DATA_WIDTH / 8` bytes, igual a A e B. Com elementos de 32 bits, C é igual ao de um software com inteiros de 32 bits; com 8 e 16 bits, dá a volta nessa largura.
- **DMA:** implementado assim desde a Entrega 3 (`04.RTL/dma`).
- **Acelerador:** nada muda.
- **Verificação:** o golden de referência para C é `systolic_array()`. O testbench do DMA e o ambiente UVM do sistema comparam com ele, e a regressão completa passa nas três malhas.
- **Se o desempenho virar prioridade:** o modo de acumulação no acelerador volta a ser opção, por novo ADR. Na malha 2, reler C toma 14% do tempo da multiplicação 8 × 8 por 8 × 8; na malha 8, que resolve tudo em um bloco, não há releitura.
