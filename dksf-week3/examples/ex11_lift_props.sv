// =============================================================================
// ex11_lift_props.sv - SystemVerilog example 11: assertions
// DKSF Week 3. Your A5 property modules are built exactly like this one.
//     python examples/run_examples.py ex11   (needs Verilator: Icarus cannot run concurrent assertions)
// =============================================================================
//
// An ASSERTION is a rule about the design, written in code, that the simulator checks for you every
// time. A test checks the cases you thought of; an assertion checks every cycle of every test,
// including the ones you did not think of.
//
// This module only WATCHES: every port of the lift door comes IN, nothing goes out. The testbench
// connects it to the door controller. (In a big project the same module is attached with "bind".)
//
// Three kinds you need this week:
//   1. IMMEDIATE assertion:  assert (condition) else $error("...");
//      Checked when the statement runs, like an if. Put it in always_comb (checked whenever an input
//      changes) or in always_ff (checked at each clock edge).
//   2. CONCURRENT assertion: assert property (@(posedge clk) disable iff (!rst_n) A |-> B) ...
//      Checked at every rising edge.  A |-> B : whenever A holds, B must hold IN THE SAME cycle.
//                                     A |=> B : whenever A holds, B must hold in the NEXT cycle.
//      disable iff (!rst_n): no checking while reset is active (the state is not settled yet).
//      $past(x) is the value x had one clock edge earlier.  $rose(x): x was 0, now 1.
//   3. An AUXILIARY counter or flag, in ordinary code, plus an immediate assertion on it: for rules
//      like "never more than N cycles", which are long to say as a property.
// Give every assertion a LABEL (D1:) and a message: when it fires, the label and message tell you
// which rule broke, and the simulator prints the time.

module ex11_lift_props (
    input logic clk,
    input logic rst_n,
    input logic open_req_i,
    input logic close_req_i,
    input logic go_i,
    input logic door_open_o,
    input logic moving_o
);
  // D1 (immediate, the safety rule): the door is never open while the lift moves.
  always_comb begin
    if (rst_n) begin
      D1: assert (!(door_open_o && moving_o)) else $error("D1 door open while moving");
    end
  end

  // D2 (concurrent, |=>): a request to open while the lift is stopped opens the door next cycle.
  D2: assert property (@(posedge clk) disable iff (!rst_n) open_req_i && !moving_o |=> door_open_o)
      else $error("D2 open request ignored");

  // D3 (concurrent, $past and $rose): the door only opens if someone asked for it one cycle before.
  D3: assert property (@(posedge clk) disable iff (!rst_n) $rose(door_open_o) |-> $past(open_req_i))
      else $error("D3 door opened by itself");

  // D4 (auxiliary counter + immediate): the lift never moves for more than 6 cycles in a row,
  // because go_i in this test never lasts longer. A counter counts, an assertion checks it.
  logic [3:0] moving_for;
  always_ff @(posedge clk) begin
    if (!rst_n || !moving_o) moving_for <= 4'd0;
    else                     moving_for <= moving_for + 4'd1;
  end
  always_ff @(posedge clk) begin
    if (rst_n && moving_o) D4: assert (moving_for < 4'd6) else $error("D4 moving for %0d cycles", moving_for);
  end

  logic _unused;
  assign _unused = &{1'b0, close_req_i, go_i};
endmodule
