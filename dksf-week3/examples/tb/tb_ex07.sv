// tb_ex07.sv - testbench for example 7. A clocked testbench: it makes the clock itself.
`timescale 1ns/1ps
module tb_ex07;
  logic clk = 1'b0, rst_n, step;
  logic [1:0] light;
  int errors = 0;

  ex07_flop_reset dut (.clk(clk), .rst_n(rst_n), .step_i(step), .light_o(light));

  always #5 clk = ~clk;            // a clock with a 10 ns period: rising edges at 5, 15, 25 ...
  // python examples/run_examples.py <ex> --wave writes waves.vcd: open it with gtkwave.
  initial if ($test$plusargs("vcd")) begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb_ex07);
  end

  // Change inputs away from the rising edge (at a falling edge), check after the rising edge.
  task automatic cycle_and_check(input logic r, input logic s, input logic [1:0] expected, input string what);
    @(negedge clk); rst_n = r; step = s;
    @(posedge clk); #1;
    if (light !== expected) begin
      errors++;
      $display("FAIL %s: light %b, expected %b", what, light, expected);
    end
  endtask

  initial begin
    cycle_and_check(1'b0, 1'b0, 2'b00, "reset gives red");
    cycle_and_check(1'b1, 1'b1, 2'b01, "red -> green");
    cycle_and_check(1'b1, 1'b0, 2'b01, "no step: stays green");
    cycle_and_check(1'b1, 1'b1, 2'b10, "green -> amber");
    cycle_and_check(1'b1, 1'b1, 2'b00, "amber -> red");
    cycle_and_check(1'b1, 1'b1, 2'b01, "red -> green");
    cycle_and_check(1'b0, 1'b1, 2'b00, "reset wins over step");
    if (errors == 0) $display("PASS ex07");
    else             $display("FAIL ex07: %0d errors", errors);
    $finish;
  end
endmodule
