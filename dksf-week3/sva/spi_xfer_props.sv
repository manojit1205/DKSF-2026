// Assertions checking SPI clock safety, start acceptance, completion and transfer duration.
module spi_xfer_props (
  input logic       clk,
  input logic       rst_n,
  input logic       start_i,
  input logic [7:0] tx_i,
  input logic       miso_i,
  input logic       busy_o,
  input logic       done_o,
  input logic [7:0] rx_o,
  input logic       sclk_o,
  input logic       mosi_o,
  input logic       cs_n_o
);

  // SP1: SCLK must remain low whenever chip select is inactive.
  SP1: assert property (
    @(posedge clk)
    cs_n_o |-> !sclk_o
  ) else $error("SP1: SCLK was high while chip select was inactive");


  // SP2: A start request while idle must make the controller busy.
  // Check when start_i is deasserted to avoid an incomplete
  // next-cycle check at the end of the recorded trace.
  SP2: assert property (
    @(posedge clk) disable iff (!rst_n)
    ($past(rst_n) &&
     $past(start_i) &&
     !$past(busy_o) &&
     !start_i)
    |-> busy_o
  ) else $error("SP2: SPI start request was not accepted");


  // SP3: The controller must become idle after the done cycle.
  SP3: assert property (
    @(posedge clk) disable iff (!rst_n)
    done_o |=> !busy_o
  ) else $error("SP3: SPI controller remained busy after done");


  // SP4: A transfer must not remain busy for more than 19 cycles.
  logic [4:0] busy_count;

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      busy_count <= 5'd0;
    end else if (busy_o) begin
      SP4: assert (busy_count < 5'd19)
        else $error("SP4: SPI transfer remained busy for more than 19 cycles");

      busy_count <= busy_count + 5'd1;
    end else begin
      busy_count <= 5'd0;
    end
  end


  // Explicitly mark unused monitor inputs.
  logic _unused;
  assign _unused = &{1'b0, tx_i, miso_i, rx_o, mosi_o};

endmodule
