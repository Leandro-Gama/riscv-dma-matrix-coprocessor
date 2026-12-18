# Roadmap

Documento vivo com o andamento do projeto até a defesa. Cada entrega lista o que o enunciado pede, quem faz, quando e em que pé está. As decisões de arquitetura não são tomadas aqui: ficam registradas como ADRs (Architecture Decision Records, um arquivo curto por decisão, com o contexto e o porquê) em [decisions/](decisions/).

Desde a primeira entrega, a integração trata CPU, DMA e acelerador como **interfaces**: enquanto um bloco não chega, entra no lugar dele um modelo de simulação com as mesmas portas. O modelo é trocado pelo RTL real quando o bloco é entregue.

**Atualizado em 16/12/2026.**

Status: `—` não iniciado · `em andamento` · `concluído` · `concluído c/ pendências`

## Onde estamos

O sistema está completo e verificado: CPU real, DMA, acelerador nas três malhas, memória e interconexão. A regressão com a CPU real termina com 89 de 89 execuções como esperado, e as três configurações foram sintetizadas. O relatório e os slides estão em [08.Docs/](../08.Docs/). A defesa é na sexta 18 e no sábado 19/12.

## Entrega 1: planejamento, microarquitetura e golden model (01/11)

| Item | Quem | Status | Onde |
|---|---|---|---|
| Repositório com estrutura de diretórios e primeiro commit | Leandro | concluído | raiz do repositório |
| Especificação: diagrama de blocos, mapa de memória, registradores e sinais entre CPU, DMA e acelerador | Leandro | concluído | [08.Docs/e1_especificacao.md](../08.Docs/e1_especificacao.md) |
| Golden model (modelo de referência em Python) com tiling, ou seja, a multiplicação feita bloco a bloco do tamanho da malha | Leandro | concluído | [03.Reference/](../03.Reference/) |
| Modelo de referência do RV32I em Python | Carolina | concluído | `03.Reference/golden/rv32i_reference_model.py` |
| Interfaces e registradores do DMA | Valério | concluído | [icd/](icd/) |
| Decisão do barramento: AXI4-Lite, uma interconexão, prioridade ao DMA | Leandro | concluído | [ADR 0001](decisions/0001-barramento-axi4-lite.md) |
| Relatório da entrega | Leandro | concluído | `08.Docs/e1_relatorio.pdf` |

## Entrega 2: RTL do acelerador e testes unitários (14/11)

| Item | Quem | Status | Onde |
|---|---|---|---|
| RTL do acelerador: unidade MAC (multiplica e acumula) e malha sistólica parametrizável, N = 2, 4 ou 8 | Gustavo | concluído (12/11) | [04.RTL/accel/](../04.RTL/accel/) |
| Testbench do acelerador contra o golden model, nas 3 malhas × 3 larguras de dado | Gustavo | concluído: roda no Xcelium com `make sim-accel-tb`, 9 de 9 configurações | `05.Verification/unit/accel_top_tb.sv` |
| Ambiente UVM do acelerador, com modelo de referência e cobertura | Gustavo | concluído: 72 de 72 simulações, com `make regress-accel` | [05.Verification/unit/accel_uvm/](../05.Verification/unit/accel_uvm/) |
| Memórias de dados e de instruções, interconexão AXI4-Lite e adaptador do acelerador, com testbenches e assertions | Leandro | concluído (25/11) | `04.RTL/common/`, `04.RTL/soc/`, `05.Verification/unit/soc/` |

## Entrega 3: RTL do DMA e memória compartilhada (22/11)

| Item | Quem | Status | Onde |
|---|---|---|---|
| RTL do DMA: registradores, máquina de estados do tiling, mestre do barramento | Valério | concluído (22/11) | [04.RTL/dma/](../04.RTL/dma/) |
| Memória de dados compartilhada | Leandro | concluído | `04.RTL/common/mem_data.sv` |
| Testbench sem CPU, em que o próprio teste faz o papel da CPU: 9 configurações × 11 casos | Valério | concluído: `make sim-dma` roda tudo e dá o veredito pelo log, com 12 178 checagens e nenhum erro | `05.Verification/unit/dma/` |
| Ambiente UVM sem CPU: memória, interconexão, DMA e acelerador reais | Leandro | concluído: 89 de 89 execuções como esperado | [05.Verification/subsys/](../05.Verification/subsys/) |
| Revisão do DMA | Leandro | concluído | — |

## Entrega 4: top-level, firmware e UVM integrado (13/12)

| Item | Quem | Status | Onde |
|---|---|---|---|
| Top-level com CPU, memória, DMA e acelerador | Leandro | concluído, com a CPU real | `04.RTL/soc/soc_top.sv` |
| CPU RV32I em RTL | Carolina | concluído: integrada ao top-level e ao ambiente UVM, e conferida contra o modelo em Python com `make sim-cpu`. Sem interrupção: o firmware espera o fim lendo o status do DMA | `04.RTL/cpu/` |
| Firmware em assembly RISC-V, fonte e binário | Leandro | concluído: roda qualquer número de multiplicações sem recompilar | `05.Verification/soc/firmware/` |
| UVM integrado, comparando C com o golden model | Leandro, com a CPU da Carolina | concluído: 89 de 89 com a CPU real e cobertura funcional de 100% nas 3 malhas com 8 bits | [05.Verification/soc/](../05.Verification/soc/README.md) |
| Plano de verificação | Leandro | concluído (versão 1.1) | `08.Docs/plano_de_verificacao/` |

## Entrega final e defesa (18 e 19/12)

| Item | Quem | Status | Onde |
|---|---|---|---|
| Síntese do sistema nas 3 malhas: área, frequência máxima e ciclos de uma multiplicação de teste | Leandro | concluído | [07.Synthesis/resultados.md](../07.Synthesis/resultados.md) |
| Relatório técnico em PDF único: arquitetura, máquina de estados do DMA, protocolo, análise das 3 malhas e conclusões | Leandro | concluído | [08.Docs/relatorio_final/](../08.Docs/relatorio_final/) |
| Demonstração em forma de onda, com um comando e roteiro | Leandro | concluído | [08.Docs/demo/](../08.Docs/demo/) |
| Slides da defesa: sistema, uma parte por bloco, verificação, demonstração, síntese e fecho | Leandro | concluído | [08.Docs/apresentacao_final/](../08.Docs/apresentacao_final/) |
| Slides do acelerador | Gustavo | concluído | [08.Docs/apresentacao/](../08.Docs/apresentacao/) |
| Slides próprios da CPU e do DMA, se os donos quiserem trocar os do conjunto | Carolina e Valério | — | — |
| Defesa: 40 minutos, cerca de 10 por pessoa | todos | sex 18 / sáb 19/12 | — |

## O que fica para depois

Nada disto impede a entrega. São melhorias nos blocos, com o que cada uma traz:

- **Firmware:** ler o status do DMA com menos frequência. A leitura em laço toma de 12% a 13% do tempo de uma multiplicação.
- **DMA:** ler palavras inteiras da memória, e não um elemento por vez. É a melhoria de maior retorno: pela conta feita sobre os ciclos medidos, cerca de 1,6 vez mais rápido na malha 8.
- **CPU:** dividir o ciclo de execução em mais de um estágio, porque é ela que limita a frequência do sistema; tratar a interrupção.
- **Verificação:** cobertura de código, que depende de uma ferramenta que não está instalada no ambiente do curso.
