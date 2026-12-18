# Síntese das três configurações

O sistema inteiro foi sintetizado com malha 2 × 2, 4 × 4 e 8 × 8, com elementos de 8 bits. Cada coluna é o menor período de clock em que todos os caminhos couberam.

| | Malha 2 | Malha 4 | Malha 8 |
|---|---|---|---|
| Elementos de processamento | 4 | 16 | 64 |
| Menor período que fecha (ps) | 3.800 | 3.800 | 3.800 |
| Folga nesse período (ps) | 0 | 0 | 0 |
| Primeiro período que não fecha (ps) | 3.750 | 3.750 | 3.750 |
| Folga no que não fecha (ps) | -20 | -6 | -33 |
| **Frequência máxima (MHz)** | **263** | **263** | **263** |
| **Área sem as memórias (µm²)** | **33.495** | **39.766** | **66.193** |
| Área com memórias de 256 bytes (µm²) | 72.371 | 78.647 | 105.030 |
| Células, com as memórias | 20.122 | 21.865 | 29.537 |
| Flip-flops, com as memórias | 6.445 | 6.901 | 8.811 |
| Potência estimada pela ferramenta (mW) | 5,0 | 5,4 | 7,0 |
| **Ciclos de uma multiplicação 8 × 8 por 8 × 8** | **6841** | **3113** | **1534** |
| **Tempo dessa multiplicação (µs)** | **26,0** | **11,8** | **5,8** |
| Ganho de tempo sobre a malha 2 | 1 | 2,2 | 4,5 |
| Área sobre a da malha 2 | 1 | 1,2 | 2,0 |

Os ciclos foram medidos em simulação, do comando de início até o fim: veja [ciclos.md](../05.Verification/soc/evidencias/ciclos.md).

## Onde está a área

| Área (µm²) | Malha 2 | Malha 4 | Malha 8 |
|---|---|---|---|
| Acelerador | 2.734 | 9.128 | 35.603 |
| DMA | 10.356 | 10.196 | 10.190 |
| CPU | 19.235 | 19.259 | 19.219 |
| Interconexão, decodificador e adaptador | 1.170 | 1.184 | 1.181 |
| Parte do acelerador | 8% | 23% | 54% |

![Área por bloco nas três malhas](figuras/area_por_bloco.png)

CPU, DMA e interconexão têm o mesmo tamanho nas três malhas. Da malha 2 para a 8 o acelerador cresce 13 vezes, perto das 16 vezes mais elementos de processamento, e o sistema sem memórias cresce 2,0 vezes.

## O que limita a frequência

No período que fecha, o caminho mais longo é o mesmo nas três malhas, e fica dentro da CPU, que executa uma instrução inteira em um ciclo: o contador de programa endereça a memória de instruções, os registradores são lidos, a unidade aritmética compara e o resultado decide o próximo endereço. No primeiro período que não fecha, os piores caminhos são da CPU, e nenhum caminho interno do DMA ou da malha falha. Por isso **aumentar a malha não baixa a frequência do sistema**.

A folga do pior caminho que começa e termina em cada bloco, no primeiro período que não fecha, mostra quem segura o clock. Negativa quer dizer que o caminho não coube. Uma folga positiva pequena não quer dizer que o bloco está no limite: a ferramenta para de otimizar um caminho assim que ele cabe.

| Folga (ps) | Malha 2 | Malha 4 | Malha 8 |
|---|---|---|---|
| CPU | -20 | -6 | -33 |
| DMA | 4 | 10 | 3 |
| Acelerador | 946 | 340 | 246 |

### O acelerador sozinho

| | Malha 2 | Malha 4 | Malha 8 |
|---|---|---|---|
| Menor período que fecha (ps) | 1.900 | 2.000 | 2.100 |
| **Frequência máxima (MHz)** | **526** | **500** | **476** |
| Área (µm²) | 3.476 | 12.572 | 50.525 |
| Flip-flops | 241 | 699 | 2.596 |

Sozinho, o acelerador aceita um clock perto do dobro do clock do sistema, e cai um pouco quando a malha cresce. O caminho mais longo dele é a conta de um elemento de processamento: multiplicar, somar e guardar. Essa folga não é aproveitada, e um clock próprio para a malha não resolveria: ela já passa mais de 95% do tempo esperando dados.

## Área contra tempo

![Tempo da mesma multiplicação contra a área](figuras/tempo_contra_area.png)

- **Pelo sistema inteiro, a malha 8 compensa.** A área sobe 2,0 vezes e o tempo cai 4,5 vezes. O produto área × tempo, que mede quanto silício se gasta por multiplicação, fica 2,3 vezes menor que na malha 2, porque CPU, DMA e interconexão custam o mesmo em qualquer configuração.
- **Pelo acelerador, o retorno diminui.** São 13 vezes mais área para 4,5 vezes mais velocidade. Os dados não chegam no ritmo em que a malha consegue usá-los: o DMA move um elemento por vez.
- **A malha 4 é o meio-termo:** 2,2 vezes mais rápida que a malha 2, com 1,2 vez a área.

## O que estes números não dizem

- **Não houve leiaute.** A biblioteca não traz um modelo de fio, então os fios têm atraso zero e o período conta só as células. Num chip a frequência seria menor.
- **As memórias são rasas.** São 256 bytes feitos de flip-flops, no lugar de 16 KiB e 4 KiB. A de instruções é lida no mesmo ciclo, o que uma SRAM comum não faz: com ela, a CPU precisaria de um estágio de busca.
- **A potência é a estimativa da ferramenta**, sem a atividade de uma operação real. Serve para comparar as malhas, e não como consumo do chip.
- **Esforço médio e hierarquia preservada.** A ferramenta não mistura os blocos, para que a área de cada um possa ser lida. Outra configuração acharia números um pouco diferentes.

Condições: biblioteca gsclib045 (45 nm) no canto lento de 0,9 V e 125 °C, 5% do período reservado como incerteza do clock, Genus 25.13.

## Como repetir

```bash
make syn-sweep SYN_WHAT=soc ARRAY_SIZE=2 SWEEP_LOW=3600 SWEEP_HIGH=4000 SWEEP_STEP=50     # idem com 4 e 8
make syn-sweep SYN_WHAT=accel ARRAY_SIZE=2 SWEEP_LOW=1000 SWEEP_HIGH=2000 SWEEP_STEP=50   # idem com 4 e 8
```

Os relatórios brutos das corridas desta página estão em `runs/soc_n<malha>_p<período>/` e `runs/accel_n<malha>_p<período>/`. Todos os períodos tentados estão em `runs/sweep_*.md`.
