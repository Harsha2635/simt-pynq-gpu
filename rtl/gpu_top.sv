module gpu_top #(
    parameter NUM_CORES   = 2,
    parameter NUM_WARPS   = 4,
    parameter NUM_THREADS = 16
)(
    input clk,
    input rst,

    input       start,
    input [15:0] global_thread_count,

    input  [7:0] mem_rdata,
    output [7:0] mem_addr,
    output [7:0] mem_wdata,
    output       mem_write,

    output done
);

    // ---------------------------------------------------------
    // Dispatcher --- Core
    // ---------------------------------------------------------

    wire       warp_start       [0:NUM_CORES-1][0:NUM_WARPS-1];
    wire       warp_reset       [0:NUM_CORES-1][0:NUM_WARPS-1];
    wire [12:0] warp_id          [0:NUM_CORES-1][0:NUM_WARPS-1];
    wire [15:0]warp_active_mask [0:NUM_CORES-1][0:NUM_WARPS-1];

    wire       warp_done        [0:NUM_CORES-1][0:NUM_WARPS-1];

    dispatcher #(
        .NUM_CORES(NUM_CORES),
        .NUM_WARPS(NUM_WARPS),
        .NUM_THREADS(NUM_THREADS)
    ) dispatcher_inst (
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

    // ---------------------------------------------------------
    // Core <-> Memory Scheduler
    // ---------------------------------------------------------

    wire       mem_req         [0:NUM_CORES-1];
    wire       mem_write_core  [0:NUM_CORES-1];

    wire [1:0] warp_id_to_ms   [0:NUM_CORES-1];
    wire [1:0] warp_id_from_ms [0:NUM_CORES-1];

    wire       mem_done        [0:NUM_CORES-1];

    wire [3:0] lw_dest_out     [0:NUM_CORES-1];
    wire [3:0] lw_dest_in      [0:NUM_CORES-1];

    wire [1:0] lw_warp_id      [0:NUM_CORES-1];
    wire       lw_ready        [0:NUM_CORES-1];

    wire [15:0] lw_active_mask_out [0:NUM_CORES-1];
    wire [15:0] current_active_mask[0:NUM_CORES-1];

    // [core][thread]
    wire [7:0] alu_result  [0:NUM_CORES-1][0:NUM_THREADS-1];
    wire [7:0] rs2_out     [0:NUM_CORES-1][0:NUM_THREADS-1];
    wire [7:0] lw_data_out [0:NUM_CORES-1][0:NUM_THREADS-1];

    // ---------------------------------------------------------
    // Core Instances
    // ---------------------------------------------------------

    genvar c;

    generate
        for(c = 0; c < NUM_CORES; c = c + 1) begin : CORE_GEN

            core #(
                .NUM_WARPS(NUM_WARPS),
                .NUM_THREADS(NUM_THREADS)
            ) core_inst (

                .clk(clk),
                .reset(rst),

                // From Memory Scheduler
                .mem_done(mem_done[c]),
                .warp_id_from_ms(warp_id_from_ms[c]),

                .lw_dest_in(lw_dest_in[c]),
                .lw_data_in(lw_data_out[c]),
                .lw_ready(lw_ready[c]),
                .lw_warp_id(lw_warp_id[c]),
                .lw_active_mask_in(lw_active_mask_out[c]),

                // To Memory Scheduler
                .mem_req(mem_req[c]),
                .mem_write(mem_write_core[c]),
                .warp_id_to_ms(warp_id_to_ms[c]),

                .alu_result(alu_result[c]),
                .rs2_out(rs2_out[c]),
                .lw_dest_out(lw_dest_out[c]),

                // Dispatcher Interface
                .warp_start(warp_start[c]),
                .warp_reset(warp_reset[c]),
                .warp_id(warp_id[c]),
                .warp_active_mask_init(warp_active_mask[c]),

                .warp_done(warp_done[c]),

                .current_active_mask(current_active_mask[c])
            );

        end
    endgenerate

    // ---------------------------------------------------------
    // Memory Scheduler
    // ---------------------------------------------------------

    mem_scheduler #(
        .NUM_CORES(NUM_CORES),
        .NUM_WARPS(NUM_WARPS),
        .NUM_THREADS(NUM_THREADS)
    ) ms_inst (

        .clk(clk),
        .rst(rst),

        // Requests from cores
        .mem_write_in(mem_write_core),
        .mem_req(mem_req),

        .active_mask(current_active_mask),

        .warp_id_from_ws(warp_id_to_ms),

        .addr_in(alu_result),
        .sw_data_in(rs2_out),

        .lw_dest_in(lw_dest_out),

        // Responses to cores
        .mem_done(mem_done),
        .warp_id_to_ws(warp_id_from_ms),

        .lw_dest_out(lw_dest_in),
        .lw_active_mask_out(lw_active_mask_out),

        .lw_data_out(lw_data_out),

        .lw_warp_id(lw_warp_id),
        .lw_ready(lw_ready),

        // External memory
        .lw_data_in(mem_rdata),

        .addr_out(mem_addr),
        .sw_data_out(mem_wdata),
        .mem_write(mem_write)
    );

endmodule