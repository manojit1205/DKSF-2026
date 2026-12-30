// =============================================================================
// ex10_fsm.sv - SystemVerilog example 10: a finite state machine (FSM)
// DKSF Week 3. The SPI transfer controller (A4) is built exactly this way.
//     python examples/run_examples.py ex10
// =============================================================================
//
// A pedestrian crossing. Cars have green until someone presses the button. Then:
//
//   CARS_GO --button--> CARS_STOP (amber, 2 cycles) --> WALK (4 cycles) --> CARS_GO
//
// An FSM has three parts. Keep them apart and it stays readable:
//   1. state_q: the current state, in flops (always_ff)
//   2. state_d: the next state, worked out from state_q and the inputs (always_comb)
//   3. the outputs, from the state (here only from the state: a "Moore" machine, so the outputs
//      never glitch when an input changes)
//
// The rule that prevents the worst FSM bug: EVERY state must say where it goes next, on EVERY path.
// A state with no way out is a machine that hangs forever: lights stuck on WALK, a transfer that
// never ends. Draw the diagram first, then check each arrow is a line of code.

module ex10_fsm (
    input  logic clk,
    input  logic rst_n,
    input  logic button_i,
    output logic car_green_o,
    output logic car_amber_o,
    output logic walk_o
);
  // The states, named. Store them in 2 bits.
  typedef enum logic [1:0] { CARS_GO, CARS_STOP, WALK } state_e;
  state_e     state_q, state_d;
  logic [2:0] timer_q;                    // counts cycles inside a timed state

  // ---- 1. the state flops (and the timer) ---------------------------------------------------
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      state_q <= CARS_GO;
      timer_q <= 3'd0;
    end else begin
      state_q <= state_d;
      // the timer restarts whenever the state changes, and counts up inside a state
      timer_q <= (state_d != state_q) ? 3'd0 : timer_q + 3'd1;
    end
  end

  // ---- 2. the next state ---------------------------------------------------------------------
  always_comb begin
    state_d = state_q;                    // default: stay. Every path now gives state_d a value.
    unique case (state_q)
      CARS_GO:   if (button_i)          state_d = CARS_STOP;
      CARS_STOP: if (timer_q == 3'd1)   state_d = WALK;      // 2 cycles: timer 0, 1
      WALK:      if (timer_q == 3'd3)   state_d = CARS_GO;   // 4 cycles: timer 0..3. The way OUT.
      default:                          state_d = CARS_GO;   // the unused 4th code: go somewhere safe
    endcase
  end

  // ---- 3. the outputs: from the state only ---------------------------------------------------
  assign car_green_o = (state_q == CARS_GO);
  assign car_amber_o = (state_q == CARS_STOP);
  assign walk_o      = (state_q == WALK);
endmodule
