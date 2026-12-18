// CMD pulses load/start/clr_error for one cycle; WAIT_DONE waits for DONE in IDLE.
// The monitor publishes one SAMPLE per clock edge with the values seen before the edge.
class ctrl_item extends uvm_sequence_item;
  `uvm_object_utils(ctrl_item)

  typedef enum {CMD, WAIT_DONE, SAMPLE} kind_e;

  kind_e       kind;
  rand bit     mode;
  rand bit     load;
  rand bit     start;
  rand bit     clr_error;
  int unsigned timeout_cycles;
  bit   [31:0] status;
  time         sample_time;

  function new(string name = "ctrl_item");
    super.new(name);
  endfunction

  function void do_copy(uvm_object rhs);
    ctrl_item t;
    super.do_copy(rhs);
    $cast(t, rhs);
    kind = t.kind;
    mode = t.mode;
    load = t.load;
    start = t.start;
    clr_error = t.clr_error;
    timeout_cycles = t.timeout_cycles;
    status = t.status;
    sample_time = t.sample_time;
  endfunction

  function string convert2string();
    return $sformatf("%s mode=%b load=%b start=%b clr=%b status=%h", kind.name(), mode, load,
                     start, clr_error, status);
  endfunction
endclass
