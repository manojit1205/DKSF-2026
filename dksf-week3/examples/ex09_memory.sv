// =============================================================================
// ex09_memory.sv - SystemVerilog example 9: an array of registers (a small memory)
// DKSF Week 3. The register file (A2) is an array like this one.
//     python examples/run_examples.py ex09
// =============================================================================
//
// A railway reservation counter keeps the ticket number booked on each of 8 seats. A clerk books a
// seat (one WRITE per clock edge), and two display boards can each show any seat at the same moment
// (two READS, at any time, no clock).
//
// An ARRAY of logic vectors:      logic [15:0] ticket_q [0:7];
//   [15:0] before the name: each element is 16 bits wide   (the "packed" part)
//   [0:7]  after the name:  there are 8 elements, 0 to 7   (the "unpacked" part)
// ticket_q[3] is the 16-bit ticket of seat 3. A variable index works too: ticket_q[seat_i].

module ex09_memory (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        book_i,       // 1 = write ticket_i into seat_w_i at the next rising edge
    input  logic [2:0]  seat_w_i,
    input  logic [15:0] ticket_i,
    input  logic [2:0]  seat_a_i,     // display board A shows this seat
    input  logic [2:0]  seat_b_i,     // display board B shows this seat
    output logic [15:0] ticket_a_o,
    output logic [15:0] ticket_b_o
);
  logic [15:0] ticket_q [0:7];

  // WRITE: flops, so always_ff and <=. A for loop in a reset clears every element: the loop is
  // unrolled into 8 separate assignments, it is not a loop in time.
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      for (int s = 0; s < 8; s++) ticket_q[s] <= 16'd0;
    end else if (book_i) begin
      ticket_q[seat_w_i] <= ticket_i;
    end
  end

  // READ: combinational, so plain assign. Each read port is a multiplexer that picks one of the
  // 8 elements. Two ports = two multiplexers, both looking at the same flops.
  assign ticket_a_o = ticket_q[seat_a_i];
  assign ticket_b_o = ticket_q[seat_b_i];

  // Reading a seat in the SAME cycle it is being booked shows the OLD ticket: the flops change only
  // at the edge that ENDS the cycle. The new ticket appears in the next cycle.
endmodule
