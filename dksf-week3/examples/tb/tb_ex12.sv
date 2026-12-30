// tb_ex12.sv - testbench for example 12: ring 3, 0, 7 and 1 strokes; press start while busy.
// Checks: the number of strikes, the busy time (1 + 3 x strokes + 1 cycles), one done pulse,
// and that start_i is ignored while busy and when strokes_i = 0.
`timescale 1ns/1ps
module tb_ex12;
  logic clk = 1'b0, rst_n, start, hammer, busy, done;
  logic [2:0] strokes;
  int errors = 0, n_hammer = 0, n_busy = 0, n_done = 0;

  ex12_bell dut (.clk(clk), .rst_n(rst_n), .start_i(start), .strokes_i(strokes),
                 .hammer_o(hammer), .busy_o(busy), .done_o(done));
  always #5 clk = ~clk;
  // python examples/run_examples.py <ex> --wave writes waves.vcd: open it with gtkwave.
  initial if ($test$plusargs("vcd")) begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb_ex12);
  end
  // count, at every rising edge, what the outputs show in that cycle
  always @(posedge clk) if (rst_n) begin
    if (hammer) n_hammer++;
    if (busy)   n_busy++;
    if (done)   n_done++;
  end

  // ring n strokes; poke start again in the middle; wait for the end; check the counts
  task automatic ring(input logic [2:0] n);
    int h0, b0, d0;
    h0 = n_hammer; b0 = n_busy; d0 = n_done;
    strokes = n; start = 1; @(negedge clk); start = 0;
    repeat (4) @(negedge clk);
    strokes = 3'd5; start = 1; @(negedge clk); start = 0;      // ignored: the bell is busy
    repeat (30) @(negedge clk);
    if (n_hammer - h0 != int'(n)) begin errors++; $display("FAIL %0d strokes asked, %0d rung", n, n_hammer - h0); end
    if (n_busy - b0 != 2 + 3 * int'(n)) begin errors++; $display("FAIL %0d strokes: busy %0d cycles, expected %0d", n, n_busy - b0, 2 + 3 * n); end
    if (n_done - d0 != 1) begin errors++; $display("FAIL %0d strokes: done pulsed %0d times, expected 1", n, n_done - d0); end
  endtask

  initial begin
    @(negedge clk); rst_n = 0; start = 0; strokes = 0;
    @(negedge clk); rst_n = 1;
    @(negedge clk);
    ring(3'd3);
    strokes = 3'd0; start = 1; @(negedge clk); start = 0;      // 0 strokes: nothing happens
    @(negedge clk);
    if (busy) begin errors++; $display("FAIL start with strokes_i = 0 should be ignored"); end
    ring(3'd7);
    ring(3'd1);
    if (errors == 0) $display("PASS ex12");
    else             $display("FAIL ex12: %0d errors", errors);
    $finish;
  end
endmodule
