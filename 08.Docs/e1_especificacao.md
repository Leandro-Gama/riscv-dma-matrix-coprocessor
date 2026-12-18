# Especificação do sistema

Este documento descreve como os blocos do sistema se ligam: o diagrama, o barramento, o mapa de memória, os registradores, as larguras e os sinais de cada bloco. Ele também é o contrato de interfaces: nenhum bloco muda uma porta descrita aqui sem combinar com os donos afetados e registrar a decisão de arquitetura (ADR) em [02.Architecture/decisions/](../02.Architecture/decisions/).

**Versão 1.1, de 16/12/2026.** A versão 1.0 foi escrita na primeira entrega, antes do RTL. Esta descreve o sistema como foi construído. O que estava em aberto na 1.0, e como ficou, está na seção "O que estava em aberto na primeira versão".

Os termos técnicos estão no [glossário](#glossário), no fim.

## 1. O sistema

O sistema calcula C = A × B, onde A (M × K), B (K × N) e C (M × N) são matrizes de inteiros guardadas na memória de dados.
- A **CPU** RISC-V de 32 bits (RV32I) configura a operação e dá a partida.
- O **DMA** move os dados sozinho e coordena o acelerador.
- O **acelerador** é uma malha de `ARRAY_SIZE` × `ARRAY_SIZE` elementos de processamento (*systolic array*), com `ARRAY_SIZE` = 2, 4 ou 8. No readme do acelerador, o mesmo parâmetro se chama `N`.

O acelerador é do tipo *weight-stationary*: um bloco de B (os "pesos") fica parado dentro da malha enquanto os blocos de A passam por ela. Matrizes maiores que a malha são divididas em blocos de `ARRAY_SIZE` × `ARRAY_SIZE` (*tiling*), e é o DMA quem percorre esses blocos.

**O caminho de uma multiplicação.** O DMA percorre os blocos com as colunas de B por fora, K no meio e as linhas de A por dentro.
1. As matrizes A e B já estão na memória de dados. Na simulação, quem as carrega é o ambiente de teste.
2. A CPU escreve nos registradores do DMA os endereços de A, B e C e as dimensões M, K e N, e escreve START.
3. Para cada bloco de B, o DMA:
   - copia o bloco da memória para o buffer de entrada do acelerador;
   - manda o acelerador carregar os pesos (LOAD) e espera o fim (DONE).
4. Para cada bloco de A que usa esses pesos, o DMA:
   - copia o bloco para o buffer de entrada e manda calcular (START);
   - espera DONE e lê o buffer de saída. No primeiro bloco de K, grava o resultado em C; nos seguintes, lê o C que já está na memória, soma e grava de volta.
5. Quando todos os blocos terminam, o DMA liga DONE no seu registrador de status e, se habilitada, a interrupção.

Enquanto isso, a CPU só lê o status do DMA em laço. Ela não toca nas matrizes.

**Os sinais que o enunciado pede entre DMA e acelerador** existem como fios na interface do acelerador. Quem os aciona é o DMA, por acessos de barramento a dois registradores:

| O que o enunciado chama de | Fio do acelerador | Como o DMA usa |
|---|---|---|
| Requisição | `load_i` e `start_i`, pulsos de um ciclo | escreve 1 em `CTRL.LOAD` ou `CTRL.START` |
| Pronto/ocupado | `status_o[1:0]`: 0 = parado, 1 = carregando, 2 = calculando | lê `STATUS.STATE` |
| Conclusão | `status_o[2]` | lê `STATUS.DONE` |

## 2. Diagrama de blocos

![Diagrama de blocos do sistema](../02.Architecture/diagrams/top_level.svg)

Fonte editável: [top_level.svg](../02.Architecture/diagrams/top_level.svg). Versão para slides e PDF: [top_level.png](../02.Architecture/diagrams/top_level.png).

| Bloco | Dono | Papel |
|---|---|---|
| CPU | CPU | executa o firmware; mestre do barramento pela porta de dados |
| Memória de instruções | Sistema | guarda o firmware; ligada só à porta de instrução da CPU, fora do barramento |
| Interconexão AXI4-Lite | Sistema | liga os 2 mestres aos 3 escravos; decide quem usa o barramento quando os dois pedem ao mesmo tempo |
| Memória de dados | Sistema | guarda A, B, C e os dados do firmware |
| DMA | DMA | escravo (registradores) e mestre (move os dados e comanda o acelerador) |
| Decodificador local | Sistema | separa os acessos à região do acelerador: registradores para o adaptador, buffers para o acelerador |
| Adaptador do acelerador | Sistema | guarda o registrador CTRL, gera os pulsos de comando e espelha o STATUS |
| Acelerador | Acelerador | buffers de entrada e saída com porta AXI4-Lite própria, malha e máquina de estados |

**Portas do `soc_top`**, usadas pelo testbench: `clk_i`, `rst_ni` e `irq_o`, que é a mesma interrupção que o DMA manda para a CPU.

**Parâmetros:**

| Parâmetro | Valores | Usado por |
|---|---|---|
| `ARRAY_SIZE` | 2, 4, 8 | acelerador, DMA e adaptador |
| `DATA_WIDTH` | 8, 16, 32 | acelerador, DMA e adaptador |
| `IMEM_BYTES` | padrão 4 KiB | memória de instruções |
| `DMEM_BYTES` | padrão 16 KiB | memória de dados |
| `ARB_POLICY` | prioridade ao DMA (padrão) ou alternância | árbitro da interconexão |

## 3. Barramento AXI4-Lite

Todos os acessos de dados passam por uma interconexão AXI4-Lite.
- **Mestres:** a porta de dados da CPU e o DMA.
- **Escravos:** a memória de dados, os registradores do DMA e o acelerador.

**Por que assim.** O acelerador foi especificado como um bloco no barramento. Com isso, uma porta mestre só no DMA alcança a memória e o acelerador. AXI4-Lite é um padrão documentado, igual para todos os blocos, e um único checador de protocolo serve para todas as portas. Os detalhes estão no [ADR 0001](../02.Architecture/decisions/0001-barramento-axi4-lite.md).

**Parâmetros:** endereço de 32 bits, dados de 32 bits, `WSTRB` de 4 bits.

**Clock e reset:**
- um único clock, `clk_i`, para o sistema todo, com borda de subida;
- o reset é `rst_ni`, ativo em nível baixo e assíncrono, o mesmo do acelerador;
- durante o reset, todo mestre mantém os sinais VALID em 0;
- ao sair do reset, todos os registradores voltam a 0 e `irq_o` fica em 0.

**Sinais de uma porta AXI4-Lite** (direções vistas pelo mestre):

| Canal | Sinal | Direção | Largura | Função |
|---|---|---|---|---|
| Endereço de escrita | `awaddr` | saída | 32 | endereço do acesso |
| | `awvalid` / `awready` | saída / entrada | 1 / 1 | handshake do endereço |
| Dados de escrita | `wdata` | saída | 32 | dado |
| | `wstrb` | saída | 4 | quais bytes de `wdata` são escritos |
| | `wvalid` / `wready` | saída / entrada | 1 / 1 | handshake do dado |
| Resposta de escrita | `bresp` | entrada | 2 | resultado da escrita |
| | `bvalid` / `bready` | entrada / saída | 1 / 1 | handshake da resposta |
| Endereço de leitura | `araddr` | saída | 32 | endereço do acesso |
| | `arvalid` / `arready` | saída / entrada | 1 / 1 | handshake do endereço |
| Dados de leitura | `rdata` | entrada | 32 | dado lido |
| | `rresp` | entrada | 2 | resultado da leitura |
| | `rvalid` / `rready` | entrada / saída | 1 / 1 | handshake do dado |

Os sinais `awprot`/`arprot` não são usados e ficam em 0. Num escravo, as direções se invertem. Nos nomes de porta, o prefixo indica o papel: `m_axi_` para mestre e `s_axi_` para escravo, como em `m_axi_awaddr`.

**Regras de handshake** (as do padrão AXI):
- uma transferência acontece no ciclo em que VALID e READY estão em 1;
- quem levanta VALID não pode esperar READY para isso, e mantém VALID e os dados estáveis até a transferência;
- READY pode depender de VALID;
- o endereço (AW) e o dado (W) de uma escrita podem chegar em qualquer ordem ou juntos, e o escravo aceita os dois;
- cada mestre faz uma transação por vez, leitura ou escrita: espera a resposta antes de começar a próxima.

**Bytes dentro da palavra (little-endian).**
- O endereço de um acesso é alinhado ao tamanho do dado: palavra em múltiplo de 4, meia palavra em múltiplo de 2.
- O byte do endereço `addr` viaja na faixa `addr[1:0]` de `wdata`/`rdata`. Por exemplo, um byte em `addr[1:0]` = 2 vai em `wdata[23:16]`, com `wstrb` = `0100`.
- Numa leitura, o escravo devolve a palavra inteira, e quem pediu escolhe a faixa.

**Respostas:**

| `bresp`/`rresp` | Nome | Quando |
|---|---|---|
| `00` | OKAY | acesso aceito |
| `10` | SLVERR | o escravo recusou: registrador somente-leitura escrito, offset sem registrador, leitura de DATA_IN etc. |
| `11` | DECERR | nenhum escravo no endereço; a interconexão responde sozinha |

A CPU pode ignorar SLVERR e DECERR. O que o DMA faz com elas está em "Registradores do DMA".

**Disputa entre mestres: a prioridade é do DMA.**
- Quando a CPU e o DMA pedem o barramento no mesmo ciclo, quem passa é o DMA.
- Uma transação começada vai até a resposta antes de o outro mestre entrar. Como cada mestre tem no máximo uma transação em voo, o barramento é entregue inteiro a um mestre de cada vez.
- A CPU não fica sem barramento. O DMA faz uma transação por vez e, entre uma e outra, passa um ciclo sem pedir nada. É nesse ciclo que a CPU entra.
- Isso tem um custo. Uma leitura de status que entra nesse intervalo atrasa a próxima transação do DMA em um ciclo. Na multiplicação 8 × 8 por 8 × 8, o laço de leitura de status responde por 12% a 13% do tempo ([medidas](../05.Verification/soc/evidencias/ciclos.md)).
- A alternância entre os dois mestres continua disponível pelo parâmetro `ARB_POLICY`. Ela é conferida no teste do árbitro; o sistema usa sempre a prioridade.

## 4. Mapa de memória

| Endereço-base | Região | Tamanho | Quem acessa |
|---|---|---|---|
| `0x0000_0000` | Memória de instruções | 4 KiB | só a porta de instrução da CPU |
| `0x1000_0000` | Memória de dados | 16 KiB | CPU e DMA, pelo barramento |
| `0x2000_0000` | Registradores do DMA | 4 KiB | CPU, pelo barramento |
| `0x4000_0000` | Acelerador (CTRL, STATUS, DATA_IN, DATA_OUT) | 64 KiB | DMA (e a CPU, para diagnóstico), pelo barramento |

Qualquer outro endereço recebe DECERR. Isso vale também para um endereço depois do fim de uma região: ele não volta para o começo da mesma região. É nisso que o DMA se apoia para perceber um endereço de resultado que não cabe na memória.

**Regiões padrão das matrizes** na memória de dados:

| Endereço | Conteúdo | Tamanho |
|---|---|---|
| `0x1000_0000` | dados, constantes e pilha do firmware | 4 KiB |
| `0x1000_1000` | matriz A | 4 KiB |
| `0x1000_2000` | matriz B | 4 KiB |
| `0x1000_3000` | matriz C | 4 KiB |

São só valores padrão: o firmware pode pôr as matrizes em outro lugar da memória de dados, porque os endereços vão nos registradores do DMA.

**Carga inicial:** o ambiente de teste carrega antes de soltar o reset:
- o programa, na memória de instruções;
- a imagem inicial da memória de dados: constantes e variáveis do firmware, A e B.

**Organização das matrizes:**
- linha por linha, sem espaço entre as linhas;
- A, B e C com `DATA_WIDTH / 8` bytes por elemento, inteiros com sinal em complemento de dois.

Com 4 KiB por matriz, cabe até 64 × 64 com elementos de 8 bits e 32 × 32 com elementos de 32 bits.

**Bloco de parâmetros do firmware de teste.** Nos testes do sistema, as 10 primeiras palavras da memória de dados (`0x1000_0000` a `0x1000_0027`) são a área onde o ambiente de verificação descreve cada operação e onde o firmware de teste responde: comando, endereços de A, B e C, M, K, N, opções, STATUS no fim e contador de operações concluídas. A descrição completa está no [README do ambiente](../05.Verification/soc/README.md). O firmware do produto não precisa seguir esse formato.

## 5. Registradores do DMA (base `0x2000_0000`)

Os nomes vêm da proposta do dono do DMA. Os endereços estão definidos aqui. Todos voltam a 0 no reset.

| Offset | Nome | Acesso | Conteúdo |
|---|---|---|---|
| `0x00` | `ADDR_A` | leitura e escrita | endereço inicial de A |
| `0x04` | `ADDR_B` | leitura e escrita | endereço inicial de B |
| `0x08` | `ADDR_C` | leitura e escrita | endereço inicial de C |
| `0x0C` | `DIM_M` | leitura e escrita | número de linhas de A e de C |
| `0x10` | `DIM_K` | leitura e escrita | colunas de A = linhas de B |
| `0x14` | `DIM_N` | leitura e escrita | número de colunas de B e de C |
| `0x18` | `CONTROL` | leitura e escrita | bit 0 `START`: escrever 1 dispara a operação, e a leitura dá sempre 0. Bit 1 `IRQ_EN`: habilita a interrupção |
| `0x1C` | `STATUS` | só leitura | bit 0 `BUSY`: operação em andamento. Bit 1 `DONE`: a última operação terminou. Bit 2 `ERROR`: a última operação terminou com erro |

**Endereços e dimensões.**
- Os endereços `ADDR_*` precisam ser múltiplos do tamanho do elemento (2 bytes com elementos de 16 bits, 4 com 32), e C não pode ocupar o mesmo espaço que A ou B. O DMA não confere isso: quem programa é responsável.
- M, K e N podem ter qualquer valor de 1 até o que cabe na região de cada matriz. Não precisam ser múltiplos de `ARRAY_SIZE`.
- Nos blocos da borda, o DMA completa com zeros as posições que ficam fora da matriz, sem lê-las da memória, para não somar lixo de um bloco anterior. Na volta, ele descarta o que sai fora de C.

**Regras de escrita.**
- Todo acesso é a uma palavra inteira. Um offset que não é múltiplo de 4 recebe SLVERR.
- Os registradores de configuração são `ADDR_*` e `DIM_*`. Escrevê-los com `BUSY` em 1 recebe SLVERR.
- `CONTROL` pode ser escrito a qualquer momento. Toda escrita atualiza `IRQ_EN`.
- `START` com `BUSY` em 1 é ignorado e recebe OKAY.
- `START` aceito liga `BUSY` e limpa `DONE` e `ERROR`.

**Fim e erros.**
- `DONE` só sobe depois que o DMA recebe a resposta (`bresp`) da última escrita de C.
- Dimensão igual a 0 faz o DMA terminar logo, com `DONE` e `ERROR` em 1.
- O DMA para e termina com `DONE` e `ERROR` em 1 se:
  - receber SLVERR ou DECERR num acesso dele, por exemplo um `ADDR_C` fora da memória;
  - o acelerador indicar `STATUS.ERROR`.

**Interrupção.**
- A saída `irq_o` é `DONE` e `IRQ_EN`.
- Ela fica em 1 enquanto as duas condições valem, e cai quando a CPU escreve `START` de novo ou zera `IRQ_EN`.
- O core da CPU não trata interrupção. O fio chega até ele e sai no topo do sistema, e o firmware espera o fim lendo `STATUS` em laço (*polling*). Cada leitura pode atrasar o DMA em um ciclo, como explica "Barramento AXI4-Lite".

Bits não listados são lidos como 0.

## 6. Registradores do acelerador (base `0x4000_0000`)

Definidos pelo dono do acelerador. A especificação completa está em [04.RTL/accel/readme.md](../04.RTL/accel/readme.md). Resumo:

| Offset | Nome | Acesso | Conteúdo |
|---|---|---|---|
| `0x0000` | `CTRL` | leitura e escrita | bit 0 `MODE`: 0 = carregar pesos, 1 = calcular. Bits 1 `LOAD`, 2 `START` e 3 `CLR_ERROR`: escrever 1 gera um pulso |
| `0x0004` | `STATUS` | só leitura | bits 1:0 `STATE`: 0 = parado, 1 = carregando, 2 = calculando. Bit 2 `DONE`. Bit 3 `ERROR` |
| `0x1000` | `DATA_IN` | só escrita | buffer de entrada: `ARRAY_SIZE`² elementos, um a cada `DATA_WIDTH / 8` bytes |
| `0x2000` | `DATA_OUT` | só leitura | buffer de saída: `ARRAY_SIZE`² elementos, um a cada `DATA_WIDTH / 8` bytes |

**Como a região é ligada.** Para a interconexão, o acelerador é um escravo só. Logo depois dela, um decodificador local manda `0x4000_0000` a `0x4000_0FFF` para o adaptador do Sistema e o resto da região para a porta AXI4-Lite do acelerador.
- O adaptador guarda `CTRL` e gera os pulsos. Numa mesma escrita em `CTRL`, o novo `MODE` vale no mesmo ciclo do pulso.
- `STATUS` vem direto do acelerador.
- Os comandos só são aceitos com o acelerador parado: `LOAD` com `MODE` em 0 e `START` com `MODE` em 1. Fora disso, o comando é ignorado e `STATUS.ERROR` liga, até alguém escrever `CLR_ERROR`.
- Os buffers são acessados por endereço de palavra. Cada palavra leva 4, 2 ou 1 elemento, e `wstrb` escolhe os bytes numa escrita. Um endereço que não é múltiplo de 4 recebe SLVERR.
- Acesso a um offset de buffer além de `ARRAY_SIZE`² elementos, leitura de `DATA_IN`, escrita em `DATA_OUT` e escrita em `DATA_IN` com o acelerador ocupado recebem SLVERR.

O porquê dessa ligação está no [ADR 0003](../02.Architecture/decisions/0003-ligacao-do-acelerador-ao-barramento.md).

**Ordem dos elementos nos buffers:** linha por linha. A posição `linha × ARRAY_SIZE + coluna` guarda B[k][n] nos pesos, A[m][k] nas entradas e C[m][n] na saída.

**Tempo da malha:** `ARRAY_SIZE` ciclos para carregar os pesos e `3 × ARRAY_SIZE − 2` para calcular um bloco. Na malha 8 são 8 e 22 ciclos.

## 7. Larguras

`W` é o `DATA_WIDTH` (8, 16 ou 32) e `S`, o lado da malha, é o `ARRAY_SIZE` (2, 4 ou 8).

| Onde | Largura | A conta |
|---|---|---|
| Elemento de A e de B | W | parâmetro do sistema, com sinal |
| Produto em cada elemento de processamento | 2W | o maior produto, (−2^(W−1))², vale 2^(2W−2) e cabe em 2W bits com sinal |
| Soma parcial que desce pela coluna | 2W + log2(S) | a soma de S produtos chega a S × 2^(2W−2). Com W = 8 e S = 8 são 131 072, um a mais do que cabe em 18 bits com sinal; com 19 bits a malha guarda a soma exata do bloco |
| Buffer de saída | W | o acelerador entrega os W bits baixos da soma. Entregar a soma inteira mudaria um bloco já entregue e faria C ocupar quatro vezes a memória de A |
| Elemento de C na memória | W | o DMA soma os blocos de K em W bits. O resultado é a conta exata módulo 2^W |
| Dados do barramento e registradores | 32 | largura da CPU; uma palavra leva 4, 2 ou 1 elemento de 8, 16 ou 32 bits |
| Endereços | 32 | largura da CPU |
| Dimensões M, K e N | 32 | um registrador inteiro; o limite prático é o tamanho da memória |

**O que isso significa para quem usa.** C se comporta como uma variável do mesmo tipo de A e B:
- com elementos de 32 bits, C é igual ao que um software com `int32` calcula, inclusive quando a conta passa de 32 bits;
- com 8 e 16 bits, C dá a volta como `int8` e `int16`. Por exemplo, em 8 bits 100 + 100 fica −56.

Quem precisa do valor exato com dados pequenos guarda os elementos em 32 bits. O modelo de referência faz a mesma conta, e é contra ele que o hardware é comparado. A decisão e as alternativas estão no [ADR 0002](../02.Architecture/decisions/0002-acumulacao-de-parciais-no-dma.md).

## 8. Sinais de cada bloco

As direções são vistas pelo próprio bloco. Toda porta AXI4-Lite tem os sinais listados em "Barramento AXI4-Lite".

### CPU (`cpu_top`)

| Porta | Direção | Largura | Função |
|---|---|---|---|
| `clk_i`, `rst_ni` | entrada | 1 | clock e reset |
| `imem_addr_o` | saída | 32 | endereço da instrução |
| `imem_rdata_i` | entrada | 32 | instrução lida, disponível no mesmo ciclo do endereço |
| `m_axi_*` | mestre AXI4-Lite | — | porta de dados (`lw`, `sw`, `lb`, `sb` etc.). Byte e meia palavra usam `wstrb` e a faixa `addr[1:0]` |
| `irq_i` | entrada | 1 | interrupção de fim do DMA; o core não a usa |

O core executa uma instrução por ciclo e para nos acessos de dados até a resposta do barramento. Se ela não vier em 10 000 ciclos, ou se a instrução for ilegal ou o acesso desalinhado, ele para até o próximo reset. A porta de dados não alcança a memória de instruções, então as constantes do firmware ficam na memória de dados. A verificação também tem um modelo comportamental com o mesmo nome e as mesmas portas; a lista de arquivos escolhe qual dos dois entra.

### DMA (`dma_top`)

| Porta | Direção | Largura | Função |
|---|---|---|---|
| `clk_i`, `rst_ni` | entrada | 1 | clock e reset |
| `s_axi_*` | escravo AXI4-Lite | — | os registradores listados em "Registradores do DMA" |
| `m_axi_*` | mestre AXI4-Lite | — | lê A e B, lê e grava C e comanda o acelerador |
| `irq_o` | saída | 1 | interrupção de fim |

### Acelerador (`accel_top`)

| Porta | Direção | Largura | Função |
|---|---|---|---|
| `clk_i`, `rst_ni` | entrada | 1 | clock e reset |
| `mode_i` | entrada | 1 | valor de `CTRL.MODE` |
| `load_i`, `start_i`, `clr_error_i` | entrada | 1 | pulso de um ciclo ao escrever 1 em `CTRL.LOAD`, `CTRL.START` ou `CTRL.CLR_ERROR` |
| `status_o` | saída | 32 | conteúdo de `STATUS` |
| `s_axi_*` | escravo AXI4-Lite | — | os buffers `DATA_IN` e `DATA_OUT` |

### Memórias

| Memória | Interface |
|---|---|
| Dados (`mem_data`) | escravo AXI4-Lite. Escrita por byte via `wstrb`. A latência é interna da memória, e o handshake absorve |
| Instruções (`mem_instr`) | `addr_i` (32) e `rdata_o` (32), leitura no mesmo ciclo. Carregada pelo ambiente de teste |

## 9. O que estava em aberto na primeira versão

| Pergunta da versão 1.0 | Como ficou |
|---|---|
| Sinais de pedido entre o adaptador e o acelerador | deixaram de existir: o acelerador tem porta AXI4-Lite própria para os buffers ([ADR 0003](../02.Architecture/decisions/0003-ligacao-do-acelerador-ao-barramento.md)) |
| Formato dos números | inteiros com sinal de 8, 16 ou 32 bits |
| Ordem dos elementos nos buffers | linha por linha |
| Largura dos resultados | a mesma de A e B, dando a volta ([ADR 0002](../02.Architecture/decisions/0002-acumulacao-de-parciais-no-dma.md)) |
| Escrita de vários elementos de uma vez no acelerador | aceita: o DMA junta os elementos e escreve palavras inteiras em `DATA_IN` |
| Onde somar as parciais de K e em que ordem percorrer os blocos | no DMA, com N por fora, K no meio e M por dentro ([ADR 0002](../02.Architecture/decisions/0002-acumulacao-de-parciais-no-dma.md)) |
| Porta do DMA | uma mestre AXI4-Lite para a memória e para o acelerador |
| CPU que para até a resposta do barramento | feito no core |
| Síntese com memórias de profundidade parametrizada | feito: `DMEM_BYTES` e `IMEM_BYTES` são parâmetros do topo |

## 10. Golden model

O modelo de referência fica em [03.Reference/](../03.Reference/). É Python só com a biblioteca padrão e roda no Python 3.9 da WSL do curso. Ele calcula o resultado esperado de C = A × B de duas formas:
- **direta**, para servir de referência;
- **por blocos**, com o mesmo recorte que o hardware faz.

**Parâmetros:**
- tamanho dos blocos, inclusive não quadrados;
- ordem em que os blocos são percorridos. O padrão mantém um bloco de B fixo enquanto os blocos de A passam, como no weight-stationary;
- largura dos operandos: 8, 16 ou 32 bits, com ou sem sinal;
- largura do acumulador, com estouro que dá a volta como no hardware.

Matrizes de teste são geradas por seed: aleatórias, zeros, máximos, mínimos e identidade.

**Os testes conferem:**
- que cada produto cai em exatamente um bloco;
- que a sequência de blocos de cada ordem está certa;
- que o resultado por blocos é igual ao direto, para malhas 2, 4 e 8, matrizes múltiplas e não múltiplas do tamanho da malha e os formatos acima.

```bash
make test                       # WSL, Python 3.9
python -m pytest 03.Reference   # Windows
```

## Glossário

| Termo | Significado |
|---|---|
| RV32I | conjunto básico de instruções inteiras do RISC-V de 32 bits |
| AXI4-Lite | protocolo de barramento da ARM para acessos simples de 32 bits, com canais separados para endereço, dado e resposta |
| Mestre, escravo | quem inicia o acesso (CPU, DMA) e quem responde (memória, registradores) |
| Handshake | troca VALID/READY que marca o ciclo em que uma informação passa de um lado para o outro |
| Árbitro | escolhe qual mestre usa o barramento quando os dois pedem. Aqui a prioridade é do DMA |
| Little-endian | o byte de menor endereço fica nos bits menos significativos da palavra |
| DMA | controlador que move dados entre a memória e o acelerador sem a CPU |
| Systolic array, malha | grade de elementos de processamento. Os dados passam de um elemento para o vizinho a cada ciclo |
| Weight-stationary | um bloco de B (pesos) fica parado na malha enquanto os blocos de A passam |
| Tiling, bloco | divisão das matrizes em pedaços que cabem na malha |
| Casca | parte do acelerador em volta da malha: buffers, contadores e máquina de estados |
| ADR | registro de uma decisão de arquitetura: contexto, alternativas, decisão e consequências |
| Golden model | modelo de referência em software que calcula o resultado esperado |
| Polling | a CPU lê o registrador de status em laço até o bit de fim ligar |
