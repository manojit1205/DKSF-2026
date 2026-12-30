// imm_gen.sv - A4: RV32I Immediate Generator
// Generates sign-extended or shifted immediates
// for all five RV32I instruction formats.

module imm_gen
  import rv32i_pkg::*;
(
    input  logic [31:0] insn_i,
    input  imm_type_e   imm_type_i,
    output logic [31:0] imm_o
);

  always_comb begin
    unique case (imm_type_i)

      // I-type immediate
      IMM_I: begin
        imm_o = {{20{insn_i[31]}}, insn_i[31:20]};
      end

      // S-type immediate
      IMM_S: begin
        imm_o = {{20{insn_i[31]}},
                 insn_i[31:25],
                 insn_i[11:7]};
      end

      // B-type immediate
      IMM_B: begin
        imm_o = {{19{insn_i[31]}},
                 insn_i[31],
                 insn_i[7],
                 insn_i[30:25],
                 insn_i[11:8],
                 1'b0};
      end

      // U-type immediate
      IMM_U: begin
        imm_o = {insn_i[31:12], 12'd0};
      end

      // J-type immediate
      IMM_J: begin
        imm_o = {{11{insn_i[31]}},
                 insn_i[31],
                 insn_i[19:12],
                 insn_i[20],
                 insn_i[30:21],
                 1'b0};
      end

      default: begin
        imm_o = 32'd0;
      end

    endcase
  end

  // Opcode bits are intentionally unused.
  logic _unused;
  assign _unused = &{1'b0, insn_i[6:0]};

endmodule
