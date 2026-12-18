`timescale 1ns/1ps

module tb_cpu_top;

    // =====================================================
    // CLOCK AND RESET
    // =====================================================

    logic clk_i;
    logic rst_ni;

    initial clk_i = 0;
    always #5 clk_i = ~clk_i;

    // =====================================================
    // INSTRUCTION MEMORY
    // =====================================================

    wire [31:0] imem_addr_o;
    logic [31:0] imem_rdata_i;

    logic [31:0] imem [0:31];

    // =====================================================
    // AXI4-LITE INTERFACE
    // =====================================================

    wire [31:0] m_axi_awaddr;
    wire m_axi_awvalid;
    logic m_axi_awready;

    wire [31:0] m_axi_wdata;
    wire [3:0] m_axi_wstrb;
    wire m_axi_wvalid;
    logic m_axi_wready;

    logic [1:0] m_axi_bresp;
    logic m_axi_bvalid;
    wire m_axi_bready;

    wire [31:0] m_axi_araddr;
    wire m_axi_arvalid;
    logic m_axi_arready;

    logic [31:0] m_axi_rdata;
    logic [1:0] m_axi_rresp;
    logic m_axi_rvalid;
    wire m_axi_rready;

    // =====================================================
    // DATA MEMORY - AXI SLAVE MODEL
    // =====================================================

    localparam [31:0] DATA_BASE = 32'h10000000;

    logic [31:0] dmem [0:15];

    logic aw_seen;
    logic w_seen;

    logic [31:0] awaddr_q;
    logic [31:0] wdata_q;
    logic [3:0] wstrb_q;

    logic bvalid_q;
    logic [1:0] bresp_q;

    logic rvalid_q;
    logic [31:0] rdata_q;
    logic [1:0] rresp_q;

    integer write_count;
    integer lane;

    wire aw_fire = m_axi_awvalid && m_axi_awready;
    wire w_fire  = m_axi_wvalid  && m_axi_wready;

    wire [31:0] wr_addr =
        aw_fire ? m_axi_awaddr : awaddr_q;

    wire [31:0] wr_data =
        w_fire ? m_axi_wdata : wdata_q;

    wire [3:0] wr_strb =
        w_fire ? m_axi_wstrb : wstrb_q;

    // AXI write channel
    assign m_axi_awready = !aw_seen && !bvalid_q;
    assign m_axi_wready  = !w_seen  && !bvalid_q;

    assign m_axi_bvalid = bvalid_q;
    assign m_axi_bresp  = bresp_q;

    // AXI read channel
    assign m_axi_arready = !rvalid_q;

    assign m_axi_rvalid = rvalid_q;
    assign m_axi_rdata  = rdata_q;
    assign m_axi_rresp  = rresp_q;

    // =====================================================
    // CPU INSTANCE
    // =====================================================

    cpu_top dut (
        .clk_i(clk_i),
        .rst_ni(rst_ni),

        .imem_addr_o(imem_addr_o),
        .imem_rdata_i(imem_rdata_i),

        .m_axi_awaddr(m_axi_awaddr),
        .m_axi_awvalid(m_axi_awvalid),
        .m_axi_awready(m_axi_awready),

        .m_axi_wdata(m_axi_wdata),
        .m_axi_wstrb(m_axi_wstrb),
        .m_axi_wvalid(m_axi_wvalid),
        .m_axi_wready(m_axi_wready),

        .m_axi_bresp(m_axi_bresp),
        .m_axi_bvalid(m_axi_bvalid),
        .m_axi_bready(m_axi_bready),

        .m_axi_araddr(m_axi_araddr),
        .m_axi_arvalid(m_axi_arvalid),
        .m_axi_arready(m_axi_arready),

        .m_axi_rdata(m_axi_rdata),
        .m_axi_rresp(m_axi_rresp),
        .m_axi_rvalid(m_axi_rvalid),
        .m_axi_rready(m_axi_rready),

        .irq_i(1'b0)
    );

    // =====================================================
    // INSTRUCTION ROM
    // =====================================================

    always @* begin
        if (imem_addr_o < 32'd128 &&
            imem_addr_o[1:0] == 2'b00)
            imem_rdata_i = imem[imem_addr_o[6:2]];
        else
            imem_rdata_i = 32'h0000006F;
    end

    // =====================================================
    // AXI WRITE SLAVE
    // =====================================================

    always @(posedge clk_i) begin

        if (!rst_ni) begin
            aw_seen <= 0;
            w_seen <= 0;

            awaddr_q <= 0;
            wdata_q <= 0;
            wstrb_q <= 0;

            bvalid_q <= 0;
            bresp_q <= 0;

            write_count <= 0;
        end

        else begin

            // End of write response
            if (bvalid_q && m_axi_bready) begin
                bvalid_q <= 0;
            end

            // Capture address
            if (aw_fire) begin
                aw_seen <= 1;
                awaddr_q <= m_axi_awaddr;
            end

            // Capture data
            if (w_fire) begin
                w_seen <= 1;
                wdata_q <= m_axi_wdata;
                wstrb_q <= m_axi_wstrb;
            end

            // Commit when address and data are available
            if ((aw_seen || aw_fire) &&
                (w_seen || w_fire) &&
                !bvalid_q) begin

                if (wr_addr >= DATA_BASE &&
                    wr_addr < DATA_BASE + 32'd64) begin

                    for (lane = 0; lane < 4; lane = lane + 1) begin
                        if (wr_strb[lane]) begin
                            dmem[(wr_addr - DATA_BASE) >> 2]
                                [lane*8 +: 8]
                                <= wr_data[lane*8 +: 8];
                        end
                    end

                    bresp_q <= 2'b00;

                    $display(
                        "[AXI WRITE] address=%08h data=%08h strobe=%b",
                        wr_addr, wr_data, wr_strb
                    );

                    write_count <= write_count + 1;

                end
                else begin
                    bresp_q <= 2'b11;
                    $display("[AXI WRITE ERROR] Invalid address: %08h",
                             wr_addr);
                end

                bvalid_q <= 1;

                aw_seen <= 0;
                w_seen <= 0;
            end

        end
    end

    // =====================================================
    // AXI READ SLAVE
    // =====================================================

    always @(posedge clk_i) begin

        if (!rst_ni) begin
            rvalid_q <= 0;
            rdata_q <= 0;
            rresp_q <= 0;
        end

        else begin

            if (rvalid_q && m_axi_rready)
                rvalid_q <= 0;

            if (m_axi_arvalid && m_axi_arready) begin

                if (m_axi_araddr >= DATA_BASE &&
                    m_axi_araddr < DATA_BASE + 32'd64) begin

                    rdata_q <=
                        dmem[(m_axi_araddr - DATA_BASE) >> 2];

                    rresp_q <= 2'b00;

                    $display(
                        "[AXI READ] address=%08h data=%08h",
                        m_axi_araddr,
                        dmem[(m_axi_araddr - DATA_BASE) >> 2]
                    );

                end
                else begin
                    rdata_q <= 0;
                    rresp_q <= 2'b11;

                    $display("[AXI READ ERROR] Invalid address: %08h",
                             m_axi_araddr);
                end

                rvalid_q <= 1;
            end

        end
    end

    // =====================================================
    // TEST PROGRAM
    // =====================================================

    integer i;

    initial begin

        // Default program: infinite loop
        for (i = 0; i < 32; i = i + 1)
            imem[i] = 32'h0000006F;

        // LUI x1, 0x10000
        // x1 = 0x10000000
        imem[0]  = 32'h100000B7;

        // ADDI x2, x0, 5
        imem[1]  = 32'h00500113;

        // ADDI x3, x0, 7
        imem[2]  = 32'h00700193;

        // ADD x4, x2, x3
        // x4 = 12
        imem[3]  = 32'h00310233;

        // SW x4, 0(x1)
        imem[4]  = 32'h0040A023;

        // LW x5, 0(x1)
        imem[5]  = 32'h0000A283;

        // ADDI x6, x5, 1
        // x6 = 13
        imem[6]  = 32'h00128313;

        // SW x6, 4(x1)
        imem[7]  = 32'h0060A223;

        // LW x7, 4(x1)
        imem[8]  = 32'h0040A383;

        // ADDI x8, x0, 13
        imem[9]  = 32'h00D00413;

        // BEQ x7, x8, +8
        // Deve pular a próxima instrução
        imem[10] = 32'h00838463;

        // ADDI x9, x0, 1
        // Não deve ser executada
        imem[11] = 32'h00100493;

        // ADDI x10, x0, 9
        imem[12] = 32'h00900513;

        // SW x10, 8(x1)
        imem[13] = 32'h00A0A423;

        // SW x9, 12(x1)
        // Esperado: zero
        imem[14] = 32'h0090A623;

        // JAL x0, 0
        // Loop de encerramento
        imem[15] = 32'h0000006F;

        // Initialize data memory
        for (i = 0; i < 16; i = i + 1)
            dmem[i] = 32'h00000000;

    end

    // =====================================================
    // SIMULATION
    // =====================================================

    initial begin

        $dumpfile("build/rtl_cpu/cpu_top.vcd");
        $dumpvars(0, tb_cpu_top);

        rst_ni = 0;

        repeat (5) @(posedge clk_i);

        rst_ni = 1;

        $display("");
        $display("======================================");
        $display("       CPU RV32I - FUNCTIONAL TEST");
        $display("======================================");

        // Allow CPU to execute the program
        repeat (250) @(posedge clk_i);

        #1;

        $display("");
        $display("======================================");
        $display("          MEMORY RESULTS");
        $display("======================================");

        for (i = 0; i < 4; i = i + 1)
            $display("DMEM[%0d] = %08h", i, dmem[i]);

        $display("Write transactions: %0d", write_count);

        // =================================================
        // CHECKS
        // =================================================

        if (dmem[0] !== 32'd12)
            $fatal(1, "FAIL: dmem[0] expected 12, got %0d", dmem[0]);

        if (dmem[1] !== 32'd13)
            $fatal(1, "FAIL: dmem[1] expected 13, got %0d", dmem[1]);

        if (dmem[2] !== 32'd9)
            $fatal(1, "FAIL: dmem[2] expected 9, got %0d", dmem[2]);

        if (dmem[3] !== 32'd0)
            $fatal(1, "FAIL: BEQ failed. dmem[3] expected 0, got %0d",
                   dmem[3]);

        if (write_count != 4)
            $fatal(1, "FAIL: expected 4 memory writes, got %0d",
                   write_count);

        $display("");
        $display("======================================");
        $display("       CPU TEST PASSED!");
        $display("======================================");

        $finish;

    end

endmodule