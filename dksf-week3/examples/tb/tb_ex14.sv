// tb_ex14.sv - testbench for example 14: the bell of example 12 with its assertions watching,
// 600 cycles of random start presses (often while the bell is busy) and random stroke counts.
// run_examples.py --mutant N compiles the bell with MUTANT = N: then an assertion should fire.
`timescale 1ns/1ps
`ifndef MUTANT
`define MUTANT 0
`endif
module tb_ex14;
  logic clk = 1'b0, rst_n, start, hammer, busy, done;
  logic [2:0] strokes;

  ex12_bell #(.MUTANT(`MUTANT)) dut (.clk(clk), .rst_n(rst_n), .start_i(start), .strokes_i(strokes),
                                     .hammer_o(hammer), .busy_o(busy), .done_o(done));
  ex14_bell_props props (.clk(clk), .rst_n(rst_n), .start_i(start), .strokes_i(strokes),
                         .hammer_o(hammer), .busy_o(busy), .done_o(done));
  always #5 clk = ~clk;
  // python examples/run_examples.py <ex> --wave writes waves.vcd: open it with gtkwave.
  initial if ($test$plusargs("vcd")) begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb_ex14);
  end

  initial begin
    @(negedge clk); rst_n = 0; start = 0; strokes = 0;
    @(negedge clk); rst_n = 1;
    repeat (600) begin
      @(negedge clk);
      start   = ($urandom_range(0, 5) == 0);
      strokes = 3'($urandom_range(0, 7));
    end
    if (`MUTANT == 0) $display("PASS ex14 (600 cycles, no assertion fired)");
    else              $display("FAIL ex14: mutant %0d ran 600 cycles and NO assertion fired", `MUTANT);
    $finish;
  end
endmodule
