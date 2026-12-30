// =============================================================================
// ex08_nonblocking.sv - SystemVerilog example 8: why flops use <= and never =
// DKSF Week 3.  python examples/run_examples.py ex08   (and lint_bad/bad_blocking.sv: --lint-bad)
// =============================================================================
//
// A railway line has three signal posts. Each clock tick, each post shows what the post BEFORE it
// showed one tick earlier: a 3-stage DELAY LINE. A train entering at post 1 appears at post 3 two
// ticks later.
//
//     train_i --> [post1] --> [post2] --> [post3]
//
// Three flops, each copying the previous one at the same rising edge.
//
// With <= (non-blocking), each line reads the OLD value of the flop before it, as real flops do:
//     post2_q <= post1_q;   reads post1 as it was BEFORE the edge
//
// With = (blocking), the lines run one after another like a program, and each reads the value the
// line above JUST wrote. Then  post1 = train; post2 = post1; post3 = post2;  copies the train into
// all three posts in the same tick: the delay line collapses into one wire. The simulator obeys
// you, so nothing crashes: the hardware is simply wrong. Verilator -Wall warns: BLKSEQ.
//
// Rule: always_ff uses <= only. always_comb uses = only. Never mix them in one block.

module ex08_nonblocking (
    input  logic clk,
    input  logic rst_n,
    input  logic train_i,
    output logic post3_o
);
  logic post1_q, post2_q, post3_q;

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      post1_q <= 1'b0;
      post2_q <= 1'b0;
      post3_q <= 1'b0;
    end else begin
      post1_q <= train_i;          // the order of these three lines does not matter with <=
      post2_q <= post1_q;
      post3_q <= post2_q;
    end
  end

  assign post3_o = post3_q;
endmodule
