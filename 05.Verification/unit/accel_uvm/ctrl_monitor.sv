class ctrl_monitor extends uvm_monitor;
  `uvm_component_utils(ctrl_monitor)

  ctrl_vif_t                     vif;
  uvm_analysis_port #(ctrl_item) ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
  endfunction

  task run_phase(uvm_phase phase);
    ctrl_item t;
    forever begin
      @(vif.mon_cb);
      if (vif.mon_cb.rst_n !== 1'b1) continue;
      t = ctrl_item::type_id::create("sample");
      t.kind = ctrl_item::SAMPLE;
      t.mode = vif.mon_cb.mode;
      t.load = vif.mon_cb.load;
      t.start = vif.mon_cb.start;
      t.clr_error = vif.mon_cb.clr_error;
      t.status = vif.mon_cb.status;
      t.sample_time = $time;
      ap.write(t);
    end
  endtask
endclass
