// Expected AXI response, with the predicted FSM state at the edge that produced it.
class accel_axil_exp extends axil_item;
  `uvm_object_utils(accel_axil_exp)

  state_e state;
  bit     check_data;

  function new(string name = "accel_axil_exp");
    super.new(name);
  endfunction
endclass

// One completed multiplication C = A x W, published by the refmodel.
class accel_op extends uvm_object;
  `uvm_object_utils(accel_op)

  matrix_t a, w, c;
  bit      wrapped;

  function new(string name = "accel_op");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("A=%p W=%p C=%p wrapped=%b", a, w, c, wrapped);
  endfunction
endclass
