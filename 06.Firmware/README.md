# 06.Firmware

Firmware RISC-V que configura e dispara o sistema.

O firmware entregue fica junto do ambiente de verificação que o executa, em [05.Verification/soc/firmware/](../05.Verification/soc/firmware/):

| Arquivo | Conteúdo |
|---|---|
| [mm_fw.S](../05.Verification/soc/firmware/mm_fw.S) | fonte em assembly RV32I |
| [mm_fw.hex](../05.Verification/soc/firmware/mm_fw.hex) | binário: 39 instruções, uma palavra de 32 bits por linha, carregado na memória de instruções |

**O que ele faz.** Espera um pedido na memória de dados, escreve nos registradores do DMA os endereços de A, B e C e as dimensões M, K e N, dispara a operação, lê o STATUS em laço até o fim e guarda o resultado desse registrador. Depois volta a esperar. Ele não toca nas matrizes.

**Como montar.** O montador é um script Python do próprio repositório, então não é preciso ter toolchain RISC-V:

```bash
make fw         # monta mm_fw.S e grava mm_fw.hex
make fw-check   # confere se o .hex corresponde ao fonte
```

O `.hex` é versionado, para a simulação rodar sem montar nada.
