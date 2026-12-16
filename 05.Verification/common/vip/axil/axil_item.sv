// One AXI4-Lite access. `data` holds WDATA on writes and RDATA on reads.
class axil_item extends uvm_sequence_item;
  `uvm_object_utils(axil_item)

  typedef enum bit {WRITE, READ} kind_e;

  rand kind_e       kind;
  rand bit   [31:0] addr;
  rand bit   [31:0] data;
  rand bit   [ 3:0] strb;
  rand int unsigned aw_delay;
  rand int unsigned w_delay;
  rand int unsigned resp_delay;
  bit        [ 1:0] resp;
  // Filled by the monitor: handshake times and the clock edge that produced the response.
  time              aw_time;
  time              w_time;
  time              commit_time;

  constraint c_delays {
    aw_delay inside {[0 : 3]};
    w_delay inside {[0 : 3]};
    resp_delay dist {
      0 := 4,
      1 := 2,
      [2 : 4] := 2,
      [5 : 8] := 1
    };
  }

  function new(string name = "axil_item");
    super.new(name);
  endfunction

  function void do_copy(uvm_object rhs);
    axil_item t;
    super.do_copy(rhs);
    $cast(t, rhs);
    kind = t.kind;
    addr = t.addr;
    data = t.data;
    strb = t.strb;
    aw_delay = t.aw_delay;
    w_delay = t.w_delay;
    resp_delay = t.resp_delay;
    resp = t.resp;
    aw_time = t.aw_time;
    w_time = t.w_time;
    commit_time = t.commit_time;
  endfunction

  function string convert2string();
    return $sformatf("%s addr=%h data=%h strb=%b resp=%0d", kind.name(), addr, data, strb, resp);
  endfunction
endclass
