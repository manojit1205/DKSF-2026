// =============================================================================
// ex15_handshake_props.sv - SystemVerilog example 15: assertions on an interface (a handshake)
// DKSF Week 3.  Watches the sender of ex15_sender.sv.  Needs Verilator.
//     python examples/run_examples.py ex15               clean: no assertion may fire
//     python examples/run_examples.py ex15 --mutant 2    which assertion catches mutant 2?
// =============================================================================
//
// An interface has TWO sides, and each side has rules. Assertions on an interface check both:
// the rules the block must keep (H1, H2) and the rules it expects the other side to keep (H3).
// When H3 fires, the bug is in the OTHER block: the assertion tells you where to look.
//
// | Label | Rule                                                              | Kind                 |
// | H1    | once req_o is raised, it stays high and data_o stays the same     | concurrent, |=>,     |
// |       | until ack_i                                                       | $stable              |
// | H2    | after a handshake (req_o and ack_i together), req_o is low in the | concurrent, |=>      |
// |       | next cycle                                                        |                      |
// | H3    | the printer only acknowledges a request: ack_i implies req_o      | concurrent, |->      |
// | H4    | every token the counter offered was taken: the offers and the     | auxiliary counters   |
// |       | handshakes never differ by more than one                          |                      |
//
//   mutant 1 (impatient) breaks H1; mutant 2 (data not held) breaks H1 ($stable);
//   mutant 3 (no gap) breaks H2.
//
// $stable(x) means x has the same value as at the previous edge.  So
//     req_o && !ack_i |=> req_o && $stable(data_o)
// reads: "whenever I am waiting and not answered, in the next cycle I am still asking, with the
// same data". Note the trigger includes !ack_i: once acknowledged, the rule no longer applies.

module ex15_handshake_props (
    input logic       clk,
    input logic       rst_n,
    input logic       new_i,
    input logic [7:0] num_i,
    input logic       ack_i,
    input logic       req_o,
    input logic [7:0] data_o
);
  H1: assert property (@(posedge clk) disable iff (!rst_n)
          req_o && !ack_i |=> req_o && $stable(data_o))
      else $error("H1 request dropped, or data changed, before ack");

  H2: assert property (@(posedge clk) disable iff (!rst_n)
          req_o && ack_i |=> !req_o)
      else $error("H2 no gap after a handshake");

  // H3 is checked at the clock edge, not in always_comb: between edges the two blocks change their
  // outputs at different moments (here req_o drops at the edge, ack_i half a cycle later), and only
  // the values AT the edge mean anything. An always_comb check would fire on that harmless overlap.
  H3: assert property (@(posedge clk) disable iff (!rst_n) ack_i |-> req_o)
      else $error("H3 the printer acknowledged with no request");

  // H4: count offers (rising edges of req_o) and handshakes; they may differ by one (an offer in
  // progress), never more.
  logic [7:0] offers, taken;
  logic       req_was;
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      offers <= 8'd0; taken <= 8'd0; req_was <= 1'b0;
    end else begin
      req_was <= req_o;
      if (req_o && !req_was) offers <= offers + 8'd1;
      if (req_o && ack_i)    taken  <= taken  + 8'd1;
    end
  end
  always_ff @(posedge clk) begin
    if (rst_n) begin
      H4: assert (offers - taken <= 8'd1) else $error("H4 %0d offers, only %0d taken", offers, taken);
    end
  end

  logic _unused;
  assign _unused = &{1'b0, new_i, num_i};
endmodule
