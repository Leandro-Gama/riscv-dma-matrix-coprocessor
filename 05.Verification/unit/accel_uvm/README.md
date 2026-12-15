# UVM do acelerador (`accel_top`)

O ambiente faz o papel do DMA e do CSR: escreve DATA_IN e lê DATA_OUT por AXI4-Lite e pulsa `mode_i`/`load_i`/`start_i`/`clr_error_i`. Uma configuração `N × DATA_WIDTH` por simulação.

| Componente | Arquivo | Função |
|---|---|---|
| Agente AXI4-Lite | `05.Verification/common/vip/axil/` | driver com atrasos aleatórios de AW/W/BREADY/RREADY; monitor publica cada acesso na resposta |
| Agente ctrl | `ctrl_*.sv`, `accel_ctrl_if.sv` | driver de comandos e espera de DONE; monitor publica uma amostra por ciclo |
| Refmodel | `accel_refmodel.sv` | FSM por ciclo, buffer de entrada, pesos e `C = A × W` com sinal e *wrap* em `DATA_WIDTH` |
| Scoreboard | `accel_scoreboard.sv` | compara BRESP/RRESP, DATA_OUT elemento a elemento e `status_o` em todo ciclo; imprime `TEST PASS`/`TEST FAIL` |
| Cobertura | `accel_coverage.sv` | `cg_axil`, `cg_accel_cmd`, `cg_clr_error`, `cg_accel_data`, `cg_accel_op` |
| Env / vseqs / testes | `accel_env.sv`, `accel_vseq_lib.sv`, `accel_tests.sv` | virtual sequencer com os dois sequencers |

DATA_OUT só é comparado em leituras fora de PROCESSING; durante PROCESSING apenas RRESP é checado.

## Testes

| Teste | Estímulo |
|---|---|
| `accel_smoke_test` | uma operação com matrizes conhecidas |
| `accel_directed_test` | conhecida, identidade, pesos zero, limites, *wrap*, reuso de pesos |
| `accel_rand_test` | `+NUM_OPS` operações (padrão 50), recarga de pesos, strobes parciais e backpressure aleatórios |
| `accel_err_test` | SLVERR de endereço/alinhamento/direção, comandos inválidos, CLR_ERROR e comandos/acessos durante LOADING e PROCESSING |

## Execução

Na raiz, com Xcelium:

```bash
make elab-accel N=4 DW=16
make sim-accel TEST=accel_rand_test N=4 DW=16 SEED=3 PLUSARGS=+NUM_OPS=300
make regress-accel SEEDS="1 2"                 # 4 testes × 9 configurações × seeds
make sim-accel TEST=accel_smoke_test PLUSARGS=+ERR_INJECT   # deve dar SIM FAIL
```

Logs e cobertura ficam em `build/accel_uvm/n<N>_w<DW>/`.
