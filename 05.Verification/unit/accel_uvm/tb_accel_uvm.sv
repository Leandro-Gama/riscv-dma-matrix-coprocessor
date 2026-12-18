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
      .s_axi_awaddr(axi.awaddr),
      .s_axi_awprot(axi.awprot),
      .s_axi_awvalid(axi.awvalid),
      .s_axi_awready(axi.awready),
      .s_axi_wdata(axi.wdata),
      .s_axi_wstrb(axi.wstrb),
      .s_axi_wvalid(axi.wvalid),
      .s_axi_wready(axi.wready),
      .s_axi_bresp(axi.bresp),
      .s_axi_bvalid(axi.bvalid),
      .s_axi_bready(axi.bready),
      .s_axi_araddr(axi.araddr),
      .s_axi_arprot(axi.arprot),
      .s_axi_arvalid(axi.arvalid),
      .s_axi_arready(axi.arready),
      .s_axi_rdata(axi.rdata),
      .s_axi_rresp(axi.rresp),
      .s_axi_rvalid(axi.rvalid),
      .s_axi_rready(axi.rready)
  );

  initial begin
    uvm_config_db#(axil_pkg::axil_vif_t)::set(null, "uvm_test_top", "axil_vif", axi);
    uvm_config_db#(ctrl_vif_t)::set(null, "uvm_test_top", "ctrl_vif", ctrl);
    run_test();
  end
endmodule
