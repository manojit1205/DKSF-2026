// Program counter unit supporting sequential execution, branches, JAL, JALR, halt and reset.
module pc_unit
  import rv32i_pkg::ctrl_t;
(
  input  logic        clk,
  input  logic        rst_n,
  input  logic        core_hold_i,
  input  logic        halt_i,
  input  ctrl_t       ctrl_i,
  input  logic        br_taken_i,
  input  logic [31:0] imm_i,
  input  logic [31:0] alu_res_i,
  output logic [31:0] pc_o,
  output logic [31:0] pc4_o,
  output logic        halted_o,
  output logic        misaligned_o
);

  logic [31:0] pc_q, next_pc;
  logic        halted_q;

  // Calculate PC + 4
  assign pc4_o = pc_q + 32'd4;

  // Select the next program counter
  always_comb begin
    if (ctrl_i.jalr) begin
      // JALR target: clear bit 0
      next_pc = {alu_res_i[31:1], 1'b0};
    end else if (ctrl_i.jal || (ctrl_i.branch && br_taken_i)) begin
      // JAL or taken branch
      next_pc = pc_q + imm_i;
    end else begin
      // Sequential execution
      next_pc = pc4_o;
    end
  end

  // Detect target misalignment
  always_comb begin
    if (ctrl_i.jalr) begin
      // Bit 0 is cleared, so only bit 1 determines 4-byte alignment
      misaligned_o = alu_res_i[1];
    end else if (ctrl_i.jal || (ctrl_i.branch && br_taken_i)) begin
      // Check JAL or taken-branch target
      misaligned_o = ((pc_q + imm_i) & 32'h00000003) != 32'd0;
    end else begin
      misaligned_o = 1'b0;
    end
  end

  // Update PC and halted state
  always_ff @(posedge clk) begin
    if (!rst_n || core_hold_i) begin
      pc_q     <= 32'd0;
      halted_q <= 1'b0;
    end else if (halt_i) begin
      halted_q <= 1'b1;
    end else if (!halted_q) begin
      pc_q <= next_pc;
    end
  end

  // Outputs
  assign pc_o     = pc_q;
  assign halted_o = halted_q;

  // Unused signal reduction
  logic _unused;
  assign _unused = &{1'b0, ctrl_i, alu_res_i};

endmodule
