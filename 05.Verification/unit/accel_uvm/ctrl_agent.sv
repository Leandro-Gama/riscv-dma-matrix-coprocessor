class ctrl_cfg extends uvm_object;
  `uvm_object_utils(ctrl_cfg)

  ctrl_vif_t              vif;
  uvm_active_passive_enum is_active = UVM_ACTIVE;

  function new(string name = "ctrl_cfg");
    super.new(name);
  endfunction
endclass

class ctrl_agent extends uvm_agent;
  `uvm_component_utils(ctrl_agent)

  ctrl_cfg       cfg;
  ctrl_sequencer sqr;
  ctrl_driver    drv;
  ctrl_monitor   mon;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(ctrl_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal("NOCFG", "ctrl_cfg 'cfg' not found in uvm_config_db")
    mon = ctrl_monitor::type_id::create("mon", this);
    if (cfg.is_active == UVM_ACTIVE) begin
      sqr = ctrl_sequencer::type_id::create("sqr", this);
      drv = ctrl_driver::type_id::create("drv", this);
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
