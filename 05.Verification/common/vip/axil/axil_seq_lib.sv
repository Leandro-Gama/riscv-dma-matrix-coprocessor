// Single access. Set the fields before start(); data and resp hold the result afterwards.
class axil_base_seq extends uvm_sequence #(axil_item);
  `uvm_object_utils(axil_base_seq)

  axil_item::kind_e kind;
  bit        [31:0] addr;
  bit        [31:0] data;
  bit        [ 3:0] strb = 4'hf;
  bit        [ 1:0] resp;
  bit               random_timing = 1'b1;

  function new(string name = "axil_base_seq");
    super.new(name);
  endfunction

  task body();
    req = axil_item::type_id::create("req");
    start_item(req);
    if (!req.randomize() with {
          kind == local::kind;
          addr == local::addr;
          data == local::data;
          strb == local::strb;
          !local::random_timing -> (aw_delay == 0 && w_delay == 0 && resp_delay == 0);
        })
      `uvm_fatal("RAND", "axil_item randomization failed")
    finish_item(req);
    data = req.data;
    resp = req.resp;
  endtask
endclass

class axil_write_seq extends axil_base_seq;
  `uvm_object_utils(axil_write_seq)

  function new(string name = "axil_write_seq");
    super.new(name);
    kind = axil_item::WRITE;
  endfunction
endclass

class axil_read_seq extends axil_base_seq;
  `uvm_object_utils(axil_read_seq)

  function new(string name = "axil_read_seq");
    super.new(name);
    kind = axil_item::READ;
  endfunction
endclass
