// 4-bit serial-in, parallel-out shift register with synchronous active-low reset.
module shift4 (
  input  logic       clk,
  input  logic       rst_n,
  input  logic       en_i,
  input  logic       d_i,
  output logic [3:0] q_o
);

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      q_o <= 4'b0000;
    end else if (en_i) begin
      q_o <= {q_o[2:0], d_i};
    end
  end

endmodule
