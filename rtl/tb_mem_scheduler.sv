`timescale 1ns/1ps
//=============================================================================
// tb_mem_scheduler.sv
//
// Self-checking testbench for mem_scheduler.
//
// Strategy
// --------
// * A behavioral single-port "real" memory sits where the actual physical
//   memory would be. It is driven ONLY by the DUT's real bus
//   (addr_out / sw_data_out / mem_write / lw_data_in), so it exercises the
//   DUT's write path for real.
// * A separate "golden" model is updated by the testbench itself, at the
//   moment a store is issued, using exactly the data/addr/mask the TB
//   told the DUT to write. This is the independent reference used to
//   check loads, so a bug that corrupts data on the way to/from the real
//   memory (wrong lane, wrong address, wrong core routing, etc.) will be
//   caught instead of silently matching a self-referential model.
// * mem_req is driven as a single-cycle pulse (handshake-style), which is
//   how the warp scheduler is expected to request service.
//
// Run:
//   iverilog -g2012 -o sim mem_scheduler.sv tb_mem_scheduler.sv
//   vvp sim
//   gtkwave mem_scheduler_tb.vcd
//=============================================================================
module tb_mem_scheduler;

  localparam NUM_CORES   = 2;
  localparam NUM_WARPS   = 4;
  localparam NUM_THREADS = 16;
  localparam DATA_WIDTH  = 8;
  localparam ADDR_WIDTH  = 8;
  localparam QUEUE_LEN   = 8;
  localparam CLK_PERIOD  = 10;

  // ---------------------------------------------------------------------
  // DUT I/O
  // ---------------------------------------------------------------------
  reg clk, rst;

  reg                     mem_write_in [0:NUM_CORES-1];
  reg  [NUM_THREADS-1:0]  active_mask  [0:NUM_CORES-1];
  reg  [ADDR_WIDTH-1:0]   addr_in      [0:NUM_CORES-1][0:NUM_THREADS-1];
  reg  [DATA_WIDTH-1:0]   sw_data_in   [0:NUM_CORES-1][0:NUM_THREADS-1];

  wire [DATA_WIDTH-1:0]   lw_data_out  [0:NUM_CORES-1][0:NUM_THREADS-1];
  wire                    mem_write;

  reg                     mem_req         [0:NUM_CORES-1];
  reg  [1:0]              warp_id_from_ws [0:NUM_CORES-1];

  wire                    mem_done      [0:NUM_CORES-1];
  wire [1:0]              warp_id_to_ws [0:NUM_CORES-1];
  reg  [3:0]              lw_dest_in    [0:NUM_CORES-1];
  wire [3:0]              lw_dest_out   [0:NUM_CORES-1];
  wire [15:0]             lw_active_mask_out [0:NUM_CORES-1];

  wire [DATA_WIDTH-1:0]   lw_data_in;
  wire [ADDR_WIDTH-1:0]   addr_out;
  wire [DATA_WIDTH-1:0]   sw_data_out;

  wire [1:0]              lw_warp_id [0:NUM_CORES-1];
  wire                     lw_ready  [0:NUM_CORES-1];

  integer t, c;

  // ---------------------------------------------------------------------
  // DUT
  // ---------------------------------------------------------------------
  mem_scheduler #(
    .NUM_CORES(NUM_CORES), .NUM_WARPS(NUM_WARPS), .NUM_THREADS(NUM_THREADS),
    .DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH), .QUEUE_LEN(QUEUE_LEN)
  ) dut (
    .clk(clk), .rst(rst),
    .mem_write_in(mem_write_in),
    .active_mask(active_mask),
    .addr_in(addr_in),
    .sw_data_in(sw_data_in),
    .lw_data_out(lw_data_out),
    .mem_write(mem_write),
    .mem_req(mem_req),
    .warp_id_from_ws(warp_id_from_ws),
    .mem_done(mem_done),
    .warp_id_to_ws(warp_id_to_ws),
    .lw_dest_in(lw_dest_in),
    .lw_dest_out(lw_dest_out),
    .lw_active_mask_out(lw_active_mask_out),
    .lw_data_in(lw_data_in),
    .addr_out(addr_out),
    .sw_data_out(sw_data_out),
    .lw_warp_id(lw_warp_id),
    .lw_ready(lw_ready)
  );

  // ---------------------------------------------------------------------
  // Clock
  // ---------------------------------------------------------------------
  initial clk = 0;
  always #(CLK_PERIOD/2) clk = ~clk;

  // ---------------------------------------------------------------------
  // "Real" behavioral memory - driven only by the DUT's actual bus.
  // Combinational read (models an SRAM whose data is already valid on
  // the bus); synchronous write on mem_write.
  // ---------------------------------------------------------------------
  reg [DATA_WIDTH-1:0] real_mem [0:(1<<ADDR_WIDTH)-1];
  integer ii;
  initial for (ii = 0; ii < (1<<ADDR_WIDTH); ii = ii + 1) real_mem[ii] = 8'h00;

  assign lw_data_in = real_mem[addr_out];

  always @(posedge clk) begin
    if (mem_write) real_mem[addr_out] <= sw_data_out;
  end

  // ---------------------------------------------------------------------
  // Golden reference model, updated independently by the TB when a
  // store is *issued* (not snooped from the DUT).
  // ---------------------------------------------------------------------
  reg [DATA_WIDTH-1:0] golden_mem [0:(1<<ADDR_WIDTH)-1];
  initial for (ii = 0; ii < (1<<ADDR_WIDTH); ii = ii + 1) golden_mem[ii] = 8'h00;

  // Expected metadata captured at issue time, used by check_load()
  reg [ADDR_WIDTH-1:0] exp_addr [0:NUM_CORES-1][0:NUM_THREADS-1];
  reg [NUM_THREADS-1:0] exp_mask [0:NUM_CORES-1];
  reg [1:0]             exp_warp [0:NUM_CORES-1];
  reg [3:0]             exp_dest [0:NUM_CORES-1];

  // ---------------------------------------------------------------------
  // Bookkeeping
  // ---------------------------------------------------------------------
  integer errors = 0;
  integer checks = 0;
  integer done_count [0:NUM_CORES-1];

  always @(posedge clk) begin
    if (!rst) begin
      if (mem_done[0]) done_count[0] = done_count[0] + 1;
      if (mem_done[1]) done_count[1] = done_count[1] + 1;
    end
  end

  // ---------------------------------------------------------------------
  // VCD dump
  // ---------------------------------------------------------------------
  initial begin
    $dumpfile("mem_scheduler_tb.vcd");
    $dumpvars(0, tb_mem_scheduler);
  end

  // ---------------------------------------------------------------------
  // Reset
  // ---------------------------------------------------------------------
  task do_reset;
    begin
      rst = 1;
      mem_req[0] = 0; mem_req[1] = 0;
      mem_write_in[0] = 0; mem_write_in[1] = 0;
      active_mask[0] = 0; active_mask[1] = 0;
      warp_id_from_ws[0] = 0; warp_id_from_ws[1] = 0;
      lw_dest_in[0] = 0; lw_dest_in[1] = 0;
      for (t = 0; t < NUM_THREADS; t = t + 1) begin
        addr_in[0][t] = 0; addr_in[1][t] = 0;
        sw_data_in[0][t] = 0; sw_data_in[1][t] = 0;
      end
      repeat (4) @(posedge clk);
      rst = 0;
      done_count[0] = 0;
      done_count[1] = 0;
      @(posedge clk);
    end
  endtask

  // ---------------------------------------------------------------------
  // Issue a single-cycle mem_req pulse for `core`.
  // Caller must have already filled addr_in[core][*] / sw_data_in[core][*]
  // (for stores). This task snapshots them into exp_* / golden_mem before
  // the values can be overwritten by a later call.
  // ---------------------------------------------------------------------
  task issue_request;
    input integer core;
    input integer is_write;
    input [1:0]   warp;
    input [15:0]  mask;
    input [3:0]   dest;
    integer k;
    begin
      @(negedge clk);
      mem_write_in[core]    = is_write;
      active_mask[core]     = mask;
      warp_id_from_ws[core] = warp;
      lw_dest_in[core]      = dest;

      exp_mask[core] = mask;
      exp_warp[core] = warp;
      exp_dest[core] = dest;
      for (k = 0; k < NUM_THREADS; k = k + 1) begin
        exp_addr[core][k] = addr_in[core][k];
        if (is_write && mask[k])
          golden_mem[addr_in[core][k]] = sw_data_in[core][k];
      end

      mem_req[core] = 1;
      @(negedge clk);
      mem_req[core] = 0;
    end
  endtask

  // ---------------------------------------------------------------------
  // Wait for mem_done[core] pulse (with timeout), and check the warp id
  // handed back to the warp scheduler.
  // ---------------------------------------------------------------------
  task wait_for_mem_done;
    input integer core;
    integer timeout;
    begin
      timeout = 0;
      while (!mem_done[core] && timeout < 2000) begin
        @(posedge clk);
        timeout = timeout + 1;
      end
      if (timeout >= 2000) begin
        $display("[%0t] ERROR: timeout waiting for mem_done[%0d]", $time, core);
        errors = errors + 1;
      end else begin
        checks = checks + 1;
        if (warp_id_to_ws[core] !== exp_warp[core]) begin
          $display("[%0t] ERROR core=%0d warp_id_to_ws mismatch exp=%0d got=%0d",
                    $time, core, exp_warp[core], warp_id_to_ws[core]);
          errors = errors + 1;
        end
      end
      @(posedge clk);
    end
  endtask

  // ---------------------------------------------------------------------
  // Wait for lw_ready[core] pulse, then check every active lane's
  // returned data against the golden model, plus dest/mask/warp metadata.
  // ---------------------------------------------------------------------
  task check_load;
    input integer core;
    integer timeout, k;
    begin
      timeout = 0;
      while (!lw_ready[core] && timeout < 2000) begin
        @(posedge clk);
        timeout = timeout + 1;
      end
      if (timeout >= 2000) begin
        $display("[%0t] ERROR: timeout waiting for lw_ready[%0d]", $time, core);
        errors = errors + 1;
      end else begin
        for (k = 0; k < NUM_THREADS; k = k + 1) begin
          if (exp_mask[core][k]) begin
            checks = checks + 1;
            if (lw_data_out[core][k] !== golden_mem[exp_addr[core][k]]) begin
              $display("[%0t] ERROR core=%0d lane=%0d addr=%0d expected=%0h got=%0h",
                        $time, core, k, exp_addr[core][k],
                        golden_mem[exp_addr[core][k]], lw_data_out[core][k]);
              errors = errors + 1;
            end
          end
        end
        checks = checks + 1;
        if (lw_active_mask_out[core] !== exp_mask[core]) begin
          $display("[%0t] ERROR core=%0d lw_active_mask_out mismatch exp=%0h got=%0h",
                    $time, core, exp_mask[core], lw_active_mask_out[core]);
          errors = errors + 1;
        end
        checks = checks + 1;
        if (lw_dest_out[core] !== exp_dest[core]) begin
          $display("[%0t] ERROR core=%0d lw_dest_out mismatch exp=%0h got=%0h",
                    $time, core, exp_dest[core], lw_dest_out[core]);
          errors = errors + 1;
        end
        checks = checks + 1;
        if (lw_warp_id[core] !== exp_warp[core]) begin
          $display("[%0t] ERROR core=%0d lw_warp_id mismatch exp=%0d got=%0d",
                    $time, core, exp_warp[core], lw_warp_id[core]);
          errors = errors + 1;
        end
      end
    end
  endtask

  // Variant of wait_for_mem_done that checks against an explicitly passed
  // expected warp id rather than the (shared, mutable) exp_warp[core]
  // bookkeeping var. Needed whenever multiple requests are queued up on
  // the same core before draining them (exp_warp[core] would otherwise
  // get overwritten by the later issue_request() calls).
  task wait_for_mem_done_exp;
    input integer core;
    input [1:0]   expected_warp;
    integer timeout;
    begin
      timeout = 0;
      while (!mem_done[core] && timeout < 2000) begin
        @(posedge clk);
        timeout = timeout + 1;
      end
      if (timeout >= 2000) begin
        $display("[%0t] ERROR: timeout waiting for mem_done[%0d]", $time, core);
        errors = errors + 1;
      end else begin
        checks = checks + 1;
        if (warp_id_to_ws[core] !== expected_warp) begin
          $display("[%0t] ERROR core=%0d warp_id_to_ws mismatch exp=%0d got=%0d",
                    $time, core, expected_warp, warp_id_to_ws[core]);
          errors = errors + 1;
        end
      end
      @(posedge clk);
    end
  endtask

  // Convenience wrappers ---------------------------------------------------

  task do_store;
    input integer core; input [1:0] warp; input [15:0] mask;
    begin
      issue_request(core, 1, warp, mask, 4'd0);
      wait_for_mem_done(core);
    end
  endtask

  task do_load;
    input integer core; input [1:0] warp; input [15:0] mask; input [3:0] dest;
    begin
      issue_request(core, 0, warp, mask, dest);
      check_load(core);
      wait_for_mem_done(core);
    end
  endtask

  // =========================================================================
  // Test sequence
  // =========================================================================
  initial begin
    do_reset;

    // -------------------------------------------------------------------
    // Test 1: Core 0, full mask, sequential store then load-back.
    // -------------------------------------------------------------------
    $display("=== Test 1: core0 full-mask store/load-back ===");
    for (t = 0; t < NUM_THREADS; t = t + 1) begin
      addr_in[0][t]    = t;              // addresses 0..15
      sw_data_in[0][t] = 8'hA0 + t;
    end
    do_store(0, 2'd0, 16'hFFFF);

    for (t = 0; t < NUM_THREADS; t = t + 1)
      addr_in[0][t] = t;                 // same addresses, read back
    do_load(0, 2'd1, 16'hFFFF, 4'd5);

    // -------------------------------------------------------------------
    // Test 2: Core 1, partial (divergent) mask, only lanes 4-7 active.
    // -------------------------------------------------------------------
    $display("=== Test 2: core1 partial-mask (divergence) store/load ===");
    for (t = 0; t < NUM_THREADS; t = t + 1) begin
      addr_in[1][t]    = 100 + t;
      sw_data_in[1][t] = 8'h50 + t;
    end
    do_store(1, 2'd0, 16'b0000_0000_1111_0000);

    for (t = 0; t < NUM_THREADS; t = t + 1)
      addr_in[1][t] = 100 + t;
    do_load(1, 2'd1, 16'b0000_0000_1111_0000, 4'd9);

    // -------------------------------------------------------------------
    // Test 3: Duplicate-request suppression. Same core+warp requested
    // twice before the first is serviced should only be dispatched once.
    // -------------------------------------------------------------------
    $display("=== Test 3: duplicate request suppression ===");
    for (t = 0; t < NUM_THREADS; t = t + 1) begin
      addr_in[0][t]    = 40 + t;
      sw_data_in[0][t] = 8'hC0 + t;
    end
    begin : dup_test
      integer done0_before;
      done0_before = done_count[0];
      issue_request(0, 1, 2'd3, 16'hFFFF, 4'd0);
      golden_mem[40] = sw_data_in[0][0]; // (already updated by issue_request)
      // fire a duplicate for the same core+warp before it's serviced
      issue_request(0, 1, 2'd3, 16'hFFFF, 4'd0);
      wait_for_mem_done(0);
      // give it plenty of extra time; a bug that double-dispatches would
      // produce a second mem_done here
      repeat (60) @(posedge clk);
      if (done_count[0] - done0_before !== 1) begin
        $display("[%0t] ERROR duplicate suppression failed: expected 1 completion, got %0d",
                  $time, done_count[0] - done0_before);
        errors = errors + 1;
      end else begin
        checks = checks + 1;
        $display("[%0t] OK: duplicate request correctly suppressed (1 completion)", $time);
      end
    end

    // -------------------------------------------------------------------
    // Test 4: Concurrent requests from both cores in the same cycle.
    // -------------------------------------------------------------------
    $display("=== Test 4: concurrent core0 + core1 stores/loads ===");
    for (t = 0; t < NUM_THREADS; t = t + 1) begin
      addr_in[0][t]    = 10 + t;
      sw_data_in[0][t] = 8'h11 + t;
      addr_in[1][t]    = 150 + t;
      sw_data_in[1][t] = 8'h33 + t;
    end
    fork
      issue_request(0, 1, 2'd1, 16'hFFFF, 4'd0);
      issue_request(1, 1, 2'd2, 16'hFFFF, 4'd0);
    join
    fork
      wait_for_mem_done(0);
      wait_for_mem_done(1);
    join

    for (t = 0; t < NUM_THREADS; t = t + 1) begin
      addr_in[0][t] = 10 + t;
      addr_in[1][t] = 150 + t;
    end
    fork
      issue_request(0, 0, 2'd1, 16'hFFFF, 4'd1);
      issue_request(1, 0, 2'd2, 16'hFFFF, 4'd2);
    join
    fork
      check_load(0);
      check_load(1);
    join
    fork
      wait_for_mem_done(0);
      wait_for_mem_done(1);
    join

    // -------------------------------------------------------------------
    // Test 5: Burst of distinct warps queued back-to-back on core 0,
    // stressing the queue table depth / round-robin arbitration.
    // -------------------------------------------------------------------
    $display("=== Test 5: burst of 4 warps queued on core0 ===");
    begin : burst_test
      integer w;
      reg [ADDR_WIDTH-1:0] base;
      for (w = 0; w < 4; w = w + 1) begin
        base = 200 + w*16;
        for (t = 0; t < NUM_THREADS; t = t + 1) begin
          addr_in[0][t]    = base + t;
          sw_data_in[0][t] = base[7:0] + t;
        end
        issue_request(0, 1, w[1:0], 16'hFFFF, 4'd0);
        // don't wait - let them queue up back to back
      end
      // now drain: expect 4 completions, in FIFO/round-robin order
      // (warps 0,1,2,3 were enqueued into consecutive free queue slots)
      for (w = 0; w < 4; w = w + 1) begin
        wait_for_mem_done_exp(0, w[1:0]);
      end


      // read them all back and check data integrity / no cross-warp corruption
      for (w = 0; w < 4; w = w + 1) begin
        base = 200 + w*16;
        for (t = 0; t < NUM_THREADS; t = t + 1)
          addr_in[0][t] = base + t;
        do_load(0, w[1:0], 16'hFFFF, 4'd0);
      end
    end

    // -------------------------------------------------------------------
    // Randomized stress test: random core, warp, mask, addr, data.
    // -------------------------------------------------------------------
    $display("=== Test 6: randomized stress ===");
    begin : stress_test
      integer n, core_r, warp_r;
      reg [15:0] mask_r;
      for (n = 0; n < 40; n = n + 1) begin
        core_r = $urandom_range(0, NUM_CORES-1);
        warp_r = $urandom_range(0, 3);
        mask_r = $urandom_range(1, 65535); // never all-zero (nothing to check)
        for (t = 0; t < NUM_THREADS; t = t + 1) begin
          addr_in[core_r][t]    = $urandom_range(0, 255);
          sw_data_in[core_r][t] = $urandom_range(0, 255);
        end
        do_store(core_r, warp_r[1:0], mask_r);

        // re-issue same addresses to read back
        // (addr_in already holds them from the store above)
        do_load(core_r, warp_r[1:0], mask_r, 4'd0);
      end
    end

    // -------------------------------------------------------------------
    // Summary
    // -------------------------------------------------------------------
    repeat (10) @(posedge clk);
    $display("=========================================================");
    $display("TOTAL CHECKS: %0d   ERRORS: %0d", checks, errors);
    if (errors == 0)
      $display("RESULT: ALL TESTS PASSED");
    else
      $display("RESULT: %0d TEST(S) FAILED", errors);
    $display("=========================================================");
    $finish;
  end

  // Safety net in case something hangs the state machine entirely.
  initial begin
    #200000;
    $display("[%0t] ERROR: global simulation timeout - test did not finish", $time);
    $finish;
  end

endmodule
