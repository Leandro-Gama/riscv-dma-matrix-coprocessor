// Each test only chooses its virtual sequence. The verdict is printed by the scoreboard.
class accel_base_test extends uvm_test;
  `uvm_component_utils(accel_base_test)

  accel_env env;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    axil_cfg axil = axil_cfg::type_id::create("axil_cfg");
    ctrl_cfg ctrl = ctrl_cfg::type_id::create("ctrl_cfg");
    super.build_phase(phase);
    if (!uvm_config_db#(axil_vif_t)::get(this, "", "axil_vif", axil.vif))
      `uvm_fatal("NOVIF", "axil_vif not found in uvm_config_db")
    if (!uvm_config_db#(ctrl_vif_t)::get(this, "", "ctrl_vif", ctrl.vif))
      `uvm_fatal("NOVIF", "ctrl_vif not found in uvm_config_db")
    uvm_config_db#(axil_cfg)::set(this, "env.axil_agt", "cfg", axil);
    uvm_config_db#(ctrl_cfg)::set(this, "env.ctrl_agt", "cfg", ctrl);
    env = accel_env::type_id::create("env", this);
    uvm_top.set_timeout(50ms);
  endfunction

  virtual function accel_base_vseq make_vseq();
    return accel_smoke_vseq::type_id::create("vseq");
  endfunction

  task run_phase(uvm_phase phase);
    accel_base_vseq vseq = make_vseq();
    phase.raise_objection(this);
    `uvm_info("TEST", $sformatf("N=%0d DATA_WIDTH=%0d vseq=%s", N, DW, vseq.get_type_name()),
              UVM_NONE)
    vseq.start(env.vsqr);
    #100ns;
    phase.drop_objection(this);
  endtask
endclass

class accel_smoke_test extends accel_base_test;
  `uvm_component_utils(accel_smoke_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass

class accel_directed_test extends accel_base_test;
  `uvm_component_utils(accel_directed_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function accel_base_vseq make_vseq();
    return accel_directed_vseq::type_id::create("vseq");
  endfunction
endclass

class accel_rand_test extends accel_base_test;
  `uvm_component_utils(accel_rand_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function accel_base_vseq make_vseq();
    return accel_rand_vseq::type_id::create("vseq");
  endfunction
endclass

class accel_err_test extends accel_base_test;
  `uvm_component_utils(accel_err_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function accel_base_vseq make_vseq();
    return accel_err_vseq::type_id::create("vseq");
  endfunction
endclass
