`timescale 1ns/1ps

module tb_warp_scheduler;

    parameter NUM_WARPS = 4;

    reg clk;
    reg rst;

    reg mem_req;
    reg mem_done;
    reg halt;

    reg [1:0] warp_id_from_ms;
    reg [NUM_WARPS-1:0] warp_active;

    reg pc_override_valid;
    reg [7:0] pc_override_data;

    wire [1:0] warp_id_to_ms;
    wire [7:0] present_warp_pc;
    wire [1:0] current_warp_id;

    //---------------------------------------------
    // DUT
    //---------------------------------------------
    warp_scheduler #(
        .NUM_WARPS(NUM_WARPS)
    ) dut (
        .clk(clk),
        .rst(rst),
        .mem_req(mem_req),
        .mem_done(mem_done),
        .halt(halt),
        .warp_id_from_ms(warp_id_from_ms),
        .warp_active(warp_active),
        .pc_override_valid(pc_override_valid),
        .pc_override_data(pc_override_data),
        .warp_id_to_ms(warp_id_to_ms),
        .present_warp_pc(present_warp_pc),
        .current_warp_id(current_warp_id)
    );

    //---------------------------------------------
    // Clock
    //---------------------------------------------
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    //---------------------------------------------
    // Monitor
    //---------------------------------------------
    initial begin
        $display("----------------------------------------------------------");
        $display("Time\tState");
        $monitor("%0t\tCurrentWarp=%0d  PC=%0d  mem_req=%b mem_done=%b halt=%b",
                 $time,
                 current_warp_id,
                 present_warp_pc,
                 mem_req,
                 mem_done,
                 halt);
    end

    //---------------------------------------------
    // Stimulus
    //---------------------------------------------
    initial begin

        rst = 1;
        mem_req = 0;
        mem_done = 0;
        halt = 0;
        warp_id_from_ms = 0;
        pc_override_valid = 0;
        pc_override_data = 0;

        // Activate all warps
        warp_active[0] = 1;
        warp_active[1] = 1;
        warp_active[2] = 1;
        warp_active[3] = 1;

        //-----------------------------------------
        // Reset
        //-----------------------------------------
        #20;
        rst = 0;

        //-----------------------------------------
        // Execute two normal instructions
        //-----------------------------------------
        @(posedge clk);
        @(posedge clk);

        //-----------------------------------------
        // Branch
        //-----------------------------------------
        @(posedge clk);
        pc_override_valid = 1;
        pc_override_data  = 8'd25;

        @(posedge clk);
        pc_override_valid = 0;

        //-----------------------------------------
        // Memory request from Warp0
        //-----------------------------------------
        @(posedge clk);
        mem_req = 1;

        @(posedge clk);
        mem_req = 0;

        //-----------------------------------------
        // Let Warp1 execute
        //-----------------------------------------
        repeat(3)
            @(posedge clk);

        //-----------------------------------------
        // Memory completed for Warp0
        //-----------------------------------------
        @(posedge clk);
        warp_id_from_ms = 0;
        mem_done = 1;

        @(posedge clk);
        mem_done = 0;

        //-----------------------------------------
        // Halt current warp
        //-----------------------------------------
        @(posedge clk);
        halt = 1;

        @(posedge clk);
        halt = 0;

        //-----------------------------------------
        // Execute few more cycles
        //-----------------------------------------
        repeat(8)
            @(posedge clk);

        //-----------------------------------------
        // Finish
        //-----------------------------------------
        $finish;

    end
    
    //---------------------------------------------
    // VCD Dump
    //---------------------------------------------
    initial begin
        $dumpfile("warp_scheduler.vcd");
        $dumpvars(0, tb_warp_scheduler);
    end

endmodule