# Ciclos de uma multiplicação no sistema completo

Esta tabela mostra quanto tempo o sistema leva para multiplicar duas matrizes 8 × 8 de 8 bits, nas três malhas. O sistema é o de hoje: a CPU real, o DMA e o acelerador conversando pela mesma interconexão AXI4-Lite. A contagem vai do comando de início do DMA até o fim da operação.

| Malha | Ciclos | Leituras do DMA | Escritas do DMA | Ciclos por transação do DMA | Multiplicações por ciclo | Ocupação dos elementos de processamento |
|---|---|---|---|---|---|---|
| 2 × 2 | 6841 | 912 | 417 | 5,1 | 0,075 | 1,9% |
| 4 × 4 | 3113 | 416 | 189 | 5,1 | 0,16 | 1,0% |
| 8 × 8 | 1534 | 201 | 99 | 5,1 | 0,33 | 0,5% |

Como ler a tabela:

- Uma multiplicação 8 × 8 × 8 tem 512 multiplicações-e-somas. "Multiplicações por ciclo" é 512 dividido pelos ciclos.
- "Ocupação" é esse número dividido pela quantidade de elementos de processamento da malha (4, 16 ou 64). Ela diz quanto da malha está trabalhando, em média.
- A malha 8 tem 16 vezes mais elementos que a malha 2 e é só 4,5 vezes mais rápida. Quase todo o tempo vai para mover dados, não para calcular. O DMA move um elemento por transação, e cada transação custa cerca de 5 ciclos.
- A malha 8 calcula de fato por 30 ciclos: 8 para carregar os pesos e 22 para passar as entradas. O restante dos 1534 é movimento de dados.
- Com o modelo de CPU, no lugar da CPU real, os números eram 6970, 3166 e 1560. A CPU real não muda o quadro, porque ela só configura e espera.

## Como reproduzir

Repositório na tag `e4` (as correções de integração de 13/12 sobre o commit `36b713c`); Xcelium 24.09; seed 1.

```bash
make regress
```

Cada linha sai do teste de latência da sua malha:

| Malha | Log | Linha |
|---|---|---|
| 2 × 2 | `build/uvm/soc_s2_w8/mm_latency_test_s1.log` | 182 e 183 |
| 4 × 4 | `build/uvm/soc_s4_w8/mm_latency_test_s1.log` | 182 e 183 |
| 8 × 8 | `build/uvm/soc_s8_w8/mm_latency_test_s1.log` | 182 e 183 |

Trecho do log da malha 8:

```
[MM_LATENCY] ARRAY_SIZE=8 DATA_WIDTH=8 M=8 K=8 N=8 irq_en=1 latency=1534 op_cycles=1652
[MM_AUTONOMY] op 1: the CPU made 219 accesses (DMA registers and parameter block only), the DMA made 201 reads and 99 writes
```

`latency` é o número da tabela. `op_cycles` conta também a configuração feita pela CPU antes do comando de início.
