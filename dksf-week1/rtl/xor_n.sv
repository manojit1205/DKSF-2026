// -----------------------------------------------------------------------------
// A4 Gate Golf: y = a ^ b, built ONLY from nand2 instances (lib/nand2.sv).
// No assign, no always, no operators. Fewest gates wins the leaderboard.
// -----------------------------------------------------------------------------
module xor_n (input logic a, input logic b, output logic y);
  logic n1, n2, n3;

  nand2 g1 (.a(a),  .b(b),  .y(n1));   // n1 = ~(a & b)
  nand2 g2 (.a(a),  .b(n1), .y(n2));   // n2 = ~(a & n1)
  nand2 g3 (.a(b),  .b(n1), .y(n3));   // n3 = ~(b & n1)
  nand2 g4 (.a(n2), .b(n3), .y(y));    // y  = ~(n2 & n3) = a ^ b
endmodule
