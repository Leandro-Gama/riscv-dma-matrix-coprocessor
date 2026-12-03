
module cpu_register_file (

    input  logic clk_i,
    input  logic rst_ni,

    input  logic we_i,

    input  logic [4:0] rs1_i,
    input  logic [4:0] rs2_i,
    input  logic [4:0] rd_i,

    input  logic [31:0] wdata_i,

    output logic [31:0] rs1_data_o,
    output logic [31:0] rs2_data_o

);

    logic [31:0] regs [0:31];

    integer i;

    // Escrita sincronizada e reset assíncrono
    always_ff @(posedge clk_i or negedge rst_ni) begin

        if (!rst_ni) begin

            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'd0;

        end

        else begin

            regs[0] <= 32'd0;

            if (we_i && rd_i != 5'd0)
                regs[rd_i] <= wdata_i;

        end

    end

    // Duas portas de leitura combinacional
    always_comb begin

        rs1_data_o =
            (rs1_i == 5'd0) ? 32'd0 : regs[rs1_i];

        rs2_data_o =
            (rs2_i == 5'd0) ? 32'd0 : regs[rs2_i];

    end

endmodule
