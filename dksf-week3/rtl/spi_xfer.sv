// Eight-bit, MSB-first SPI mode-0 transfer controller implemented as a finite-state machine.
module spi_xfer (
  input  logic       clk,
  input  logic       rst_n,
  input  logic       start_i,
  input  logic [7:0] tx_i,
  input  logic       miso_i,
  output logic       busy_o,
  output logic       done_o,
  output logic [7:0] rx_o,
  output logic       sclk_o,
  output logic       mosi_o,
  output logic       cs_n_o
);

  typedef enum logic [2:0] {
    IDLE, LEAD, HIGH, LOW, TRAIL, DONE
  } state_e;

  state_e state_q, state_d;

  logic [7:0] tx_q, rx_q;
  logic [3:0] cnt_q;

  // Next-state logic
  always_comb begin
    state_d = state_q;

    unique case (state_q)
      IDLE: begin
        if (start_i)
          state_d = LEAD;
      end

      LEAD:  state_d = HIGH;
      HIGH:  state_d = LOW;

      LOW: begin
        if (cnt_q == 4'd8)
          state_d = TRAIL;
        else
          state_d = HIGH;
      end

      TRAIL: state_d = DONE;
      DONE:  state_d = IDLE;

      default: state_d = IDLE;
    endcase
  end

  // Sequential logic
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      state_q <= IDLE;
      tx_q    <= 8'd0;
      rx_q    <= 8'd0;
      cnt_q   <= 4'd0;
    end else begin
      state_q <= state_d;

      // Load data at the start of a transfer
      if (state_q == IDLE && start_i) begin
        tx_q  <= tx_i;
        rx_q  <= 8'd0;
        cnt_q <= 4'd0;
      end

      // First MISO sample: LEAD to HIGH
      if (state_q == LEAD) begin
        rx_q  <= {rx_q[6:0], miso_i};
        cnt_q <= 4'd1;
      end

      // Sample subsequent MISO bits on rising edges
      if (state_q == LOW && cnt_q < 4'd8) begin
        rx_q  <= {rx_q[6:0], miso_i};
        cnt_q <= cnt_q + 4'd1;
      end

      // Shift transmit data on falling edges
      if (state_q == HIGH && cnt_q < 4'd8) begin
        tx_q <= {tx_q[6:0], 1'b0};
      end
    end
  end

  // Moore outputs
  assign busy_o = (state_q != IDLE);
  assign done_o = (state_q == DONE);
  assign sclk_o = (state_q == HIGH);
  assign cs_n_o = (state_q == IDLE) || (state_q == DONE);
  assign mosi_o = (state_q != IDLE) && tx_q[7];
  assign rx_o   = rx_q;

endmodule
