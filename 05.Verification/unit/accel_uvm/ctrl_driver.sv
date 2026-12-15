class ctrl_driver extends uvm_driver #(ctrl_item);
  `uvm_component_utils(ctrl_driver)

  ctrl_vif_t vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    vif.mode = 1'b0;
    vif.load = 1'b0;
    vif.start = 1'b0;
    vif.clr_error = 1'b0;
    wait (vif.rst_n === 1'b1);
    forever begin
      seq_item_port.get_next_item(req);
      if (req.kind == ctrl_item::WAIT_DONE) wait_done(req);
      else pulse(req);
      seq_item_port.item_done();
    end
  endtask

  // MODE is retained; command bits last one cycle.
  task pulse(ctrl_item t);
    @(negedge vif.clk);
    vif.mode = t.mode;
    vif.load = t.load;
    vif.start = t.start;
    vif.clr_error = t.clr_error;
    @(negedge vif.clk);
    vif.load = 1'b0;
    vif.start = 1'b0;
    vif.clr_error = 1'b0;
    t.status = vif.status;
  endtask

  task wait_done(ctrl_item t);
    repeat (t.timeout_cycles) begin
      if (vif.status[2] && vif.status[1:0] == 2'b00) break;
      @(negedge vif.clk);
    end
    t.status = vif.status;
    if (!(t.status[2] && t.status[1:0] == 2'b00))
      `uvm_error("CTRL_TIMEOUT", $sformatf("DONE not seen in %0d cycles, status=%h",
                                           t.timeout_cycles, t.status))
  endtask
endclass
