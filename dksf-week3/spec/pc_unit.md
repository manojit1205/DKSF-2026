# Block: Program Counter Unit
Purpose: Maintains the current instruction address and calculates the address of the next instruction.

## Ports
| Name | Dir | Width | Description |
|---|---|---|---|
| clk | in | 1 | Rising-edge clock |
| rst_n | in | 1 | Active-low synchronous reset |
| core_hold_i | in | 1 | Holds the core in reset state |
| halt_i | in | 1 | Requests the processor to halt |
| ctrl_i | in | ctrl_t | Control signals from the instruction decoder |
| br_taken_i | in | 1 | Indicates that a branch condition is true |
| imm_i | in | 32 | Sign-extended immediate value |
| alu_res_i | in | 32 | ALU result, used for JALR target |
| pc_o | out | 32 | Current program counter |
| pc4_o | out | 32 | Current PC plus four |
| halted_o | out | 1 | Indicates that the processor is halted |
| misaligned_o | out | 1 | Indicates a misaligned control-transfer target |

## Behaviour
R1. pc4_o must continuously equal pc_o + 32'd4.
R2. For a JALR instruction, the next PC is alu_res_i with bit 0 cleared.
R3. For a JAL instruction, the next PC is pc_o + imm_i.
R4. For a taken branch, the next PC is pc_o + imm_i.
R5. For an ordinary instruction or an untaken branch, the next PC is pc_o + 32'd4.
R6. misaligned_o is asserted when a jump or taken branch target is not aligned to a four-byte boundary.
R7. For JALR, alignment is checked after clearing bit 0; bit 1 determines whether the target is misaligned.
R8. When halt_i is asserted at a rising edge, halted_o becomes 1 and the PC stops advancing.
R9. Once halted, the PC remains frozen until reset or core hold.
R10. When rst_n is 0 or core_hold_i is 1 at a rising edge, pc_o and halted_o are cleared to zero.

## Corner cases
- JALR target with bit 0 set.
- JALR target with bit 1 set.
- Taken and untaken branch conditions.
- Jump or branch targets that are not four-byte aligned.
- Halt request while the PC is advancing.
- Reset or core hold while halted.

## Assumptions
- The control input is the ctrl_t type defined in rv32i_pkg.
- Only ctrl_i.jal, ctrl_i.jalr and ctrl_i.branch are used by this block.
- Reset and core hold are synchronous and active low for reset.

## How it is tested
- Directed and random tests check reset, sequential PC increment, JAL, JALR, branch, alignment, halt and hold behaviour.
