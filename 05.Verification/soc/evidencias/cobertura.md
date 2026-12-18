# Cobertura funcional

A cobertura mede quais situações os testes exercitaram, entre as que o plano de verificação lista. A tabela soma todas as execuções que passaram em cada configuração. `soc` é o sistema completo e `subsys` é o sistema sem a CPU; `s` é o lado da malha e `w` é a largura dos elementos.

- **Com elementos de 8 bits, as três malhas chegam a 100%** em todos os grupos, com e sem a CPU. Isso inclui as 64 combinações de M, K e N menores, iguais, múltiplos ou maiores com sobra em relação à malha.
- **Com 16 e 32 bits** a cobertura é parcial de propósito: essas larguras rodam três testes por malha, e não a lista inteira. O recorte em blocos e o tratamento de erros não dependem da largura dos elementos.

| Configuracao | Execucoes | cg_tiling | cruzamento M x K x N | cg_data | cg_ctrl | Total |
|---|---|---|---|---|---|---|
| soc_s2_w16 | 3 | 84.38% | 24/64 | 84.72% | 86.67% | 85.25% |
| soc_s2_w32 | 3 | 84.77% | 25/64 | 84.72% | 86.67% | 85.38% |
| soc_s2_w8 | 19 | 100.00% | 64/64 | 100.00% | 100.00% | 100.00% |
| soc_s4_w16 | 3 | 83.59% | 22/64 | 78.47% | 86.67% | 82.91% |
| soc_s4_w32 | 3 | 83.59% | 22/64 | 78.47% | 86.67% | 82.91% |
| soc_s4_w8 | 19 | 100.00% | 64/64 | 100.00% | 100.00% | 100.00% |
| soc_s8_w16 | 3 | 82.81% | 20/64 | 70.14% | 86.67% | 79.87% |
| soc_s8_w32 | 3 | 82.81% | 20/64 | 70.14% | 86.67% | 79.87% |
| soc_s8_w8 | 19 | 100.00% | 64/64 | 100.00% | 100.00% | 100.00% |
| subsys_s2_w16 | 3 | 84.38% | 24/64 | 84.72% | 86.67% | 85.25% |
| subsys_s2_w32 | 3 | 84.77% | 25/64 | 84.72% | 86.67% | 85.38% |
| subsys_s2_w8 | 19 | 100.00% | 64/64 | 100.00% | 100.00% | 100.00% |
| subsys_s4_w16 | 3 | 83.59% | 22/64 | 78.47% | 86.67% | 82.91% |
| subsys_s4_w32 | 3 | 83.59% | 22/64 | 78.47% | 86.67% | 82.91% |
| subsys_s4_w8 | 19 | 100.00% | 64/64 | 100.00% | 100.00% | 100.00% |
| subsys_s8_w16 | 3 | 82.81% | 20/64 | 70.14% | 86.67% | 79.87% |
| subsys_s8_w32 | 3 | 82.81% | 20/64 | 70.14% | 86.67% | 79.87% |
| subsys_s8_w8 | 19 | 100.00% | 64/64 | 100.00% | 100.00% | 100.00% |

```
COV MERGE: 150 passing run(s), 150 log(s) checked against the simulator, 0 mismatch(es)
```

Cada linha da tabela é recalculada a partir dos logs e comparada com o percentual que o simulador imprimiu; `0 mismatch(es)` quer dizer que as duas contas batem em todos. Para repetir: `make regress` e depois `make cov-merge`, que também lista cada combinação não atingida.

**Cobertura de código** (linhas, desvios, estados) não foi medida: a ferramenta que gera esse relatório, o IMC, não está instalada na máquina de simulação.
