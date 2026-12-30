// tb_ex08.sv - testbench for example 8: a pulse must come out exactly 3 edges after it goes in.
`timescale 1ns/1ps
module tb_ex08;
  logic clk = 1'b0, rst_n, train, post3;
  int errors = 0;
  logic [7:0] expected = 8'b0;

  ex08_nonblocking dut (.clk(clk), .rst_n(rst_n), .train_i(train), .post3_o(post3));
  always #5 clk = ~clk;
  // python examples/run_examples.py <ex> --wave writes waves.vcd: open it with gtkwave.
  initial if ($test$plusargs("vcd")) begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb_ex08);
  end

  initial begin
    @(negedge clk); rst_n = 1'b0; train = 1'b0;
    @(negedge clk); rst_n = 1'b1;
    // Feed 1, 0, 0, 1, 1, 0, 0, 0 and expect post3 to show each value 3 edges later.
    for (int k = 0; k < 8; k++) begin
      @(negedge clk);
      train = (8'b0001_1001 >> k) & 1'b1;
      if (k >= 3 && post3 !== ((8'b0001_1001 >> (k - 3)) & 1'b1)) begin
        errors++;
        $display("FAIL tick %0d: post3 %b", k, post3);
      end
    end
    if (errors == 0) $display("PASS ex08");
    else             $display("FAIL ex08: %0d errors", errors);
    $finish;
  end
endmodule
