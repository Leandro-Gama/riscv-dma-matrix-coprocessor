// Publishes each access when its response first becomes valid (one pending write and read).
// commit_time is the edge that produced the response: write commit or AR handshake.
class axil_monitor extends uvm_monitor;
  `uvm_component_utils(axil_monitor)

  axil_vif_t                   vif;
  uvm_analysis_port #(axil_item) ap;
  axil_item                    wr, rd, b_last, r_last;
  time                         prev_edge;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
  endfunction

  task run_phase(uvm_phase phase);
    wr = axil_item::type_id::create("wr");
    rd = axil_item::type_id::create("rd");
    forever begin
      @(posedge vif.clk);
      if (vif.rst_n === 1'b1) begin
        sample_write();
        sample_read();
      end else begin
        b_last = null;
        r_last = null;
      end
      prev_edge = $time;
    end
  endtask

  function void sample_write();
    if (vif.awvalid && vif.awready) begin
      wr.addr = vif.awaddr;
      wr.aw_time = $time;
    end
    if (vif.wvalid && vif.wready) begin
      wr.data = vif.wdata;
      wr.strb = vif.wstrb;
      wr.w_time = $time;
    end
    if (vif.bvalid && b_last == null) begin
      wr.kind = axil_item::WRITE;
      wr.resp = vif.bresp;
      wr.commit_time = prev_edge;
      ap.write(wr);
      b_last = wr;
      wr = axil_item::type_id::create("wr");
    end else if (vif.bvalid && vif.bresp !== b_last.resp) begin
      `uvm_error("AXIL_PROTO", "BRESP changed while BVALID waited for BREADY")
    end
    if (vif.bvalid && vif.bready) b_last = null;
  endfunction

  function void sample_read();
    if (vif.arvalid && vif.arready) begin
      rd.addr = vif.araddr;
      rd.commit_time = $time;
    end
    if (vif.rvalid && r_last == null) begin
      rd.kind = axil_item::READ;
      rd.data = vif.rdata;
      rd.resp = vif.rresp;
      ap.write(rd);
      r_last = rd;
      rd = axil_item::type_id::create("rd");
    end else if (vif.rvalid && (vif.rdata !== r_last.data || vif.rresp !== r_last.resp)) begin
      `uvm_error("AXIL_PROTO", "RDATA/RRESP changed while RVALID waited for RREADY")
    end
    if (vif.rvalid && vif.rready) r_last = null;
  endfunction
endclass
