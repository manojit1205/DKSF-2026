// 32 x 32-bit RISC-V register file with two combinational read ports and one write port.
module regfile (
  input  logic        clk,
  input  logic        rst_n,
  input  logic [4:0]  rs1_i,
  input  logic [4:0]  rs2_i,
  output logic [31:0] rs1_data_o,
  output logic [31:0] rs2_data_o,
  input  logic        we_i,
  input  logic [4:0]  rd_i,
  input  logic [31:0] rd_data_i
);

  logic [31:0] x_q [0:31];

  // Synchronous reset and register write
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      for (int i = 0; i < 32; i++) begin
        x_q[i] <= 32'd0;
      end
    end else if (we_i && (rd_i != 5'd0)) begin
      x_q[rd_i] <= rd_data_i;
    end
  end

  // Two combinational read ports
  assign rs1_data_o = (rs1_i == 5'd0) ? 32'd0 : x_q[rs1_i];
  assign rs2_data_o = (rs2_i == 5'd0) ? 32'd0 : x_q[rs2_i];

endmodule
