
module axil_slave_port_ctrl (
    input  logic clk_i,
    input  logic rst_ni,

    input  logic s_axi_awvalid,
    output logic s_axi_awready,
    input  logic s_axi_wvalid,
    output logic s_axi_wready,
    output logic s_axi_bvalid,
    input  logic s_axi_bready,
    input  logic s_axi_arvalid,
    output logic s_axi_arready,
    output logic s_axi_rvalid,
    input  logic s_axi_rready,

    output logic cap_aw_o,
    output logic cap_w_o,
    output logic cap_ar_o,
    output logic cap_rsp_o,

    output logic req_o,
    output logic we_o,
    input  logic ack_i
);

    // =====================================================
    // FSM STATES
    // =====================================================

    typedef enum logic [2:0] {
        IDLE,
        W_WAIT_DATA,
        W_WAIT_ADDR,
        W_ACCESS,
        W_RESP,
        R_ACCESS,
        R_RESP
    } state_e;

    state_e state_q;
    state_e state_d;


    // =====================================================
    // STATE REGISTER
    // =====================================================

    always_ff @(posedge clk_i or negedge rst_ni) begin

        if (!rst_ni)
            state_q <= IDLE;

        else
            state_q <= state_d;

    end


    // =====================================================
    // NEXT STATE LOGIC
    // =====================================================

    always_comb begin

        state_d = state_q;

        case (state_q)

            IDLE: begin

                if (s_axi_awvalid && s_axi_wvalid)
                    state_d = W_ACCESS;

                else if (s_axi_awvalid)
                    state_d = W_WAIT_DATA;

                else if (s_axi_wvalid)
                    state_d = W_WAIT_ADDR;

                else if (s_axi_arvalid)
                    state_d = R_ACCESS;

            end

            W_WAIT_DATA: begin

                if (s_axi_wvalid)
                    state_d = W_ACCESS;

            end

            W_WAIT_ADDR: begin

                if (s_axi_awvalid)
                    state_d = W_ACCESS;

            end

            W_ACCESS: begin

                if (ack_i)
                    state_d = W_RESP;

            end

            W_RESP: begin

                if (s_axi_bready)
                    state_d = IDLE;

            end

            R_ACCESS: begin

                if (ack_i)
                    state_d = R_RESP;

            end

            R_RESP: begin

                if (s_axi_rready)
                    state_d = IDLE;

            end

            default: begin

                state_d = IDLE;

            end

        endcase

    end


    // =====================================================
    // AXI CONTROL OUTPUTS
    //
    // IMPORTANT:
    // This block does not read ack_i.
    // Therefore ACK changes cannot retrigger req_o.
    // =====================================================

    always_comb begin

        s_axi_awready = 1'b0;
        s_axi_wready  = 1'b0;
        s_axi_bvalid  = 1'b0;

        s_axi_arready = 1'b0;
        s_axi_rvalid  = 1'b0;

        cap_aw_o = 1'b0;
        cap_w_o  = 1'b0;
        cap_ar_o = 1'b0;

        req_o = 1'b0;
        we_o  = 1'b0;


        case (state_q)

            IDLE: begin

                s_axi_awready = 1'b1;
                s_axi_wready  = 1'b1;

                // Read is accepted only when no write
                // is starting.
                s_axi_arready =
                    !s_axi_awvalid && !s_axi_wvalid;

                cap_aw_o = s_axi_awvalid;
                cap_w_o  = s_axi_wvalid;

                cap_ar_o =
                    s_axi_arvalid &&
                    !s_axi_awvalid &&
                    !s_axi_wvalid;

            end


            W_WAIT_DATA: begin

                s_axi_wready = 1'b1;

                cap_w_o = s_axi_wvalid;

            end


            W_WAIT_ADDR: begin

                s_axi_awready = 1'b1;

                cap_aw_o = s_axi_awvalid;

            end


            W_ACCESS: begin

                req_o = 1'b1;
                we_o  = 1'b1;

            end


            W_RESP: begin

                s_axi_bvalid = 1'b1;

            end


            R_ACCESS: begin

                req_o = 1'b1;

            end


            R_RESP: begin

                s_axi_rvalid = 1'b1;

            end


            default: begin

                // All outputs remain inactive.

            end

        endcase

    end


    // =====================================================
    // RESPONSE CAPTURE ENABLE
    //
    // Separate from the output block above.
    // ACK can no longer cause REQ to be regenerated.
    // =====================================================

    assign cap_rsp_o =
        ack_i &&
        ((state_q == W_ACCESS) ||
         (state_q == R_ACCESS));


endmodule
