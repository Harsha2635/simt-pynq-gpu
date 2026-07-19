//`timescale 1ns/1ps
//// ============================================================================
//// tb_core_divergence.v
////
//// Testbench for `core` focused on the divergence-stack / warp-done state
//// machine that is implemented DIRECTLY inside `core` (not in a submodule).
////
//// WHY STUBS ARE INCLUDED:
////   `core` instantiates warp_scheduler, instr_mem, reconvergence_pc_mem,
////   decoder, imm_gen, warp, and alu_block. Those sources weren't provided
////   here, so minimal stub versions are included below (tied to constants)
////   ONLY so this file compiles and elaborates standalone with iverilog.
////
////   The testbench does NOT rely on the stubs' behavior. Instead it uses
////   hierarchical `force`/`release` on core's internal nets (branch, opcode,
////   zero/positive/negative, present_warp_pc, reconverge_pc, divergent,
////   taken_mask, not_taken_mask) to directly exercise the divergence-stack
////   logic that lives in `core`'s always blocks. current_warp_id is left at
////   the stub's constant 0, which matches "only warp 0 active" throughout.
////
//// >>> IMPORTANT: if you compile this alongside your REAL warp_scheduler /
//// >>> instr_mem / decoder / imm_gen / warp / alu_block source files, DELETE
//// >>> the "STUB SUBMODULES" section below first, or you'll get duplicate
//// >>> module definition errors. <<<
////
//// RUN:
////   iverilog -g2012 -o sim_core tb_core_divergence.v
////   vvp sim_core
////   gtkwave core_tb.vcd
////
//// ASSUMED OPCODE ENCODING (from core's line_taken case statement):
////   4'b1001 = beq, 4'b1010 = blt, 4'b1011 = bge, 4'b1100 = bne
//// ============================================================================

//`define CHECK(msg, actual, expected) \
//    if ((actual) !== (expected)) begin \
//        $display("  [FAIL] %-45s expected=0x%0h got=0x%0h  (t=%0t)", msg, expected, actual, $time); \
//        errors = errors + 1; \
//    end else begin \
//        $display("  [PASS] %-45s = 0x%0h", msg, actual); \
//    end

//// ============================================================================
//// STUB SUBMODULES (see banner above)
//// ============================================================================

//module warp_scheduler #(parameter NUM_WARPS = 4) (
//    input  wire        clk,
//    input  wire        rst,
//    input  wire        mem_req,
//    input  wire        mem_done,
//    input  wire        halt,
//    input  wire [1:0]  warp_id_from_ms,
//    input  wire        warp_active [0:NUM_WARPS-1],
//    input  wire        pc_override_valid,
//    input  wire [7:0]  pc_override_data,
//    output wire [1:0]  warp_id_to_ms,
//    output wire [7:0]  present_warp_pc,
//    output wire [1:0]  current_warp_id
//);
//    assign warp_id_to_ms   = 2'b00;
//    assign present_warp_pc = 8'h00;
//    assign current_warp_id = 2'b00;   // TB only exercises warp 0 -> no forcing needed
//endmodule

//module instr_mem (
//    input  wire [7:0]  pc,
//    output wire [15:0] instr
//);
//    assign instr = 16'h0000;
//endmodule

//module reconvergence_pc_mem (
//    input  wire [7:0] pc,
//    output wire [7:0] reconvergence_pc
//);
//    assign reconvergence_pc = 8'h00;
//endmodule

//module decoder (
//    input  wire [15:0] instr,
//    output wire        mem_req,
//    output wire        halt,
//    output wire [3:0]  opcode,
//    output wire [3:0]  alu_control,
//    output wire        mem_write,
//    output wire        reg_we,
//    output wire        alu_src,
//    output wire        branch,
//    output wire [3:0]  A1,
//    output wire [3:0]  A2,
//    output wire [3:0]  A3,
//    output wire [3:0]  imm
//);
//    assign mem_req     = 1'b0;
//    assign halt        = 1'b0;
//    assign opcode      = 4'h0;
//    assign alu_control = 4'h0;
//    assign mem_write   = 1'b0;
//    assign reg_we      = 1'b0;
//    assign alu_src     = 1'b0;
//    assign branch      = 1'b0;
//    assign A1 = 4'h0; assign A2 = 4'h0; assign A3 = 4'h0;
//    assign imm = 4'h0;
//endmodule

