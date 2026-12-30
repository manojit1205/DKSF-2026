// =============================================================================
// ex13_seq_detect.sv - SystemVerilog example 13: Moore and Mealy, side by side
// DKSF Week 3.     python examples/run_examples.py ex13 --wave
// =============================================================================
//
// THE PROBLEM. A railway level crossing listens to a track circuit that sends one bit per clock.
// The code 1-1-0-1 means "train approaching": the gate must start to close. Codes can overlap:
// in 1101101 the code appears twice (bits 1-4 and bits 4-7).
//
// The same detector is written twice, to show the two ways an FSM can make its output:
//
//   MOORE: the output depends ONLY on the state. The machine needs a fifth state, FOUND, and the
//          output rises one cycle AFTER the last bit of the code arrives. It never glitches.
//   MEALY: the output depends on the state AND the current input: found = (state is S110) and
//          (bit is 1). It rises in the SAME cycle as the last bit, with one state fewer; but any
//          glitch on bit_i passes straight to the output.
//
// What a state MEANS here: "the longest end of the bits seen so far that is also a start of
// 1101". S11 means "the last bits were 1, 1". This is how you work out where every arrow goes:
//
// (Each line is written  if (bit_i) ... else ... : that reads like the table below, and older
// simulators such as Icarus refuse  enum = cond ? A : B  without a cast.)
//
//   state   bits seen end in   on 0 go to   on 1 go to
//   S0      (nothing useful)   S0           S1
//   S1      1                  S0           S11
//   S11     11                 S110         S11      (111 still ends in 11)
//   S110    110                S0           FOUND    (Moore)  /  S1 and found = 1  (Mealy)
//   FOUND   1101 (Moore only)  S0           S11      (1101 then 1: ends in 11, the overlap)
//
// Run it with --wave, and put bit_i, moore_q, moore_o and mealy_o in GTKWave: mealy_o is high in
// the cycle of the last 1, moore_o in the cycle after.

module ex13_seq_detect (
    input  logic clk,
    input  logic rst_n,
    input  logic bit_i,
    output logic moore_o,
    output logic mealy_o
);
  // ---------------------------------------------------------------- Moore: 5 states
  typedef enum logic [2:0] { M_S0, M_S1, M_S11, M_S110, M_FOUND } moore_e;
  moore_e moore_q, moore_d;

  always_ff @(posedge clk) begin
    if (!rst_n) moore_q <= M_S0;
    else        moore_q <= moore_d;
  end

  always_comb begin
    moore_d = moore_q;
    unique case (moore_q)
      M_S0:    if (bit_i) moore_d = M_S1;    else moore_d = M_S0;
      M_S1:    if (bit_i) moore_d = M_S11;   else moore_d = M_S0;
      M_S11:   if (bit_i) moore_d = M_S11;   else moore_d = M_S110;
      M_S110:  if (bit_i) moore_d = M_FOUND; else moore_d = M_S0;
      M_FOUND: if (bit_i) moore_d = M_S11;   else moore_d = M_S0;
      default: moore_d = M_S0;
    endcase
  end

  assign moore_o = (moore_q == M_FOUND);                // the state alone

  // ---------------------------------------------------------------- Mealy: 4 states
  typedef enum logic [1:0] { Y_S0, Y_S1, Y_S11, Y_S110 } mealy_e;
  mealy_e mealy_q, mealy_d;

  always_ff @(posedge clk) begin
    if (!rst_n) mealy_q <= Y_S0;
    else        mealy_q <= mealy_d;
  end

  always_comb begin
    mealy_d = mealy_q;
    unique case (mealy_q)
      Y_S0:    if (bit_i) mealy_d = Y_S1;    else mealy_d = Y_S0;
      Y_S1:    if (bit_i) mealy_d = Y_S11;   else mealy_d = Y_S0;
      Y_S11:   if (bit_i) mealy_d = Y_S11;   else mealy_d = Y_S110;
      Y_S110:  if (bit_i) mealy_d = Y_S1;    else mealy_d = Y_S0;          // found; the final 1 may start the next code
      default: mealy_d = Y_S0;
    endcase
  end

  assign mealy_o = (mealy_q == Y_S110) && bit_i;        // the state AND the input
endmodule
