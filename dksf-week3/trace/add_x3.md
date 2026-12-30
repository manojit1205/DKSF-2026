# Trace: ADD x3, x1, x2 through Kalam-SoC

Name: Manojit Das  
Date: 31 December 2026

The instruction, as the assembler writes it: `add x3, x1, x2`.

Before execution:
- x1 = `0xFFFFFFFF` (−1)
- x2 = `0x00000001` (+1)
- PC = `0x00000018`

Its 32-bit instruction word in hexadecimal is **`0x002081B3`**.

| Field | Bits | Binary | Meaning |
|---|---|---|---|
| funct7 | 31:25 | 0000000 | ADD |
| rs2 | 24:20 | 00010 | x2 |
| rs1 | 19:15 | 00001 | x1 |
| funct3 | 14:12 | 000 | ADD |
| rd | 11:7 | 00011 | x3 |
| opcode | 6:0 | 0110011 | OP |

## Fetch

**B1, the PC unit**, holds `pc_q = 0x00000018`. This address is supplied to **B2, the instruction memory**, which fetches the 32-bit instruction word `0x002081B3`. The PC identifies the instruction location; it does not perform the addition of register values.

If B1 had a bug, the processor might fetch from the wrong address. If B2 had a bug, it could return an incorrect instruction, causing the decoder and later blocks to operate on the wrong instruction.

## Decode

**B3, the instruction decoder**, reads opcode `0110011`, funct3 `000`, and funct7 `0000000`. These fields identify the instruction as an R-type ADD.

The important control signals are:

| Control field | Value | Reason |
|---|---|---|
| `reg_we` | 1 | The result must be written to rd |
| `alu_src_a` | `SRC_A_RS1` | First ALU operand comes from rs1 |
| `alu_src_b` | `SRC_B_RS2` | Second ALU operand comes from rs2 |
| `alu_op` | `ALU_ADD` | The ALU performs addition |
| `wb_sel` | `WB_ALU` | The ALU result is written back |
| `mem_re` | 0 | No memory read |
| `mem_we` | 0 | No memory write |
| `branch` | 0 | This is not a branch |
| `jal` | 0 | This is not JAL |
| `jalr` | 0 | This is not JALR |

**B4, the immediate generator**, is not needed for this R-type operation. The ALU takes its second operand directly from the register file instead of an immediate. Any immediate-generator output is ignored.

If B3 selected `SRC_B_IMM` instead of `SRC_B_RS2`, the ALU would use the wrong second operand and produce an incorrect result.

## Register read

**B5, the register file**, reads both source registers.

- Read port 1: `rs1_i = 5'd1`, giving `rs1_data_o = 0xFFFFFFFF`.
- Read port 2: `rs2_i = 5'd2`, giving `rs2_data_o = 0x00000001`.

The destination register is `rd = 5'd3`, which will receive the result.

If B5 had a bug in its address selection or read ports, the ALU could receive values from the wrong registers. This would produce an incorrect result even if the ALU itself worked correctly.

## Execute

**B6, the ALU**, receives:

- Operand A = `0xFFFFFFFF`
- Operand B = `0x00000001`
- Operation = `ALU_ADD`

The calculation is:

`0xFFFFFFFF + 0x00000001 = 0x1_00000000`

The ALU operates on 32-bit values, so the carry beyond bit 31 is discarded. The final 32-bit result is:

**`0x00000000`**

This is also mathematically −1 + 1 = 0.

**B7, the branch comparator**, may receive the register operands, but its comparison result is not used because `branch = 0`.

**B8, the load/store unit**, does nothing because both `mem_re` and `mem_we` are zero.

If B6 had an addition or carry-handling bug, the result could be incorrect. If B7 or B8 incorrectly affected this instruction, the processor could perform an unwanted branch or memory operation.

## Write back

The control signal `wb_sel = WB_ALU` selects the ALU result. Since `reg_we = 1`, **B5, the register file**, receives:

- Destination: `rd = 3`
- Write data: `0x00000000`
- Write enable: `we = 1`

At the rising clock edge, x3 is updated with `0x00000000`. Before that edge, the old value of x3 remains stored.

If the destination were x0 instead of x3, the write must be ignored because the RISC-V zero register always reads zero.

## Next PC

**B1, the PC unit**, checks the control signals. Since `branch = 0`, `jal = 0`, and `jalr = 0`, this is an ordinary sequential instruction.

Therefore:

`Next PC = PC + 4`

`Next PC = 0x00000018 + 0x00000004`

**Next PC = `0x0000001C`**

At the rising clock edge, the processor updates both the PC to `0x0000001C` and x3 to `0x00000000`.

This completes the single-cycle execution of `add x3, x1, x2` through Kalam-SoC.
