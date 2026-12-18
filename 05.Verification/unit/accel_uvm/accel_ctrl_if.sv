// Accelerator command pins (driven by the CSR in the SoC) and status_o.
interface accel_ctrl_if (
    input logic clk,
    input logic rst_n
);
  logic        mode;
  logic        load;
  logic        start;
  logic        clr_error;
  logic [31:0] status;

  clocking mon_cb @(posedge clk);
    default input #1step;
    input rst_n, mode, load, start, clr_error, status;
  endclocking
endinterface
