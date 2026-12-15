// Initiator BFM. Drives on the falling edge; AW and W run in parallel with their own delays.
class axil_driver extends uvm_driver #(axil_item);
  `uvm_component_utils(axil_driver)

  axil_vif_t vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    idle();
    wait (vif.rst_n === 1'b1);
    forever begin
      seq_item_port.get_next_item(req);
      @(negedge vif.clk);
      if (req.kind == axil_item::WRITE) drive_write(req);
      else drive_read(req);
      seq_item_port.item_done();
    end
  endtask

  task idle();
    vif.awaddr = '0;
    vif.awprot = '0;
    vif.awvalid = 1'b0;
    vif.wdata = '0;
    vif.wstrb = '0;
    vif.wvalid = 1'b0;
    vif.bready = 1'b0;
    vif.araddr = '0;
    vif.arprot = '0;
    vif.arvalid = 1'b0;
    vif.rready = 1'b0;
  endtask

  task drive_write(axil_item t);
    fork
      send_aw(t);
      send_w(t);
    join
    while (!vif.bvalid) @(negedge vif.clk);
    t.resp = vif.bresp;
    repeat (t.resp_delay) @(negedge vif.clk);
    vif.bready = 1'b1;
    @(negedge vif.clk);
    vif.bready = 1'b0;
  endtask

  task drive_read(axil_item t);
    vif.araddr = t.addr;
    vif.arvalid = 1'b1;
    do @(posedge vif.clk); while (!vif.arready);
    @(negedge vif.clk);
    vif.arvalid = 1'b0;
    while (!vif.rvalid) @(negedge vif.clk);
    t.data = vif.rdata;
    t.resp = vif.rresp;
    repeat (t.resp_delay) @(negedge vif.clk);
    vif.rready = 1'b1;
    @(negedge vif.clk);
    vif.rready = 1'b0;
  endtask

  task send_aw(axil_item t);
    repeat (t.aw_delay) @(negedge vif.clk);
    vif.awaddr = t.addr;
    vif.awvalid = 1'b1;
    do @(posedge vif.clk); while (!vif.awready);
    @(negedge vif.clk);
    vif.awvalid = 1'b0;
  endtask

  task send_w(axil_item t);
    repeat (t.w_delay) @(negedge vif.clk);
    vif.wdata = t.data;
    vif.wstrb = t.strb;
    vif.wvalid = 1'b1;
    do @(posedge vif.clk); while (!vif.wready);
    @(negedge vif.clk);
    vif.wvalid = 1'b0;
  endtask
endclass
