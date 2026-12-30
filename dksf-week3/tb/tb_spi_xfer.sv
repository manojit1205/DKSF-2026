// tb_spi_xfer: DKSF Week 3 testbench. Do not edit: the grader uses its own copy.
// One stimulus line per clock cycle: inputs, a check flag, a kind, and the expected outputs from the
// golden model in dksf_check.py. Inputs change while clk is low; at each rising edge the outputs are
// compared with the expected ones, before the flops update. +vcd=<file> also writes a waveform.
`timescale 1ns/1ps
module tb_spi_xfer;
  logic clk;
  logic rst_n;
  logic start_i;
  logic [7:0] tx_i;
  logic miso_i;
  logic busy_o;
  logic done_o;
  logic sclk_o;
  logic mosi_o;
  logic cs_n_o;
  logic [7:0] rx_o;
  logic v_rst_n;
  logic v_start_i;
  logic [7:0] v_tx_i;
  logic v_miso_i;
  logic e_busy_o;
  logic e_done_o;
  logic e_sclk_o;
  logic e_mosi_o;
  logic e_cs_n_o;
  logic [7:0] e_rx_o;
  int fd, n, chk, kind, cycle, passed, total, shown;
  int fails [0:5];
  string vec, vcd;

  spi_xfer dut (.clk(clk), .rst_n(rst_n), .start_i(start_i), .tx_i(tx_i), .miso_i(miso_i), .busy_o(busy_o),
                .done_o(done_o), .rx_o(rx_o), .sclk_o(sclk_o), .mosi_o(mosi_o), .cs_n_o(cs_n_o));

  function automatic string name_of(input int k);
    case (k)
      0: name_of = "reset";
      1: name_of = "idle";
      2: name_of = "transfer";
      3: name_of = "done";
      4: name_of = "busy-start";
      5: name_of = "random";
      default: name_of = "?";
    endcase
  endfunction

  // The check: at the rising edge, before any flop takes its new value.
  always @(posedge clk) begin
    if (chk != 0) begin
      total++;
      if (busy_o !== e_busy_o || done_o !== e_done_o || sclk_o !== e_sclk_o || mosi_o !== e_mosi_o || cs_n_o !== e_cs_n_o || rx_o !== e_rx_o) begin
        fails[kind]++;
        if (shown < 5) begin
          shown++;
          $display("FAIL cycle=%0d kind=%s  in: rst_n=%0h start_i=%0h tx_i=%0h miso_i=%0h  got: busy_o=%0h done_o=%0h sclk_o=%0h mosi_o=%0h cs_n_o=%0h rx_o=%0h  expected: busy_o=%0h done_o=%0h sclk_o=%0h mosi_o=%0h cs_n_o=%0h rx_o=%0h",
                   cycle, name_of(kind), v_rst_n, v_start_i, v_tx_i, v_miso_i, busy_o, done_o, sclk_o, mosi_o, cs_n_o, rx_o, e_busy_o, e_done_o, e_sclk_o, e_mosi_o, e_cs_n_o, e_rx_o);
        end
      end else passed++;
    end
    cycle++;
  end

  initial begin
    clk = 1'b0; passed = 0; total = 0; shown = 0; cycle = 0; chk = 0; kind = 0;
    for (int i = 0; i < 6; i++) fails[i] = 0;
    if (!$value$plusargs("vec=%s", vec)) begin
      $display("no +vec=<stimulus file>");
      $finish;
    end
    if ($value$plusargs("vcd=%s", vcd)) begin
      $dumpfile(vcd);
      $dumpvars(0, tb_spi_xfer);
    end
    fd = $fopen(vec, "r");
    n = 12;
    while (n == 12) begin
      n = $fscanf(fd, "%h %h %h %h %d %d %h %h %h %h %h %h\n", v_rst_n, v_start_i, v_tx_i, v_miso_i, chk, kind, e_busy_o, e_done_o, e_sclk_o, e_mosi_o, e_cs_n_o, e_rx_o);
      if (n == 12) begin
        rst_n = v_rst_n; start_i = v_start_i; tx_i = v_tx_i; miso_i = v_miso_i;
        #5 clk = 1'b1;
        #5 clk = 1'b0;
      end
    end
    $finish;
  end

  final begin
    $write("BY-KIND failures:");
    if (fails[0] != 0) $write(" reset=%0d", fails[0]);
    if (fails[1] != 0) $write(" idle=%0d", fails[1]);
    if (fails[2] != 0) $write(" transfer=%0d", fails[2]);
    if (fails[3] != 0) $write(" done=%0d", fails[3]);
    if (fails[4] != 0) $write(" busy-start=%0d", fails[4]);
    if (fails[5] != 0) $write(" random=%0d", fails[5]);
    $display("");
    $display("RESULT spi_xfer passed=%0d total=%0d", passed, total);
  end
endmodule
