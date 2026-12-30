// =============================================================================
// ex11_lift_door.sv - the block that example 11's assertions watch (ex11_lift_props.sv)
// DKSF Week 3.  python examples/run_examples.py ex11   (needs Verilator)
// =============================================================================
//
// A lift door controller. open_req_i opens the door, unless the lift is moving. close_req_i closes
// it. go_i makes the lift move, but only while the door is closed. The one rule that must NEVER
// break: the door is never open while the lift moves.

module ex11_lift_door (
    input  logic clk,
    input  logic rst_n,
    input  logic open_req_i,
    input  logic close_req_i,
    input  logic go_i,
    output logic door_open_o,
    output logic moving_o
);
  logic door_q, moving_q, door_d;

  always_comb begin
    door_d = door_q;
    if (open_req_i && !moving_q) door_d = 1'b1;
    else if (close_req_i)        door_d = 1'b0;
  end

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      door_q   <= 1'b0;
      moving_q <= 1'b0;
    end else begin
      door_q   <= door_d;
      moving_q <= go_i && !door_d;     // move only if the door will be closed
    end
  end

  assign door_open_o = door_q;
  assign moving_o    = moving_q;
endmodule
