/* Instruction memory of the synthesis top: mem_instr plus a write port. The read stays in the same
   cycle, so the path from the program counter through the instruction to the decoder is timed. */
module mem_instr_loadable
  import soc_pkg::*;
#(
    parameter logic [AXIL_ADDR_WIDTH-1:0] BASE_ADDR = IMEM_BASE,
    parameter int IMEM_BYTES = IMEM_BYTES_DEFAULT
) (
    input logic clk_i,

    input logic we_i,
    input logic [AXIL_ADDR_WIDTH-1:0] waddr_i,
    input logic [AXIL_DATA_WIDTH-1:0] wdata_i,

    input  logic [AXIL_ADDR_WIDTH-1:0] addr_i,
    output logic [AXIL_DATA_WIDTH-1:0] rdata_o
);

  localparam int WORDS = IMEM_BYTES / AXIL_STRB_WIDTH;
  localparam int IDX_WIDTH = $clog2(WORDS);

  logic [AXIL_DATA_WIDTH-1:0] mem[WORDS];
  logic [AXIL_ADDR_WIDTH-1:0] off, woff;

  assign off = addr_i - BASE_ADDR;
  assign woff = waddr_i - BASE_ADDR;
  assign rdata_o = mem[off[IDX_WIDTH+1:2]];

  always_ff @(posedge clk_i) begin
    if (we_i) mem[woff[IDX_WIDTH+1:2]] <= wdata_i;
  end

endmodule
