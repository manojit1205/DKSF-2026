// bad_blocking.sv - DELIBERATELY BROKEN: Verilator -Wall reports BLKSEQ. The three posts become one
// wire: a train shows at all of them in the same tick. Fix: use <= in always_ff (example 8).
module bad_blocking (
    input  logic clk,
    input  logic train_i,
    output logic post3_o
);
  logic post1_q, post2_q;
  always_ff @(posedge clk) begin
    post1_q = train_i;
    post2_q = post1_q;
    post3_o = post2_q;
  end
endmodule
