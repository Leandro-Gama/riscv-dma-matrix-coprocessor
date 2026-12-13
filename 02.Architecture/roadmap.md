# Roadmap

Documento vivo com o andamento do projeto até a defesa. Cada entrega lista o que o enunciado pede, quem faz, quando e em que pé está. As decisões de arquitetura não são tomadas aqui: ficam registradas como ADRs (Architecture Decision Records, um arquivo curto por decisão, com o contexto e o porquê) em [decisions/](decisions/).

Desde a primeira entrega, a integração trata CPU, DMA e acelerador como **interfaces**: enquanto um bloco não chega, entra no lugar dele um modelo de simulação com as mesmas portas. O modelo é trocado pelo RTL real quando o bloco é entregue.

**Atualizado em 13/12/2026.**

Status: `—` não iniciado · `em andamento` · `concluído` · `concluído c/ pendências`

## Calendário até a defesa

| Data | O quê | Quem |
|---|---|---|
| dom 13/12 | Entrega 4: CPU real no top-level e no ambiente de verificação | Leandro |
| seg 14 e ter 15/12 | Síntese do sistema nas 3 malhas, com área, fmax e ciclos | Leandro |
| até ter 15/12 | Síntese, seção do relatório e slides de cada bloco ([modelo](../08.Docs/final/modelo_secao_bloco.md)) | cada dono |
| qua 16/12 | Relatório em PDF e slides consolidados | Leandro |
| sex 18 e sáb 19/12 | Entrega final e defesa: 40 minutos, cerca de 10 por pessoa, cada um apresenta o próprio bloco | todos |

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
| Testbench do acelerador contra o golden model, nas 3 malhas × 3 larguras de dado | Gustavo | concluído c/ pendências: roda só no Vivado; falta rodar no Xcelium por um alvo do Makefile | `05.Verification/unit/accel_top_tb.sv` |
| Memórias de dados e de instruções, interconexão AXI4-Lite e adaptador do acelerador, com testbenches e assertions | Leandro | concluído (25/11) | `04.RTL/common/`, `04.RTL/soc/`, `05.Verification/unit/soc/` |

## Entrega 3: RTL do DMA e memória compartilhada (22/11)

| Item | Quem | Status | Onde |
|---|---|---|---|
| RTL do DMA: registradores, máquina de estados do tiling, mestre do barramento | Valério | concluído (22/11) | [04.RTL/dma/](../04.RTL/dma/) |
| Memória de dados compartilhada | Leandro | concluído | `04.RTL/common/mem_data.sv` |
| Testbench sem CPU, em que o próprio teste faz o papel da CPU: 9 configurações × 11 casos | Valério | concluído c/ pendências: o script aprova mesmo com falha, e o resumo do Xcelium deixa de fora a última configuração | `05.Verification/unit/dma/` |
| Ambiente UVM sem CPU: memória, interconexão, DMA e acelerador reais | Leandro | concluído (28/11): 74 de 74 testes como esperado | [05.Verification/subsys/](../05.Verification/subsys/) |
| Revisão do DMA e entrada na branch principal | Leandro | em andamento: revisão técnica feita, pull request aberto; o DMA já roda na branch de integração | — |

## Entrega 4: top-level, firmware e UVM integrado (13/12)

| Item | Quem | Status | Onde |
|---|---|---|---|
| Top-level com CPU, memória, DMA e acelerador | Leandro | concluído c/ pendências: a CPU real entrou no top-level em 13/12; a regressão completa com ela está em andamento | `04.RTL/soc/soc_top.sv` |
| CPU RV32I em RTL | Carolina | concluído c/ pendências (03 e 13/12): integrada ao top-level e ao ambiente UVM; sem interrupção, então o firmware espera o fim lendo o status do DMA | `04.RTL/cpu/` |
| Firmware em assembly RISC-V, fonte e binário | Leandro | concluído: roda qualquer número de multiplicações sem recompilar | `05.Verification/soc/firmware/` |
| UVM integrado, comparando C com o golden model | Leandro, com a CPU da Carolina | em andamento: 74 de 74 com o modelo de CPU e cobertura funcional de 100% nas 3 malhas com 8 bits; a mesma regressão com a CPU real está em andamento | [05.Verification/soc/](../05.Verification/soc/README.md) |
| Plano de verificação | Leandro | concluído (versão 1.0) | `08.Docs/plano_de_verificacao/` |

