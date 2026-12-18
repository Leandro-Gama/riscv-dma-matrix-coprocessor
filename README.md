# RISC-V com coprocessador de multiplicação matricial e DMA

Sistema digital que calcula **C = A × B**. Uma CPU RISC-V RV32I configura e dispara a operação, um controlador de DMA move os dados de forma autônoma entre a memória compartilhada e o acelerador, e um *systolic array* parametrizável (`ARRAY_SIZE` = 2, 4, 8) faz a multiplicação, com particionamento em blocos (*tiling*) para matrizes maiores que a malha.

Projeto final da Fase 03 do CI Digital. O enunciado está em [01.Specs/](01.Specs/).

## Resultado

O sistema está completo: a CPU real executa o firmware, o DMA move os dados e a malha calcula, com matrizes de qualquer tamanho que caiba na memória.

- **Verificação:** 89 de 89 execuções como esperado no sistema completo, e outras 89 de 89 sem a CPU. Em cada conjunto, 75 têm de passar e passaram; 14 levam um defeito de propósito e foram reprovadas. A cobertura funcional é de 100% nas três malhas com elementos de 8 bits.
- **Síntese e desempenho,** em 45 nm no canto lento (0,9 V, 125 °C), com elementos de 8 bits:

| | Malha 2 × 2 | Malha 4 × 4 | Malha 8 × 8 |
|---|---|---|---|
| Frequência máxima (MHz) | 263 | 263 | 263 |
| Área sem as memórias (µm²) | 33.495 | 39.766 | 66.193 |
| Ciclos para multiplicar 8 × 8 por 8 × 8 | 6841 | 3113 | 1534 |
| Tempo da mesma multiplicação (µs) | 26,0 | 11,8 | 5,8 |

A malha 8 tem 16 vezes mais elementos que a malha 2 e é cerca de 4,5 vezes mais rápida. O que limita é o transporte dos dados pelo barramento, e não a conta. A análise está no [relatório](08.Docs/relatorio_final/relatorio_final.pdf).

## Onde está cada entregável

| Entregável | Onde |
|---|---|
| Relatório técnico | [08.Docs/relatorio_final/relatorio_final.pdf](08.Docs/relatorio_final/relatorio_final.pdf) |
| Slides da defesa | [08.Docs/apresentacao_final/](08.Docs/apresentacao_final/) |
| RTL da CPU, do DMA e do acelerador | [04.RTL/cpu/](04.RTL/cpu/), [04.RTL/dma/](04.RTL/dma/), [04.RTL/accel/](04.RTL/accel/) |
| Top-level e integração | [04.RTL/soc/soc_top.sv](04.RTL/soc/soc_top.sv), [04.RTL/common/](04.RTL/common/) |
| Firmware, fonte e binário | [05.Verification/soc/firmware/](05.Verification/soc/firmware/): `mm_fw.S` e `mm_fw.hex` |
| Modelo de referência | [03.Reference/](03.Reference/) |
| Ambiente UVM do sistema, com as evidências | [05.Verification/soc/](05.Verification/soc/README.md) |
| Testes de cada bloco | [05.Verification/unit/](05.Verification/unit/) |
| Síntese: resultados e relatórios brutos | [07.Synthesis/resultados.md](07.Synthesis/resultados.md), [07.Synthesis/runs/](07.Synthesis/runs/) |
| Demonstração em forma de onda | [08.Docs/demo/](08.Docs/demo/README.md) |
| Especificação e decisões de arquitetura | [08.Docs/e1_especificacao.md](08.Docs/e1_especificacao.md), [02.Architecture/decisions/](02.Architecture/decisions/) |

O andamento de cada entrega está no [roadmap](02.Architecture/roadmap.md).

## Time

| Bloco | Responsável | Diretórios |
|---|---|---|
| CPU (RV32I + firmware) | Carolina Correia | `04.RTL/cpu`, `06.Firmware`, `05.Verification/unit/cpu` |
| DMA | Valério Gabriel | `04.RTL/dma`, `05.Verification/unit/dma` |
| Acelerador (systolic array) | Gustavo Santiago | `04.RTL/accel`, `05.Verification/unit/accel_top_tb.sv` |
| Sistema (memória, barramento, top-level, golden model, UVM integrado, síntese do sistema) | Leandro Gama | `04.RTL/common`, `04.RTL/soc`, `03.Reference`, `05.Verification/{common,models,subsys,soc,unit/soc}`, `07.Synthesis`, `08.Docs` |

## Estrutura

| Diretório | Conteúdo |
|---|---|
| [01.Specs/](01.Specs/) | enunciado e divisão de tarefas (somente leitura) |
| [02.Architecture/](02.Architecture/) | cronograma, decisões de arquitetura (ADRs), contrato de interfaces, diagramas |
| [03.Reference/](03.Reference/) | modelo de referência (golden model) em Python |
| [04.RTL/](04.RTL/) | RTL em SystemVerilog sintetizável, um subdiretório por bloco |
| [05.Verification/](05.Verification/) | testbenches unitários, VIP, modelos, ambientes de subsistema e sistema (UVM) |
| [06.Firmware/](06.Firmware/) | reservado ao firmware; o que o sistema executa está em [05.Verification/soc/firmware/](05.Verification/soc/firmware/) |
| [07.Synthesis/](07.Synthesis/) | scripts, constraints e reports do Genus |
| [08.Docs/](08.Docs/) | relatório, slides e evidências de cada entrega |

## Como rodar

Pré-requisitos (ambiente padrão do curso, WSL `cademics-cepedi`):

| Ferramenta | Versão | Observação |
|---|---|---|
| Cadence Xcelium | 24.09 | com UVM |
| Cadence Genus | 25.13 | — |
| Python | ≥ 3.9 | só biblioteca padrão |
| Verible | qualquer recente | lint; caminho configurável com `make VERIBLE_DIR=...` |
| GNU make, bash | — | — |

A partir da raiz do repositório:

```bash
git clone https://github.com/Leandro-Gama/riscv-dma-matrix-coprocessor.git && cd riscv-dma-matrix-coprocessor
make help        # lista os alvos
make check       # testes Python + lint + elaboração (não precisa de licença)
make all         # todas as simulações, com o veredito de cada etapa repetido no fim
make demo-wave   # uma multiplicação aberta no SimVision, com as cinco fases marcadas
make syn-soc ARRAY_SIZE=8 SYN_PERIOD=4.0   # síntese do sistema em uma malha e um período (ns)
```

O `make all` leva de 30 a 40 minutos. A síntese precisa da biblioteca gsclib045 em `07.Synthesis/lib/`, como explica o [README da síntese](07.Synthesis/README.md).

Antes de simular ou sintetizar, `cadence-check` deve passar. Se falhar, rode `cadence-login`.

As convenções de código e de colaboração estão em [CONTRIBUTING.md](CONTRIBUTING.md).
