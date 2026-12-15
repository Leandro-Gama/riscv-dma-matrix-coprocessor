// Compares DUT observations with refmodel predictions, in order: AXI responses, DATA_OUT
// element by element and status_o on every clock edge.
class accel_scoreboard extends uvm_component;
  `uvm_component_utils(accel_scoreboard)

  uvm_tlm_analysis_fifo #(axil_item)      act_axil;
  uvm_tlm_analysis_fifo #(accel_axil_exp) exp_axil;
  uvm_tlm_analysis_fifo #(ctrl_item)      act_ctrl;
  uvm_tlm_analysis_fifo #(ctrl_item)      exp_ctrl;
  int unsigned n_axil, n_elements, n_cycles, n_errors;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    act_axil = new("act_axil", this);
    exp_axil = new("exp_axil", this);
    act_ctrl = new("act_ctrl", this);
    exp_ctrl = new("exp_ctrl", this);
  endfunction

  task run_phase(uvm_phase phase);
    fork
      forever compare_axil();
      forever compare_ctrl();
    join
  endtask

  task compare_axil();
    axil_item      act;
    accel_axil_exp exp;
    act_axil.get(act);
    exp_axil.get(exp);
    n_axil++;
    if (act.resp !== exp.resp)
      fail("SCB_RESP", $sformatf("%s addr=%h estado=%s: resp esperado=%0d obtido=%0d",
                                 act.kind.name(), act.addr, exp.state.name(), exp.resp,
                                 act.resp));
    if (act.kind == axil_item::READ && exp.check_data) compare_elements(act, exp);
  endtask

  function void compare_elements(axil_item act, accel_axil_exp exp);
    int index;
    for (int lane = 0; lane < EPW; lane++) begin
      index = (act.addr - OUT_BASE) / 4 * EPW + lane;
      n_elements++;
      if (act.data[lane*DW+:DW] !== exp.data[lane*DW+:DW])
        fail("SCB_DATA", $sformatf("C[%0d][%0d]: esperado=%0d obtido=%0d", index / N, index % N,
                                   $signed(exp.data[lane*DW+:DW]),
                                   $signed(act.data[lane*DW+:DW])));
    end
  endfunction

  task compare_ctrl();
    ctrl_item act, exp;
    act_ctrl.get(act);
    exp_ctrl.get(exp);
    n_cycles++;
    if (act.status !== exp.status)
      fail("SCB_STATUS", $sformatf("t=%0t: status esperado=%h obtido=%h", act.sample_time,
                                   exp.status, act.status));
  endtask

  function void fail(string id, string message);
    n_errors++;
    `uvm_error(id, message)
  endfunction

  function void check_phase(uvm_phase phase);
    if (act_axil.used() || exp_axil.used() || act_ctrl.used() || exp_ctrl.used())
      `uvm_error("SCB_PENDING", "observations without a matching prediction")
  endfunction

  function void report_phase(uvm_phase phase);
    uvm_report_server rs = uvm_report_server::get_server();
    int errors = rs.get_severity_count(UVM_ERROR) + rs.get_severity_count(UVM_FATAL);
    `uvm_info("SCB", $sformatf("%0d acessos AXI, %0d elementos de C, %0d ciclos, %0d divergencias",
                               n_axil, n_elements, n_cycles, n_errors), UVM_NONE)
    `uvm_info("VERDICT", errors == 0 ? "TEST PASS" : "TEST FAIL", UVM_NONE)
  endfunction
endclass
