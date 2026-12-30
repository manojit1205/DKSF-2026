// =============================================================================
// ex14_bell_props.sv - SystemVerilog example 14: assertions on a state machine, and mutants
// DKSF Week 3.  Watches the bell of example 12.  Needs Verilator.
//     python examples/run_examples.py ex14               clean design: no assertion may fire
//     python examples/run_examples.py ex14 --mutant 1    a planted bug: which assertion catches it?
//     (mutants 1, 2 and 3; see the table below)
// =============================================================================
//
// HOW TO WRITE AN ASSERTION, in four steps:
//   1. Write the rule as one English sentence about the PORTS, from the spec, not from the code.
//      ("Two strikes are always at least three cycles apart.")
//   2. Decide WHEN it is checked: always (immediate, in always_comb), at every edge (concurrent),
//      or over many cycles (an auxiliary counter plus an immediate assertion).
//   3. Write it as   trigger |-> what must hold now     or   trigger |=> what must hold next cycle.
//      The trigger is the "whenever ...": when the trigger is false, the assertion has nothing to say.
//   4. Prove it both ways: QUIET on the correct design, FIRING on a design with the bug it is for.
//      An assertion that has never fired has never been tested.
//
// The rules, and the mutant (planted bug) each one is meant to catch:
//
// | Label | Rule                                                     | Kind                    | Catches  |
// | B1    | the hammer strikes only while busy, never with done      | immediate               | (safety) |
// | B2    | two strikes are always at least 3 cycles apart           | concurrent, $past(x, n) | mutant 2 |
// | B3    | busy only ends straight after a done pulse               | concurrent, $fell       | (safety) |
// | B4    | a ring strikes exactly the number of times asked for     | auxiliary scoreboard    | 1 and 3  |
//
//   mutant 1: the loop's exit is off by one (one strike too many)
//   mutant 2: REST lasts 1 cycle instead of 2
//   mutant 3: start_i while busy restarts the count
//
// Note B4: a SCOREBOARD. It remembers what was asked for when the ring started, counts what really
// happened, and compares at the end. Many rules about "the whole transaction" are written this way.

module ex14_bell_props (
    input logic       clk,
    input logic       rst_n,
    input logic       start_i,
    input logic [2:0] strokes_i,
    input logic       hammer_o,
    input logic       busy_o,
    input logic       done_o
);
  // B1 (immediate): checked whenever any of these signals changes.
  always_comb begin
    if (rst_n && hammer_o) begin
      B1: assert (busy_o && !done_o) else $error("B1 hammer struck while not busy, or with done");
    end
  end

  // B2 (concurrent): at every edge where the hammer is down, it was NOT down 1 or 2 edges ago.
  // $past(x) is x one edge earlier; $past(x, 2) two edges earlier.
  B2: assert property (@(posedge clk) disable iff (!rst_n)
          hammer_o |-> !$past(hammer_o) && !$past(hammer_o, 2))
      else $error("B2 two strikes less than 3 cycles apart");

  // B3 (concurrent): $fell(busy_o) means busy was 1 one edge ago and is 0 now.
  // Whenever that happens, the cycle before must have been the done pulse.
  B3: assert property (@(posedge clk) disable iff (!rst_n)
          $fell(busy_o) |-> $past(done_o))
      else $error("B3 stopped being busy without a done pulse");

  // B4 (scoreboard): remember the request, count the strikes, compare at done.
  logic [2:0] asked;          // strokes_i at the moment the ring was accepted
  logic [3:0] rung;           // strikes counted since then
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      asked <= 3'd0;
      rung  <= 4'd0;
    end else if (!busy_o && start_i && strokes_i != 3'd0) begin   // a ring is accepted
      asked <= strokes_i;
      rung  <= 4'd0;
    end else if (hammer_o) begin
      rung  <= rung + 4'd1;
    end
  end
  always_ff @(posedge clk) begin
    if (rst_n && done_o) begin
      B4: assert (rung == {1'b0, asked}) else $error("B4 asked for %0d strikes, rang %0d", asked, rung);
    end
  end
endmodule
