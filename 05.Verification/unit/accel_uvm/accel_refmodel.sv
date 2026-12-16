// Cycle model of the accelerator contract (04.RTL/accel/readme.md, csr_readme.md).
// Each control sample advances the FSM; AXI accesses are predicted with the state of the
// edge that committed them. Arithmetic follows 03.Reference/golden/systolic_array.py.
class accel_refmodel extends uvm_component;
  `uvm_component_utils(accel_refmodel)

  uvm_analysis_imp_axil #(axil_item, accel_refmodel) axil_imp;
  uvm_analysis_imp_ctrl #(ctrl_item, accel_refmodel) ctrl_imp;
  uvm_analysis_port #(accel_axil_exp)                exp_axil_ap;
  uvm_analysis_port #(ctrl_item)                     exp_ctrl_ap;
  uvm_analysis_port #(accel_op)                      op_ap;

  byte unsigned buffer      [BYTES];
  matrix_t      weights;
  matrix_t      result;
  state_e       state;
  int unsigned  cycle;
  bit           done;
  bit           error;
  state_e       state_log   [time];
  bit           inject_error;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    axil_imp = new("axil_imp", this);
    ctrl_imp = new("ctrl_imp", this);
    exp_axil_ap = new("exp_axil_ap", this);
    exp_ctrl_ap = new("exp_ctrl_ap", this);
    op_ap = new("op_ap", this);
    buffer = '{default: 0};
    weights = '{default: 0};
    result = '{default: 0};
    state = IDLE;
    inject_error = $test$plusargs("ERR_INJECT");
  endfunction

  function bit [31:0] status();
    return {28'b0, error, done, 2'(state)};
  endfunction

  function void write_ctrl(ctrl_item t);
    ctrl_item exp;
    $cast(exp, t.clone());
    exp.status = status();
    exp_ctrl_ap.write(exp);
    state_log[t.sample_time] = state;
    step(t);
  endfunction

  function void step(ctrl_item t);
    bit idle, accept_load, accept_start, finish;
    idle = state == IDLE;
    accept_load = idle && !t.mode && t.load && !t.start;
    accept_start = idle && t.mode && t.start && !t.load;
    finish = (state == LOADING && cycle == N - 1) || (state == PROCESSING && cycle == 3 * N - 3);
    if (t.clr_error) error = 1'b0;
    if ((t.load || t.start) && !(accept_load || accept_start)) error = 1'b1;
    if (accept_load || accept_start) done = 1'b0;
    else if (finish) done = 1'b1;
    cycle = (idle || finish) ? 0 : cycle + 1;
    if (finish) complete();
    if (finish) state = IDLE;
    if (accept_load) state = LOADING;
    if (accept_start) state = PROCESSING;
  endfunction

  function void complete();
    accel_op op;
    if (state == LOADING) begin
      weights = elements();
      return;
    end
    op = accel_op::type_id::create("op");
    op.a = elements();
    op.w = weights;
    matmul(op);
    result = op.c;
    op_ap.write(op);
  endfunction

  function matrix_t elements();
    matrix_t m;
    for (int k = 0; k < N * N; k++)
      for (int b = 0; b < DW / 8; b++) m[k][8*b+:8] = buffer[k*DW/8+b];
    return m;
  endfunction

  function void matmul(accel_op op);
    acc_t acc;
    op.wrapped = 1'b0;
    for (int i = 0; i < N; i++) begin
      for (int j = 0; j < N; j++) begin
        acc = 0;
        for (int k = 0; k < N; k++) acc += acc_t'(op.a[i*N+k]) * acc_t'(op.w[k*N+j]);
        op.c[i*N+j] = acc[DW-1:0];
        op.wrapped |= acc != acc_t'(op.c[i*N+j]);
      end
    end
  endfunction

  function void write_axil(axil_item t);
    accel_axil_exp exp = accel_axil_exp::type_id::create("exp");
    exp.copy(t);
    exp.state = state_log.exists(t.commit_time) ? state_log[t.commit_time] : IDLE;
    if (t.kind == axil_item::WRITE) predict_write(exp);
    else predict_read(exp);
    exp_axil_ap.write(exp);
  endfunction

  function void predict_write(accel_axil_exp exp);
    bit ok = in_range(exp.addr, IN_BASE) && exp.state == IDLE;
    exp.resp = ok ? RESP_OKAY : RESP_SLVERR;
    if (!ok) return;
    for (int lane = 0; lane < 4; lane++)
      if (exp.strb[lane]) buffer[exp.addr-IN_BASE+lane] = exp.data[8*lane+:8];
  endfunction

  // DATA_OUT is stable except while PROCESSING writes the results.
  function void predict_read(accel_axil_exp exp);
    bit ok = in_range(exp.addr, OUT_BASE);
    exp.resp = ok ? RESP_OKAY : RESP_SLVERR;
    exp.check_data = ok && exp.state != PROCESSING;
    exp.data = ok ? pack_word(result, (exp.addr - OUT_BASE) / 4) : '0;
    if (inject_error && exp.check_data) begin
      exp.data[0] = !exp.data[0];
      inject_error = 1'b0;
      `uvm_info("ERR_INJECT", $sformatf("expected data corrupted at %h", exp.addr), UVM_NONE)
    end
  endfunction

  function bit in_range(bit [31:0] addr, bit [31:0] base);
    return addr[1:0] == 2'b00 && addr >= base && addr - base < BYTES;
  endfunction
endclass
