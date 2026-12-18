# 04.RTL

RTL em SystemVerilog sintetizável, um diretório por bloco. O topo do sistema é [soc/soc_top.sv](soc/soc_top.sv).

| Diretório | Bloco | Módulo principal | Dono |
|---|---|---|---|
| `cpu/` | processador RISC-V RV32I | `cpu_top` | CPU |
| `dma/` | controlador de DMA: máquina de estados, contadores e endereços | `dma_top` | DMA |
| `accel/` | malha sistólica e seus buffers | `accel_top` | Acelerador |
| `soc/` | integração: interconexão AXI4-Lite, memória de dados, adaptador do acelerador e topo | `soc_top` | Sistema |
| `common/` | mapa de memória, memórias e portas AXI4-Lite usadas por vários blocos | `soc_pkg` | Sistema |

## Parâmetros

O tamanho da malha é escolhido na elaboração, por um parâmetro do `soc_top`. O topo repassa o valor ao DMA, ao adaptador e ao acelerador, então nada mais precisa mudar.

| Parâmetro | Valores | O que define |
|---|---|---|
| `ARRAY_SIZE` | 2, 4 ou 8 | lado da malha e dos blocos em que o DMA divide as matrizes |
| `DATA_WIDTH` | 8, 16 ou 32 | bits de cada elemento de A, B e C |
| `DMEM_BYTES` | padrão 16 KiB | memória de dados |
| `IMEM_BYTES` | padrão 4 KiB | memória de instruções |
| `ARB_POLICY` | DMA primeiro (padrão) ou alternado | quem usa o barramento quando a CPU e o DMA pedem juntos |

Para simular ou sintetizar outra malha, basta o parâmetro na linha de comando:

```bash
make uvm TEST=mm_smoke_test ARRAY_SIZE=8 DATA_WIDTH=16
make syn-soc ARRAY_SIZE=8 SYN_PERIOD=4.0
```

As convenções de código estão em [CONTRIBUTING.md](../CONTRIBUTING.md), e os sinais entre os blocos em [02.Architecture/icd/](../02.Architecture/icd/).
