/* Splits the cycles of each operation by what the DMA is doing, so the report can say where the
   time goes. Passive: it only counts. Every busy cycle of the DMA falls in exactly one phase;
   mesh_busy is a separate count, the cycles in which the systolic array itself is working.
   It also prints when each phase first began, in ns, which is where demo_view.tcl puts its markers. */
module phase_probe #(
    parameter int ARRAY_SIZE = 4,
    parameter int DATA_WIDTH = 8
) (
    input logic clk_i,
    input logic rst_ni,
    input logic config_i,
    input logic busy_i,
    input logic fetch_b_i,
    input logic fetch_a_i,
    input logic command_i,
    input logic read_mesh_i,
    input logic read_c_i,
    input logic write_c_i,
    input logic mesh_busy_i,
    input logic mesh_compute_i
);

  typedef struct {
    int unsigned fetch_b;
    int unsigned fetch_a;
    int unsigned command;
    int unsigned read_mesh;
    int unsigned read_c;
    int unsigned write_c;
    int unsigned other;
    int unsigned mesh_busy;
    int unsigned total;
  } counts_t;

  counts_t cnt;
  logic busy_q;
  int unsigned t_config, t_fetch, t_mesh, t_store;

  function automatic void mark(ref int unsigned first);
    if (first == 0) first = $rtoi($realtime);
  endfunction

  always @(posedge clk_i or negedge rst_ni) begin
    if (!rst_ni) begin
      cnt = '{default: 0};
      busy_q <= 1'b0;
      {t_config, t_fetch, t_mesh, t_store} = '0;
    end else begin
      busy_q <= busy_i;
      if (config_i) mark(t_config);
      if (busy_i) begin
        mark(t_fetch);
        if (mesh_compute_i) mark(t_mesh);
        if (write_c_i) mark(t_store);
        cnt.total++;
        if (mesh_busy_i) cnt.mesh_busy++;
        if (fetch_b_i) cnt.fetch_b++;
        else if (fetch_a_i) cnt.fetch_a++;
        else if (command_i) cnt.command++;
        else if (read_mesh_i) cnt.read_mesh++;
        else if (read_c_i) cnt.read_c++;
        else if (write_c_i) cnt.write_c++;
        else cnt.other++;
      end else if (busy_q) begin
        $write("[MM_PHASES] ARRAY_SIZE=%0d DATA_WIDTH=%0d fetch_b=%0d fetch_a=%0d command=%0d",
               ARRAY_SIZE, DATA_WIDTH, cnt.fetch_b, cnt.fetch_a, cnt.command);
        $display(" read_mesh=%0d read_c=%0d write_c=%0d other=%0d total=%0d mesh_busy=%0d",
                 cnt.read_mesh, cnt.read_c, cnt.write_c, cnt.other, cnt.total, cnt.mesh_busy);
        $display("[MM_PHASE_TIMES] T_CONFIG=%0d T_FETCH=%0d T_MESH=%0d T_STORE=%0d T_DONE=%0d",
                 t_config, t_fetch, t_mesh, t_store, $rtoi($realtime));
        cnt = '{default: 0};
        {t_config, t_fetch, t_mesh, t_store} = '0;
      end
    end
  end

endmodule