## Entrega final e defesa (18 e 19/12)

| Item | Quem | Prazo | Status |
|---|---|---|---|
| Síntese do sistema nas 3 malhas: área, fmax e ciclos de uma multiplicação de teste | Leandro | ter 15/12 | — |
| Síntese de cada bloco: área, fmax, caminho crítico; o acelerador nas 3 malhas | cada dono | ter 15/12 | — |
| Seção de cada bloco no relatório, seguindo o [modelo](../08.Docs/final/modelo_secao_bloco.md) | cada dono | ter 15/12 | — |
| Relatório técnico em PDF único: arquitetura, máquina de estados do DMA, protocolo CPU–DMA–acelerador, análise das 3 malhas e trade-offs | Leandro consolida | qua 16/12 | — |
| Slides para cerca de 10 minutos por bloco, e a consolidação | cada dono; Leandro | ter 15 e qua 16/12 | — |
| Demo de waveform de uma operação completa (configuração, DMA, cálculo na malha, escrita de C) | Leandro | qua 16/12 | em andamento: já existe a captura de uma operação; faltam o roteiro e o script |
| Defesa: 40 minutos, cerca de 10 por pessoa; a parte do Sistema mostra como os blocos se conectam, a verificação, a síntese do sistema e a demo | todos | sex 18 / sáb 19/12 | — |

## Pendências por bloco

Síntese, seção do relatório e slides de cada bloco até **ter 15/12**. As correções de código abaixo são desejáveis antes disso.

**CPU (Carolina):**
- mover os testes da raiz (`tb_cpu_top.sv`, `tb_soc_direct.sv`) para `05.Verification/unit/cpu/`, com caminhos a partir da raiz do repositório e uma linha de veredito no log;
- README do core em `04.RTL/cpu/`;
- seção do relatório (CPU e firmware) e slides;
- área e fmax do core.

**DMA (Valério):**
- no testbench, o resumo contar todas as configurações e a linha "OK" não sair quando C difere do esperado;
- as 3 violações de lint em `dma_dp.sv` e `dma_regs.sv`;
- desejável: levar `soc_dmem` e `soc_accel_csr`, que só servem ao teste do DMA, de `04.RTL/soc/` para junto do testbench;
- seção do relatório, com a máquina de estados em figura, e slides;
- área e fmax do DMA.

**Acelerador (Gustavo):**
- README com a interface como ela está no RTL, a latência de carga e de cálculo, a largura do acumulador e o motivo de a saída ter `DATA_WIDTH` bits;
- seção do relatório, com a justificativa das larguras que o enunciado pede, e slides;
- área, fmax e caminho crítico nas 3 malhas.

**Sistema (Leandro):**
- regressão completa com a CPU real nas 3 malhas, mantendo o modelo de CPU como opção;
- rever as mudanças que a integração da CPU fez em arquivos do Sistema: como termina um acesso ao acelerador que não cai em nenhum registrador, e a checagem de protocolo nas portas mestre do barramento, que foi retirada;
- voltar a elaborar os testbenches que usam a porta antiga do acelerador;
- o script do teste do DMA passar a reprovar quando há falha;
- alvos do Makefile para rodar no Xcelium os testes do DMA e do acelerador;
- síntese do sistema nas 3 malhas, com a área de cada bloco dentro do sistema;
- demo de waveform, relatório e slides consolidados.

O ambiente de verificação do sistema e o modo de rodar estão em [05.Verification/soc/README.md](../05.Verification/soc/README.md).
