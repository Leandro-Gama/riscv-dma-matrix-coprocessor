// Reusable AXI4-Lite initiator agent for axil_if (32-bit address and data).
package axil_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  typedef virtual axil_if axil_vif_t;

  `include "axil_item.sv"
  typedef uvm_sequencer#(axil_item) axil_sequencer;
  `include "axil_cfg.sv"
  `include "axil_driver.sv"
  `include "axil_monitor.sv"
  `include "axil_agent.sv"
  `include "axil_seq_lib.sv"
endpackage