//module imm_gen (
//    input  wire [3:0] imm,
//    output wire [7:0] imm_out
//);
//    assign imm_out = 8'h00;
//endmodule

//module warp #(parameter WARP_ID = 0) (
//    input  wire        clk,
//    input  wire        reset,
//    input  wire [3:0]  A1,
//    input  wire [3:0]  A2,
//    input  wire [3:0]  A3,
//    input  wire        reg_we,
//    input  wire [1:0]  current_warp_id,
//    input  wire [7:0]  alu_result [0:15],
//    input  wire        lw_ready,
//    input  wire [1:0]  lw_warp_id,
//    input  wire [3:0]  lw_dest_in,
//    input  wire [7:0]  lw_data_in [0:15],
//    input  wire [15:0] lw_active_mask_in,
//    input  wire [15:0] active_mask,
//    output wire [7:0]  RS1 [0:15],
//    output wire [7:0]  RS2 [0:15]
//);
//    genvar gi;
//    generate
//        for (gi = 0; gi < 16; gi = gi + 1) begin : tie_off
//            assign RS1[gi] = 8'h00;
//            assign RS2[gi] = 8'h00;
//        end
//    endgenerate
//endmodule

//module alu_block (
//    input  wire [7:0]  RS1_warps [0:3][0:15],
//    input  wire [7:0]  RS2_warps [0:3][0:15],
//    input  wire [1:0]  current_warp_id,
//    input  wire [3:0]  alu_control,
//    input  wire        alu_src,
//    input  wire [7:0]  imm,
//    output wire [7:0]  alu_result [0:15],
//    output wire [15:0] zero,
//    output wire [15:0] positive,
//    output wire [15:0] negative
//);
//    genvar gi;
//    generate
//        for (gi = 0; gi < 16; gi = gi + 1) begin : tie_off
//            assign alu_result[gi] = 8'h00;
//        end
//    endgenerate
//    assign zero     = 16'h0000;
//    assign positive = 16'h0000;
//    assign negative = 16'h0000;
//endmodule

//// ============================================================================
//// TESTBENCH
//// ============================================================================
//module tb_core_divergence;

//    localparam NUM_WARPS   = 4;
//    localparam NUM_THREADS = 16;

//    // ---- DUT I/O ----
//    reg clk;
//    reg reset;

//    reg        mem_done;
//    reg [1:0]  warp_id_from_ms;
//    reg [3:0]  lw_dest_in;
//    reg [7:0]  lw_data_in [0:NUM_THREADS-1];
//    reg        lw_ready;
//    reg [1:0]  lw_warp_id;
//    reg [15:0] lw_active_mask_in;

//    wire        mem_req;
//    wire        mem_write;
//    wire [1:0]  warp_id_to_ms;
//    wire [7:0]  alu_result [0:NUM_THREADS-1];
//    wire [7:0]  rs2_out    [0:NUM_THREADS-1];
//    wire [3:0]  lw_dest_out;

//    reg        warp_start            [0:NUM_WARPS-1];
//    reg        warp_reset            [0:NUM_WARPS-1];
//    reg [7:0]  warp_id               [0:NUM_WARPS-1];
//    reg [15:0] warp_active_mask_init [0:NUM_WARPS-1];

//    wire        warp_done [0:NUM_WARPS-1];
//    wire [15:0] current_active_mask;

//    integer errors;
//    integer i;

//    // ---- DUT instantiation ----
//    core #(.NUM_WARPS(NUM_WARPS), .NUM_THREADS(NUM_THREADS)) dut (
//        .clk(clk),
//        .reset(reset),
//        .mem_done(mem_done),
//        .warp_id_from_ms(warp_id_from_ms),
//        .lw_dest_in(lw_dest_in),
//        .lw_data_in(lw_data_in),
//        .lw_ready(lw_ready),
//        .lw_warp_id(lw_warp_id),
//        .lw_active_mask_in(lw_active_mask_in),
//        .mem_req(mem_req),
//        .mem_write(mem_write),
//        .warp_id_to_ms(warp_id_to_ms),
//        .alu_result(alu_result),
//        .rs2_out(rs2_out),
//        .lw_dest_out(lw_dest_out),
//        .warp_start(warp_start),
//        .warp_reset(warp_reset),
//        .warp_id(warp_id),
//        .warp_active_mask_init(warp_active_mask_init),
//        .warp_done(warp_done),
//        .current_active_mask(current_active_mask)
//    );

