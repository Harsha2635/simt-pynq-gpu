`timescale 1ns/1ps

module tb_gpu_top_matmul;

    // -----------------------------------------------------------
    // Parameters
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

    reg  [7:0] mem_rdata;
    wire [7:0] mem_addr;
    wire [7:0] mem_wdata;
    wire       mem_write;

    wire done;

    // -----------------------------------------------------------
    // DUT
    // -----------------------------------------------------------
    gpu_top #(
        .NUM_CORES(NUM_CORES),
        .NUM_WARPS(NUM_WARPS),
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
    // Simple synchronous memory
    // -----------------------------------------------------------
    reg [7:0] data_mem [0:255];

    integer i;

    always @(posedge clk) begin
        // Write
        if(mem_write)
            data_mem[mem_addr] <= mem_wdata;

        // Read (1-cycle latency)
        mem_rdata <= data_mem[mem_addr];
    end

    // -----------------------------------------------------------
    // Clock
    // -----------------------------------------------------------
    always #5 clk = ~clk;

    // -----------------------------------------------------------
    // Expected values
    // -----------------------------------------------------------
    reg [15:0] exp0, exp1, exp2, exp3;
    integer errors;

    // -----------------------------------------------------------
    // Stimulus
    // -----------------------------------------------------------
    initial begin

        $dumpfile("tb_gpu_top_matmul.vcd");
        $dumpvars(0, tb_gpu_top_matmul);

        clk   = 0;
        rst   = 1;
        start = 0;
        mem_rdata = 0;

        // Four output elements
        global_thread_count = 16'd4;

        //--------------------------------------------------------
        // Initialize memory
        //--------------------------------------------------------
        for(i=0;i<256;i=i+1)
            data_mem[i] = 0;

        //--------------------------------------------------------
        // Matrix A
        // Address 0-3
        //
        // 1 2
        // 3 4
        //--------------------------------------------------------
        data_mem[0] = 8'd1;
        data_mem[1] = 8'd2;
        data_mem[2] = 8'd3;
        data_mem[3] = 8'd4;

        //--------------------------------------------------------
        // Matrix B
        // Address 4-7
        //
        // 5 6
        // 7 8
        //--------------------------------------------------------
        data_mem[4] = 8'd5;
        data_mem[5] = 8'd6;
        data_mem[6] = 8'd7;
        data_mem[7] = 8'd8;

        //--------------------------------------------------------
        // Result Matrix C
        // Address 8-11
        //--------------------------------------------------------
        for(i=8;i<12;i=i+1)
            data_mem[i] = 0;

        //--------------------------------------------------------
        // Expected Results
        //--------------------------------------------------------
        exp0 = data_mem[0]*data_mem[4] + data_mem[1]*data_mem[6];
        exp1 = data_mem[0]*data_mem[5] + data_mem[1]*data_mem[7];
        exp2 = data_mem[2]*data_mem[4] + data_mem[3]*data_mem[6];
        exp3 = data_mem[2]*data_mem[5] + data_mem[3]*data_mem[7];

        //--------------------------------------------------------
        // Reset
        //--------------------------------------------------------
        repeat(5) @(posedge clk);

        rst <= 0;

        @(posedge clk);

        //--------------------------------------------------------
        // Start Pulse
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
        // Print Matrices
        //--------------------------------------------------------
        $display("\n====================================");
        $display("Matrix A");
        $display("%3d %3d", data_mem[0], data_mem[1]);
        $display("%3d %3d", data_mem[2], data_mem[3]);

        $display("\nMatrix B");
        $display("%3d %3d", data_mem[4], data_mem[5]);
        $display("%3d %3d", data_mem[6], data_mem[7]);

        $display("\nResult Matrix (GPU)");
        $display("%3d %3d", data_mem[8],  data_mem[9]);
        $display("%3d %3d", data_mem[10], data_mem[11]);

        $display("\nExpected Matrix");
        $display("%3d %3d", exp0, exp1);
        $display("%3d %3d", exp2, exp3);
        $display("====================================");

        //--------------------------------------------------------
        // Verify
        //--------------------------------------------------------
        errors = 0;

        if(data_mem[8] !== exp0[7:0]) begin
            errors = errors + 1;
            $display("Mismatch C00 : got=%0d expected=%0d",
                     data_mem[8], exp0);
        end

        if(data_mem[9] !== exp1[7:0]) begin
            errors = errors + 1;
            $display("Mismatch C01 : got=%0d expected=%0d",
                     data_mem[9], exp1);
        end

        if(data_mem[10] !== exp2[7:0]) begin
            errors = errors + 1;
            $display("Mismatch C10 : got=%0d expected=%0d",
                     data_mem[10], exp2);
        end

        if(data_mem[11] !== exp3[7:0]) begin
            errors = errors + 1;
            $display("Mismatch C11 : got=%0d expected=%0d",
                     data_mem[11], exp3);
        end

        if(errors == 0)
            $display("\n********** TEST PASSED **********\n");
        else
            $display("\n********** TEST FAILED (%0d mismatches) **********\n", errors);

        $finish;

    end

endmodule