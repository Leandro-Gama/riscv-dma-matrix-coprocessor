
`timescale 1ns/1ps

module tb_soc_direct;

    // =====================================================
    // CONFIGURATION
    // =====================================================

    localparam integer ARRAY_SIZE = 2;
    localparam integer DATA_WIDTH = 8;

    localparam integer IMEM_BYTES = 4096;
    localparam integer DMEM_BYTES = 16384;

    localparam integer IMEM_WORDS = IMEM_BYTES / 4;
    localparam integer DMEM_WORDS = DMEM_BYTES / 4;

    localparam integer MAX_CYCLES = 500000;
    localparam integer PROGRESS_INTERVAL = 1000;

    // Parameter block in shared memory
    localparam integer PB_CMD        = 0;
    localparam integer PB_ADDR_A     = 1;
    localparam integer PB_ADDR_B     = 2;
    localparam integer PB_ADDR_C     = 3;
    localparam integer PB_DIM_M      = 4;
    localparam integer PB_DIM_K      = 5;
    localparam integer PB_DIM_N      = 6;
    localparam integer PB_FLAGS      = 7;
    localparam integer PB_STATUS     = 8;
    localparam integer PB_DONE_COUNT = 9;

    // Matrix addresses
    localparam [31:0] A_ADDR = 32'h10000100;
    localparam [31:0] B_ADDR = 32'h10000200;
    localparam [31:0] C_ADDR = 32'h10000300;

    // Shared memory indexes (word addresses)
    localparam integer A_INDEX = 64;
    localparam integer B_INDEX = 128;
    localparam integer C_INDEX = 192;

    // Expected result:
    //
    // A = 1 2       B = 5 6
    //     3 4           7 8
    //
    // C = 19 22
    //     43 50
    //
    // Packed little-endian:
    // 19 = 0x13
    // 22 = 0x16
    // 43 = 0x2B
    // 50 = 0x32

    localparam [31:0] EXPECTED_C = 32'h322B1613;


    // =====================================================
    // CLOCK AND RESET
    // =====================================================

    logic clk_i;
    logic rst_ni;

    wire irq_o;

    integer cycles;
    integer clock_edges;
    integer i;


    // =====================================================
    // CLOCK GENERATION
    // =====================================================

    initial begin
        clk_i = 1'b0;
        forever #5 clk_i = ~clk_i;
    end


    // =====================================================
    // SOC TOP-LEVEL
    // =====================================================

    soc_top #(
        .ARRAY_SIZE(ARRAY_SIZE),
        .DATA_WIDTH(DATA_WIDTH),
        .DMEM_BYTES(DMEM_BYTES),
        .IMEM_BYTES(IMEM_BYTES)
    ) dut (
        .clk_i(clk_i),
        .rst_ni(rst_ni),
        .irq_o(irq_o)
    );


    // =====================================================
    // CLOCK MONITOR
    // =====================================================

    always @(posedge clk_i) begin

        clock_edges = clock_edges + 1;

        if ((clock_edges <= 10) ||
            ((clock_edges % 100) == 0)) begin

            $display("");
            $display(
                "[CLOCK] EDGE=%0d | TIME=%0t | PC=%08h",
                clock_edges,
                $time,
                dut.imem_addr
            );

            $display(
                "        INSTR=%08h | RESET=%b | IRQ=%b",
                dut.imem_rdata,
                rst_ni,
                irq_o
            );

        end

    end


    // =====================================================
    // MAIN TEST
    // =====================================================

    initial begin

        // -------------------------------------------------
        // INITIAL VALUES
        // -------------------------------------------------

        rst_ni = 1'b0;

        cycles = 0;
        clock_edges = 0;


        // -------------------------------------------------
        // WAVEFORM
        // -------------------------------------------------

        $dumpfile("build/rtl_soc/tb_soc_direct.vcd");

        $dumpvars(
            0,
            clk_i,
            rst_ni,
            irq_o,
            dut.imem_addr,
            dut.imem_rdata,
            dut.cpu_awaddr,
            dut.cpu_awvalid,
            dut.cpu_awready,
            dut.cpu_wdata,
            dut.cpu_wvalid,
            dut.cpu_wready,
            dut.cpu_araddr,
            dut.cpu_arvalid,
            dut.cpu_arready,
            dut.cpu_rdata,
            dut.cpu_rvalid,
            dut.cpu_rready
        );


        // -------------------------------------------------
        // INITIALIZE INSTRUCTION MEMORY
        // -------------------------------------------------

        $display("");
        $display("[INIT] Initializing instruction memory...");

        // Initialize unused instruction words with NOP.
        for (i = 0; i < IMEM_WORDS; i = i + 1) begin
            dut.u_imem.mem[i] = 32'h00000013;
        end

        // Load the compiled RISC-V firmware.
        // Firmware contains 39 words (indexes 0 to 38).
        $readmemh(
            "05.Verification/soc/firmware/mm_fw.hex",
            dut.u_imem.mem,
            0,
            38
        );


        // -------------------------------------------------
        // INITIALIZE SHARED DATA MEMORY
        // -------------------------------------------------

        $display("[INIT] Initializing shared data memory...");

        for (i = 0; i < DMEM_WORDS; i = i + 1) begin
            dut.u_subsys.u_dmem.mem[i] = 32'h00000000;
        end


        // -------------------------------------------------
        // INITIALIZE MATRIX A
        // -------------------------------------------------

        // A = [1 2]
        //     [3 4]

        dut.u_subsys.u_dmem.mem[A_INDEX] =
            32'h04030201;


        // -------------------------------------------------
        // INITIALIZE MATRIX B
        // -------------------------------------------------

        // B = [5 6]
        //     [7 8]

        dut.u_subsys.u_dmem.mem[B_INDEX] =
            32'h08070605;


        // -------------------------------------------------
        // INITIALIZE MATRIX C
        // -------------------------------------------------

        dut.u_subsys.u_dmem.mem[C_INDEX] =
            32'h00000000;


        // -------------------------------------------------
        // CONFIGURE PARAMETER BLOCK
        // -------------------------------------------------

        dut.u_subsys.u_dmem.mem[PB_CMD] = 32'd0;

        dut.u_subsys.u_dmem.mem[PB_ADDR_A] = A_ADDR;
        dut.u_subsys.u_dmem.mem[PB_ADDR_B] = B_ADDR;
        dut.u_subsys.u_dmem.mem[PB_ADDR_C] = C_ADDR;

        dut.u_subsys.u_dmem.mem[PB_DIM_M] = 32'd2;
        dut.u_subsys.u_dmem.mem[PB_DIM_K] = 32'd2;
        dut.u_subsys.u_dmem.mem[PB_DIM_N] = 32'd2;

        dut.u_subsys.u_dmem.mem[PB_FLAGS] = 32'd0;
        dut.u_subsys.u_dmem.mem[PB_STATUS] = 32'd0;
        dut.u_subsys.u_dmem.mem[PB_DONE_COUNT] = 32'd0;


        // -------------------------------------------------
        // RESET SEQUENCE
        // -------------------------------------------------

        repeat (5) @(posedge clk_i);

        @(negedge clk_i);

        rst_ni = 1'b1;


        // -------------------------------------------------
        // START FIRMWARE COMMAND
        // -------------------------------------------------

        // The firmware polls PB_CMD.
        // Setting CMD=1 starts the operation.

        dut.u_subsys.u_dmem.mem[PB_CMD] = 32'd1;


        // -------------------------------------------------
        // TEST INFORMATION
        // -------------------------------------------------

        $display("");
        $display("========================================");
        $display("          SOC INTEGRATION TEST");
        $display("========================================");

        $display("ARRAY_SIZE = %0d", ARRAY_SIZE);
        $display("DATA_WIDTH = %0d", DATA_WIDTH);

        $display("");
        $display("Matrix A:");
        $display("1 2");
        $display("3 4");

        $display("");
        $display("Matrix B:");
        $display("5 6");
        $display("7 8");

        $display("");
        $display("Expected result:");
        $display("19 22");
        $display("43 50");

        $display("");
        $display("Firmware: mm_fw.hex");
        $display("Starting firmware and DMA...");

        $display("Progress interval: %0d cycles",
                 PROGRESS_INTERVAL);

        $display("Maximum cycles: %0d", MAX_CYCLES);


        // -------------------------------------------------
        // WAIT FOR FIRMWARE COMPLETION
        // -------------------------------------------------

        while (
            (dut.u_subsys.u_dmem.mem[PB_DONE_COUNT] !== 32'd1) &&
            (cycles < MAX_CYCLES)
        ) begin

            @(posedge clk_i);

            // Sample after sequential updates.
            #1;

            cycles = cycles + 1;

            if ((cycles % PROGRESS_INTERVAL) == 0) begin

                $display("");
                $display(
                    "[PROGRESS] Cycle=%0d / %0d | PC=%08h | INSTR=%08h",
                    cycles,
                    MAX_CYCLES,
                    dut.imem_addr,
                    dut.imem_rdata
                );

                $display(
                    "           CMD=%08h | STATUS=%08h | DONE_COUNT=%0d",
                    dut.u_subsys.u_dmem.mem[PB_CMD],
                    dut.u_subsys.u_dmem.mem[PB_STATUS],
                    dut.u_subsys.u_dmem.mem[PB_DONE_COUNT]
                );

            end

        end


        // -------------------------------------------------
        // WAIT FOR FINAL MEMORY UPDATES
        // -------------------------------------------------

        @(negedge clk_i);
        #1;


        // -------------------------------------------------
        // DISPLAY RESULTS
        // -------------------------------------------------

        $display("");
        $display("========================================");
        $display("              SOC RESULTS");
        $display("========================================");

        $display("Cycles: %0d", cycles);

        $display(
            "PC            = %08h",
            dut.imem_addr
        );

        $display(
            "PB_CMD        = %08h",
            dut.u_subsys.u_dmem.mem[PB_CMD]
        );

        $display(
            "PB_STATUS     = %08h",
            dut.u_subsys.u_dmem.mem[PB_STATUS]
        );

        $display(
            "PB_DONE_COUNT = %08h",
            dut.u_subsys.u_dmem.mem[PB_DONE_COUNT]
        );


        $display("");
        $display("Matrix A memory:");

        $display(
            "A = %08h",
            dut.u_subsys.u_dmem.mem[A_INDEX]
        );


        $display("");
        $display("Matrix B memory:");

        $display(
            "B = %08h",
            dut.u_subsys.u_dmem.mem[B_INDEX]
        );


        $display("");
        $display("Matrix C memory:");

        $display(
            "C = %08h",
            dut.u_subsys.u_dmem.mem[C_INDEX]
        );


        // -------------------------------------------------
        // TIMEOUT CHECK
        // -------------------------------------------------

        if (cycles >= MAX_CYCLES) begin

            $display("");
            $display("========================================");
            $display("            SOC TIMEOUT");
            $display("========================================");

            $display(
                "PC = %08h",
                dut.imem_addr
            );

            $display(
                "Instruction = %08h",
                dut.imem_rdata
            );

            $display(
                "CMD = %08h",
                dut.u_subsys.u_dmem.mem[PB_CMD]
            );

            $display(
                "STATUS = %08h",
                dut.u_subsys.u_dmem.mem[PB_STATUS]
            );

            $display(
                "DONE_COUNT = %08h",
                dut.u_subsys.u_dmem.mem[PB_DONE_COUNT]
            );

            $fatal(1, "SOC TEST FAILED: timeout");

        end


        // -------------------------------------------------
        // DMA STATUS CHECKS
        // -------------------------------------------------

        // DMA DONE bit must be set.
        if (
            dut.u_subsys.u_dmem.mem[PB_STATUS][1] !== 1'b1
        ) begin

            $fatal(
                1,
                "SOC TEST FAILED: DMA DONE bit not set"
            );

        end


        // DMA ERROR bit must remain clear.
        if (
            dut.u_subsys.u_dmem.mem[PB_STATUS][2] !== 1'b0
        ) begin

            $fatal(
                1,
                "SOC TEST FAILED: DMA ERROR bit set"
            );

        end


        // -------------------------------------------------
        // MATRIX RESULT CHECK
        // -------------------------------------------------

        if (
            dut.u_subsys.u_dmem.mem[C_INDEX] !== EXPECTED_C
        ) begin

            $display(
                "Expected C = %08h",
                EXPECTED_C
            );

            $fatal(
                1,
                "SOC TEST FAILED: incorrect matrix result"
            );

        end


        // -------------------------------------------------
        // FIRMWARE COMPLETION CHECKS
        // -------------------------------------------------

        if (
            dut.u_subsys.u_dmem.mem[PB_CMD] !== 32'd0
        ) begin

            $fatal(
                1,
                "SOC TEST FAILED: firmware did not clear command"
            );

        end


        if (
            dut.u_subsys.u_dmem.mem[PB_DONE_COUNT] !== 32'd1
        ) begin

            $fatal(
                1,
                "SOC TEST FAILED: DONE_COUNT incorrect"
            );

        end


        // -------------------------------------------------
        // PASS
        // -------------------------------------------------

        $display("");
        $display("========================================");
        $display("           SOC TEST PASSED!");
        $display("========================================");

        $display("");
        $display("CPU + DMA + MEMORY + ACCELERATOR");
        $display("Matrix multiplication verified.");

        $display("");

        $finish;

    end

endmodule
