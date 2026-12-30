// alu.sv - A3: RV32I Arithmetic Logic Unit
// Combinational ALU implementing all ten RV32I operations.

module alu
  import rv32i_pkg::*;
(
    input  logic [31:0] a_i,
    input  logic [31:0] b_i,
    input  alu_op_e     op_i,
    output logic [31:0] res_o
);

  always_comb begin
    unique case (op_i)

      // Arithmetic operations
      ALU_ADD: begin
        res_o = a_i + b_i;
      end

      ALU_SUB: begin
        res_o = a_i - b_i;
      end

      // Shift operations
      ALU_SLL: begin
        res_o = a_i << b_i[4:0];
      end

      ALU_SRL: begin
        res_o = a_i >> b_i[4:0];
      end

      ALU_SRA: begin
        res_o = $signed(a_i) >>> b_i[4:0];
      end

      // Comparison operations
      ALU_SLT: begin
        res_o = {31'd0, ($signed(a_i) < $signed(b_i))};
      end

      ALU_SLTU: begin
        res_o = {31'd0, (a_i < b_i)};
      end

      // Logical operations
      ALU_XOR: begin
        res_o = a_i ^ b_i;
      end

      ALU_OR: begin
        res_o = a_i | b_i;
      end

      ALU_AND: begin
        res_o = a_i & b_i;
      end

      default: begin
        res_o = 32'd0;
      end

    endcase
  end

endmodule
