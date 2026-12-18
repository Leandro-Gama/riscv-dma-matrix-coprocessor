
module cpu_alu (
    input  logic [31:0] a,
    input  logic [31:0] b,
    input  logic [3:0] alu_control,
    output logic [31:0] result
);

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

        result = 32'd0;

        case (alu_control)

            ADD:  result = a + b;
            SUB:  result = a - b;

            AND_: result = a & b;
            OR_:  result = a | b;
            XOR_: result = a ^ b;

            SLL: result = a << b[4:0];
            SRL: result = a >> b[4:0];
            SRA: result = $signed(a) >>> b[4:0];

            SLT:
                result = ($signed(a) < $signed(b)) ? 1 : 0;

            SLTU:
                result = (a < b) ? 1 : 0;

            BEQ:
                result = (a == b) ? 1 : 0;

            BNE:
                result = (a != b) ? 1 : 0;

            BLT:
                result = ($signed(a) < $signed(b)) ? 1 : 0;

            BGE:
                result = ($signed(a) >= $signed(b)) ? 1 : 0;

            BLTU:
                result = (a < b) ? 1 : 0;

            BGEU:
                result = (a >= b) ? 1 : 0;

            default:
                result = 32'd0;

        endcase

    end

endmodule
