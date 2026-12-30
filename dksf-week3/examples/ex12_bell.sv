// =============================================================================
// ex12_bell.sv - SystemVerilog example 12: an FSM that repeats something N times, then reports
// DKSF Week 3.     python examples/run_examples.py ex12
// =============================================================================
//
// THE PROBLEM. A school bell controller. The office presses start_i and sets strokes_i (1 to 7):
// the bell must strike that many times, with two quiet cycles after each strike so the sound can
// ring out, then tell the office it has finished. While it is ringing it ignores start_i.
//
// This is the shape of MANY hardware controllers, including bus controllers:
//     wait for a start  ->  set up  ->  repeat a step N times  ->  report done  ->  wait again
// It uses three ideas you need for any controller:
//   a) a START / BUSY / DONE handshake: start_i is a request, busy_o says "I am working, do not
//      ask again", done_o is a one-cycle pulse that says "finished".
//   b) a COUNTER that is loaded at the start and counts the repeats. The loop (STRIKE -> REST ->
//      STRIKE ...) must have an EXIT: one state decides "again, or out?" from the counter.
//   c) a TIMER inside a state that must last more than one cycle (REST lasts 2 cycles).
//
// THE STATE DIAGRAM (draw it like this on paper before you write the code):
//
//            start_i && strokes_i != 0                       rest done && left_q != 0
//   +------+ -------------------------> +-----+    +--------+ <------------------- +------+
//   | IDLE |                            | ARM | -> | STRIKE | -------------------> | REST |
//   +------+ <------+                   +-----+    +--------+                      +------+
//      ^            |                                                                 |
//      |        +------+          rest done && left_q == 0   (the loop's EXIT)        |
//      +------- | DONE | <----------------------------------------------------------+
//               +------+
//
// | State  | hammer_o | busy_o | done_o | lasts      | next                                    |
// | IDLE   | 0        | 0      | 0      | until start| ARM, loading left_q = strokes_i         |
// | ARM    | 0        | 1      | 0      | 1 cycle    | STRIKE                                  |
// | STRIKE | 1        | 1      | 0      | 1 cycle    | REST, and left_q - 1                    |
// | REST   | 0        | 1      | 0      | 2 cycles   | STRIKE if left_q != 0, else DONE        |
// | DONE   | 0        | 1      | 1      | 1 cycle    | IDLE                                    |
//
// strokes_i = 3 is busy for: ARM + 3 x (STRIKE + 2 REST) + DONE = 1 + 9 + 1 = 11 cycles.
// Every output comes from the state only: a Moore machine.
//
// MUTANT is only for example 14 (assertions): it plants one bug on purpose. Leave it 0 here.

module ex12_bell #(
    parameter int MUTANT = 0
) (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       start_i,
    input  logic [2:0] strokes_i,
    output logic       hammer_o,
    output logic       busy_o,
    output logic       done_o
);
  typedef enum logic [2:0] { IDLE, ARM, STRIKE, REST, DONE } state_e;
  state_e     state_q, state_d;
  logic [2:0] left_q;           // strikes still to ring (loaded at start, minus 1 at each strike)
  logic       rest_q;           // which of the 2 REST cycles we are in: 0 = first, 1 = second
  logic       rest_done;        // REST has lasted its 2 cycles

  assign rest_done = (MUTANT == 2) ? 1'b1 : rest_q;   // mutant 2: rests for only 1 cycle

  // ---- 1. the state flops, the counter and the timer -----------------------------------------
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      state_q <= IDLE;
      left_q  <= 3'd0;
      rest_q  <= 1'b0;
    end else begin
      state_q <= state_d;
      // the counter: loaded when a ring starts, minus 1 at each strike
      if (state_q == IDLE && state_d == ARM)                 left_q <= strokes_i;
      else if (MUTANT == 3 && start_i && strokes_i != 3'd0)  left_q <= strokes_i;  // mutant 3: restarts while busy
      else if (state_q == STRIKE)                            left_q <= left_q - 3'd1;
      // the timer: 0 in the first REST cycle, 1 in the second
      rest_q <= (state_q == REST) && !rest_q;
    end
  end

  // ---- 2. the next state: every state says where it goes, on every path ----------------------
  always_comb begin
    state_d = state_q;                                   // default: stay
    unique case (state_q)
      IDLE:   if (start_i && strokes_i != 3'd0) state_d = ARM;    // strokes_i = 0: nothing to do
      ARM:                                      state_d = STRIKE;
      STRIKE:                                   state_d = REST;
      REST:   if (rest_done) begin
                // THE LOOP'S EXIT. Ring again while strikes are left; otherwise leave the loop.
                if (left_q != ((MUTANT == 1) ? 3'd7 : 3'd0)) state_d = STRIKE;  // mutant 1: off by one
                else                                         state_d = DONE;
              end
      DONE:                                     state_d = IDLE;
      default:                                  state_d = IDLE;   // unused codes: go somewhere safe
    endcase
  end

  // ---- 3. the outputs: from the state only (Moore) -------------------------------------------
  assign hammer_o = (state_q == STRIKE);
  assign busy_o   = (state_q != IDLE);
  assign done_o   = (state_q == DONE);
endmodule
