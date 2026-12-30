// tb_ex09.sv - testbench for example 9
`timescale 1ns/1ps
module tb_ex09;
  logic clk = 1'b0, rst_n, book;
  logic [2:0] sw, sa, sb;
  logic [15:0] t, ta, tb;
  int errors = 0;

  ex09_memory dut (.clk(clk), .rst_n(rst_n), .book_i(book), .seat_w_i(sw), .ticket_i(t),
                   .seat_a_i(sa), .seat_b_i(sb), .ticket_a_o(ta), .ticket_b_o(tb));
  always #5 clk = ~clk;
  // python examples/run_examples.py <ex> --wave writes waves.vcd: open it with gtkwave.
  initial if ($test$plusargs("vcd")) begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb_ex09);
  end

  task automatic expect2(input logic [15:0] ea, input logic [15:0] eb, input string what);
    #1;
    if (ta !== ea || tb !== eb) begin
      errors++;
      $display("FAIL %s: boards show %0d and %0d, expected %0d and %0d", what, ta, tb, ea, eb);
    end
  endtask

  initial begin
    @(negedge clk); rst_n = 0; book = 0; sw = 0; t = 0; sa = 0; sb = 7;
    @(negedge clk); rst_n = 1; expect2(0, 0, "after reset every seat is empty");
    book = 1; sw = 3; t = 16'd4021; sa = 3; sb = 3;
    expect2(0, 0, "same cycle as the booking: still the old value");
    @(negedge clk); book = 1; sw = 5; t = 16'd777;
    expect2(4021, 4021, "next cycle: both boards see seat 3");
    @(negedge clk); book = 0; sa = 3; sb = 5;
    expect2(4021, 777, "two different seats at once");
    if (errors == 0) $display("PASS ex09");
    else             $display("FAIL ex09: %0d errors", errors);
    $finish;
  end
endmodule
