class axil_agent extends uvm_agent;
  `uvm_component_utils(axil_agent)

  axil_cfg       cfg;
  axil_sequencer sqr;
  axil_driver    drv;
  axil_monitor   mon;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axil_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("NOCFG", "axil_cfg 'cfg' not found in uvm_config_db")
    mon = axil_monitor::type_id::create("mon", this);
    if (cfg.is_active == UVM_ACTIVE) begin
      sqr = axil_sequencer::type_id::create("sqr", this);
      drv = axil_driver::type_id::create("drv", this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    mon.vif = cfg.vif;
    if (cfg.is_active == UVM_ACTIVE) begin
      drv.vif = cfg.vif;
      drv.seq_item_port.connect(sqr.seq_item_export);
    end
  endfunction
endclass
