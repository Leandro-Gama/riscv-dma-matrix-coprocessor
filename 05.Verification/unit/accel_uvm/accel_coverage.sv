// Functional coverage of AXI accesses, commands and operand values (plan: cg_axil,
// cg_accel_cmd, cg_accel_data).
class accel_coverage extends uvm_component;
  `uvm_component_utils(accel_coverage)

  typedef enum {REG_IN, REG_OUT, REG_OTHER} region_e;
  typedef enum {STRB_FULL, STRB_ZERO, STRB_ONE, STRB_PARTIAL} strb_e;
  typedef enum {AW_FIRST, W_FIRST, AW_W_SAME} order_e;
  // Operand value class: the covergroup does not depend on DW, so IMC can merge the
  // N x DW configurations into one cg_accel_data.
  typedef enum {V_MIN, V_NEG, V_MINUS_ONE, V_ZERO, V_ONE, V_POS, V_MAX} value_e;

  uvm_analysis_imp_axil #(accel_axil_exp, accel_coverage) axil_imp;
  uvm_analysis_imp_ctrl #(ctrl_item, accel_coverage)      ctrl_imp;
  uvm_analysis_imp_op #(accel_op, accel_coverage)         op_imp;

  covergroup cg_axil with function sample (
      axil_item::kind_e kind, bit [1:0] resp, region_e region, bit aligned, strb_e strb,
      order_e order, state_e state
  );
    cp_kind: coverpoint kind;
    cp_resp: coverpoint resp {bins okay = {RESP_OKAY}; bins slverr = {RESP_SLVERR};}
    cp_region: coverpoint region;
    cp_aligned: coverpoint aligned;
    cp_strb: coverpoint strb iff (kind == axil_item::WRITE);
    cp_order: coverpoint order iff (kind == axil_item::WRITE);
    cp_write_state: coverpoint state iff (kind == axil_item::WRITE && region == REG_IN);
    x_kind_region: cross cp_kind, cp_region;
    x_state_resp: cross cp_write_state, cp_resp {
      ignore_bins busy_ok = binsof (cp_write_state) intersect {LOADING, PROCESSING} &&
                            binsof (cp_resp.okay);
    }
  endgroup

  covergroup cg_accel_cmd with function sample (bit [1:0] cmd, bit mode, state_e state);
    cp_cmd: coverpoint cmd {
      bins cmd_load = {2'b10};
      bins cmd_start = {2'b01};
      bins cmd_both = {2'b11};
    }
    cp_sequence: coverpoint cmd {
      bins load_start = (2'b10 => 2'b01);
      bins start_start = (2'b01 => 2'b01);
      bins load_load = (2'b10 => 2'b10);
    }
    cp_mode: coverpoint mode;
    cp_state: coverpoint state;
    x_cmd: cross cp_cmd, cp_mode, cp_state;
  endgroup

  covergroup cg_clr_error with function sample (bit error_set, bit invalid);
    cp_error_set: coverpoint error_set;
    cp_invalid: coverpoint invalid;
    x_clr: cross cp_error_set, cp_invalid;
  endgroup

  covergroup cg_accel_data with function sample (bit is_weight, value_e value);
    cp_value: coverpoint value;
    cp_operand: coverpoint is_weight;
    x_operand_value: cross cp_operand, cp_value;
  endgroup

  covergroup cg_accel_op with function sample (bit wrapped);
    cp_wrapped: coverpoint wrapped;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg_axil = new();
    cg_accel_cmd = new();
    cg_clr_error = new();
    cg_accel_data = new();
    cg_accel_op = new();
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    axil_imp = new("axil_imp", this);
    ctrl_imp = new("ctrl_imp", this);
    op_imp = new("op_imp", this);
  endfunction

  function void write_axil(accel_axil_exp t);
    cg_axil.sample(t.kind, t.resp, region(t.addr), t.addr[1:0] == 2'b00, strb_class(t.strb),
                   order(t), t.state);
  endfunction

  function void write_ctrl(ctrl_item t);
    state_e state = state_e'(t.status[1:0]);
    bit accepted = state == IDLE && (t.load ^ t.start) && t.mode == t.start;
    if (t.load || t.start) cg_accel_cmd.sample({t.load, t.start}, t.mode, state);
    if (t.clr_error) cg_clr_error.sample(t.status[3], (t.load || t.start) && !accepted);
  endfunction

  function void write_op(accel_op t);
    for (int k = 0; k < N * N; k++) begin
      cg_accel_data.sample(1'b0, value_class(t.a[k]));
      cg_accel_data.sample(1'b1, value_class(t.w[k]));
    end
    cg_accel_op.sample(t.wrapped);
  endfunction

  function region_e region(bit [31:0] addr);
    if (addr >= IN_BASE && addr - IN_BASE < BYTES) return REG_IN;
    if (addr >= OUT_BASE && addr - OUT_BASE < BYTES) return REG_OUT;
    return REG_OTHER;
  endfunction

  function value_e value_class(elem_t value);
    longint v = value;
    if (v == MIN_VAL) return V_MIN;
    if (v == MAX_VAL) return V_MAX;
    if (v == -1) return V_MINUS_ONE;
    if (v == 0) return V_ZERO;
    if (v == 1) return V_ONE;
    return v < 0 ? V_NEG : V_POS;
  endfunction

  function strb_e strb_class(bit [3:0] strb);
    if (strb == 4'hf) return STRB_FULL;
    if (strb == 4'h0) return STRB_ZERO;
    return $countones(strb) == 1 ? STRB_ONE : STRB_PARTIAL;
  endfunction

  function order_e order(axil_item t);
    if (t.aw_time < t.w_time) return AW_FIRST;
    return t.aw_time > t.w_time ? W_FIRST : AW_W_SAME;
  endfunction
endclass
