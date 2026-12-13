
module cpu_core
    import soc_pkg::*;
#(
    parameter logic [31:0] RESET_PC = IMEM_BASE
)(
    input logic clk_i,
    input logic rst_ni,

    // Instruction memory
    output logic [31:0] imem_addr_o,
    input logic [31:0] imem_rdata_i,

    // Simple data bus
    output logic bus_req_o,
    output logic bus_we_o,
    output logic [31:0] bus_addr_o,
    output logic [31:0] bus_wdata_o,
    output logic [3:0] bus_strb_o,

    input logic bus_ack_i,
    input logic [31:0] bus_rdata_i,
    input logic [1:0] bus_resp_i,
    input logic bus_timeout_i
);

    localparam logic [6:0] OP_LOAD = 7'b0000011;
    localparam logic [6:0] OP_STORE = 7'b0100011;

    typedef enum logic [1:0] {
        EXEC,
        MEM_WAIT,
        HALT
    } state_t;

    state_t state_q;

    logic [31:0] pc_q;

    logic [31:0] instr;

    logic [4:0] rs1;
    logic [4:0] rs2;
    logic [4:0] rd;

    logic [31:0] rs1_data;
    logic [31:0] rs2_data;

    logic [31:0] immediate;

    logic [3:0] alu_control;

    logic alu_src_a_pc;
    logic alu_src_b_imm;

    logic reg_write_dec;
    logic mem_write_dec;

    logic [1:0] wb_sel;

    logic is_branch;
    logic is_jal;
    logic is_jalr;

    logic valid_instr;

    logic [31:0] alu_a;
    logic [31:0] alu_b;
    logic [31:0] alu_result;

    logic [31:0] pc_plus4;
    logic [31:0] jalr_target;
    logic [31:0] next_pc;

    logic is_load;
    logic is_store;

    logic [31:0] load_result;
    logic [31:0] shifted_read_data;

    logic load_align_ok;
    logic store_align_ok;

    logic [31:0] store_data;
    logic [3:0] store_strb;

    logic [31:0] wb_value;

    logic rf_we;
    logic [4:0] rf_rd;
    logic [31:0] rf_wdata;

    logic bus_req_q;
    logic bus_we_q;

    logic [31:0] bus_addr_q;
    logic [31:0] bus_wdata_q;
    logic [3:0] bus_strb_q;

    logic mem_is_load_q;

    logic [31:0] mem_pc_q;
    logic [31:0] mem_instr_q;
    logic [31:0] mem_next_pc_q;

    logic [4:0] mem_rd_q;
    logic [2:0] mem_funct3_q;

    logic [63:0] retired_q;

    // =====================================================
    // INSTRUCTION FETCH
    // =====================================================

    assign instr = imem_rdata_i;
    assign imem_addr_o = pc_q;

    assign rs1 = instr[19:15];
    assign rs2 = instr[24:20];
    assign rd = instr[11:7];

    assign is_load = instr[6:0] == OP_LOAD;
    assign is_store = instr[6:0] == OP_STORE;

    // =====================================================
    // CONTROL
    // =====================================================

    cpu_control_unit u_control (

        .instr(instr),

        .alu_control(alu_control),

        .alu_src_a_pc(alu_src_a_pc),
        .alu_src_b_imm(alu_src_b_imm),

        .reg_write(reg_write_dec),
        .mem_write(mem_write_dec),

        .wb_sel(wb_sel),

        .is_branch(is_branch),
        .is_jal(is_jal),
        .is_jalr(is_jalr),

        .valid_instr(valid_instr)

    );

    // =====================================================
    // IMMEDIATE
    // =====================================================

    cpu_immediate_generator u_imm (

        .instr(instr),
        .immediate(immediate)

    );

    // =====================================================
    // REGISTER FILE
    // =====================================================

    cpu_register_file u_regfile (

        .clk_i(clk_i),
        .rst_ni(rst_ni),

        .we_i(rf_we),

        .rs1_i(rs1),
        .rs2_i(rs2),

        .rd_i(rf_rd),
        .wdata_i(rf_wdata),

        .rs1_data_o(rs1_data),
        .rs2_data_o(rs2_data)

    );

    // =====================================================
    // ALU
    // =====================================================

    assign alu_a = alu_src_a_pc ? pc_q : rs1_data;

    assign alu_b = alu_src_b_imm ? immediate : rs2_data;

    cpu_alu u_alu (

        .a(alu_a),
        .b(alu_b),

        .alu_control(alu_control),

        .result(alu_result)

    );

    // =====================================================
    // PC
    // =====================================================

    assign pc_plus4 = pc_q + 32'd4;

    assign jalr_target =
        (rs1_data + immediate) & 32'hFFFFFFFE;

    always_comb begin

        next_pc = pc_plus4;

        if (is_branch && alu_result[0])
            next_pc = pc_q + immediate;

        if (is_jal)
            next_pc = pc_q + immediate;

        if (is_jalr)
            next_pc = jalr_target;

    end

    // =====================================================
    // LOAD ALIGNMENT
    // =====================================================

    always_comb begin

        case (instr[14:12])

            // LB / LBU
            3'b000,
            3'b100:
                load_align_ok = 1'b1;

            // LH / LHU
            3'b001,
            3'b101:
                load_align_ok = !alu_result[0];

            // LW
            3'b010:
                load_align_ok = (alu_result[1:0] == 2'b00);

            default:
                load_align_ok = 1'b0;

        endcase

    end

    // =====================================================
    // STORE ALIGNMENT
    // =====================================================

    always_comb begin

        case (instr[14:12])

            3'b000:
                store_align_ok = 1'b1;

            3'b001:
                store_align_ok = !alu_result[0];

            3'b010:
                store_align_ok = (alu_result[1:0] == 2'b00);

            default:
                store_align_ok = 1'b0;

        endcase

    end

    // =====================================================
    // STORE DATA AND BYTE ENABLE
    // =====================================================

    always_comb begin

        store_data = 32'd0;
        store_strb = 4'b0000;

        case (instr[14:12])

            // SB
            3'b000: begin

                store_data =
                    rs2_data << (8 * alu_result[1:0]);

                store_strb =
                    4'b0001 << alu_result[1:0];

            end

            // SH
            3'b001: begin

                store_data =
                    rs2_data << (8 * alu_result[1:0]);

                store_strb =
                    4'b0011 << alu_result[1:0];

            end

            // SW
            3'b010: begin

                store_data = rs2_data;
                store_strb = 4'b1111;

            end

            default: begin
                store_data = 32'd0;
                store_strb = 4'b0000;
            end

        endcase

    end

    // =====================================================
    // LOAD EXTENSION
    // =====================================================

    always_comb begin

        shifted_read_data =
            bus_rdata_i >> (8 * bus_addr_q[1:0]);

        load_result = 32'd0;

        case (mem_funct3_q)

            // LB
            3'b000:
                load_result = {
                    {24{shifted_read_data[7]}},
                    shifted_read_data[7:0]
                };

            // LH
            3'b001:
                load_result = {
                    {16{shifted_read_data[15]}},
                    shifted_read_data[15:0]
                };

            // LW
            3'b010:
                load_result = bus_rdata_i;

            // LBU
            3'b100:
                load_result = {
                    24'd0,
                    shifted_read_data[7:0]
                };

            // LHU
            3'b101:
                load_result = {
                    16'd0,
                    shifted_read_data[15:0]
                };

            default:
                load_result = 32'd0;

        endcase

    end

    // =====================================================
    // WRITEBACK
    // =====================================================

    always_comb begin

        case (wb_sel)

            2'b00:
                wb_value = alu_result;

            2'b01:
                wb_value = load_result;

            2'b10:
                wb_value = pc_plus4;

            2'b11:
                wb_value = immediate;

            default:
                wb_value = alu_result;

        endcase

    end

    // =====================================================
    // REGISTER FILE WRITE ENABLE
    // =====================================================

    always_comb begin

        rf_we = 1'b0;

        rf_rd = rd;
        rf_wdata = wb_value;

        // Normal instructions
        if (
            state_q == EXEC &&
            valid_instr &&
            reg_write_dec &&
            !is_load &&
            !is_store
        ) begin

            rf_we = 1'b1;

        end

        // LOAD finishes successfully
        else if (
            state_q == MEM_WAIT &&
            bus_ack_i &&
            !bus_timeout_i &&
            mem_is_load_q
        ) begin

            rf_we = 1'b1;

            rf_rd = mem_rd_q;
            rf_wdata = load_result;

        end

    end

    // =====================================================
    // EXTERNAL DATA BUS
    // =====================================================

    assign bus_req_o = bus_req_q;
    assign bus_we_o = bus_we_q;

    assign bus_addr_o = bus_addr_q;
    assign bus_wdata_o = bus_wdata_q;
    assign bus_strb_o = bus_strb_q;

    // =====================================================
    // CPU FSM
    // =====================================================

    always_ff @(posedge clk_i or negedge rst_ni) begin

        if (!rst_ni) begin

            state_q <= EXEC;

            pc_q <= RESET_PC;

            bus_req_q <= 1'b0;
            bus_we_q <= 1'b0;

            bus_addr_q <= 32'd0;
            bus_wdata_q <= 32'd0;
            bus_strb_q <= 4'd0;

            mem_is_load_q <= 1'b0;

            mem_pc_q <= 32'd0;
            mem_instr_q <= 32'd0;
            mem_next_pc_q <= 32'd0;

            mem_rd_q <= 5'd0;
            mem_funct3_q <= 3'd0;

            retired_q <= 64'd0;

        end

        else begin

            case (state_q)

                // =====================================
                // INSTRUCTION EXECUTION
                // =====================================

                EXEC: begin

                    if (!valid_instr) begin

                        state_q <= HALT;

                        `ifndef SYNTHESIS
                        $error(
                            "CPU: illegal instruction PC=%08h INSTR=%08h",
                            pc_q,
                            instr
                        );
                        `endif

                    end

                    else if (next_pc[1:0] != 2'b00) begin

                        state_q <= HALT;

                        `ifndef SYNTHESIS
                        $error(
                            "CPU: misaligned instruction target %08h",
                            next_pc
                        );
                        `endif

                    end

                    // LOAD
                    else if (is_load && reg_write_dec) begin

                        if (!load_align_ok) begin

                            state_q <= HALT;

                            `ifndef SYNTHESIS
                            $error(
                                "CPU: misaligned load at %08h",
                                alu_result
                            );
                            `endif

                        end

                        else begin

                            bus_req_q <= 1'b1;
                            bus_we_q <= 1'b0;

                            bus_addr_q <= alu_result;
                            bus_wdata_q <= 32'd0;
                            bus_strb_q <= 4'b0000;

                            mem_is_load_q <= 1'b1;

                            mem_rd_q <= rd;
                            mem_funct3_q <= instr[14:12];

                            mem_pc_q <= pc_q;
                            mem_instr_q <= instr;
                            mem_next_pc_q <= pc_plus4;

                            state_q <= MEM_WAIT;

                        end

                    end

                    // STORE
                    else if (is_store && mem_write_dec) begin

                        if (!store_align_ok) begin

                            state_q <= HALT;

                            `ifndef SYNTHESIS
                            $error(
                                "CPU: misaligned store at %08h",
                                alu_result
                            );
                            `endif

                        end

                        else begin

                            bus_req_q <= 1'b1;
                            bus_we_q <= 1'b1;

                            bus_addr_q <= alu_result;
                            bus_wdata_q <= store_data;
                            bus_strb_q <= store_strb;

                            mem_is_load_q <= 1'b0;

                            mem_pc_q <= pc_q;
                            mem_instr_q <= instr;
                            mem_next_pc_q <= pc_plus4;

                            state_q <= MEM_WAIT;

                        end

                    end

                    // Normal instruction
                    else begin

                        pc_q <= next_pc;

                        retired_q <= retired_q + 1'b1;

                        `ifndef SYNTHESIS

                        if ($test$plusargs("CPU_TRACE=1")) begin

                            if (reg_write_dec && rd != 0) begin

                                $display(
                                    "CPU pc=%08h instr=%08h x%0d=%08h",
                                    pc_q,
                                    instr,
                                    rd,
                                    wb_value
                                );

                            end

                            else begin

                                $display(
                                    "CPU pc=%08h instr=%08h",
                                    pc_q,
                                    instr
                                );

                            end

                        end

                        `endif

                    end

                end

                // =====================================
                // WAIT FOR MEMORY RESPONSE
                // =====================================

                MEM_WAIT: begin

                    if (bus_timeout_i) begin

                        bus_req_q <= 1'b0;

                        state_q <= HALT;

                        `ifndef SYNTHESIS
                        $error(
                            "CPU: AXI timeout PC=%08h ADDR=%08h",
                            mem_pc_q,
                            bus_addr_q
                        );
                        `endif

                    end

                    else if (bus_ack_i) begin

                        bus_req_q <= 1'b0;

                        // The reference model reports AXI error
                        // responses but does not stop execution.

                        if (bus_resp_i != RESP_OKAY) begin

                            `ifndef SYNTHESIS
                            $display(
                                "CPU AXI WARNING: PC=%08h ADDR=%08h RESP=%0h",
                                mem_pc_q,
                                bus_addr_q,
                                bus_resp_i
                            );
                            `endif

                        end

                        pc_q <= mem_next_pc_q;

                        retired_q <= retired_q + 1'b1;

                        `ifndef SYNTHESIS

                        if ($test$plusargs("CPU_TRACE=1")) begin

                            if (mem_is_load_q && mem_rd_q != 0) begin

                                $display(
                                    "CPU pc=%08h instr=%08h x%0d=%08h",
                                    mem_pc_q,
                                    mem_instr_q,
                                    mem_rd_q,
                                    load_result
                                );

                            end

                            else begin

                                $display(
                                    "CPU pc=%08h instr=%08h",
                                    mem_pc_q,
                                    mem_instr_q
                                );

                            end

                        end

                        `endif

                        state_q <= EXEC;

                    end

                end

                // =====================================
                // HALTED
                // =====================================

                HALT: begin

                    state_q <= HALT;
                    bus_req_q <= 1'b0;

                end

                default: begin

                    state_q <= HALT;
                    bus_req_q <= 1'b0;

                end

            endcase

        end

    end

endmodule
