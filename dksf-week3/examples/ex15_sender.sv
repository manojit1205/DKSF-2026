// =============================================================================
// ex15_sender.sv - the block that example 15's assertions watch (ex15_handshake_props.sv)
// DKSF Week 3.  python examples/run_examples.py ex15   (needs Verilator)
// =============================================================================
//
// THE PROBLEM. A canteen counter sends token numbers to a slow printer. The printer is busy for a
// different time on every token, so the two blocks use a REQUEST / ACKNOWLEDGE HANDSHAKE:
//
//   - the sender raises req_o and puts the token on data_o;
//   - it keeps req_o high and data_o UNCHANGED until the printer answers with ack_i = 1;
//   - in the cycle after ack_i, the sender drops req_o for at least one cycle (GAP).
//
//   cycle     0    1    2    3    4    5    6
//   new_i     1    0    0    0    0    0    0
//   req_o     0    1    1    1    0    0    0        (WAIT lasts until the printer is ready)
//   ack_i     0    0    0    1    0    0    0        (the printer took the token in cycle 3)
//   data_o    -    42   42   42   -    -    -        (must not change while req_o waits)
//   state     IDLE WAIT WAIT WAIT GAP  IDLE IDLE
//
// Every bus you will meet works like this: Kalam-SoC's own bus, AXI (valid / ready), and the
// register interface of the SPI and I2C blocks from Week 4. Its rules are a perfect job for
// assertions, because a handshake bug often shows up only when the other side is slow.
//
// MUTANT is only for the assertion example: it plants one bug on purpose. Leave it 0.
//   mutant 1: impatient, drops req_o after 2 cycles even without ack_i
//   mutant 2: data_o follows num_i live instead of holding the token
//   mutant 3: no GAP: goes straight back to WAIT after ack_i if new_i is high

module ex15_sender #(
    parameter int MUTANT = 0
) (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       new_i,        // a new token is ready on num_i
    input  logic [7:0] num_i,
    input  logic       ack_i,        // the printer took the token
    output logic       req_o,
    output logic [7:0] data_o
);
  typedef enum logic [1:0] { IDLE, WAIT, GAP } state_e;
  state_e     state_q, state_d;
  logic [7:0] token_q;               // the token being offered, held while waiting
  logic [1:0] wait_q;                // cycles spent in WAIT (only mutant 1 uses it)

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      state_q <= IDLE;
      token_q <= 8'd0;
      wait_q  <= 2'd0;
    end else begin
      state_q <= state_d;
      if (state_d == WAIT && state_q != WAIT) token_q <= num_i;     // load when a new offer starts
      wait_q <= (state_q == WAIT) ? wait_q + 2'd1 : 2'd0;
    end
  end

  always_comb begin
    state_d = state_q;
    unique case (state_q)
      IDLE: if (new_i) state_d = WAIT;
      WAIT: begin
              if (ack_i)                             state_d = (MUTANT == 3 && new_i) ? WAIT : GAP;
              else if (MUTANT == 1 && wait_q == 2'd1) state_d = IDLE;
            end
      GAP:                                           state_d = IDLE;
      default:                                       state_d = IDLE;
    endcase
  end

  assign req_o  = (state_q == WAIT);
  assign data_o = (MUTANT == 2) ? num_i : token_q;
endmodule
