// tb_pc_unit: DKSF Week 3 testbench. Do not edit: the grader uses its own copy.
// One stimulus line per clock cycle: inputs, a check flag, a kind, and the expected outputs from the
// golden model in dksf_check.py. Inputs change while clk is low; at each rising edge the outputs are
// compared with the expected ones, before the flops update. +vcd=<file> also writes a waveform.
`timescale 1ns/1ps
module tb_pc_unit;
  import rv32i_pkg::*;
  logic clk;
  logic rst_n;
  logic core_hold_i;
  logic halt_i;
  logic jal;
  logic jalr;
  logic branch;
  logic br_taken_i;
  logic [31:0] imm_i;
  logic [31:0] alu_res_i;
  logic [31:0] pc_o;
  logic [31:0] pc4_o;
  logic halted_o;
  logic misaligned_o;
  logic v_rst_n;
  logic v_core_hold_i;
  logic v_halt_i;
  logic v_jal;
  logic v_jalr;
  logic v_branch;
  logic v_br_taken_i;
  logic [31:0] v_imm_i;
  logic [31:0] v_alu_res_i;
  logic [31:0] e_pc_o;
  logic [31:0] e_pc4_o;
  logic e_halted_o;
  logic e_misaligned_o;
  int fd, n, chk, kind, cycle, passed, total, shown;
  int fails [0:8];
  string vec, vcd;

  ctrl_t ctrl;
  always_comb begin
    ctrl = '0;                                  // only the jump and branch fields matter to B1
    ctrl.jal = jal; ctrl.jalr = jalr; ctrl.branch = branch;
  end
  pc_unit dut (.clk(clk), .rst_n(rst_n), .core_hold_i(core_hold_i), .halt_i(halt_i), .ctrl_i(ctrl),
               .br_taken_i(br_taken_i), .imm_i(imm_i), .alu_res_i(alu_res_i), .pc_o(pc_o), .pc4_o(pc4_o),
               .halted_o(halted_o), .misaligned_o(misaligned_o));

  function automatic string name_of(input int k);
    case (k)
      0: name_of = "reset";
      1: name_of = "pc+4";
      2: name_of = "jal";
      3: name_of = "jalr";
      4: name_of = "branch";
      5: name_of = "misaligned";
      6: name_of = "halt";
      7: name_of = "hold";
      8: name_of = "random";
      default: name_of = "?";
    endcase
  endfunction

  // The check: at the rising edge, before any flop takes its new value.
  always @(posedge clk) begin
    if (chk != 0) begin
      total++;
      if (pc_o !== e_pc_o || pc4_o !== e_pc4_o || halted_o !== e_halted_o || misaligned_o !== e_misaligned_o) begin
        fails[kind]++;
        if (shown < 5) begin
          shown++;
          $display("FAIL cycle=%0d kind=%s  in: rst_n=%0h core_hold_i=%0h halt_i=%0h jal=%0h jalr=%0h branch=%0h br_taken_i=%0h imm_i=%0h alu_res_i=%0h  got: pc_o=%0h pc4_o=%0h halted_o=%0h misaligned_o=%0h  expected: pc_o=%0h pc4_o=%0h halted_o=%0h misaligned_o=%0h",
                   cycle, name_of(kind), v_rst_n, v_core_hold_i, v_halt_i, v_jal, v_jalr, v_branch, v_br_taken_i, v_imm_i, v_alu_res_i, pc_o, pc4_o, halted_o, misaligned_o, e_pc_o, e_pc4_o, e_halted_o, e_misaligned_o);
        end
      end else passed++;
    end
    cycle++;
  end

  initial begin
    clk = 1'b0; passed = 0; total = 0; shown = 0; cycle = 0; chk = 0; kind = 0;
    for (int i = 0; i < 9; i++) fails[i] = 0;
    if (!$value$plusargs("vec=%s", vec)) begin
      $display("no +vec=<stimulus file>");
      $finish;
    end
    if ($value$plusargs("vcd=%s", vcd)) begin
      $dumpfile(vcd);
      $dumpvars(0, tb_pc_unit);
    end
    fd = $fopen(vec, "r");
    n = 15;
    while (n == 15) begin
      n = $fscanf(fd, "%h %h %h %h %h %h %h %h %h %d %d %h %h %h %h\n", v_rst_n, v_core_hold_i, v_halt_i, v_jal, v_jalr, v_branch, v_br_taken_i, v_imm_i, v_alu_res_i, chk, kind, e_pc_o, e_pc4_o, e_halted_o, e_misaligned_o);
      if (n == 15) begin
        rst_n = v_rst_n; core_hold_i = v_core_hold_i; halt_i = v_halt_i; jal = v_jal; jalr = v_jalr; branch = v_branch; br_taken_i = v_br_taken_i; imm_i = v_imm_i; alu_res_i = v_alu_res_i;
        #5 clk = 1'b1;
        #5 clk = 1'b0;
      end
    end
    $finish;
  end

  final begin
    $write("BY-KIND failures:");
    if (fails[0] != 0) $write(" reset=%0d", fails[0]);
    if (fails[1] != 0) $write(" pc+4=%0d", fails[1]);
    if (fails[2] != 0) $write(" jal=%0d", fails[2]);
    if (fails[3] != 0) $write(" jalr=%0d", fails[3]);
    if (fails[4] != 0) $write(" branch=%0d", fails[4]);
    if (fails[5] != 0) $write(" misaligned=%0d", fails[5]);
    if (fails[6] != 0) $write(" halt=%0d", fails[6]);
    if (fails[7] != 0) $write(" hold=%0d", fails[7]);
    if (fails[8] != 0) $write(" random=%0d", fails[8]);
    $display("");
    $display("RESULT pc_unit passed=%0d total=%0d", passed, total);
  end
endmodule
