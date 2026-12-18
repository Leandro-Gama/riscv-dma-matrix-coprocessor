# 05.Verification

| Diretório | Conteúdo | Dono |
|---|---|---|
| `common/` | VIP compartilhado (agente AXI4-Lite em `vip/axil/`), assertions de protocolo, scripts de veredito | Sistema |
| `models/` | modelos comportamentais dos blocos, conformes ao ICD | Sistema |
| `unit/` | testbenches unitários, um subdiretório por bloco; UVM do acelerador em [`unit/accel_uvm/`](unit/accel_uvm/README.md) | dono de cada bloco |
| `subsys/` | ambiente DMA + memória + acelerador, sem CPU | Sistema |
| `soc/` | UVM integrado do sistema completo, com a CPU real | Sistema |
| `env_smoke/` | teste UVM mínimo que valida o ambiente (Xcelium + UVM + licença) | Sistema |

Na WSL, a partir da raiz do repositório:

| Comando | O que roda |
|---|---|
| `make all` | tudo o que está nesta tabela, em sequência, com o veredito de cada etapa repetido no fim |
| `make check` | testes Python, lint e elaboração, sem licença |
| `make sim-smoke` | teste mínimo do ambiente UVM |
| `make sim-unit-all` | memórias, interconexão, adaptador, ligação do acelerador e modelo de CPU |
| `make sim-cpu` | o core real contra o modelo RV32I em Python, e o teste dirigido do dono |
| `make sim-accel-tb`, `make regress-accel` | acelerador sozinho: teste dirigido e UVM |
| `make sim-dma` | DMA, memória e acelerador, com o testbench do dono do DMA |
| `make regress` | a regressão UVM do sistema completo |
| `make regress REGRESS_TB=subsys` | a mesma regressão, sem a CPU |
| `make cov-merge` | a cobertura funcional somada das duas regressões |
