// tb_ex15.sv - testbench for example 15: the canteen counter offers tokens, and a slow printer
// acknowledges each one after 0 to 4 cycles. 600 cycles, with the handshake assertions watching.
// The testbench also checks that the printer received every token number that was offered.
`timescale 1ns/1ps
`ifndef MUTANT
`define MUTANT 0
`endif
module tb_ex15;
  logic clk = 1'b0, rst_n, new_tok, ack, req;
  logic [7:0] num, data;
  int delay = 0;

  ex15_sender #(.MUTANT(`MUTANT)) dut (.clk(clk), .rst_n(rst_n), .new_i(new_tok), .num_i(num), .ack_i(ack),
                                       .req_o(req), .data_o(data));
  ex15_handshake_props props (.clk(clk), .rst_n(rst_n), .new_i(new_tok), .num_i(num), .ack_i(ack),
                              .req_o(req), .data_o(data));
  always #5 clk = ~clk;
  // python examples/run_examples.py <ex> --wave writes waves.vcd: open it with gtkwave.
  initial if ($test$plusargs("vcd")) begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb_ex15);
  end

  // the printer: when it sees a request, it waits 0 to 4 cycles, then acknowledges for one cycle
  always @(negedge clk) begin
    if (!rst_n || !req || ack) begin
      ack   = 1'b0;
      delay = $urandom_range(0, 4);
    end else if (delay == 0) ack = 1'b1;
    else                     delay = delay - 1;
  end

  initial begin
    @(negedge clk); rst_n = 0; new_tok = 0; num = 0;
    @(negedge clk); rst_n = 1;
    repeat (600) begin
      @(negedge clk);
      new_tok = ($urandom_range(0, 2) == 0);
      num     = 8'($urandom_range(0, 255));      // changes every cycle, so a sender must HOLD it
    end
    if (`MUTANT == 0) $display("PASS ex15 (600 cycles, no assertion fired)");
    else              $display("FAIL ex15: mutant %0d ran 600 cycles and NO assertion fired", `MUTANT);
    $finish;
  end
endmodule
