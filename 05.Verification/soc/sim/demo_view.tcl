# SimVision view of one whole multiplication (make demo-wave), in the order things happen: the CPU
# sets up the DMA, the DMA brings A and B, the mesh computes, the DMA writes C, the end. Nothing
# has to be clicked. MESH is the array size. The T_* times, in ns, are where each phase begins in
# the log of the run; T0 and T1 choose another window, which is how the captures are taken.
database require wv -search waves.shm
set sub tb_soc.u_dut.u_subsys
set dma $sub.u_dma
set pe  $sub.u_accel.u_systolic

mmap new -reuse -name {Estado do DMA} -radix %d -contents {
    {%d=0  -label PARADO -bgcolor #404040}
    {%d=1  -label INICIO}
    {%d=2  -label LIMPA}
    {%d=3  -label PREPARA_B -bgcolor #1f5fa8}
    {%d=4  -label PREPARA_A -bgcolor #2b7a78}
    {%d=5  -label LE_MEMORIA -bgcolor #2d6a9f}
    {%d=6  -label ESCREVE_BUFFER -bgcolor #3d5a80}
    {%d=7  -label CARREGA_PESOS -bgcolor #b5651d}
    {%d=8  -label CALCULA -bgcolor #b5651d}
    {%d=9  -label ESPERA_MALHA -bgcolor #8a6d3b}
    {%d=10 -label PREPARA_C -bgcolor #5b8c3a}
    {%d=11 -label LE_RESULTADO -bgcolor #5b8c3a}
    {%d=12 -label LE_C -bgcolor #7a5195}
    {%d=13 -label GRAVA_C -bgcolor #3f7d20}
    {%d=14 -label PROXIMO_BLOCO}
    {%d=15 -label FIM}
    {%d=16 -label ERRO -bgcolor #b00020}
}
mmap new -reuse -name {Estado da malha} -radix %d -contents {
    {%d=0 -label LIVRE -bgcolor #404040}
    {%d=1 -label CARREGANDO -bgcolor #b5651d}
    {%d=2 -label CALCULANDO -bgcolor #d1495b}
}

set w [waveform new -name "Uma multiplicacao C = A x B"]
window geometry $w 1800x980+10+10
waveform set -using $w -signalwidth 190 -valuewidth 70

proc phase {title what signals} {
    global w
    waveform add -using $w -label $title -comment $what
    waveform add -using $w -signals $signals
}

waveform add -using $w -signals [list wv::tb_soc.clk wv::tb_soc.sys.rst_n]
phase "1 CONFIGURA" "A CPU escreve enderecos, dimensoes e START no DMA (0x2000_0000). Depois so le o STATUS." [list \
    wv::tb_soc.cpu_tap.awvalid wv::tb_soc.cpu_tap.awaddr wv::tb_soc.cpu_tap.wdata \
    wv::tb_soc.cpu_tap.arvalid wv::tb_soc.cpu_tap.araddr]
phase "2 BUSCA" "O DMA le B e carrega os pesos; depois le A. Um elemento por acesso, da memoria (0x1000_xxxx)." [list \
    wv::$dma.u_ctrl.state_q \
    wv::tb_soc.dma_tap.arvalid wv::tb_soc.dma_tap.araddr \
    wv::tb_soc.dma_tap.rvalid wv::tb_soc.dma_tap.rdata]

# One element of A per row of the mesh, each row one cycle later, and the sum that comes down.
set mesh [expr {[info exists env(MESH)] ? $env(MESH) : 4}]
set pes {}
for {set i 0} {$i < $mesh} {incr i} { lappend pes "wv::$pe.gen_row\[$i\].gen_col\[0\].activation" }
lappend pes "wv::$pe.gen_row\[[expr {$mesh - 1}]\].gen_col\[0\].previous_sum"
phase "3 CALCULA" "Requisicao (acc_load, acc_start), ocupado (state_q), conclusao (done_q). A entra em escada; a soma desce." \
    [concat [list wv::$sub.acc_load wv::$sub.acc_start wv::$pe.state_q wv::$pe.done_q] $pes]
phase "4 GRAVA C" "O DMA le o resultado da malha e grava C na memoria (0x1000_3xxx)." [list \
    wv::tb_soc.dma_tap.awvalid wv::tb_soc.dma_tap.awaddr \
    wv::tb_soc.dma_tap.wdata wv::tb_soc.dma_tap.wstrb]
phase "5 FIM" "DONE no registrador de STATUS e interrupcao." [list \
    wv::$dma.u_regs.done_q wv::tb_soc.sys.irq]

waveform format -using $w wv::$dma.u_ctrl.state_q -radix {Estado do DMA}
waveform format -using $w wv::$pe.state_q -radix {Estado da malha}
foreach s $pes { waveform format -using $w $s -radix %d }
foreach s {cpu_tap.awaddr cpu_tap.wdata cpu_tap.araddr dma_tap.araddr dma_tap.rdata \
           dma_tap.awaddr dma_tap.wdata} {
    waveform format -using $w wv::tb_soc.$s -radix %x
}
waveform format -using $w wv::tb_soc.dma_tap.wstrb -radix %b

foreach {name var color} {
    "1 configura" T_CONFIG orange  "2 busca" T_FETCH deepskyblue  "3 calcula" T_MESH red
    "4 grava C"   T_STORE  green   "5 fim"   T_DONE  magenta
} {
    if {[info exists env($var)]} { marker new -name $name -time $env($var)ns -color $color }
}
set t0 [expr {[info exists env(T0)] ? $env(T0) : [info exists env(T_CONFIG)] ? "[expr {$env(T_CONFIG) - 100}]ns" : "0ns"}]
set t1 [expr {[info exists env(T1)] ? $env(T1) : [info exists env(T_DONE)] ? "[expr {$env(T_DONE) + 100}]ns" : "6000ns"}]
waveform xview limits -using $w $t0 $t1
