class accel_vsequencer extends uvm_sequencer;
  `uvm_component_utils(accel_vsequencer)

  axil_sequencer axil_sqr;
  ctrl_sequencer ctrl_sqr;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass

class accel_env extends uvm_env;
  `uvm_component_utils(accel_env)

  axil_agent       axil_agt;
  ctrl_agent       ctrl_agt;
  accel_refmodel   refmodel;
  accel_scoreboard scb;
  accel_coverage   cov;
  accel_vsequencer vsqr;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    axil_agt = axil_agent::type_id::create("axil_agt", this);
    ctrl_agt = ctrl_agent::type_id::create("ctrl_agt", this);
    refmodel = accel_refmodel::type_id::create("refmodel", this);
    scb = accel_scoreboard::type_id::create("scb", this);
    cov = accel_coverage::type_id::create("cov", this);
    vsqr = accel_vsequencer::type_id::create("vsqr", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    axil_agt.mon.ap.connect(refmodel.axil_imp);
    axil_agt.mon.ap.connect(scb.act_axil.analysis_export);
    ctrl_agt.mon.ap.connect(refmodel.ctrl_imp);
    ctrl_agt.mon.ap.connect(scb.act_ctrl.analysis_export);
    ctrl_agt.mon.ap.connect(cov.ctrl_imp);
    refmodel.exp_axil_ap.connect(scb.exp_axil.analysis_export);
    refmodel.exp_axil_ap.connect(cov.axil_imp);
    refmodel.exp_ctrl_ap.connect(scb.exp_ctrl.analysis_export);
    refmodel.op_ap.connect(cov.op_imp);
    vsqr.axil_sqr = axil_agt.sqr;
    vsqr.ctrl_sqr = ctrl_agt.sqr;
  endfunction
endclass
