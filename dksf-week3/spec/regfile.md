# Block: RISC-V Register File
Purpose: Stores 32-bit values in 32 general-purpose registers and provides two combinational read ports.

## Ports
| Name | Dir | Width | Description |
|---|---|---|---|
| clk | in | 1 | Rising-edge clock |
| rst_n | in | 1 | Active-low synchronous reset |
| rs1_i | in | 5 | Address of the first source register |
| rs2_i | in | 5 | Address of the second source register |
| rs1_data_o | out | 32 | Data read from the first source register |
| rs2_data_o | out | 32 | Data read from the second source register |
| we_i | in | 1 | Enables a register write |
| rd_i | in | 5 | Address of the destination register |
| rd_data_i | in | 32 | Data to write |

## Behaviour
R1. The register file contains 32 registers, x0 through x31, each 32 bits wide.
R2. Register x0 always returns 32'd0 on both read ports.
R3. A write to x0 is ignored, regardless of the write data.
R4. Both read ports operate combinationally and independently.
R5. When we_i is 1 and rd_i is not zero, rd_data_i is written to the selected register at the rising clock edge.
R6. When a register is read and written on the same rising edge, the read output before that edge reflects the old stored value.
R7. When rst_n is 0 at a rising edge, all 32 registers are cleared to zero.

## Corner cases
- Reading x0 on either or both read ports.
- Attempting to write to x0.
- Reading two different registers simultaneously.
- Reading a register on the same edge that it is written.
- Reset asserted while registers contain nonzero values.

## Assumptions
- Reset is synchronous and active low.
- Register writes occur only on the rising clock edge.
- Read outputs are combinational.

## How it is tested
- Directed and random register-file tests check reset, x0, write/read, dual-read, same-cycle behaviour and no-write cases.
- RP1 checks x0 reads, RP2 checks visibility of a previous-cycle write on both ports, and RP3 checks reset behaviour.
