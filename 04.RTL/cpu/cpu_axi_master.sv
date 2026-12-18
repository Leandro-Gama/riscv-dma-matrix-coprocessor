
module cpu_axi_master
    import soc_pkg::*;
#(
    parameter int BUS_TIMEOUT = 10_000
)(
    input logic clk_i,
    input logic rst_ni,

    // Requisição simples da CPU
    input logic req_i,
    input logic we_i,

    input logic [31:0] addr_i,
    input logic [31:0] wdata_i,
    input logic [3:0] strb_i,

    output logic ack_o,
    output logic [31:0] rdata_o,
    output logic [1:0] resp_o,
    output logic timeout_o,

    // AXI write address
    output logic [31:0] m_axi_awaddr,
    output logic m_axi_awvalid,
    input logic m_axi_awready,

    // AXI write data
    output logic [31:0] m_axi_wdata,
    output logic [3:0] m_axi_wstrb,
    output logic m_axi_wvalid,
    input logic m_axi_wready,

    // AXI write response
    input logic [1:0] m_axi_bresp,
    input logic m_axi_bvalid,
    output logic m_axi_bready,

    // AXI read address
    output logic [31:0] m_axi_araddr,
    output logic m_axi_arvalid,
    input logic m_axi_arready,

    // AXI read data
    input logic [31:0] m_axi_rdata,
    input logic [1:0] m_axi_rresp,
    input logic m_axi_rvalid,
    output logic m_axi_rready
);

    typedef enum logic [2:0] {
        IDLE,
        WRITE_ADDR_DATA,
        WRITE_RESP,
        READ_ADDR,
        READ_DATA
    } state_t;

    state_t state_q;

    logic [31:0] addr_q;
    logic [31:0] wdata_q;
    logic [3:0] wstrb_q;

    logic aw_done_q;
    logic w_done_q;

    logic [31:0] wait_count_q;

    logic write_complete;
    logic read_addr_complete;

    logic timeout_write;
    logic timeout_read_addr;
    logic timeout_read_data;
    logic timeout_write_resp;

    localparam int TIMEOUT_LIMIT =
        (BUS_TIMEOUT > 0) ? BUS_TIMEOUT - 1 : 0;

    assign write_complete =
        (aw_done_q || (m_axi_awvalid && m_axi_awready)) &&
        (w_done_q || (m_axi_wvalid && m_axi_wready));

    assign read_addr_complete =
        m_axi_arvalid && m_axi_arready;

    assign timeout_write =
        (state_q == WRITE_ADDR_DATA) &&
        !write_complete &&
        (wait_count_q >= TIMEOUT_LIMIT);

    assign timeout_write_resp =
        (state_q == WRITE_RESP) &&
        !m_axi_bvalid &&
        (wait_count_q >= TIMEOUT_LIMIT);

    assign timeout_read_addr =
        (state_q == READ_ADDR) &&
        !read_addr_complete &&
        (wait_count_q >= TIMEOUT_LIMIT);

    assign timeout_read_data =
        (state_q == READ_DATA) &&
        !m_axi_rvalid &&
        (wait_count_q >= TIMEOUT_LIMIT);

    // =====================================================
    // AXI OUTPUTS
    // =====================================================

    always_comb begin

        m_axi_awaddr = addr_q;
        m_axi_awvalid = 1'b0;

        m_axi_wdata = wdata_q;
        m_axi_wstrb = wstrb_q;
        m_axi_wvalid = 1'b0;

        m_axi_bready = 1'b0;

        m_axi_araddr = addr_q;
        m_axi_arvalid = 1'b0;

        m_axi_rready = 1'b0;

        ack_o = 1'b0;
        timeout_o = 1'b0;

        resp_o = RESP_OKAY;
        rdata_o = m_axi_rdata;

        case (state_q)

            WRITE_ADDR_DATA: begin

                m_axi_awvalid = !aw_done_q;
                m_axi_wvalid = !w_done_q;

                if (timeout_write) begin
                    ack_o = 1'b1;
                    timeout_o = 1'b1;
                    resp_o = RESP_SLVERR;
                end

            end

            WRITE_RESP: begin

                m_axi_bready = 1'b1;

                resp_o = m_axi_bresp;

                if (m_axi_bvalid)
                    ack_o = 1'b1;

                else if (timeout_write_resp) begin
                    ack_o = 1'b1;
                    timeout_o = 1'b1;
                    resp_o = RESP_SLVERR;
                end

            end

            READ_ADDR: begin

                m_axi_arvalid = 1'b1;

                if (timeout_read_addr) begin
                    ack_o = 1'b1;
                    timeout_o = 1'b1;
                    resp_o = RESP_SLVERR;
                end

            end

            READ_DATA: begin

                m_axi_rready = 1'b1;

                resp_o = m_axi_rresp;

                if (m_axi_rvalid)
                    ack_o = 1'b1;

                else if (timeout_read_data) begin
                    ack_o = 1'b1;
                    timeout_o = 1'b1;
                    resp_o = RESP_SLVERR;
                end

            end

            default: begin
                // Idle
            end

        endcase

    end

    // =====================================================
    // SEQUENTIAL FSM
    // =====================================================

    always_ff @(posedge clk_i or negedge rst_ni) begin

        if (!rst_ni) begin

            state_q <= IDLE;

            addr_q <= 32'd0;
            wdata_q <= 32'd0;
            wstrb_q <= 4'd0;

            aw_done_q <= 1'b0;
            w_done_q <= 1'b0;

            wait_count_q <= 32'd0;

        end

        else begin

            case (state_q)

                IDLE: begin

                    wait_count_q <= 32'd0;

                    if (req_i) begin

                        addr_q <= addr_i;
                        wdata_q <= wdata_i;
                        wstrb_q <= strb_i;

                        aw_done_q <= 1'b0;
                        w_done_q <= 1'b0;

                        if (we_i)
                            state_q <= WRITE_ADDR_DATA;
                        else
                            state_q <= READ_ADDR;

                    end

                end

                WRITE_ADDR_DATA: begin

                    if (m_axi_awvalid && m_axi_awready)
                        aw_done_q <= 1'b1;

                    if (m_axi_wvalid && m_axi_wready)
                        w_done_q <= 1'b1;

                    if (write_complete) begin

                        state_q <= WRITE_RESP;
                        wait_count_q <= 32'd0;

                    end

                    else if (timeout_write) begin

                        state_q <= IDLE;
                        wait_count_q <= 32'd0;

                    end

                    else begin

                        wait_count_q <= wait_count_q + 1'b1;

                    end

                end

                WRITE_RESP: begin

                    if (m_axi_bvalid) begin

                        state_q <= IDLE;
                        wait_count_q <= 32'd0;

                    end

                    else if (timeout_write_resp) begin

                        state_q <= IDLE;
                        wait_count_q <= 32'd0;

                    end

                    else begin

                        wait_count_q <= wait_count_q + 1'b1;

                    end

                end

                READ_ADDR: begin

                    if (read_addr_complete) begin

                        state_q <= READ_DATA;
                        wait_count_q <= 32'd0;

                    end

                    else if (timeout_read_addr) begin

                        state_q <= IDLE;
                        wait_count_q <= 32'd0;

                    end

                    else begin

                        wait_count_q <= wait_count_q + 1'b1;

                    end

                end

                READ_DATA: begin

                    if (m_axi_rvalid) begin

                        state_q <= IDLE;
                        wait_count_q <= 32'd0;

                    end

                    else if (timeout_read_data) begin

                        state_q <= IDLE;
                        wait_count_q <= 32'd0;

                    end

                    else begin

                        wait_count_q <= wait_count_q + 1'b1;

                    end

                end

                default: begin

                    state_q <= IDLE;
                    wait_count_q <= 32'd0;

                end

            endcase

        end

    end

endmodule
