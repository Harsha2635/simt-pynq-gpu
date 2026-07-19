`timescale 1ns/1ps

module tb_dispatcher;

parameter NUM_CORES   = 2;
parameter NUM_WARPS   = 4;
parameter NUM_THREADS = 16;

reg clk;
reg rst;
reg start;
reg [15:0] global_thread_count;

reg warp_done [0:NUM_CORES-1][0:NUM_WARPS-1];

wire warp_start [0:NUM_CORES-1][0:NUM_WARPS-1];
wire warp_reset [0:NUM_CORES-1][0:NUM_WARPS-1];
wire [12:0] warp_id [0:NUM_CORES-1][0:NUM_WARPS-1];
wire [15:0] warp_active_mask [0:NUM_CORES-1][0:NUM_WARPS-1];

wire done;

integer i,j;

dispatcher #(
    .NUM_CORES(NUM_CORES),
    .NUM_WARPS(NUM_WARPS),
    .NUM_THREADS(NUM_THREADS)
) dut (
    .clk(clk),
    .rst(rst),
    .start(start),
    .global_thread_count(global_thread_count),
    .warp_done(warp_done),
    .warp_start(warp_start),
    .warp_reset(warp_reset),
    .warp_id(warp_id),
    .warp_active_mask(warp_active_mask),
    .done(done)
);

//////////////////////////////////////////////////////////////
// Clock
//////////////////////////////////////////////////////////////

always #5 clk = ~clk;

//////////////////////////////////////////////////////////////
// VCD
//////////////////////////////////////////////////////////////

initial begin
    $dumpfile("dispatcher.vcd");
    $dumpvars(0,tb_dispatcher);
end

//////////////////////////////////////////////////////////////
// Stimulus
//////////////////////////////////////////////////////////////

initial begin

    clk = 0;
    rst = 1;
    start = 0;
    global_thread_count = 0;

    for(i=0;i<NUM_CORES;i=i+1)
        for(j=0;j<NUM_WARPS;j=j+1)
            warp_done[i][j] = 0;

    #20;
    rst = 0;

    #10;

    //----------------------------------------------------
    // Dispatch 500 threads
    //----------------------------------------------------
    global_thread_count = 16'd500;
    start = 1;

    wait(done);

    $display("\n==========================================");
    $display("Kernel Finished Successfully");
    $display("==========================================\n");

    #50;
    $finish;

end

//////////////////////////////////////////////////////////////
// Automatic Warp Completion
//////////////////////////////////////////////////////////////

genvar c,w;

generate
for(c=0;c<NUM_CORES;c=c+1) begin : CORE_GEN

    for(w=0;w<NUM_WARPS;w=w+1) begin : WARP_GEN

        initial begin
            forever begin

                @(posedge warp_start[c][w]);

                $display("[%0t] START  Core=%0d Slot=%0d WarpID=%0d Mask=%h",
                    $time,
                    c,
                    w,
                    warp_id[c][w],
                    warp_active_mask[c][w]);

                #40;
                warp_done[c][w] = 1;

                #10;
                warp_done[c][w] = 0;

                $display("[%0t] DONE   Core=%0d Slot=%0d WarpID=%0d",
                    $time,
                    c,
                    w,
                    warp_id[c][w]);

            end
        end

    end

end
endgenerate

//////////////////////////////////////////////////////////////
// Monitor
//////////////////////////////////////////////////////////////

always @(posedge clk) begin

    if(done)
        $display("[%0t] Dispatcher DONE asserted.",$time);

end

endmodule