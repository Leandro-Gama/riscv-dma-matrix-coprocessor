# Ciclos de uma multiplicação no sistema completo

Quanto tempo o sistema leva para multiplicar duas matrizes nas três malhas, e em que esse tempo é gasto. O sistema medido é o de entrega: CPU real, DMA e acelerador ligados pela mesma interconexão AXI4-Lite. A contagem vai do comando de início do DMA até o fim da operação.

## Total de ciclos

Elementos de 8 bits.

| Matrizes | Malha 2 × 2 | Malha 4 × 4 | Malha 8 × 8 |
|---|---|---|---|
| 8 × 8 por 8 × 8 | 6841 | 3113 | 1534 |
| 32 × 32 por 32 × 32 | 425737 | 192905 | 93577 |

Cada vez que o lado da malha dobra, o tempo cai pela metade (2,2 vezes de 2 para 4; 2,0 a 2,1 vezes de 4 para 8). O número de elementos de processamento, porém, quadruplica. A malha 8 tem 16 vezes mais elementos que a malha 2 e é 4,5 vezes mais rápida.

## Em que o tempo é gasto

Matrizes 8 × 8, elementos de 8 bits. As fases somam o total, menos 3 ciclos entre o comando da CPU e o início do DMA.

| Fase | Malha 2 × 2 | Malha 4 × 4 | Malha 8 × 8 |
|---|---|---|---|
| Buscar B na memória e entregar à malha | 464 | 452 | 449 |
| Buscar A na memória e entregar à malha | 1872 | 904 | 450 |
| Comandar a malha e esperar o fim | 976 | 196 | 49 |
| Ler o resultado da malha | 960 | 512 | 255 |
| Reler C na memória, para somar os blocos | 960 | 320 | 0 |
| Gravar C na memória | 1472 | 704 | 320 |
| Controle do DMA entre blocos | 134 | 22 | 8 |
| **Total das fases** | **6838** | **3110** | **1531** |
| Ciclos em que a malha carrega pesos ou calcula | 288 (4,2%) | 96 (3,1%) | 30 (2,0%) |

A última linha não é mais uma fase: esses ciclos estão dentro de "comandar a malha e esperar o fim".

Com matrizes 32 × 32 a divisão é parecida, e a malha trabalha em 4,0%, 2,8% e 1,6% do tempo.

| Fase, 32 × 32 | Malha 2 × 2 | Malha 4 × 4 | Malha 8 × 8 |
|---|---|---|---|
| Buscar B | 7424 | 7232 | 7184 |
| Buscar A | 119040 | 57856 | 28752 |
| Comandar e esperar | 55552 | 10048 | 2272 |
| Ler da malha | 61440 | 32768 | 16320 |
| Reler C | 76800 | 35840 | 15360 |
| Gravar C | 97280 | 48128 | 23552 |
| Controle | 8198 | 1030 | 134 |
| **Total das fases** | **425734** | **192902** | **93574** |
| Ciclos em que a malha trabalha | 16896 | 5376 | 1536 |

## O que os números dizem

- **O gargalo é transportar os dados.** A malha 8 multiplica as duas matrizes 8 × 8 em 30 ciclos: 8 para carregar os pesos e 22 para passar as entradas. Os outros 1504 são transporte e controle.
- **O DMA move um elemento por vez.** Cada elemento lido da memória custa 6 ciclos, e cada palavra entregue à malha custa 4. Com 8 bits, quatro elementos vão na mesma palavra, o que dá 7 ciclos por elemento.
- **A leitura de status da CPU tem um custo.** Dos 6 ciclos de cada leitura da memória, 1 é da CPU, que entra no barramento entre uma transação do DMA e a seguinte. A próxima seção mede isso.
- **Por que o tempo cai pela metade, e não a um quarto.** Com a malha maior, cada elemento de A é reenviado menos vezes e há menos somas parciais de C para ler e gravar. A quantidade de dados movidos cai na mesma proporção do lado da malha, não da área dela.
- **O DMA trabalha sozinho.** Na operação 8 × 8 na malha 8, ele fez 201 leituras e 99 escritas. A CPU só acessou os registradores do DMA e o bloco de parâmetros.

## Quanto custa a CPU ler o status em laço

A mesma multiplicação 8 × 8 por 8 × 8, com um firmware de teste que dá a partida e fica sem usar o barramento até o DMA terminar. A contagem é a soma das fases.

| Malha | Firmware do projeto, lendo em laço | Sem leituras durante a operação | Diferença |
|---|---|---|---|
| 2 × 2 | 6838 | 6038 | 800 (12%) |
| 4 × 4 | 3110 | 2706 | 404 (13%) |
| 8 × 8 | 1531 | 1334 | 197 (13%) |

A prioridade do barramento é do DMA, mas ela só decide quando os dois pedem no mesmo ciclo. O DMA passa um ciclo sem pedir nada entre duas transações, e a CPU entra nesse ciclo. Um firmware que leia o status com menos frequência recupera esse tempo sem mudar o hardware.

Para repetir: copie `05.Verification/soc/firmware/mm_fw.S`, acrescente antes do rótulo `poll` um laço que conte até 4000 sem acessar a memória, monte com `03.Reference/tools/rv32i_asm.py` e passe o resultado em `UVM_PLUS_soc=+MM_FW=<arquivo>`, com caminho relativo à pasta da simulação.

## Elementos mais largos

Matrizes 8 × 8 na malha 8:

| Largura do elemento | Ciclos | O que muda |
|---|---|---|
| 8 bits | 1534 | quatro elementos por palavra entregue à malha |
| 16 bits | 1662 | dois elementos por palavra |
| 32 bits | 1918 | um elemento por palavra |

## Como reproduzir

Xcelium 24.09, seed 1. Cada comando mede uma malha e um tamanho de matriz:

```bash
make uvm TEST=mm_perf_test ARRAY_SIZE=8 EXTRA="+PERF_M=8 +PERF_K=8 +PERF_N=8"
```

Troque `ARRAY_SIZE` por 2 ou 4, `PERF_*` por 32, ou acrescente `DATA_WIDTH=16`. O log fica em `build/uvm/soc_s<malha>_w<largura>/mm_perf_test_s1.log`. Trecho da malha 8:

```
[MM_PHASES] ARRAY_SIZE=8 DATA_WIDTH=8 fetch_b=449 fetch_a=450 command=49 read_mesh=255 read_c=0 write_c=320 other=8 total=1531 mesh_busy=30
[MM_LATENCY] ARRAY_SIZE=8 DATA_WIDTH=8 M=8 K=8 N=8 irq_en=1 latency=1534 op_cycles=1655
[MM_AUTONOMY] op 0: the CPU made 219 accesses (DMA registers and parameter block only), the DMA made 201 reads and 99 writes
```

`latency` é o total da primeira tabela. `op_cycles` conta também a configuração feita pela CPU antes do comando de início. As fases vêm de uma sonda de simulação, `05.Verification/soc/probes/phase_probe.sv`, que só observa a FSM do DMA.
