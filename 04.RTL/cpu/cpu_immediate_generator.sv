
module cpu_immediate_generator (

    input  logic [31:0] instr,
    output logic [31:0] immediate

);

    always_comb begin

        immediate = 32'd0;

        case (instr[6:0])

            // I-Type
            7'b0000011,
            7'b0010011,
            7'b1100111:

                immediate = {
                    {20{instr[31]}},
                    instr[31:20]
                };

            // S-Type
            7'b0100011:

                immediate = {
                    {20{instr[31]}},
                    instr[31:25],
                    instr[11:7]
                };

            // B-Type
            7'b1100011:

                immediate = {
                    {19{instr[31]}},
                    instr[31],
                    instr[7],
                    instr[30:25],
                    instr[11:8],
                    1'b0
                };

            // U-Type
            7'b0110111,
            7'b0010111:

                immediate = {
                    instr[31:12],
                    12'b0
                };

            // J-Type
            7'b1101111:

                immediate = {
                    {11{instr[31]}},
                    instr[31],
                    instr[19:12],
                    instr[20],
                    instr[30:21],
                    1'b0
                };

            default:
                immediate = 32'd0;

        endcase

    end

endmodule
