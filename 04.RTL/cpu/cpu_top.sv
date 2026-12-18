
module cpu_top
    import soc_pkg::*;
#(
    parameter logic [31:0] RESET_PC = IMEM_BASE,
    parameter int BUS_TIMEOUT = 10_000
)(
    input logic clk_i,
    input logic rst_ni,

    // Instruction memory
    output logic [31:0] imem_addr_o,
    input logic [31:0] imem_rdata_i,

    // AXI write address
    output logic [AXIL_ADDR_WIDTH-1:0] m_axi_awaddr,
    output logic m_axi_awvalid,
    input logic m_axi_awready,

    // AXI write data
    output logic [AXIL_DATA_WIDTH-1:0] m_axi_wdata,
    output logic [AXIL_STRB_WIDTH-1:0] m_axi_wstrb,
    output logic m_axi_wvalid,
    input logic m_axi_wready,

    // AXI write response
    input logic [1:0] m_axi_bresp,
    input logic m_axi_bvalid,
    output logic m_axi_bready,

    // AXI read address
    output logic [AXIL_ADDR_WIDTH-1:0] m_axi_araddr,
    output logic m_axi_arvalid,
    input logic m_axi_arready,

    // AXI read data
    input logic [AXIL_DATA_WIDTH-1:0] m_axi_rdata,
    input logic [1:0] m_axi_rresp,
    input logic m_axi_rvalid,
    output logic m_axi_rready,

    input logic irq_i
);

    // =====================================================
    // INTERNAL CPU DATA BUS
    // =====================================================

    logic bus_req;
    logic bus_we;

    logic [31:0] bus_addr;
    logic [31:0] bus_wdata;

    logic [3:0] bus_strb;

    logic bus_ack;
    logic [31:0] bus_rdata;
    logic [1:0] bus_resp;
    logic bus_timeout;

    logic unused_irq;

    assign unused_irq = irq_i;

    // =====================================================
    // RV32I CORE
    // =====================================================

    cpu_core #(
        .RESET_PC(RESET_PC)
    ) u_core (

        .clk_i(clk_i),
        .rst_ni(rst_ni),

        .imem_addr_o(imem_addr_o),
        .imem_rdata_i(imem_rdata_i),

        .bus_req_o(bus_req),
        .bus_we_o(bus_we),

        .bus_addr_o(bus_addr),
        .bus_wdata_o(bus_wdata),
        .bus_strb_o(bus_strb),

        .bus_ack_i(bus_ack),
        .bus_rdata_i(bus_rdata),
        .bus_resp_i(bus_resp),
        .bus_timeout_i(bus_timeout)

    );

    // =====================================================
    // AXI4-LITE MASTER
    // =====================================================

    cpu_axi_master #(
        .BUS_TIMEOUT(BUS_TIMEOUT)
    ) u_axi_master (

        .clk_i(clk_i),
        .rst_ni(rst_ni),

        .req_i(bus_req),
        .we_i(bus_we),

        .addr_i(bus_addr),
        .wdata_i(bus_wdata),
        .strb_i(bus_strb),

        .ack_o(bus_ack),
        .rdata_o(bus_rdata),
        .resp_o(bus_resp),
        .timeout_o(bus_timeout),

        .m_axi_awaddr(m_axi_awaddr),
        .m_axi_awvalid(m_axi_awvalid),
        .m_axi_awready(m_axi_awready),

        .m_axi_wdata(m_axi_wdata),
        .m_axi_wstrb(m_axi_wstrb),
        .m_axi_wvalid(m_axi_wvalid),
        .m_axi_wready(m_axi_wready),

        .m_axi_bresp(m_axi_bresp),
        .m_axi_bvalid(m_axi_bvalid),
        .m_axi_bready(m_axi_bready),

        .m_axi_araddr(m_axi_araddr),
        .m_axi_arvalid(m_axi_arvalid),
        .m_axi_arready(m_axi_arready),

        .m_axi_rdata(m_axi_rdata),
        .m_axi_rresp(m_axi_rresp),
        .m_axi_rvalid(m_axi_rvalid),
        .m_axi_rready(m_axi_rready)

    );

endmodule
