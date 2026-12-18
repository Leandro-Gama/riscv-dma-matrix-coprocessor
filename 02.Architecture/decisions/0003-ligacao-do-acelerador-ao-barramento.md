# 0003 — Acelerador como um escravo só, com um decodificador local entre CTRL/STATUS e os buffers

- **Status:** aceita, como construída
- **Data:** 28/11/2026; aceita em 13/12/2026
- **Blocos afetados:** Sistema, Acelerador, DMA
- **Aprovações:** Sistema (Leandro Gama), 13/12/2026

## Contexto

A primeira versão da especificação previa que o adaptador do Sistema (`accel_adapter`) conversasse com a casca do acelerador, que é a parte dele em volta da malha, por sinais simples de pedido: pedido, escrita ou leitura, endereço, dado, pronto e erro. Esses sinais estavam marcados como proposta, a confirmar com o dono do acelerador.

O acelerador entregue em 14/11 (`accel_top`) resolveu de outra forma. Os buffers `DATA_IN` e `DATA_OUT` ficam atrás de uma porta escrava AXI4-Lite do próprio acelerador, que decodifica os endereços `0x4000_1000` e `0x4000_2000`. Só os comandos (modo, carregar, calcular, limpar erro) e o status são fios. Com isso, o adaptador e o acelerador entregue não se encaixam, e sem resolver essa ligação não existe top-level.

O testbench do DMA já ligou os dois de um jeito que funciona: um decodificador de um mestre para vários escravos (`soc_axil_decoder`) separa os acessos em três destinos, e dois deles são o bloco de `CTRL` e `STATUS` e o próprio acelerador. Essa montagem passou em simulação com o DMA e o acelerador reais, mas fica fora da interconexão do Sistema, que é quem arbitra entre CPU e DMA.

## Alternativas

Em todas, "ciclos por acesso" conta do ciclo em que o endereço é aceito até o ciclo da resposta, na porta do acelerador vista pela interconexão.

| Alternativa | Prós | Contras |
|---|---|---|
| **Decodificador local atrás da porta do acelerador.** A interconexão continua vendo um escravo só. Logo depois dela, o `soc_axil_decoder` manda `0x4000_0000`–`0x4000_0FFF` para o adaptador (`CTRL` e `STATUS`) e o resto da região para a porta AXI4-Lite do `accel_top` | nenhum ciclo a mais: o decodificador só repassa os canais; a escrita por byte continua valendo; não muda a interconexão, o package comum (`soc_pkg`), o mapa, o adaptador nem o acelerador; a mesma fiação já simulou com o DMA e o acelerador reais | segundo nível de decodificação em série no caminho até o acelerador, com efeito no timing ainda não medido; o decodificador veio do trabalho do DMA e passa a ser mantido pelo Sistema; a metade do adaptador que trata buffers fica sem uso |
| Adaptador como ponte: ele fica com `CTRL` e `STATUS`, e os acessos a buffer saem dele para um mestre AXI4-Lite (`axil_master_port`) ligado à porta do `accel_top` | não muda a interconexão nem o mapa; todos os blocos são do Sistema e têm testbench; a fronteira com o acelerador fica registrada, o que isola o timing | 3 ciclos a mais em cada acesso a buffer (escrita de 3 para 6, leitura de 2 para 5); a escrita por byte se perde, porque o adaptador não repassa os bytes habilitados; cerca de 73 flip-flops a mais |
| Quarto escravo na interconexão: uma janela para `CTRL` e `STATUS`, outra para os buffers | nenhum ciclo a mais; escrita por byte preservada | muda o `soc_pkg`, o decodificador de endereços da interconexão e o testbench dela, já verificados; a metade de buffers do adaptador fica sem uso |
| Pedir ao dono do acelerador os sinais de pedido da primeira especificação | o adaptador fica como a especificação descreveu | muda RTL e testbench já entregues e verificados; depende de outro bloco, sem prazo |

## Critérios e evidência

- **Ciclos são o que o relatório final compara.** O número de ciclos de uma multiplicação entra na comparação das três malhas. A ponte pelo adaptador custa 3 ciclos em cada acesso a buffer, pela leitura do RTL. Para a mesma matriz 8 × 8 × 8 com elementos de 8 bits:

  | Malha | Acessos a buffer | Ciclos a mais com a ponte |
  |---|---|---|
  | 2 × 2 | 336 | 1008 |
  | 4 × 4 | 176 | 528 |
  | 8 × 8 | 96 (32 escritas e 64 leituras) | 288 |

  O acréscimo é maior nas malhas pequenas, então ele também achata a diferença entre as malhas, que é justamente o que o relatório quer mostrar. Com elementos de 32 bits o bloco 8 × 8 tem 192 acessos e o acréscimo dobra. O decodificador local e o quarto escravo não custam ciclo nenhum.
