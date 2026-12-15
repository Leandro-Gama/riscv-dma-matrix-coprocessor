// UVM environment of accel_top. One configuration per simulation:
// xrun -define ACCEL_N=<2|4|8> -define ACCEL_DW=<8|16|32>.
`ifndef ACCEL_N
`define ACCEL_N 2
`endif
`ifndef ACCEL_DW
`define ACCEL_DW 8
`endif

package accel_uvm_pkg;
  import uvm_pkg::*;
  import axil_pkg::*;
  `include "uvm_macros.svh"

  localparam int N = `ACCEL_N;
  localparam int DW = `ACCEL_DW;
  localparam int EPW = 32 / DW;
  localparam int BYTES = N * N * DW / 8;
  localparam int WORDS = BYTES / 4;
  localparam int ACC_W = 2 * DW + $clog2(N);
  localparam bit [31:0] IN_BASE = 32'h4000_1000;
  localparam bit [31:0] OUT_BASE = 32'h4000_2000;
  localparam bit [1:0] RESP_OKAY = 2'b00;
  localparam bit [1:0] RESP_SLVERR = 2'b10;
  localparam longint MIN_VAL = -(longint'(1) << (DW - 1));
  localparam longint MAX_VAL = (longint'(1) << (DW - 1)) - 1;

  typedef enum bit [1:0] {
    IDLE       = 2'b00,
    LOADING    = 2'b01,
    PROCESSING = 2'b10
  } state_e;
  typedef logic signed [DW-1:0] elem_t;
  typedef logic signed [ACC_W-1:0] acc_t;
  typedef elem_t matrix_t[N*N];
  typedef virtual accel_ctrl_if ctrl_vif_t;

  // Word `index` of a buffer: little-endian, element 0 in the least significant bits.
  function automatic bit [31:0] pack_word(matrix_t m, int index);
    bit [31:0] word;
    for (int lane = 0; lane < EPW; lane++) word[lane*DW+:DW] = m[index*EPW+lane];
    return word;
  endfunction

  `uvm_analysis_imp_decl(_axil)
  `uvm_analysis_imp_decl(_ctrl)
  `uvm_analysis_imp_decl(_op)

  `include "ctrl_item.sv"
  typedef uvm_sequencer#(ctrl_item) ctrl_sequencer;
  `include "ctrl_driver.sv"
  `include "ctrl_monitor.sv"
  `include "ctrl_agent.sv"
  `include "ctrl_seq_lib.sv"
  `include "accel_items.sv"
  `include "accel_refmodel.sv"
  `include "accel_scoreboard.sv"
  `include "accel_coverage.sv"
  `include "accel_env.sv"
  `include "accel_vseq_lib.sv"
  `include "accel_tests.sv"
endpackage