//    // ---- clock ----
//    initial clk = 0;
//    always #5 clk = ~clk;

//    // ---- waves ----
//    initial begin
//        $dumpfile("core_tb.vcd");
//        $dumpvars(0, tb_core_divergence);
//    end

//    // ---- main sequence ----
//    initial begin
//        errors = 0;

//        // default all inputs
//        reset = 1;
//        mem_done = 0;
//        warp_id_from_ms = 2'b00;
//        lw_dest_in = 4'h0;
//        lw_ready = 0;
//        lw_warp_id = 2'b00;
//        lw_active_mask_in = 16'h0000;
//        for (i = 0; i < NUM_THREADS; i = i + 1)
//            lw_data_in[i] = 8'h00;
//        for (i = 0; i < NUM_WARPS; i = i + 1) begin
//            warp_start[i] = 0;
//            warp_reset[i] = 0;
//            warp_id[i] = 8'h00;
//            warp_active_mask_init[i] = 16'h0000;
//        end

//        repeat (3) @(posedge clk);
//        reset = 0;
//        @(negedge clk);

//        $display("\n=== TEST 1: warp0 start via dispatcher ===");
//        warp_id[0] = 8'd0;
//        warp_active_mask_init[0] = 16'hFFFF;
//        warp_start[0] = 1;
//        @(posedge clk); #1;
//        `CHECK("dut.warp_active[0] after start", dut.warp_active[0], 1'b1)
//        `CHECK("current_active_mask after start", current_active_mask, 16'hFFFF)
//        `CHECK("dut.sp[0] after start", dut.sp[0], 3'd0)
//        @(negedge clk);
//        warp_start[0] = 0;

//        $display("\n=== TEST 2: divergent branch (push) ===");
//        // beq, low 8 threads "equal" (taken), high 8 threads not -> divergent
//        force dut.present_warp_pc = 8'd5;
//        force dut.reconverge_pc   = 8'd10;
//        force dut.opcode          = 4'b1001; // beq
//        force dut.branch          = 1'b1;
//        force dut.zero            = 16'h00FF;
//        @(posedge clk); #1;
//        `CHECK("dut.sp[0] after push", dut.sp[0], 3'd1)
//        `CHECK("pending_mask_stack[0][0] (not-taken saved)", dut.pending_mask_stack[0][0], 16'hFF00)
//        `CHECK("parent_mask_stack[0][0] (pre-branch mask)",  dut.parent_mask_stack[0][0],  16'hFFFF)
//        `CHECK("pending_pc_stack[0][0] (pc+1)",              dut.pending_pc_stack[0][0],   8'd6)
//        `CHECK("reconverge_pc_stack[0][0]",                  dut.reconverge_pc_stack[0][0],8'd10)
//        `CHECK("second_path_stack[0][0]",                    dut.second_path_stack[0][0],  1'b0)
//        `CHECK("pc_override_valid on divergent branch",      dut.pc_override_valid,        1'b1)
//        `CHECK("pc_override_data == branch_target_pc",       dut.pc_override_data,         8'd5)
//        `CHECK("current_active_mask now taken path",         current_active_mask,          16'h00FF)

//        release dut.branch;
//        release dut.opcode;
//        release dut.zero;

//        $display("\n=== TEST 3: reconvergence, first hit (switch to pending path) ===");
//        force dut.present_warp_pc = 8'd10; // == reconverge_pc_stack[0][0]
//        @(posedge clk); #1;
//        `CHECK("current_active_mask == pending (not-taken) path", current_active_mask, 16'hFF00)
//        `CHECK("second_path_stack[0][0] set",                     dut.second_path_stack[0][0], 1'b1)
//        `CHECK("dut.sp[0] unchanged (not popped yet)",            dut.sp[0], 3'd1)
//        `CHECK("pc_override_data == pending_pc_stack[0][0]",      dut.pc_override_data, 8'd6)
//        `CHECK("pc_override_valid",                               dut.pc_override_valid, 1'b1)

