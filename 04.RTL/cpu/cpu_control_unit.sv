
module cpu_control_unit (

    input  logic [31:0] instr,

    output logic [3:0] alu_control,

    output logic alu_src_a_pc,
    output logic alu_src_b_imm,

    output logic reg_write,
    output logic mem_write,

    output logic [1:0] wb_sel,

    output logic is_branch,
    output logic is_jal,
    output logic is_jalr,

    output logic valid_instr

);

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

    assign opcode = instr[6:0];
    assign funct3 = instr[14:12];
    assign funct7 = instr[31:25];

    localparam logic [3:0] ADD  = 4'b0000;
    localparam logic [3:0] SUB  = 4'b0001;
    localparam logic [3:0] AND_ = 4'b0010;
    localparam logic [3:0] OR_  = 4'b0011;
    localparam logic [3:0] XOR_ = 4'b0100;
    localparam logic [3:0] SLL  = 4'b0101;
    localparam logic [3:0] SRL  = 4'b0110;
    localparam logic [3:0] SRA  = 4'b0111;
    localparam logic [3:0] SLT  = 4'b1000;
    localparam logic [3:0] SLTU = 4'b1001;

    localparam logic [3:0] BEQ  = 4'b1010;
    localparam logic [3:0] BNE  = 4'b1011;
    localparam logic [3:0] BLT  = 4'b1100;
    localparam logic [3:0] BGE  = 4'b1101;
    localparam logic [3:0] BLTU = 4'b1110;
    localparam logic [3:0] BGEU = 4'b1111;

    always_comb begin

        alu_control = ADD;

        alu_src_a_pc = 1'b0;
        alu_src_b_imm = 1'b0;

        reg_write = 1'b0;
        mem_write = 1'b0;

        // 00 = ALU
        // 01 = Memory
        // 10 = PC + 4
        // 11 = Immediate
        wb_sel = 2'b00;

        is_branch = 1'b0;
        is_jal = 1'b0;
        is_jalr = 1'b0;

        valid_instr = 1'b0;

        case (opcode)

            // LUI
            7'b0110111: begin

                valid_instr = 1'b1;
                reg_write = 1'b1;
                wb_sel = 2'b11;

            end

            // AUIPC
            7'b0010111: begin

                valid_instr = 1'b1;
                reg_write = 1'b1;

                alu_src_a_pc = 1'b1;
                alu_src_b_imm = 1'b1;

            end

            // JAL
            7'b1101111: begin

                valid_instr = 1'b1;
                reg_write = 1'b1;
                is_jal = 1'b1;
                wb_sel = 2'b10;

            end

            // JALR
            7'b1100111: begin

                if (funct3 == 3'b000) begin

                    valid_instr = 1'b1;
                    reg_write = 1'b1;
                    is_jalr = 1'b1;
                    wb_sel = 2'b10;

                end

            end

            // BRANCH
            7'b1100011: begin

                case (funct3)

                    3'b000: begin
                        alu_control = BEQ;
                        valid_instr = 1'b1;
                    end

                    3'b001: begin
                        alu_control = BNE;
                        valid_instr = 1'b1;
                    end

                    3'b100: begin
                        alu_control = BLT;
                        valid_instr = 1'b1;
                    end

                    3'b101: begin
                        alu_control = BGE;
                        valid_instr = 1'b1;
                    end

                    3'b110: begin
                        alu_control = BLTU;
                        valid_instr = 1'b1;
                    end

                    3'b111: begin
                        alu_control = BGEU;
                        valid_instr = 1'b1;
                    end

                    default:
                        valid_instr = 1'b0;

                endcase

                is_branch = valid_instr;

            end

            // LOAD
            7'b0000011: begin

                case (funct3)

                    3'b000,  // LB
                    3'b001,  // LH
                    3'b010,  // LW
                    3'b100,  // LBU
                    3'b101: begin // LHU

                        valid_instr = 1'b1;
                        reg_write = 1'b1;

                        alu_src_b_imm = 1'b1;
                        wb_sel = 2'b01;

                    end

                    default:
                        valid_instr = 1'b0;

                endcase

            end

            // STORE
            7'b0100011: begin

                case (funct3)

                    3'b000,  // SB
                    3'b001,  // SH
                    3'b010: begin // SW

                        valid_instr = 1'b1;
                        mem_write = 1'b1;

                        alu_src_b_imm = 1'b1;

                    end

                    default:
                        valid_instr = 1'b0;

                endcase

            end

            // OP-IMM
            7'b0010011: begin

                case (funct3)

                    3'b000: begin
                        alu_control = ADD;
                        valid_instr = 1'b1;
                    end

                    3'b010: begin
                        alu_control = SLT;
                        valid_instr = 1'b1;
                    end

                    3'b011: begin
                        alu_control = SLTU;
                        valid_instr = 1'b1;
                    end

                    3'b100: begin
                        alu_control = XOR_;
                        valid_instr = 1'b1;
                    end

                    3'b110: begin
                        alu_control = OR_;
                        valid_instr = 1'b1;
                    end

                    3'b111: begin
                        alu_control = AND_;
                        valid_instr = 1'b1;
                    end

                    3'b001: begin

                        if (funct7 == 7'b0000000) begin
                            alu_control = SLL;
                            valid_instr = 1'b1;
                        end

                    end

                    3'b101: begin

                        if (funct7 == 7'b0000000) begin
                            alu_control = SRL;
                            valid_instr = 1'b1;
                        end

                        else if (funct7 == 7'b0100000) begin
                            alu_control = SRA;
                            valid_instr = 1'b1;
                        end

                    end

                    default:
                        valid_instr = 1'b0;

                endcase

                if (valid_instr) begin

                    reg_write = 1'b1;
                    alu_src_b_imm = 1'b1;

                end

            end

            // OP
            7'b0110011: begin

                case ({funct7, funct3})

                    {7'b0000000, 3'b000}: begin
                        alu_control = ADD;
                        valid_instr = 1'b1;
                    end

                    {7'b0100000, 3'b000}: begin
                        alu_control = SUB;
                        valid_instr = 1'b1;
                    end

                    {7'b0000000, 3'b001}: begin
                        alu_control = SLL;
                        valid_instr = 1'b1;
                    end

                    {7'b0000000, 3'b010}: begin
                        alu_control = SLT;
                        valid_instr = 1'b1;
                    end

                    {7'b0000000, 3'b011}: begin
                        alu_control = SLTU;
                        valid_instr = 1'b1;
                    end

                    {7'b0000000, 3'b100}: begin
                        alu_control = XOR_;
                        valid_instr = 1'b1;
                    end

                    {7'b0000000, 3'b101}: begin
                        alu_control = SRL;
                        valid_instr = 1'b1;
                    end

                    {7'b0100000, 3'b101}: begin
                        alu_control = SRA;
                        valid_instr = 1'b1;
                    end

                    {7'b0000000, 3'b110}: begin
                        alu_control = OR_;
                        valid_instr = 1'b1;
                    end

                    {7'b0000000, 3'b111}: begin
                        alu_control = AND_;
                        valid_instr = 1'b1;
                    end

                    default:
                        valid_instr = 1'b0;

                endcase

                if (valid_instr)
                    reg_write = 1'b1;

            end

            // FENCE
            7'b0001111: begin

                valid_instr = 1'b1;

            end

            default:
                valid_instr = 1'b0;

        endcase

    end

endmodule
