/* The states are read by name from the DMA controller, so a new encoding there needs no change
   here. While the DMA gathers or writes elements, src_b_i says which matrix they belong to. */
bind soc_subsys phase_probe #(
    .ARRAY_SIZE(ARRAY_SIZE),
    .DATA_WIDTH(DATA_WIDTH)
) u_phase_probe (
    .clk_i,
    .rst_ni,
    .config_i(s_axi_awvalid && soc_pkg::soc_in_region(s_axi_awaddr, soc_pkg::DMAREG_BASE,
                                                      soc_pkg::DMAREG_BYTES)),
    .busy_i(u_dma.u_ctrl.busy_o),
    .fetch_b_i((u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_SETUP_B) ||
               (u_dma.u_ctrl.src_b_i && ((u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_GATHER) ||
                                         (u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_IN_WRITE)))),
    .fetch_a_i((u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_SETUP_A) ||
               (!u_dma.u_ctrl.src_b_i && ((u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_GATHER) ||
                                          (u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_IN_WRITE)))),
    .command_i((u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_LOAD) ||
               (u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_START) ||
               (u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_POLL)),
    .read_mesh_i(u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_OUT_READ),
    .read_c_i(u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_C_READ),
    .write_c_i(u_dma.u_ctrl.state_q == u_dma.u_ctrl.ST_C_WRITE),
    .mesh_busy_i(acc_status[1:0] != 2'b00),
    .mesh_compute_i(acc_status[1:0] == 2'b10)
);
