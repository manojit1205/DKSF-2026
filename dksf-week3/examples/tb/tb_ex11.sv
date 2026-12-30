// tb_ex11.sv - testbench for example 11: random requests for 300 cycles, with the assertions watching.
// Try it: in ex11_lift_door.sv change  moving_q <= go_i && !door_d;  to  moving_q <= go_i;  and run
// again: assertion D1 fires, names itself, and gives the time. Then put the line back.
`timescale 1ns/1ps
module tb_ex11;
  logic clk = 1'b0, rst_n, open_req, close_req, go, door_open, moving;
  int go_cnt = 0;

  ex11_lift_door  dut   (.clk(clk), .rst_n(rst_n), .open_req_i(open_req), .close_req_i(close_req), .go_i(go),
                         .door_open_o(door_open), .moving_o(moving));
  ex11_lift_props props (.clk(clk), .rst_n(rst_n), .open_req_i(open_req), .close_req_i(close_req), .go_i(go),
                         .door_open_o(door_open), .moving_o(moving));
  always #5 clk = ~clk;
  // python examples/run_examples.py <ex> --wave writes waves.vcd: open it with gtkwave.
  initial if ($test$plusargs("vcd")) begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb_ex11);
  end

  initial begin
    @(negedge clk); rst_n = 0; open_req = 0; close_req = 0; go = 0;
    @(negedge clk); rst_n = 1;
    repeat (300) begin
      @(negedge clk);
      open_req  = ($urandom_range(0, 9) == 0);
      close_req = ($urandom_range(0, 3) == 0);
      go        = (go_cnt < 5) && ($urandom_range(0, 3) != 0);   // never more than 5 cycles in a row
      go_cnt    = go ? go_cnt + 1 : 0;
    end
    $display("PASS ex11 (300 cycles, no assertion fired)");
    $finish;
  end
endmodule