//        $display("\n=== TEST 4: reconvergence, second hit (pop, restore parent mask) ===");
//        // still at reconverge pc: second path has finished executing
//        @(posedge clk); #1;
//        `CHECK("current_active_mask restored to parent",     current_active_mask, 16'hFFFF)
//        `CHECK("dut.sp[0] popped back to 0",                 dut.sp[0], 3'd0)
//        `CHECK("pc_override_data == reconverge_pc_stack",    dut.pc_override_data, 8'd10)

//        release dut.present_warp_pc;
//        release dut.reconverge_pc;

//        $display("\n=== TEST 5: halt -> warp_done ===");
//        @(negedge clk);
//        force dut.halt = 1'b1;
//        @(posedge clk); #1;
//        `CHECK("warp_done[0] asserted",           warp_done[0], 1'b1)
//        `CHECK("dut.warp_active[0] cleared",      dut.warp_active[0], 1'b0)
//        `CHECK("current_active_mask cleared",     current_active_mask, 16'h0000)
//        `CHECK("dut.sp[0] cleared",                dut.sp[0], 3'd0)
//        @(negedge clk);
//        release dut.halt;

//        $display("\n=== TEST 6: warp_reset takes priority mid-execution ===");
//        warp_id[0] = 8'd0;
//        warp_active_mask_init[0] = 16'hFFFF;
//        warp_start[0] = 1;
//        @(posedge clk); #1;
//        warp_start[0] = 0;
//        `CHECK("warp_active[0] re-started", dut.warp_active[0], 1'b1)
//        @(negedge clk);
//        warp_reset[0] = 1;
//        @(posedge clk); #1;
//        `CHECK("warp_active[0] cleared by warp_reset", dut.warp_active[0], 1'b0)
//        @(negedge clk);
//        warp_reset[0] = 0;

//        $display("\n=== TEST 7: divergence-stack overflow (known risk: sp is only 3 bits) ===");
//        // Restart warp0
//        warp_id[0] = 8'd0;
//        warp_active_mask_init[0] = 16'hFFFF;
//        warp_start[0] = 1;
//        @(posedge clk); #1;
//        warp_start[0] = 0;

//        // Bypass taken_mask/not_taken_mask/divergent computation directly so we
//        // can push repeatedly regardless of how far the real active mask has
//        // shrunk. This isolates the stack-pointer/overflow behavior itself.
//        force dut.branch        = 1'b1;
//        force dut.divergent      = 1'b1;
//        force dut.taken_mask     = 16'h00FF;
//        force dut.not_taken_mask = 16'hFF00;
//        force dut.present_warp_pc = 8'd5;
//        force dut.reconverge_pc   = 8'd10;

//        for (i = 0; i < 9; i = i + 1) begin
//            @(posedge clk); #1;
//            $display("  push #%0d -> sp[0] = %0d (index written = %0d)",
//                      i+1, dut.sp[0], (dut.sp[0] == 0) ? 7 : dut.sp[0]-1);
//        end

//        // 9 pushes into a 3-bit pointer (depth 8, valid indices 0..7):
//        // push #8 wraps sp back to 0 with NO full/empty guard in the RTL.
//        // push #9 then silently overwrites index 0 -- the same slot TEST 2
//        // would have used -- corrupting whatever frame was stored there.
//        if (dut.sp[0] === 3'd1) begin
//            $display("  [CONFIRMED BUG] sp wrapped after 8 pushes and push #9 silently");
//            $display("                  overwrote stack index 0 -- no overflow protection.");
//        end else begin
//            $display("  [UNEXPECTED] sp[0] = %0d after 9 pushes -- re-check assumptions.", dut.sp[0]);
//            errors = errors + 1;
//        end

//        release dut.branch;
//        release dut.divergent;
//        release dut.taken_mask;
//        release dut.not_taken_mask;
//        release dut.present_warp_pc;
//        release dut.reconverge_pc;

//        $display("\n=========================================");
//        if (errors == 0)
//            $display("ALL CHECKS PASSED");
//        else
//            $display("%0d CHECK(S) FAILED", errors);
//        $display("=========================================\n");

//        $finish;
//    end

//endmodule