- **A base de comparação precisa ser dita.** Os 1014 ciclos que o README do DMA mede para um bloco 8 × 8 × 8 são da montagem do testbench dele, com a memória de apoio daquele testbench. A memória do Sistema responde em mais ciclos, então o total no sistema completo, 1534 ciclos, é maior por um motivo que não tem relação com esta decisão.
- **Não mexer no que já foi verificado.** O decodificador local e a ponte não alteram nenhum bloco verificado. O quarto escravo altera três arquivos do Sistema e o testbench da interconexão.
- **Evidência de simulação.** A fiação do decodificador local é a do testbench do DMA: decodificador, bloco de `CTRL` e `STATUS` e `accel_top`, com o DMA real, em 99 multiplicações por seed iguais ao golden model. A diferença é que aqui o bloco de `CTRL` e `STATUS` passa a ser o adaptador do Sistema, que tem testbench próprio. A ponte ainda não simulou com o acelerador real.
- **O que o DMA entregue faz hoje.** Pela leitura do RTL, ele escreve `DATA_IN` em palavras inteiras alinhadas e lê `DATA_OUT` em endereço de palavra, escolhendo o byte por conta própria. Qualquer uma das ligações serve a ele sem mudança.
- **Um risco de temporização foi conferido.** O DMA lê o `STATUS` do acelerador logo depois da resposta da escrita em `CTRL`. Se o `DONE` do comando anterior ainda estivesse em 1 nessa leitura, o DMA leria o resultado antes da conta. Isso não acontece: o acelerador baixa `DONE` no ciclo seguinte ao pulso do comando, e a primeira leitura de `STATUS` do DMA só chega depois. Uma asserção confere essa propriedade em toda a regressão: um ciclo depois de um comando, `STATUS` não mostra `DONE`.

## Decisão

- O acelerador continua sendo **um escravo só** para a interconexão, de 64 KiB em `0x4000_0000`. O mapa de memória, a interconexão e o `soc_pkg` não mudam.
- Depois da porta do acelerador na interconexão entra um **decodificador local** (`soc_axil_decoder`), com dois destinos:
  - `0x4000_0000` a `0x4000_0FFF`: o **adaptador do Sistema**, que guarda `CTRL`, gera os pulsos de carregar, calcular e limpar erro e espelha `STATUS`;
  - `0x4000_1000` a `0x4000_FFFF`: a **porta AXI4-Lite do `accel_top`**, que já responde erro de escravo para o que estiver fora dos buffers.
- Toda a região continua respondendo erro de escravo para acesso inválido, como a especificação diz.
- Os sinais de pedido propostos para a casca do acelerador **deixam de existir**: nem o acelerador nem o Sistema precisam deles.
- A **ponte pelo adaptador** fica como reserva: entra se a síntese mostrar que a decodificação em série limita a frequência.

## Consequências

- **Acelerador:** nada muda no RTL. A interface entregue passa a ser a do contrato.
- **DMA:** nada muda no RTL. O decodificador que veio com o testbench dele passa a ser bloco do Sistema. A tabela de ciclos do README do DMA vale para a montagem daquele testbench; os ciclos do sistema estão em [ciclos.md](../../05.Verification/soc/evidencias/ciclos.md).
- **Sistema:** monta o subsistema com interconexão, memória, DMA, decodificador local, adaptador e acelerador. No adaptador, o lado de pedido de buffer fica sem uso, ligado de modo que um acesso perdido receba erro em vez de travar.
- **Contrato:** a tabela de sinais entre adaptador e casca deu lugar às portas reais do `accel_top`, e as bases dos buffers têm uma fonte só, o `soc_pkg`.
- **Verificação:** o checador AXI4-Lite cobre também a porta do acelerador e o decodificador local. Duas asserções novas: um ciclo depois de um comando aceito, `STATUS` não mostra `DONE`; e ninguém lê `DATA_OUT` com o acelerador carregando ou calculando.

## Como foi construída

- O sistema completo, com a CPU real, passa na regressão nas três malhas com essa ligação.
- A porta do acelerador é a lista de sinais `s_axi_*` do README dele, e não uma interface SystemVerilog.
- Se um acesso chegar por engano ao lado de buffers do adaptador, ele responde erro um ciclo depois, sem travar o barramento.
- A largura de C ficou definida pela decisão [0002](0002-acumulacao-de-parciais-no-dma.md).
- O efeito da decodificação em série na frequência aparece no caminho crítico de cada malha, nos [resultados da síntese](../../07.Synthesis/resultados.md).
