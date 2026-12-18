class ctrl_cmd_seq extends uvm_sequence #(ctrl_item);
  `uvm_object_utils(ctrl_cmd_seq)

  bit mode, do_load, do_start, do_clr_error;

  function new(string name = "ctrl_cmd_seq");
    super.new(name);
  endfunction

  task body();
    req = ctrl_item::type_id::create("req");
    start_item(req);
    req.kind = ctrl_item::CMD;
    req.mode = mode;
    req.load = do_load;
    req.start = do_start;
    req.clr_error = do_clr_error;
    finish_item(req);
  endtask
endclass

class ctrl_wait_done_seq extends uvm_sequence #(ctrl_item);
  `uvm_object_utils(ctrl_wait_done_seq)

  int unsigned timeout_cycles = 100;
  bit   [31:0] status;

  function new(string name = "ctrl_wait_done_seq");
    super.new(name);
  endfunction

  task body();
    req = ctrl_item::type_id::create("req");
    start_item(req);
    req.kind = ctrl_item::WAIT_DONE;
    req.timeout_cycles = timeout_cycles;
    finish_item(req);
    status = req.status;
  endtask
endclass
