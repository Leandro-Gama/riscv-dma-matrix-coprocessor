// One transaction at a time:
// req_i is taken only in IDLE and done_o pulses with the response.

module dma_axil_master (

    input  logic        clk_i,
    input  logic        rst_ni,

    input  logic        req_i,
    input  logic        we_i,

    input  logic [31:0] addr_i,
    input  logic [31:0] wdata_i,
    input  logic [3:0]  wstrb_i,

    output logic        done_o,
    output logic        err_o,
    output logic [31:0] rdata_o,

    // AXI WRITE ADDRESS
    output logic [31:0] m_axi_awaddr,
    output logic [2:0]  m_axi_awprot,
    output logic        m_axi_awvalid,
    input  logic        m_axi_awready,

    // AXI WRITE DATA
    output logic [31:0] m_axi_wdata,
    output logic [3:0]  m_axi_wstrb,
    output logic        m_axi_wvalid,
    input  logic        m_axi_wready,

    // AXI WRITE RESPONSE
    input  logic [1:0]  m_axi_bresp,
    input  logic        m_axi_bvalid,
    output logic        m_axi_bready,

    // AXI READ ADDRESS
    output logic [31:0] m_axi_araddr,
    output logic [2:0]  m_axi_arprot,
    output logic        m_axi_arvalid,
    input  logic        m_axi_arready,

    // AXI READ DATA
    input  logic [31:0] m_axi_rdata,
    input  logic [1:0]  m_axi_rresp,
    input  logic        m_axi_rvalid,
    output logic        m_axi_rready

);

    // =====================================================
    // FSM STATES
    // =====================================================

    localparam logic [2:0] ST_IDLE      = 3'd0;
    localparam logic [2:0] ST_WRITE     = 3'd1;
    localparam logic [2:0] ST_WRITE_RESP = 3'd2;
    localparam logic [2:0] ST_READ_ADDR = 3'd3;
    localparam logic [2:0] ST_READ_DATA = 3'd4;

    logic [2:0] state_q;
    logic [2:0] state_d;

    logic [31:0] addr_q;
    logic [31:0] wdata_q;

    logic [3:0] wstrb_q;

    logic aw_done_q;
    logic w_done_q;

    logic aw_fire;
    logic w_fire;

    assign aw_fire = m_axi_awvalid && m_axi_awready;
    assign w_fire  = m_axi_wvalid  && m_axi_wready;

    // =====================================================
    // STATE REGISTER
    // =====================================================

    always_ff @(posedge clk_i or negedge rst_ni) begin

        if (!rst_ni)
            state_q <= ST_IDLE;

        else
            state_q <= state_d;

    end

    // =====================================================
    // NEXT STATE LOGIC
    // =====================================================

    always_comb begin

        state_d = state_q;

        case (state_q)

            ST_IDLE: begin

                if (req_i) begin

                    if (we_i)
                        state_d = ST_WRITE;
                    else
                        state_d = ST_READ_ADDR;

                end

            end

            ST_WRITE: begin

                if (
                    (aw_done_q || aw_fire) &&
                    (w_done_q  || w_fire)
                )
                    state_d = ST_WRITE_RESP;

            end

            ST_WRITE_RESP: begin

                if (m_axi_bvalid)
                    state_d = ST_IDLE;

            end

            ST_READ_ADDR: begin

                if (m_axi_arready)
                    state_d = ST_READ_DATA;

            end

            ST_READ_DATA: begin

                if (m_axi_rvalid)
                    state_d = ST_IDLE;

            end

            default: begin

                state_d = ST_IDLE;

            end

        endcase

    end

    // =====================================================
    // OUTPUT LOGIC
    // =====================================================

    always_comb begin

        m_axi_awvalid = (state_q == ST_WRITE) &&
                        !aw_done_q;

        m_axi_wvalid = (state_q == ST_WRITE) &&
                       !w_done_q;

        m_axi_bready = (state_q == ST_WRITE_RESP);

        m_axi_arvalid = (state_q == ST_READ_ADDR);

        m_axi_rready = (state_q == ST_READ_DATA);

        done_o =
            ((state_q == ST_WRITE_RESP) && m_axi_bvalid) ||
            ((state_q == ST_READ_DATA) && m_axi_rvalid);

        err_o =
            ((state_q == ST_WRITE_RESP) &&
             (m_axi_bresp != 2'b00)) ||

            ((state_q == ST_READ_DATA) &&
             (m_axi_rresp != 2'b00));

    end

    // =====================================================
    // REQUEST REGISTERS
    // =====================================================

    always_ff @(posedge clk_i or negedge rst_ni) begin

        if (!rst_ni) begin

            addr_q    <= '0;
            wdata_q   <= '0;
            wstrb_q   <= '0;

            aw_done_q <= 1'b0;
            w_done_q  <= 1'b0;

        end
        else begin

            if ((state_q == ST_IDLE) && req_i) begin

                addr_q  <= addr_i;
                wdata_q <= wdata_i;
                wstrb_q <= wstrb_i;

                aw_done_q <= 1'b0;
                w_done_q  <= 1'b0;

            end

            if (aw_fire)
                aw_done_q <= 1'b1;

            if (w_fire)
                w_done_q <= 1'b1;

        end

    end

    // =====================================================
    // AXI OUTPUT ASSIGNMENTS
    // =====================================================

    assign m_axi_awaddr = addr_q;
    assign m_axi_araddr = addr_q;

    assign m_axi_wdata = wdata_q;
    assign m_axi_wstrb = wstrb_q;

    assign m_axi_awprot = 3'b000;
    assign m_axi_arprot = 3'b000;

    assign rdata_o = m_axi_rdata;

endmodule