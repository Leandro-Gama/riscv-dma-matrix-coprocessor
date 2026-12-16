// Host-side operations (the role of DMA + CSR). Sequences only stimulate: every response
// and status is checked by the scoreboard against the refmodel.
class accel_base_vseq extends uvm_sequence;
  `uvm_object_utils(accel_base_vseq)
  `uvm_declare_p_sequencer(accel_vsequencer)

  bit random_timing;
  bit mode;

  function new(string name = "accel_base_vseq");
    super.new(name);
  endfunction

  task write_word(bit [31:0] addr, bit [31:0] data, bit [3:0] strb = 4'hf);
    axil_write_seq s = axil_write_seq::type_id::create("write");
    s.addr = addr;
    s.data = data;
    s.strb = strb;
    s.random_timing = random_timing;
    s.start(p_sequencer.axil_sqr, this);
  endtask

  task read_word(bit [31:0] addr);
    axil_read_seq s = axil_read_seq::type_id::create("read");
    s.addr = addr;
    s.random_timing = random_timing;
    s.start(p_sequencer.axil_sqr, this);
  endtask

  task cmd(bit new_mode, bit do_load, bit do_start, bit do_clr_error = 1'b0);
    ctrl_cmd_seq s = ctrl_cmd_seq::type_id::create("cmd");
    mode = new_mode;
    s.mode = new_mode;
    s.do_load = do_load;
    s.do_start = do_start;
    s.do_clr_error = do_clr_error;
    s.start(p_sequencer.ctrl_sqr, this);
  endtask

  task wait_done();
    ctrl_wait_done_seq s = ctrl_wait_done_seq::type_id::create("wait_done");
    s.timeout_cycles = 8 * N + 20;
    s.start(p_sequencer.ctrl_sqr, this);
  endtask

  // With random timing, some words are written in byte groups after a zero-strobe write.
  task stage(matrix_t m);
    bit [31:0] addr, value, strb;
    for (int w = 0; w < WORDS; w++) begin
      addr = IN_BASE + 4 * w;
      value = pack_word(m, w);
      strb = $urandom;
      if (random_timing && $urandom_range(3) == 0) begin
        write_word(addr, ~value, 4'h0);
        write_word(addr, value, strb[3:0]);
        write_word(addr, value, ~strb[3:0]);
      end else begin
        write_word(addr, value);
      end
    end
  endtask

  task load_weights(matrix_t w);
    stage(w);
    cmd(1'b0, 1'b1, 1'b0);
    wait_done();
  endtask

  task run(matrix_t a);
    stage(a);
    cmd(1'b1, 1'b0, 1'b1);
    wait_done();
  endtask

  task read_result();
    for (int w = 0; w < WORDS; w++) read_word(OUT_BASE + 4 * w);
  endtask

  task op(matrix_t a, matrix_t w, bit reload);
    if (reload) load_weights(w);
    run(a);
    read_result();
  endtask

  function elem_t rand_elem();
    randcase
      1: return MIN_VAL;
      1: return -1;
      1: return 0;
      1: return 1;
      1: return MAX_VAL;
      5: return elem_t'($urandom);
    endcase
  endfunction

  function matrix_t rand_matrix();
    matrix_t m;
    foreach (m[k]) m[k] = rand_elem();
    return m;
  endfunction

  function matrix_t fill(elem_t value);
    matrix_t m;
    foreach (m[k]) m[k] = value;
    return m;
  endfunction

  // Matrices of 03.Reference/tools/generate_rtl_vectors.py.
  function matrix_t known_a();
    matrix_t m;
    foreach (m[k]) m[k] = k + 1;
    return m;
  endfunction

  function matrix_t known_b();
    matrix_t m;
    foreach (m[k]) m[k] = (k / N + k % N) % 7 - 3;
    return m;
  endfunction

  function matrix_t identity();
    matrix_t m;
    foreach (m[k]) m[k] = k / N == k % N;
    return m;
  endfunction

  function matrix_t limits();
    matrix_t m;
    foreach (m[k]) m[k] = (k / N + k % N) % 2 ? MIN_VAL : MAX_VAL;
    return m;
  endfunction
endclass

class accel_smoke_vseq extends accel_base_vseq;
  `uvm_object_utils(accel_smoke_vseq)

  function new(string name = "accel_smoke_vseq");
    super.new(name);
  endfunction

  task body();
    op(known_a(), known_b(), 1'b1);
  endtask
endclass

class accel_directed_vseq extends accel_base_vseq;
  `uvm_object_utils(accel_directed_vseq)

  function new(string name = "accel_directed_vseq");
    super.new(name);
  endfunction

  task body();
    matrix_t w = rand_matrix();
    op(known_a(), known_b(), 1'b1);
    op(rand_matrix(), identity(), 1'b1);
    op(rand_matrix(), fill(0), 1'b1);
    op(limits(), limits(), 1'b1);
    op(fill(MAX_VAL), fill(MAX_VAL), 1'b1);
    op(fill(MIN_VAL), fill(MIN_VAL), 1'b1);
    op(rand_matrix(), w, 1'b1);
    op(rand_matrix(), w, 1'b0);
    op(fill(0), w, 1'b0);
    op(rand_matrix(), w, 1'b0);
  endtask
endclass

// +NUM_OPS=<n> sets the number of operations (default 50).
class accel_rand_vseq extends accel_base_vseq;
  `uvm_object_utils(accel_rand_vseq)

  function new(string name = "accel_rand_vseq");
    super.new(name);
  endfunction

  task body();
    int num_ops = 50;
    void'($value$plusargs("NUM_OPS=%d", num_ops));
    random_timing = 1'b1;
    for (int i = 0; i < num_ops; i++)
      op(rand_matrix(), rand_matrix(), i == 0 || $urandom_range(2) == 0);
  endtask
endclass

class accel_err_vseq extends accel_base_vseq;
  `uvm_object_utils(accel_err_vseq)

  function new(string name = "accel_err_vseq");
    super.new(name);
  endfunction

  task body();
    random_timing = 1'b1;
    write_word(OUT_BASE, '1);
    write_word(IN_BASE + 1, '1);
    write_word(IN_BASE + BYTES, '1);
    write_word(32'h0, '1);
    read_word(IN_BASE);
    read_word(OUT_BASE + 2);
    read_word(OUT_BASE + BYTES);
    cmd(1'b0, 1'b0, 1'b1);
    cmd(1'b0, 1'b0, 1'b0, 1'b1);
    cmd(1'b1, 1'b1, 1'b0);
    cmd(1'b1, 1'b0, 1'b0, 1'b1);
    cmd(1'b0, 1'b1, 1'b1);
    cmd(1'b0, 1'b0, 1'b0, 1'b1);
    repeat (40) busy_collision();
  endtask

  // Valid LOAD or START with AXI traffic and a random command during the busy window.
  task busy_collision();
    bit execution = $urandom_range(1);
    stage(rand_matrix());
    fork
      begin
        cmd(execution, !execution, execution);
        repeat ($urandom_range(N)) cmd(mode, 1'b0, 1'b0);
        cmd($urandom_range(1), $urandom_range(1), $urandom_range(1), $urandom_range(1));
      end
      begin
        repeat ($urandom_range(2)) read_word(OUT_BASE + 4 * $urandom_range(WORDS - 1));
        write_word(IN_BASE + 4 * $urandom_range(WORDS - 1), $urandom, 4'($urandom));
      end
    join
    wait_done();
    read_result();
    cmd(mode, 1'b0, 1'b0, 1'b1);
  endtask
endclass
