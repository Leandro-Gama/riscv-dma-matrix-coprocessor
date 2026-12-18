# Demonstração: uma multiplicação em forma de onda

A demonstração roda uma multiplicação no sistema completo, com a CPU real executando o firmware, e abre o resultado no SimVision com as cinco fases já marcadas. Não é preciso clicar em nada.

A conta foi escolhida para ser conferida de cabeça. A tem os números de 1 a 16, e B é duas vezes a matriz identidade. Então C é o dobro de A: 2, 4, 6, 8 e assim por diante.

## Como rodar

Na WSL `cademics-cepedi`, a partir da raiz do repositório, com a licença ativa:

```bash
make demo-wave           # malha 4: a matriz cabe inteira em um bloco
make demo-wave-tiling    # malha 2: a mesma matriz dividida em blocos
```

Cada comando simula (a última linha tem de ser `SIM PASS`) e abre a janela em cerca de meio minuto.

## A operação inteira

![A operação inteira](figuras/operacao_completa.png)

São 409 ciclos de trabalho do DMA, do comando de início ao fim. Os marcadores coloridos, no alto, mostram onde cada fase começa.

## Fase 1: a CPU configura o DMA

![Configuração](figuras/fase1_configuracao.png)

A CPU lê a operação da memória de dados e escreve nos registradores do DMA, a partir de `0x2000_0000`:

| `awaddr` | `wdata` | Significado |
|---|---|---|
| `20000000` | `10001000` | endereço de A |
| `20000004` | `10002000` | endereço de B |
| `20000008` | `10003000` | endereço de C |
| `2000000c`, `20000010`, `20000014` | `4` | dimensões M, K e N |
| `20000018` | `3` | início, com a interrupção habilitada |

**O que dizer:** são sete escritas. Daqui até o fim, a CPU não toca mais nas matrizes: o endereço que ela lê fica parado em `2000001c`, que é o registrador de status do DMA.

## Fase 2: o DMA busca os dados

![Busca](figuras/fase2_busca.png)

O DMA lê B em `10002000`, `10002001`, `10002002`, `10002003`: **um elemento por acesso**. Quando junta quatro, escreve a palavra no buffer do acelerador, em `40001000`.

**O que dizer:** esta é a fase mais longa. Cada leitura da memória leva seis ciclos: cinco da própria transação e um que a CPU ocupa, lendo o status no intervalo entre duas transações. É aqui que está o gargalo do sistema.

Depois de entregar o bloco de B, o DMA manda carregar os pesos (o pulso em `acc_load`) e passa a buscar A.

## Fase 3: a malha calcula

![Cálculo](figuras/fase3_calculo.png)

Os três sinais que coordenam o DMA e o acelerador aparecem juntos:
- **requisição:** o pulso em `acc_start`;
- **ocupado:** `state_q` em CALCULANDO;
- **conclusão:** `done_q` cai no início e volta no fim.

**O que dizer:** os elementos de A entram **em escada**. A primeira linha da malha recebe 1, 5, 9, 13, que é a primeira coluna de A. A segunda recebe 2, 6, 10, 14, um ciclo depois. A soma desce pela coluna, e em `previous_sum` aparecem 2, 10, 18 e 26: a primeira coluna de C. O bloco inteiro leva 10 ciclos.

## Fase 4: o DMA grava C

![Gravação](figuras/fase4_gravacao.png)

O DMA alterna entre ler um resultado do acelerador (`40002000`) e gravá-lo em C (`10003000`, `10003001`…). Os dados são 02, 04, 06, 08, 0A: o dobro de A.

**O que dizer:** `wstrb` anda 0001, 0010, 0100, 1000. Cada escrita altera só um byte da palavra, e os vizinhos ficam como estavam.

## Fase 5: o fim

![Fim](figuras/fase5_fim.png)

Depois da resposta da última escrita, o registrador de status liga DONE e a interrupção sobe. A CPU vê DONE na leitura seguinte.

## A mesma conta em blocos

![Blocos na malha 2](figuras/blocos_malha2.png)

Na malha 2, a matriz 4 × 4 não cabe. O DMA a divide em blocos de 2 × 2: são 4 cargas de pesos (`acc_load`) e 8 cálculos (`acc_start`). A partir do segundo bloco de K, aparece em roxo o estado LE_C: o DMA lê a soma parcial, junta o resultado novo e grava de volta. O trabalho sobe de 409 para 890 ciclos.

## Os nomes na onda e nos documentos

A janela mostra os estados do DMA com nomes em português. Nos documentos e no RTL eles têm os nomes do código:

| Na onda | No RTL | O que faz |
|---|---|---|
| LE_MEMORIA | `GATHER` | lê um elemento de A ou de B |
| ESCREVE_BUFFER | `IN_WRITE` | entrega uma palavra ao acelerador |
| CARREGA_PESOS, CALCULA | `LOAD`, `START` | comanda a malha |
| ESPERA_MALHA | `POLL` | lê o status da malha até o fim |
| LE_RESULTADO | `OUT_READ` | lê um resultado |
| LE_C, GRAVA_C | `C_READ`, `C_WRITE` | relê e grava C |

`acc_load` e `acc_start` são os fios que chegam às portas `load_i` e `start_i` do acelerador.

## Se a licença falhar no dia

As figuras acima, nesta ordem, contam a mesma história.
