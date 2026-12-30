// tb_ex13.sv - testbench for example 13: 400 random bits plus a fixed stream with overlaps.
// The reference is a 4-bit history of the bits: the code 1101 is found when the last four bits
// are 1, 1, 0, 1. Mealy must say so in the SAME cycle as the last bit; Moore one cycle later.
`timescale 1ns/1ps
module tb_ex13;
  logic clk = 1'b0, rst_n, b, moore, mealy;
  logic [3:0] hist;                       // the last 4 bits, already clocked in (newest in bit 0)
  int errors = 0, found = 0, i = 0;
  logic [15:0] fixed = 16'b1101101_1101_00_111;   // overlapping codes first, then more

  ex13_seq_detect dut (.clk(clk), .rst_n(rst_n), .bit_i(b), .moore_o(moore), .mealy_o(mealy));
  always #5 clk = ~clk;
  // python examples/run_examples.py <ex> --wave writes waves.vcd: open it with gtkwave.
  initial if ($test$plusargs("vcd")) begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb_ex13);
  end

  // just before each rising edge: check both outputs against the history
  always @(posedge clk) if (rst_n) begin
    if (mealy !== ({hist[2:0], b} == 4'b1101)) begin
      errors++; $display("FAIL cycle %0d: mealy_o = %b, last bits %b%b", i, mealy, hist[2:0], b);
    end
    if (moore !== (hist == 4'b1101)) begin
      errors++; $display("FAIL cycle %0d: moore_o = %b, last bits %b", i, moore, hist);
    end
    if (mealy) found++;
    hist <= {hist[2:0], b};
    i <= i + 1;
  end

  initial begin
    @(negedge clk); rst_n = 0; b = 0; hist = 4'b0000;
    @(negedge clk); rst_n = 1;
    for (int k = 15; k >= 0; k--) begin b = fixed[k]; @(negedge clk); end
    repeat (400) begin b = 1'($urandom_range(0, 1)); @(negedge clk); end
    b = 0; @(negedge clk);
    if (found < 3) begin errors++; $display("FAIL only %0d codes found", found); end
    if (errors == 0) $display("PASS ex13 (%0d codes found, Mealy one cycle before Moore every time)", found);
    else             $display("FAIL ex13: %0d errors", errors);
    $finish;
  end
endmodule
