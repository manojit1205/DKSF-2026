// tb_props_regfile: DKSF Week 3 trace player. Do not edit: the grader uses its own copy.
// It replays a recorded trace (inputs and outputs of the block, one line per clock cycle) into your
// property module. The clean trace comes from a correct block; each mutant trace from a block with one
// bug. Your assertions must stay quiet on the clean trace and fire on every mutant.
`timescale 1ns/1ps
module tb_props_regfile;
  logic clk;
  logic rst_n, v_rst_n;
  logic we_i, v_we_i;
  logic [4:0] rd_i, v_rd_i;
  logic [31:0] rd_data_i, v_rd_data_i;
  logic [4:0] rs1_i, v_rs1_i;
  logic [4:0] rs2_i, v_rs2_i;
  logic [31:0] rs1_data_o, v_rs1_data_o;
  logic [31:0] rs2_data_o, v_rs2_data_o;
  int fd, n, chk, kind, cycle;
  string vec;

  regfile_props u_props (.clk(clk), .rst_n(rst_n), .we_i(we_i), .rd_i(rd_i), .rd_data_i(rd_data_i), .rs1_i(rs1_i), .rs2_i(rs2_i), .rs1_data_o(rs1_data_o), .rs2_data_o(rs2_data_o));

  initial begin
    clk = 1'b0; cycle = 0;
    if (!$value$plusargs("vec=%s", vec)) $finish;
    fd = $fopen(vec, "r");
    n = 10;
    while (n == 10) begin
      n = $fscanf(fd, "%h %h %h %h %h %h %d %d %h %h\n", v_rst_n, v_we_i, v_rd_i, v_rd_data_i, v_rs1_i, v_rs2_i, chk, kind, v_rs1_data_o, v_rs2_data_o);
      if (n == 10) begin
        rst_n = v_rst_n; we_i = v_we_i; rd_i = v_rd_i; rd_data_i = v_rd_data_i; rs1_i = v_rs1_i; rs2_i = v_rs2_i; rs1_data_o = v_rs1_data_o; rs2_data_o = v_rs2_data_o;   // copied, not read in place: logic that watches these signals sees the change
        #5 clk = 1'b1;
        #5 clk = 1'b0;
        cycle++;
      end
    end
    #5 clk = 1'b1;
    #5 clk = 1'b0;
    $display("END OF TRACE after %0d cycles: no assertion fired", cycle);
    $finish;
  end
endmodule
