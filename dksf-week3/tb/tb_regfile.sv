// tb_regfile: DKSF Week 3 testbench. Do not edit: the grader uses its own copy.
// One stimulus line per clock cycle: inputs, a check flag, a kind, and the expected outputs from the
// golden model in dksf_check.py. Inputs change while clk is low; at each rising edge the outputs are
// compared with the expected ones, before the flops update. +vcd=<file> also writes a waveform.
`timescale 1ns/1ps
module tb_regfile;
  logic clk;
  logic rst_n;
  logic we_i;
  logic [4:0] rd_i;
  logic [31:0] rd_data_i;
  logic [4:0] rs1_i;
  logic [4:0] rs2_i;
  logic [31:0] rs1_data_o;
  logic [31:0] rs2_data_o;
  logic v_rst_n;
  logic v_we_i;
  logic [4:0] v_rd_i;
  logic [31:0] v_rd_data_i;
  logic [4:0] v_rs1_i;
  logic [4:0] v_rs2_i;
  logic [31:0] e_rs1_data_o;
  logic [31:0] e_rs2_data_o;
  int fd, n, chk, kind, cycle, passed, total, shown;
  int fails [0:6];
  string vec, vcd;

  regfile dut (.clk(clk), .rst_n(rst_n), .rs1_i(rs1_i), .rs2_i(rs2_i), .rs1_data_o(rs1_data_o),
               .rs2_data_o(rs2_data_o), .we_i(we_i), .rd_i(rd_i), .rd_data_i(rd_data_i));

  function automatic string name_of(input int k);
    case (k)
      0: name_of = "reset";
      1: name_of = "x0";
      2: name_of = "write-read";
      3: name_of = "dual-read";
      4: name_of = "same-cycle";
      5: name_of = "no-write";
      6: name_of = "random";
      default: name_of = "?";
    endcase
  endfunction

  // The check: at the rising edge, before any flop takes its new value.
  always @(posedge clk) begin
    if (chk != 0) begin
      total++;
      if (rs1_data_o !== e_rs1_data_o || rs2_data_o !== e_rs2_data_o) begin
        fails[kind]++;
        if (shown < 5) begin
          shown++;
          $display("FAIL cycle=%0d kind=%s  in: rst_n=%0h we_i=%0h rd_i=%0h rd_data_i=%0h rs1_i=%0h rs2_i=%0h  got: rs1_data_o=%0h rs2_data_o=%0h  expected: rs1_data_o=%0h rs2_data_o=%0h",
                   cycle, name_of(kind), v_rst_n, v_we_i, v_rd_i, v_rd_data_i, v_rs1_i, v_rs2_i, rs1_data_o, rs2_data_o, e_rs1_data_o, e_rs2_data_o);
        end
      end else passed++;
    end
    cycle++;
  end

  initial begin
    clk = 1'b0; passed = 0; total = 0; shown = 0; cycle = 0; chk = 0; kind = 0;
    for (int i = 0; i < 7; i++) fails[i] = 0;
    if (!$value$plusargs("vec=%s", vec)) begin
      $display("no +vec=<stimulus file>");
      $finish;
    end
    if ($value$plusargs("vcd=%s", vcd)) begin
      $dumpfile(vcd);
      $dumpvars(0, tb_regfile);
    end
    fd = $fopen(vec, "r");
    n = 10;
    while (n == 10) begin
      n = $fscanf(fd, "%h %h %h %h %h %h %d %d %h %h\n", v_rst_n, v_we_i, v_rd_i, v_rd_data_i, v_rs1_i, v_rs2_i, chk, kind, e_rs1_data_o, e_rs2_data_o);
      if (n == 10) begin
        rst_n = v_rst_n; we_i = v_we_i; rd_i = v_rd_i; rd_data_i = v_rd_data_i; rs1_i = v_rs1_i; rs2_i = v_rs2_i;
        #5 clk = 1'b1;
        #5 clk = 1'b0;
      end
    end
    $finish;
  end

  final begin
    $write("BY-KIND failures:");
    if (fails[0] != 0) $write(" reset=%0d", fails[0]);
    if (fails[1] != 0) $write(" x0=%0d", fails[1]);
    if (fails[2] != 0) $write(" write-read=%0d", fails[2]);
    if (fails[3] != 0) $write(" dual-read=%0d", fails[3]);
    if (fails[4] != 0) $write(" same-cycle=%0d", fails[4]);
    if (fails[5] != 0) $write(" no-write=%0d", fails[5]);
    if (fails[6] != 0) $write(" random=%0d", fails[6]);
    $display("");
    $display("RESULT regfile passed=%0d total=%0d", passed, total);
  end
endmodule
