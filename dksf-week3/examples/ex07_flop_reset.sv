// =============================================================================
// ex07_flop_reset.sv - SystemVerilog example 7: a flip-flop, always_ff, <= and a synchronous reset
// DKSF Week 3. Every block you build this week is made of flip-flops like these.
//     python examples/run_examples.py ex07
// =============================================================================
//
// A traffic signal at a junction must REMEMBER which light is on. Logic that remembers is a
// FLIP-FLOP (a "flop"): it holds its value, and takes a new one only at the rising edge of the clock.
//
// The story: after a power cut, the old signal came back with a random light, sometimes green both
// ways. The fix is a RESET: a known value that every flop takes when rst_n = 0. "_n" means active
// low: rst_n = 0 means "reset now".
//
// This block holds the light (2 bits) and moves to the next light when step_i = 1:
//     RED (00) -> GREEN (01) -> AMBER (10) -> RED ...    and RED again after a reset.

module ex07_flop_reset (
    input  logic       clk,        // the clock: a square wave; things happen at its RISING edge
    input  logic       rst_n,      // reset, active low, SYNCHRONOUS: acts only at a rising edge
    input  logic       step_i,     // 1 = move to the next light at the next rising edge
    output logic [1:0] light_o     // 00 red, 01 green, 10 amber
);

  logic [1:0] light_q;             // "_q" = the output of a flop (the flop's Q pin)

  // always_ff @(posedge clk) describes flops: the block runs ONLY at each rising edge of clk.
  // Inside it, use <= (NON-BLOCKING assignment): every right-hand side is read first, from the
  // values BEFORE the edge, and all the flops then change together. That is what real flops do.
  // (= inside always_ff is a bug pattern: example 8 shows why.)
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      light_q <= 2'b00;            // reset FIRST, before anything else: every flop gets a known value
    end else if (step_i) begin
      // A case inside always_ff is fine. Every value is covered, so nothing is left to chance.
      case (light_q)
        2'b00:   light_q <= 2'b01; // red   -> green
        2'b01:   light_q <= 2'b10; // green -> amber
        default: light_q <= 2'b00; // amber (and the unused 11) -> red
      endcase
    end
    // No else: when step_i = 0 the flop simply keeps its value. That is not a latch: a flop holds by
    // nature. (In always_comb, a missing else WOULD make a latch: Week 2, example 2.)
  end

  assign light_o = light_q;

  // Why synchronous? The reset is sampled at the clock edge like any other input, so it can never
  // change a flop in the middle of a cycle. Kalam-SoC uses synchronous reset on every flop.
  // A flop with NO reset starts as X in simulation (unknown) and as anything in silicon: after a
  // power cut it could hold a value your design never meant to allow.

endmodule
