// tb_ex10.sv - testbench for example 10: press the button, count the cycles of each light.
`timescale 1ns/1ps
module tb_ex10;
  logic clk = 1'b0, rst_n, button, green, amber, walk;
  int errors = 0, n_amber = 0, n_walk = 0;

  ex10_fsm dut (.clk(clk), .rst_n(rst_n), .button_i(button), .car_green_o(green), .car_amber_o(amber), .walk_o(walk));
  always #5 clk = ~clk;
  // python examples/run_examples.py <ex> --wave writes waves.vcd: open it with gtkwave.
  initial if ($test$plusargs("vcd")) begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb_ex10);
  end
  always @(posedge clk) begin
    if (amber) n_amber++;
    if (walk)  n_walk++;
    if (green + amber + walk != 1) begin
      errors++;
      $display("FAIL exactly one light must be on: green %b amber %b walk %b", green, amber, walk);
    end
  end

  initial begin
    @(negedge clk); rst_n = 0; button = 0;
    @(negedge clk); rst_n = 1;
    repeat (3) @(negedge clk);
    if (!green) begin errors++; $display("FAIL cars should have green while nobody presses"); end
    button = 1; @(negedge clk); button = 0;
    repeat (12) @(negedge clk);
    if (n_amber != 2) begin errors++; $display("FAIL amber for %0d cycles, expected 2", n_amber); end
    if (n_walk != 4)  begin errors++; $display("FAIL walk for %0d cycles, expected 4", n_walk); end
    if (!green)       begin errors++; $display("FAIL cars should have green again"); end
    if (errors == 0) $display("PASS ex10");
    else             $display("FAIL ex10: %0d errors", errors);
    $finish;
  end
endmodule
