module tb_accel_uvm;
  import uvm_pkg::*;
  import accel_uvm_pkg::*;

  logic clk = 1'b0;
  logic rst_n = 1'b0;

  always #5ns clk = ~clk;

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1'b1;
  end

  axil_if axi (
      .clk  (clk),
      .rst_n(rst_n)
  );
  accel_ctrl_if ctrl (
      .clk  (clk),
      .rst_n(rst_n)
  );

  accel_top #(
      .N(N),
      .DATA_WIDTH(DW)
  ) dut (
      .clk_i(clk),
      .rst_ni(rst_n),
      .mode_i(ctrl.mode),
      .load_i(ctrl.load),
      .start_i(ctrl.start),
      .clr_error_i(ctrl.clr_error),
      .status_o(ctrl.status),
      .s_axi(axi)
  );

  initial begin
    uvm_config_db#(axil_pkg::axil_vif_t)::set(null, "uvm_test_top", "axil_vif", axi);
    uvm_config_db#(ctrl_vif_t)::set(null, "uvm_test_top", "ctrl_vif", ctrl);
    run_test();
  end
endmodule
