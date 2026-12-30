// bad_noreset.sv - DELIBERATELY BROKEN, and lint does NOT catch it: a flop with no reset. In
// simulation count_q starts as X and stays X (X + 1 is X); in silicon it starts as anything. Only a
// test that checks the value after reset finds it. Fix: if (!rst_n) count_q <= '0; first.
module bad_noreset (
    input  logic       clk,
    input  logic       rst_n,
    output logic [3:0] count_o
);
  logic [3:0] count_q;
  always_ff @(posedge clk) begin
    count_q <= count_q + 4'd1;     // rst_n is never used: lint only says it is unused
  end
  assign count_o = count_q;
endmodule
