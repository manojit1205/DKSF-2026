// tb_shift4: DKSF Week 3 testbench. Do not edit: the grader uses its own copy.
// One stimulus line per clock cycle: inputs, a check flag, a kind, and the expected outputs from the
// golden model in dksf_check.py. Inputs change while clk is low; at each rising edge the outputs are
// compared with the expected ones, before the flops update. +vcd=<file> also writes a waveform.
`timescale 1ns/1ps
module tb_shift4;
  logic clk;
  logic rst_n;
  logic en_i;
  logic d_i;
  logic [3:0] q_o;
  logic v_rst_n;
  logic v_en_i;
  logic v_d_i;
  logic [3:0] e_q_o;
  int fd, n, chk, kind, cycle, passed, total, shown;
  int fails [0:3];
  string vec, vcd;

  shift4 dut (.clk(clk), .rst_n(rst_n), .en_i(en_i), .d_i(d_i), .q_o(q_o));

  function automatic string name_of(input int k);
    case (k)
      0: name_of = "reset";
      1: name_of = "shift";
      2: name_of = "hold";
      3: name_of = "random";
      default: name_of = "?";
    endcase
  endfunction

  // The check: at the rising edge, before any flop takes its new value.
  always @(posedge clk) begin
    if (chk != 0) begin
      total++;
      if (q_o !== e_q_o) begin
        fails[kind]++;
        if (shown < 5) begin
          shown++;
          $display("FAIL cycle=%0d kind=%s  in: rst_n=%0h en_i=%0h d_i=%0h  got: q_o=%0h  expected: q_o=%0h",
                   cycle, name_of(kind), v_rst_n, v_en_i, v_d_i, q_o, e_q_o);
        end
      end else passed++;
    end
    cycle++;
  end

  initial begin
    clk = 1'b0; passed = 0; total = 0; shown = 0; cycle = 0; chk = 0; kind = 0;
    for (int i = 0; i < 4; i++) fails[i] = 0;
    if (!$value$plusargs("vec=%s", vec)) begin
      $display("no +vec=<stimulus file>");
      $finish;
    end
    if ($value$plusargs("vcd=%s", vcd)) begin
      $dumpfile(vcd);
      $dumpvars(0, tb_shift4);
    end
    fd = $fopen(vec, "r");
    n = 6;
    while (n == 6) begin
      n = $fscanf(fd, "%h %h %h %d %d %h\n", v_rst_n, v_en_i, v_d_i, chk, kind, e_q_o);
      if (n == 6) begin
        rst_n = v_rst_n; en_i = v_en_i; d_i = v_d_i;
        #5 clk = 1'b1;
        #5 clk = 1'b0;
      end
    end
    $finish;
  end

  final begin
    $write("BY-KIND failures:");
    if (fails[0] != 0) $write(" reset=%0d", fails[0]);
    if (fails[1] != 0) $write(" shift=%0d", fails[1]);
    if (fails[2] != 0) $write(" hold=%0d", fails[2]);
    if (fails[3] != 0) $write(" random=%0d", fails[3]);
    $display("");
    $display("RESULT shift4 passed=%0d total=%0d", passed, total);
  end
endmodule
