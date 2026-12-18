module accel_top #(

    parameter int N = 2,
    parameter int DATA_WIDTH = 8,

    parameter logic [31:0] DATA_IN_BASE =
        32'h4000_1000,

    parameter logic [31:0] DATA_OUT_BASE =
        32'h4000_2000

) (

    input logic clk_i,
    input logic rst_ni,

    input logic mode_i,
    input logic load_i,
    input logic start_i,
    input logic clr_error_i,

    output wire [31:0] status_o,

    // =================================================
    // AXI WRITE ADDRESS
    // =================================================

    input  logic [31:0] s_axi_awaddr,
    input  logic [2:0]  s_axi_awprot,
    input  logic        s_axi_awvalid,
    output logic        s_axi_awready,

    // =================================================
    // AXI WRITE DATA
    // =================================================

    input  logic [31:0] s_axi_wdata,
    input  logic [3:0]  s_axi_wstrb,
    input  logic        s_axi_wvalid,
    output logic        s_axi_wready,

    // =================================================
    // AXI WRITE RESPONSE
    // =================================================

    output logic [1:0] s_axi_bresp,
    output logic       s_axi_bvalid,
    input  logic       s_axi_bready,

    // =================================================
    // AXI READ ADDRESS
    // =================================================

    input  logic [31:0] s_axi_araddr,
    input  logic [2:0]  s_axi_arprot,
    input  logic        s_axi_arvalid,
    output logic        s_axi_arready,

    // =================================================
    // AXI READ DATA
    // =================================================

    output logic [31:0] s_axi_rdata,
    output logic [1:0]  s_axi_rresp,
    output logic        s_axi_rvalid,
    input  logic        s_axi_rready

);

    // =====================================================
    // PARAMETERS
    // =====================================================

    localparam int BUFFER_BYTES =
        N * N * DATA_WIDTH / 8;

    localparam int BUFFER_WORDS =
        BUFFER_BYTES / 4;

    localparam int WORD_INDEX_WIDTH =
        (BUFFER_WORDS > 1) ?
        $clog2(BUFFER_WORDS) : 1;

    localparam logic [1:0] RESP_OKAY   = 2'b00;
    localparam logic [1:0] RESP_SLVERR = 2'b10;

    // =====================================================
    // INPUT AND OUTPUT BUFFERS
    // =====================================================
    // Flattened vectors are easier for Icarus Verilog to
    // elaborate with variable part-selects.

    logic [BUFFER_WORDS*32-1:0] input_q;

    wire [N*N-1:0][DATA_WIDTH-1:0] output_data;

    wire [BUFFER_WORDS*32-1:0] output_words;

    // =====================================================
    // INTERNAL CONTROL SIGNALS
    // =====================================================

    logic aw_pending_q;
    logic w_pending_q;

    logic [31:0] awaddr_q;
    logic [31:0] wdata_q;

    logic [3:0] wstrb_q;

    wire write_commit;
    wire write_allowed;
    wire read_allowed;

    wire [31:0] write_offset;
    wire [31:0] read_offset;

    wire [WORD_INDEX_WIDTH-1:0] write_index;
    wire [WORD_INDEX_WIDTH-1:0] read_index;

    // =====================================================
    // BUFFER ADDRESS CALCULATION
    // =====================================================

    assign output_words = output_data;

    assign write_offset =
        awaddr_q - DATA_IN_BASE;

    assign read_offset =
        s_axi_araddr - DATA_OUT_BASE;

    assign write_index =
        WORD_INDEX_WIDTH'(write_offset >> 2);

    assign read_index =
        WORD_INDEX_WIDTH'(read_offset >> 2);

    // =====================================================
    // TRANSACTION CONTROL
    // =====================================================

    assign write_commit =
        aw_pending_q &&
        w_pending_q &&
        !s_axi_bvalid;

    assign write_allowed =
        (awaddr_q[1:0] == 2'b00) &&
        (awaddr_q >= DATA_IN_BASE) &&
        (write_offset < BUFFER_BYTES) &&
        (status_o[1:0] == 2'b00);

    assign read_allowed =
        (s_axi_araddr[1:0] == 2'b00) &&
        (s_axi_araddr >= DATA_OUT_BASE) &&
        (read_offset < BUFFER_BYTES);

    // =====================================================
    // AXI READY
    // =====================================================

    assign s_axi_awready =
        rst_ni &&
        !aw_pending_q &&
        !s_axi_bvalid;

    assign s_axi_wready =
        rst_ni &&
        !w_pending_q &&
        !s_axi_bvalid;

    assign s_axi_arready =
        rst_ni &&
        !s_axi_rvalid;

    // =====================================================
    // SYSTOLIC ARRAY
    // =====================================================

    accel_systolic #(

        .N(N),
        .DATA_WIDTH(DATA_WIDTH)

    ) u_systolic (

        .clk_i(clk_i),
        .rst_ni(rst_ni),

        .mode_i(mode_i),
        .load_i(load_i),
        .start_i(start_i),
        .clr_error_i(clr_error_i),

        .data_i(input_q),
        .data_o(output_data),

        .status_o(status_o)

    );

    // =====================================================
    // AXI WRITE CHANNEL
    // =====================================================

    always_ff @(posedge clk_i or negedge rst_ni) begin

        if (!rst_ni) begin

            aw_pending_q <= 1'b0;
            w_pending_q  <= 1'b0;

            awaddr_q <= '0;
            wdata_q  <= '0;
            wstrb_q  <= '0;

            s_axi_bvalid <= 1'b0;
            s_axi_bresp  <= RESP_OKAY;

        end
        else begin

            // Capture write address
            if (s_axi_awvalid && s_axi_awready) begin

                aw_pending_q <= 1'b1;
                awaddr_q <= s_axi_awaddr;

            end

            // Capture write data
            if (s_axi_wvalid && s_axi_wready) begin

                w_pending_q <= 1'b1;

                wdata_q <= s_axi_wdata;
                wstrb_q <= s_axi_wstrb;

            end

            // Complete response
            if (s_axi_bvalid && s_axi_bready)
                s_axi_bvalid <= 1'b0;

            // Commit write
            if (write_commit) begin

                aw_pending_q <= 1'b0;
                w_pending_q  <= 1'b0;

                s_axi_bvalid <= 1'b1;

                if (write_allowed)
                    s_axi_bresp <= RESP_OKAY;
                else
                    s_axi_bresp <= RESP_SLVERR;

            end

        end

    end

    // =====================================================
    // INPUT BUFFER WRITE
    // =====================================================

    always_ff @(posedge clk_i or negedge rst_ni) begin

        if (!rst_ni) begin

            input_q <= '0;

        end
        else if (write_commit && write_allowed) begin

            for (int lane = 0; lane < 4; lane++) begin

                if (wstrb_q[lane]) begin

                    input_q[
                        (write_index * 32) +
                        (lane * 8) +: 8
                    ] <= wdata_q[lane*8 +: 8];

                end

            end

        end

    end

    // =====================================================
    // AXI READ CHANNEL
    // =====================================================

    always_ff @(posedge clk_i or negedge rst_ni) begin

        if (!rst_ni) begin

            s_axi_rvalid <= 1'b0;
            s_axi_rdata  <= '0;
            s_axi_rresp  <= RESP_OKAY;

        end
        else begin

            // Complete read response
            if (s_axi_rvalid && s_axi_rready)
                s_axi_rvalid <= 1'b0;

            // Accept read request
            if (s_axi_arvalid && s_axi_arready) begin

                s_axi_rvalid <= 1'b1;

                if (read_allowed) begin

                    s_axi_rdata <= output_words[
                        (read_index * 32) +: 32
                    ];

                    s_axi_rresp <= RESP_OKAY;

                end
                else begin

                    s_axi_rdata <= '0;
                    s_axi_rresp <= RESP_SLVERR;

                end

            end

        end

    end

endmodule