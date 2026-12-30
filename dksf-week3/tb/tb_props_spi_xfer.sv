// tb_props_spi_xfer: DKSF Week 3 trace player. Do not edit: the grader uses its own copy.
// It replays a recorded trace (inputs and outputs of the block, one line per clock cycle) into your
// property module. The clean trace comes from a correct block; each mutant trace from a block with one
// bug. Your assertions must stay quiet on the clean trace and fire on every mutant.
`timescale 1ns/1ps
module tb_props_spi_xfer;
  logic clk;
  logic rst_n, v_rst_n;
  logic start_i, v_start_i;
  logic [7:0] tx_i, v_tx_i;
  logic miso_i, v_miso_i;
  logic busy_o, v_busy_o;
  logic done_o, v_done_o;
  logic sclk_o, v_sclk_o;
  logic mosi_o, v_mosi_o;
  logic cs_n_o, v_cs_n_o;
  logic [7:0] rx_o, v_rx_o;
  int fd, n, chk, kind, cycle;
  string vec;

  spi_xfer_props u_props (.clk(clk), .rst_n(rst_n), .start_i(start_i), .tx_i(tx_i), .miso_i(miso_i), .busy_o(busy_o), .done_o(done_o), .sclk_o(sclk_o), .mosi_o(mosi_o), .cs_n_o(cs_n_o), .rx_o(rx_o));

  initial begin
    clk = 1'b0; cycle = 0;
    if (!$value$plusargs("vec=%s", vec)) $finish;
    fd = $fopen(vec, "r");
    n = 12;
    while (n == 12) begin
      n = $fscanf(fd, "%h %h %h %h %d %d %h %h %h %h %h %h\n", v_rst_n, v_start_i, v_tx_i, v_miso_i, chk, kind, v_busy_o, v_done_o, v_sclk_o, v_mosi_o, v_cs_n_o, v_rx_o);
      if (n == 12) begin
        rst_n = v_rst_n; start_i = v_start_i; tx_i = v_tx_i; miso_i = v_miso_i; busy_o = v_busy_o; done_o = v_done_o; sclk_o = v_sclk_o; mosi_o = v_mosi_o; cs_n_o = v_cs_n_o; rx_o = v_rx_o;   // copied, not read in place: logic that watches these signals sees the change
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
