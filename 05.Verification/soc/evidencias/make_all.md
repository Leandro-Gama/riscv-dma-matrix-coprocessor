# Todas as simulações, com um comando

Resultado do `make all` de 16/12/2026. Ele roda cada conjunto de testes e guarda a linha final, que é a que decide se passou. Levou 37 minutos.

| Etapa | O que roda | Resultado | Tempo (s) | Linha final |
|---|---|---|---|---|
| `check` | testes em Python, lint e elaboração | OK | 48 | `ELAB OK: build/uvm/soc_s4_w8/elab.log` |
| `uvm_smoke` | simulação UVM de diagnóstico | OK | 5 | `SIM PASS: UVM_ERROR=0 UVM_FATAL=0` |
| `unit_system` | testes dos módulos do Sistema | OK | 65 | `SIM PASS: RESUMO: 25 OK, 0 ERRO` |
| `unit_cpu` | núcleo da CPU contra o modelo em Python | OK | 15 | `SIM PASS: tb_cpu_top` |
| `unit_accel` | acelerador isolado, teste dirigido | OK | 6 | `SIM PASS: RESUMO: 9 OK, 0 ERRO` |
| `unit_dma` | DMA com memória e acelerador, teste dirigido | OK | 7 | `SIM PASS: RESUMO: 12178 OK, 0 ERRO` |
| `uvm_accel` | acelerador isolado, UVM | OK | 462 | `REGRESS ACCEL: 0 falha(s)` |
| `uvm_system` | sistema completo, com a CPU real | OK | 813 | `REGRESS: 89 run(s), 89 as expected, 0 unexpected, 813s, harness soc, meshes 2 4 8` |
| `uvm_subsystem` | sistema sem a CPU | OK | 807 | `REGRESS: 89 run(s), 89 as expected, 0 unexpected, 807s, harness subsys, meshes 2 4 8` |
| `coverage` | soma da cobertura funcional | OK | 2 | `COV MERGE: 150 passing run(s), 150 log(s) checked against the simulator, 0 mismatch(es)` |

São 10 etapas, 0 com falha. O detalhe das duas regressões do sistema está em [regressao_topo.md](regressao_topo.md) e [regressao_sem_cpu.md](regressao_sem_cpu.md). O log completo de cada etapa fica em `build/all/`, que não é versionado.
