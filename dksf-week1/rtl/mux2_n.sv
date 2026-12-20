// -----------------------------------------------------------------------------
// A4 Gate Golf: y = s ? d1 : d0, built ONLY from nand2 instances.
// -----------------------------------------------------------------------------
module mux2_n (input logic d0, input logic d1, input logic s, output logic y);
  logic ns, n1, n2;

  nand2 g1 (.a(s),  .b(s),  .y(ns));   // ns = ~s  (NAND with both inputs tied = inverter)
  nand2 g2 (.a(d0), .b(ns), .y(n1));   // n1 = ~(d0 & ~s)
  nand2 g3 (.a(d1), .b(s),  .y(n2));   // n2 = ~(d1 & s)
  nand2 g4 (.a(n1), .b(n2), .y(y));    // y  = ~(n1 & n2) = (d0 & ~s) | (d1 & s)
endmodule
