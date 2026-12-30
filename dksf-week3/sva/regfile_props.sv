// Assertions checking register-file x0 behaviour, write visibility and reset behaviour.
module regfile_props (
  input logic        clk,
  input logic        rst_n,
  input logic [4:0]  rs1_i,
  input logic [4:0]  rs2_i,
  input logic [31:0] rs1_data_o,
  input logic [31:0] rs2_data_o,
  input logic        we_i,
  input logic [4:0]  rd_i,
  input logic [31:0] rd_data_i
);

  // RP1: Register x0 must always read zero on both read ports.
  always_comb begin
    if (rst_n && rs1_i == 5'd0) begin
      RP1A: assert (rs1_data_o == 32'd0)
        else $error("RP1A: rs1 read from x0 was not zero");
    end

    if (rst_n && rs2_i == 5'd0) begin
      RP1B: assert (rs2_data_o == 32'd0)
        else $error("RP1B: rs2 read from x0 was not zero");
    end
  end

  // RP2: A valid write must be visible on both read ports
  // in the following cycle when reading the written register.
  RP2A: assert property (
    @(posedge clk) disable iff (!rst_n)
    ($past(rst_n) &&
     $past(we_i) &&
     ($past(rd_i) != 5'd0) &&
     (rs1_i == $past(rd_i)))
    |-> (rs1_data_o == $past(rd_data_i))
  ) else $error("RP2A: rs1 did not read back the previous write");

  RP2B: assert property (
    @(posedge clk) disable iff (!rst_n)
    ($past(rst_n) &&
     $past(we_i) &&
     ($past(rd_i) != 5'd0) &&
     (rs2_i == $past(rd_i)))
    |-> (rs2_data_o == $past(rd_data_i))
  ) else $error("RP2B: rs2 did not read back the previous write");

  // RP3: Both read ports must return zero in the cycle after reset.
  RP3: assert property (
    @(posedge clk) disable iff (!rst_n)
    $past(!rst_n)
    |-> (rs1_data_o == 32'd0 && rs2_data_o == 32'd0)
  ) else $error("RP3: read ports were not zero after reset");

endmodule
