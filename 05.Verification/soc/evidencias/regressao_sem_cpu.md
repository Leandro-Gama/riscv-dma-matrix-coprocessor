# Regressão sem a CPU: DMA, memória e acelerador

São 89 execuções: 75 têm de passar e passaram; 14 levam um defeito colocado de propósito, têm de ser reprovadas e foram. Nas 75 que passam, 1086 multiplicações tiveram a matriz C comparada elemento a elemento com o modelo de referência, sem diferença, e 18 pedidos inválidos terminaram em erro, como têm de terminar.

Última linha do log:

```
REGRESS: 89 run(s), 89 as expected, 0 unexpected, 807s, harness subsys, meshes 2 4 8
```

Para repetir: `make regress REGRESS_TB=subsys`. A coluna "Esperado" diz o veredito que a execução tem de dar, e "Resultado" diz o que deu. A lista dos testes está em `05.Verification/soc/sim/tests.list`.

| Teste | Malha | Largura | Seed | Esperado | Resultado | UVM_ERROR | Operacoes | Cobertura | Log |
|---|---|---|---|---|---|---|---|---|---|
| mm_smoke_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s2_w8/mm_smoke_test_s1.log |
| mm_smoke_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s4_w8/mm_smoke_test_s1.log |
| mm_smoke_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s8_w8/mm_smoke_test_s1.log |
| mm_vectors_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 11 | 68.02% | build/uvm/subsys_s2_w8/mm_vectors_test_s1.log |
| mm_vectors_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 11 | 71.49% | build/uvm/subsys_s4_w8/mm_vectors_test_s1.log |
| mm_vectors_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 11 | 70.79% | build/uvm/subsys_s8_w8/mm_vectors_test_s1.log |
| mm_tiling_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 64 | 84.77% | build/uvm/subsys_s2_w8/mm_tiling_test_s1.log |
| mm_tiling_test  | 2 | 8 | 2 | pass | ok (PASS) | 0 | 64 | 86.62% | build/uvm/subsys_s2_w8/mm_tiling_test_s2.log |
| mm_tiling_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 64 | 81.30% | build/uvm/subsys_s4_w8/mm_tiling_test_s1.log |
| mm_tiling_test  | 4 | 8 | 2 | pass | ok (PASS) | 0 | 64 | 81.30% | build/uvm/subsys_s4_w8/mm_tiling_test_s2.log |
| mm_tiling_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 64 | 79.91% | build/uvm/subsys_s8_w8/mm_tiling_test_s1.log |
| mm_tiling_test  | 8 | 8 | 2 | pass | ok (PASS) | 0 | 64 | 81.30% | build/uvm/subsys_s8_w8/mm_tiling_test_s2.log |
| mm_limits_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 10 | 72.72% | build/uvm/subsys_s2_w8/mm_limits_test_s1.log |
| mm_limits_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 10 | 72.72% | build/uvm/subsys_s4_w8/mm_limits_test_s1.log |
| mm_limits_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 10 | 72.72% | build/uvm/subsys_s8_w8/mm_limits_test_s1.log |
| mm_b2b_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 8 | 73.87% | build/uvm/subsys_s2_w8/mm_b2b_test_s1.log |
| mm_b2b_test  | 2 | 8 | 2 | pass | ok (PASS) | 0 | 8 | 68.05% | build/uvm/subsys_s2_w8/mm_b2b_test_s2.log |
| mm_b2b_test  | 2 | 8 | 3 | pass | ok (PASS) | 0 | 8 | 67.62% | build/uvm/subsys_s2_w8/mm_b2b_test_s3.log |
| mm_b2b_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 8 | 66.79% | build/uvm/subsys_s4_w8/mm_b2b_test_s1.log |
| mm_b2b_test  | 4 | 8 | 2 | pass | ok (PASS) | 0 | 8 | 65.53% | build/uvm/subsys_s4_w8/mm_b2b_test_s2.log |
| mm_b2b_test  | 4 | 8 | 3 | pass | ok (PASS) | 0 | 8 | 67.49% | build/uvm/subsys_s4_w8/mm_b2b_test_s3.log |
| mm_b2b_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 8 | 64.01% | build/uvm/subsys_s8_w8/mm_b2b_test_s1.log |
| mm_b2b_test  | 8 | 8 | 2 | pass | ok (PASS) | 0 | 8 | 56.24% | build/uvm/subsys_s8_w8/mm_b2b_test_s2.log |
| mm_b2b_test  | 8 | 8 | 3 | pass | ok (PASS) | 0 | 8 | 60.41% | build/uvm/subsys_s8_w8/mm_b2b_test_s3.log |
| mm_irq_poll_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 6 | 52.52% | build/uvm/subsys_s2_w8/mm_irq_poll_test_s1.log |
| mm_irq_poll_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 6 | 44.75% | build/uvm/subsys_s4_w8/mm_irq_poll_test_s1.log |
| mm_irq_poll_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 6 | 41.97% | build/uvm/subsys_s8_w8/mm_irq_poll_test_s1.log |
| mm_error_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 12 | 54.48% | build/uvm/subsys_s2_w8/mm_error_test_s1.log |
| mm_error_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 12 | 50.32% | build/uvm/subsys_s4_w8/mm_error_test_s1.log |
| mm_error_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 12 | 47.54% | build/uvm/subsys_s8_w8/mm_error_test_s1.log |
| mm_reset_midop_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 3 | 43.91% | build/uvm/subsys_s2_w8/mm_reset_midop_test_s1.log |
| mm_reset_midop_test  | 2 | 8 | 2 | pass | ok (PASS) | 0 | 3 | 42.52% | build/uvm/subsys_s2_w8/mm_reset_midop_test_s2.log |
| mm_reset_midop_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 3 | 39.74% | build/uvm/subsys_s4_w8/mm_reset_midop_test_s1.log |
| mm_reset_midop_test  | 4 | 8 | 2 | pass | ok (PASS) | 0 | 3 | 41.13% | build/uvm/subsys_s4_w8/mm_reset_midop_test_s2.log |
| mm_reset_midop_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 3 | 38.35% | build/uvm/subsys_s8_w8/mm_reset_midop_test_s1.log |
| mm_reset_midop_test  | 8 | 8 | 2 | pass | ok (PASS) | 0 | 3 | 38.35% | build/uvm/subsys_s8_w8/mm_reset_midop_test_s2.log |
| mm_rand_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 20 | 78.38% | build/uvm/subsys_s2_w8/mm_rand_test_s1.log |
| mm_rand_test  | 2 | 8 | 2 | pass | ok (PASS) | 0 | 20 | 78.51% | build/uvm/subsys_s2_w8/mm_rand_test_s2.log |
| mm_rand_test  | 2 | 8 | 3 | pass | ok (PASS) | 0 | 20 | 76.56% | build/uvm/subsys_s2_w8/mm_rand_test_s3.log |
| mm_rand_test  | 2 | 8 | 4 | pass | ok (PASS) | 0 | 20 | 78.25% | build/uvm/subsys_s2_w8/mm_rand_test_s4.log |
| mm_rand_test  | 2 | 8 | 5 | pass | ok (PASS) | 0 | 20 | 73.69% | build/uvm/subsys_s2_w8/mm_rand_test_s5.log |
| mm_rand_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 20 | 74.78% | build/uvm/subsys_s4_w8/mm_rand_test_s1.log |
| mm_rand_test  | 4 | 8 | 2 | pass | ok (PASS) | 0 | 20 | 74.08% | build/uvm/subsys_s4_w8/mm_rand_test_s2.log |
| mm_rand_test  | 4 | 8 | 3 | pass | ok (PASS) | 0 | 20 | 75.21% | build/uvm/subsys_s4_w8/mm_rand_test_s3.log |
| mm_rand_test  | 4 | 8 | 4 | pass | ok (PASS) | 0 | 20 | 77.99% | build/uvm/subsys_s4_w8/mm_rand_test_s4.log |
| mm_rand_test  | 4 | 8 | 5 | pass | ok (PASS) | 0 | 20 | 72.87% | build/uvm/subsys_s4_w8/mm_rand_test_s5.log |
| mm_rand_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 20 | 69.40% | build/uvm/subsys_s8_w8/mm_rand_test_s1.log |
| mm_rand_test  | 8 | 8 | 2 | pass | ok (PASS) | 0 | 20 | 65.36% | build/uvm/subsys_s8_w8/mm_rand_test_s2.log |
| mm_rand_test  | 8 | 8 | 3 | pass | ok (PASS) | 0 | 20 | 71.61% | build/uvm/subsys_s8_w8/mm_rand_test_s3.log |
| mm_rand_test  | 8 | 8 | 4 | pass | ok (PASS) | 0 | 20 | 68.70% | build/uvm/subsys_s8_w8/mm_rand_test_s4.log |
| mm_rand_test  | 8 | 8 | 5 | pass | ok (PASS) | 0 | 20 | 72.56% | build/uvm/subsys_s8_w8/mm_rand_test_s5.log |
| mm_latency_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 5 | 58.21% | build/uvm/subsys_s2_w8/mm_latency_test_s1.log |
| mm_latency_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 5 | 56.82% | build/uvm/subsys_s4_w8/mm_latency_test_s1.log |
| mm_latency_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 5 | 48.35% | build/uvm/subsys_s8_w8/mm_latency_test_s1.log |
| mm_demo_test  | 2 | 8 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s2_w8/mm_demo_test_s1.log |
| mm_demo_test  | 4 | 8 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s4_w8/mm_demo_test_s1.log |
| mm_demo_test  | 8 | 8 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s8_w8/mm_demo_test_s1.log |
| mm_fault_test FAULT=fw_dim_k | 2 | 8 | 1 | fail | ok (FAIL) | 22 | 3 | 49.33% | build/uvm/subsys_s2_w8/mm_fault_test_s1.log |
| mm_fault_test FAULT=fw_dim_k | 4 | 8 | 1 | fail | ok (FAIL) | 30 | 3 | 56.55% | build/uvm/subsys_s4_w8/mm_fault_test_s1.log |
| mm_fault_test FAULT=fw_dim_k | 8 | 8 | 1 | fail | ok (FAIL) | 30 | 3 | 51.69% | build/uvm/subsys_s8_w8/mm_fault_test_s1.log |
| mm_fault_test FAULT=c_flip | 2 | 8 | 2 | fail | ok (FAIL) | 6 | 3 | 48.08% | build/uvm/subsys_s2_w8/mm_fault_test_s2.log |
| mm_fault_test FAULT=c_flip | 4 | 8 | 2 | fail | ok (FAIL) | 6 | 3 | 47.81% | build/uvm/subsys_s4_w8/mm_fault_test_s2.log |
| mm_fault_test FAULT=c_flip | 8 | 8 | 2 | fail | ok (FAIL) | 6 | 3 | 47.81% | build/uvm/subsys_s8_w8/mm_fault_test_s2.log |
| mm_timeout_test  | 2 | 8 | 1 | fail | ok (FAIL) | 1 | 0 | 0.00% | build/uvm/subsys_s2_w8/mm_timeout_test_s1.log |
| mm_timeout_test  | 4 | 8 | 1 | fail | ok (FAIL) | 1 | 0 | 0.00% | build/uvm/subsys_s4_w8/mm_timeout_test_s1.log |
| mm_timeout_test  | 8 | 8 | 1 | fail | ok (FAIL) | 1 | 0 | 0.00% | build/uvm/subsys_s8_w8/mm_timeout_test_s1.log |
| mm_smoke_test DATA_WIDTH=16 | 2 | 16 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s2_w16/mm_smoke_test_s1.log |
| mm_smoke_test DATA_WIDTH=16 | 4 | 16 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s4_w16/mm_smoke_test_s1.log |
| mm_smoke_test DATA_WIDTH=16 | 8 | 16 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s8_w16/mm_smoke_test_s1.log |
| mm_vectors_test DATA_WIDTH=16 | 2 | 16 | 1 | pass | ok (PASS) | 0 | 11 | 68.71% | build/uvm/subsys_s2_w16/mm_vectors_test_s1.log |
| mm_vectors_test DATA_WIDTH=16 | 4 | 16 | 1 | pass | ok (PASS) | 0 | 11 | 68.71% | build/uvm/subsys_s4_w16/mm_vectors_test_s1.log |
| mm_vectors_test DATA_WIDTH=16 | 8 | 16 | 1 | pass | ok (PASS) | 0 | 11 | 70.10% | build/uvm/subsys_s8_w16/mm_vectors_test_s1.log |
| mm_rand_test DATA_WIDTH=16 | 2 | 16 | 1 | pass | ok (PASS) | 0 | 20 | 81.85% | build/uvm/subsys_s2_w16/mm_rand_test_s1.log |
| mm_rand_test DATA_WIDTH=16 | 4 | 16 | 1 | pass | ok (PASS) | 0 | 20 | 76.86% | build/uvm/subsys_s4_w16/mm_rand_test_s1.log |
| mm_rand_test DATA_WIDTH=16 | 8 | 16 | 1 | pass | ok (PASS) | 0 | 20 | 66.31% | build/uvm/subsys_s8_w16/mm_rand_test_s1.log |
| mm_smoke_test DATA_WIDTH=32 | 2 | 32 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s2_w32/mm_smoke_test_s1.log |
| mm_smoke_test DATA_WIDTH=32 | 4 | 32 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s4_w32/mm_smoke_test_s1.log |
| mm_smoke_test DATA_WIDTH=32 | 8 | 32 | 1 | pass | ok (PASS) | 0 | 1 | 29.76% | build/uvm/subsys_s8_w32/mm_smoke_test_s1.log |
| mm_vectors_test DATA_WIDTH=32 | 2 | 32 | 1 | pass | ok (PASS) | 0 | 11 | 68.84% | build/uvm/subsys_s2_w32/mm_vectors_test_s1.log |
| mm_vectors_test DATA_WIDTH=32 | 4 | 32 | 1 | pass | ok (PASS) | 0 | 11 | 66.76% | build/uvm/subsys_s4_w32/mm_vectors_test_s1.log |
| mm_vectors_test DATA_WIDTH=32 | 8 | 32 | 1 | pass | ok (PASS) | 0 | 11 | 66.76% | build/uvm/subsys_s8_w32/mm_vectors_test_s1.log |
| mm_rand_test DATA_WIDTH=32 | 2 | 32 | 1 | pass | ok (PASS) | 0 | 20 | 81.85% | build/uvm/subsys_s2_w32/mm_rand_test_s1.log |
| mm_rand_test DATA_WIDTH=32 | 4 | 32 | 1 | pass | ok (PASS) | 0 | 20 | 76.86% | build/uvm/subsys_s4_w32/mm_rand_test_s1.log |
| mm_rand_test DATA_WIDTH=32 | 8 | 32 | 1 | pass | ok (PASS) | 0 | 20 | 66.31% | build/uvm/subsys_s8_w32/mm_rand_test_s1.log |
| mm_smoke_test BUG=accel_mac_sign | 4 | 8 | 1 | fail | ok (FAIL) | 9 | 1 | 29.76% | build/uvm/subsys_s4_w8_bug_accel_mac_sign/mm_smoke_test_s1.log |
| mm_smoke_test BUG=mem_strobe | 4 | 8 | 1 | fail | ok (FAIL) | 9 | 1 | 29.76% | build/uvm/subsys_s4_w8_bug_mem_strobe/mm_smoke_test_s1.log |
| mm_smoke_test BUG=adapter_level | 4 | 8 | 1 | fail | ok (FAIL) | 33 | 1 | 13.89% | build/uvm/subsys_s4_w8_bug_adapter_level/mm_smoke_test_s1.log |
| mm_smoke_test BUG=dma_row_step | 4 | 8 | 1 | fail | ok (FAIL) | 10 | 1 | 29.76% | build/uvm/subsys_s4_w8_bug_dma_row_step/mm_smoke_test_s1.log |
| mm_limits_test BUG=dma_k_sum | 4 | 8 | 1 | fail | ok (FAIL) | 36 | 10 | 72.72% | build/uvm/subsys_s4_w8_bug_dma_k_sum/mm_limits_test_s1.log |
