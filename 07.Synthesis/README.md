# Síntese

Síntese lógica do sistema no Cadence Genus, nas três malhas (2 × 2, 4 × 4 e 8 × 8). Os números e a análise estão em [resultados.md](resultados.md).

## O que tem aqui

| Caminho | Conteúdo |
|---|---|
| `resultados.md`, `figuras/` | tabelas, gráficos e análise das três configurações |
| `runs/soc_n<malha>_p<período em ps>/` | relatórios brutos do sistema inteiro: área, área por bloco, tempo, células, potência e o log do Genus |
| `runs/accel_n<malha>_p<período em ps>/` | os mesmos relatórios do acelerador sozinho, para saber a frequência que a malha alcançaria |
| `runs/sweep_*.md` | todos os períodos tentados em cada malha |
| `runs/` (demais pastas) | síntese isolada de blocos do Sistema, feita durante o projeto |
| `rtl/` | o topo usado na síntese e a memória de instruções que pode ser escrita |
| `scripts/` | scripts Tcl do Genus e a busca do menor período |
| `constraints/` | restrições de tempo (SDC) |
| `lib/` | biblioteca gsclib045, que não vai para o repositório: cada um aponta para a sua cópia |

Em cada malha ficam duas pastas: a do menor período que fecha e a do primeiro que não fecha. Os logs estão inteiros, menos a linha com o endereço do servidor de licença.

## Como rodar

Na WSL `cademics-cepedi`, a partir da raiz do repositório:

```bash
make syn-soc ARRAY_SIZE=8 SYN_PERIOD=4.0      # sistema inteiro, uma malha, um período em ns
make syn-accel ARRAY_SIZE=8 SYN_PERIOD=2.0    # só o acelerador
make syn-sweep SYN_WHAT=soc ARRAY_SIZE=8 SWEEP_LOW=3600 SWEEP_HIGH=4000 SWEEP_STEP=50   # menor período, em ps
```

Cada corrida termina com uma linha `SYN OK`, com a área e a folga em ps. O período fecha quando a folga é maior ou igual a zero. `SYN FAIL` quer dizer que sobrou bloco sem código ou que apareceu um latch.

## Como foi feita, e por quê

- **O sistema inteiro:** CPU, DMA, acelerador, interconexão e memórias. O RTL vem da mesma lista de arquivos que a simulação usa, então as duas nunca divergem.
- **Um topo só para a síntese.** A memória de instruções do sistema não tem porta de escrita, porque a simulação a carrega direto. Para o Genus isso seria um programa fixo, e ele apagaria a parte da CPU que o programa não usa. `rtl/soc_syn_top.sv` repete as ligações do `soc_top` com uma memória que pode ser escrita.
- **Memórias de 256 bytes.** A biblioteca não tem SRAM, então a memória vira flip-flops. No tamanho real, 16 KiB esconderiam todos os outros blocos. Os resultados mostram a área com e sem elas.
- **Hierarquia preservada:** a ferramenta não mistura os blocos, para a área de cada um poder ser medida. Custa um pouco de frequência.
- **Canto lento** da biblioteca (0,9 V e 125 °C), com 5% do período reservado como incerteza do clock e esforço médio de otimização.
- **Fios sem atraso.** A biblioteca não traz um modelo de fio e não houve leiaute: o período conta só as células.
- **A memória de instruções é lida no mesmo ciclo,** e está no caminho mais longo do sistema. Uma SRAM comum entrega o dado no ciclo seguinte: com ela, a CPU precisaria de um estágio de busca.
