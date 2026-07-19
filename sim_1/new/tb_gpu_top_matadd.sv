`timescale 1ns/1ps

module tb_gpu_top_matadd;

    // -----------------------------------------------------------
    // Parameters (must match gpu_top instance below)
    // -----------------------------------------------------------
    localparam NUM_CORES   = 2;
    localparam NUM_WARPS   = 4;
    localparam NUM_THREADS = 16;

    // -----------------------------------------------------------
    // DUT I/O
    // -----------------------------------------------------------
    reg clk;
    reg rst;

    reg         start;
    reg [15:0]  global_thread_count;

    reg  [7:0] mem_rdata;      // Memory -> GPU
    wire [7:0] mem_addr;       // GPU -> Memory
    wire [7:0] mem_wdata;      // GPU -> Memory
    wire       mem_write;

    wire done;

    // -----------------------------------------------------------
    // DUT
    // -----------------------------------------------------------
    gpu_top #(
        .NUM_CORES  (NUM_CORES),
        .NUM_WARPS  (NUM_WARPS),
        .NUM_THREADS(NUM_THREADS)
    ) dut (
        .clk(clk),
        .rst(rst),

        .start(start),
        .global_thread_count(global_thread_count),

        .mem_rdata(mem_rdata),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_write(mem_write),

        .done(done)
    );

    // -----------------------------------------------------------
    // Simple synchronous memory (256 x 8)
    // Read latency = 1 cycle
    // -----------------------------------------------------------
    reg [7:0] data_mem [0:255];

    integer i;

    always @(posedge clk) begin
        // synchronous write
        if (mem_write)
            data_mem[mem_addr] <= mem_wdata;

        // synchronous read (1-cycle latency)
        mem_rdata <= data_mem[mem_addr];
    end

    // -----------------------------------------------------------
    // Clock generation
    // -----------------------------------------------------------
    always #5 clk = ~clk;

    // -----------------------------------------------------------
    // Stimulus
    // -----------------------------------------------------------
    initial begin

        $dumpfile("tb_gpu_top_matadd.vcd");
        $dumpvars(0, tb_gpu_top_matadd);

        clk  = 0;
        rst  = 1;
        start = 0;
        mem_rdata = 0;

        global_thread_count = 16'd8;

        // Clear memory
        for(i = 0; i < 256; i = i + 1)
            data_mem[i] = 8'd0;

        // Matrix A
        data_mem[0] = 8'd1;
        data_mem[1] = 8'd2;
        data_mem[2] = 8'd3;
        data_mem[3] = 8'd4;
        data_mem[4] = 8'd5;
        data_mem[5] = 8'd6;
        data_mem[6] = 8'd7;
        data_mem[7] = 8'd8;

        // Matrix B
        data_mem[8]  = 8'd10;
        data_mem[9]  = 8'd20;
        data_mem[10] = 8'd30;
        data_mem[11] = 8'd40;
        data_mem[12] = 8'd50;
        data_mem[13] = 8'd60;
        data_mem[14] = 8'd70;
        data_mem[15] = 8'd80;

        // Result memory
        for(i = 16; i < 24; i = i + 1)
            data_mem[i] = 8'd0;

        //--------------------------------------------------------
        // Reset
        //--------------------------------------------------------
        repeat(5) @(posedge clk);

        rst <= 0;

        @(posedge clk);

        //--------------------------------------------------------
        // Start pulse
        //--------------------------------------------------------
        start <= 1;
        @(posedge clk);
        start <= 1;

        //--------------------------------------------------------
        // Wait for completion
        //--------------------------------------------------------
        fork
            begin
                wait(done);
                $display("[%0t] DONE asserted.", $time);
            end

            begin
                #100000;
                $display("[%0t] ERROR: Timeout waiting for DONE.", $time);
                $finish;
            end
        join_any
        disable fork;

        @(posedge clk);

        //--------------------------------------------------------
        // Print results
        //--------------------------------------------------------
        $display("");
        $display("---------------------------------------------");
        $display(" idx |   A   |   B   |  C(got)  | C(expected)");
        $display("---------------------------------------------");

        for(i = 0; i < 8; i = i + 1) begin
            $display(" %0d   | %3d | %3d | %3d | %3d",
                     i,
                     data_mem[i],
                     data_mem[i+8],
                     data_mem[i+16],
                     data_mem[i] + data_mem[i+8]);
        end

        $display("---------------------------------------------");

        //--------------------------------------------------------
        // Check results
        //--------------------------------------------------------
        begin : CHECK_RESULTS

            integer errors;

            errors = 0;

            for(i = 0; i < 8; i = i + 1) begin
                if(data_mem[i+16] !== (data_mem[i] + data_mem[i+8])) begin
                    errors = errors + 1;
                    $display("Mismatch[%0d] : got=%0d expected=%0d",
                             i,
                             data_mem[i+16],
                             data_mem[i] + data_mem[i+8]);
                end
            end

            if(errors == 0)
                $display("\nTEST PASSED\n");
            else
                $display("\nTEST FAILED (%0d mismatches)\n", errors);

        end

        $finish;

    end

endmodule