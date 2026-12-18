module dma_ctrl (
    input  logic          clk_i,
    input  logic          rst_ni,

    input  logic          start_i,
    output logic          busy_o,
    output logic          finish_o,
    output logic          error_o,

    input  logic          dims_zero_i,
    input  logic          src_b_i,

    input  logic          elem_valid_i,
    input  logic          lane_last_i,
    input  logic          elem_last_i,

    input  logic          m_last_i,
    input  logic          k_last_i,
    input  logic          n_last_i,
    input  logic          k_first_i,

    input  logic          acc_done_i,
    input  logic          acc_error_i,

    output logic          op_init_o,
    output logic          setup_o,

    output dma_pkg::src_e src_o,

    output logic          elem_next_o,
    output logic          word_capture_o,
    output logic          word_clear_o,
    output logic          out_capture_o,
    output logic          c_capture_o,

    output logic          m_next_o,
    output logic          k_next_o,
    output logic          n_next_o,

    output dma_pkg::op_e  op_o,

    output logic          bus_req_o,
    input  logic          bus_done_i,
    input  logic          bus_err_i
);

    import dma_pkg::*;

    // =====================================================
    // FSM STATES
    // =====================================================
    // Estados representados como logic para compatibilidade
    // com Icarus Verilog.

    localparam logic [4:0] ST_IDLE      = 5'd0;
    localparam logic [4:0] ST_INIT      = 5'd1;
    localparam logic [4:0] ST_CLEAR     = 5'd2;
    localparam logic [4:0] ST_SETUP_B   = 5'd3;
    localparam logic [4:0] ST_SETUP_A   = 5'd4;
    localparam logic [4:0] ST_GATHER    = 5'd5;
    localparam logic [4:0] ST_IN_WRITE  = 5'd6;
    localparam logic [4:0] ST_LOAD      = 5'd7;
    localparam logic [4:0] ST_START     = 5'd8;
    localparam logic [4:0] ST_POLL      = 5'd9;
    localparam logic [4:0] ST_SETUP_C   = 5'd10;
    localparam logic [4:0] ST_OUT_READ  = 5'd11;
    localparam logic [4:0] ST_C_READ    = 5'd12;
    localparam logic [4:0] ST_C_WRITE   = 5'd13;
    localparam logic [4:0] ST_NEXT_TILE = 5'd14;
    localparam logic [4:0] ST_FINISH    = 5'd15;
    localparam logic [4:0] ST_FAIL      = 5'd16;

    logic [4:0] state_q;
    logic [4:0] state_d;

    logic ok;
    logic gather_step;

    assign ok = bus_done_i && !bus_err_i;

    // Padding elements are not read:
    // their lane stays zero in the word being built.
    assign gather_step = elem_valid_i ? ok : 1'b1;

    // =====================================================
    // SEQUENTIAL STATE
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

                if (start_i)
                    state_d = ST_INIT;

            end

            ST_INIT: begin

                if (dims_zero_i)
                    state_d = ST_FAIL;
                else
                    state_d = ST_CLEAR;

            end

            ST_CLEAR: begin

                if (bus_done_i) begin

                    if (bus_err_i)
                        state_d = ST_FAIL;
                    else
                        state_d = ST_SETUP_B;

                end

            end

            ST_SETUP_B,
            ST_SETUP_A: begin

                state_d = ST_GATHER;

            end

            ST_GATHER: begin

                if (elem_valid_i && bus_done_i && bus_err_i)
                    state_d = ST_FAIL;

                else if (gather_step && lane_last_i)
                    state_d = ST_IN_WRITE;

            end

            ST_IN_WRITE: begin

                if (bus_done_i) begin

                    if (bus_err_i)
                        state_d = ST_FAIL;

                    else if (!elem_last_i)
                        state_d = ST_GATHER;

                    else if (src_b_i)
                        state_d = ST_LOAD;

                    else
                        state_d = ST_START;

                end

            end

            ST_LOAD,
            ST_START: begin

                if (bus_done_i) begin

                    if (bus_err_i)
                        state_d = ST_FAIL;

                    else
                        state_d = ST_POLL;

                end

            end

            ST_POLL: begin

                if (bus_done_i) begin

                    if (bus_err_i || acc_error_i)
                        state_d = ST_FAIL;

                    else if (acc_done_i) begin

                        if (src_b_i)
                            state_d = ST_SETUP_A;
                        else
                            state_d = ST_SETUP_C;

                    end

                end

            end

            ST_SETUP_C: begin

                state_d = ST_OUT_READ;

            end

            ST_OUT_READ: begin

                if (!elem_valid_i) begin

                    if (elem_last_i)
                        state_d = ST_NEXT_TILE;

                end
                else if (bus_done_i) begin

                    if (bus_err_i)
                        state_d = ST_FAIL;

                    else if (k_first_i)
                        state_d = ST_C_WRITE;

                    else
                        state_d = ST_C_READ;

                end

            end

            ST_C_READ: begin

                if (bus_done_i) begin

                    if (bus_err_i)
                        state_d = ST_FAIL;

                    else
                        state_d = ST_C_WRITE;

                end

            end

            ST_C_WRITE: begin

                if (bus_done_i) begin

                    if (bus_err_i)
                        state_d = ST_FAIL;

                    else if (elem_last_i)
                        state_d = ST_NEXT_TILE;

                    else
                        state_d = ST_OUT_READ;

                end

            end

            ST_NEXT_TILE: begin

                if (!m_last_i)
                    state_d = ST_SETUP_A;

                else if (!k_last_i || !n_last_i)
                    state_d = ST_SETUP_B;

                else
                    state_d = ST_FINISH;

            end

            ST_FINISH,
            ST_FAIL: begin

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

        op_init_o      = 1'b0;
        setup_o        = 1'b0;

        src_o          = SRC_A;

        elem_next_o    = 1'b0;
        word_capture_o = 1'b0;
        word_clear_o   = 1'b0;
        out_capture_o  = 1'b0;
        c_capture_o    = 1'b0;

        m_next_o       = 1'b0;
        k_next_o       = 1'b0;
        n_next_o       = 1'b0;

        op_o           = OP_SRC_READ;
        bus_req_o      = 1'b0;

        finish_o       = 1'b0;
        error_o        = 1'b0;

        case (state_q)

            ST_INIT: begin

                op_init_o = 1'b1;

            end

            ST_CLEAR: begin

                op_o      = OP_CMD_CLEAR;
                bus_req_o = 1'b1;

            end

            ST_SETUP_B: begin

                setup_o = 1'b1;
                src_o   = SRC_B;

            end

            ST_SETUP_A: begin

                setup_o = 1'b1;
                src_o   = SRC_A;

            end

            ST_SETUP_C: begin

                setup_o = 1'b1;
                src_o   = SRC_C;

            end

            ST_GATHER: begin

                op_o           = OP_SRC_READ;
                bus_req_o      = elem_valid_i;
                word_capture_o = elem_valid_i && ok;
                elem_next_o    = gather_step && !lane_last_i;

            end

            ST_IN_WRITE: begin

                op_o         = OP_IN_WRITE;
                bus_req_o    = 1'b1;
                word_clear_o = ok;
                elem_next_o  = ok && !elem_last_i;

            end

            ST_LOAD: begin

                op_o      = OP_CMD_LOAD;
                bus_req_o = 1'b1;

            end

            ST_START: begin

                op_o      = OP_CMD_START;
                bus_req_o = 1'b1;

            end

            ST_POLL: begin

                op_o      = OP_STATUS_READ;
                bus_req_o = 1'b1;

            end

            ST_OUT_READ: begin

                op_o          = OP_OUT_READ;
                bus_req_o     = elem_valid_i;
                out_capture_o = elem_valid_i && ok;
                elem_next_o   = !elem_valid_i && !elem_last_i;

            end

            ST_C_READ: begin

                op_o        = OP_C_READ;
                bus_req_o   = 1'b1;
                c_capture_o = ok;

            end

            ST_C_WRITE: begin

                op_o        = OP_C_WRITE;
                bus_req_o   = 1'b1;
                elem_next_o = ok && !elem_last_i;

            end

            ST_NEXT_TILE: begin

                if (!m_last_i)
                    m_next_o = 1'b1;

                else if (!k_last_i)
                    k_next_o = 1'b1;

                else if (!n_last_i)
                    n_next_o = 1'b1;

            end

            ST_FINISH: begin

                finish_o = 1'b1;

            end

            ST_FAIL: begin

                finish_o = 1'b1;
                error_o  = 1'b1;

            end

            default: begin

            end

        endcase

    end

    assign busy_o = (state_q != ST_IDLE);

endmodule