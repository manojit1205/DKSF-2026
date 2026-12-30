# Worked example for A6: ADDI x5, x5, -1 through Kalam-SoC

This is an **example**: a complete trace of a *different* instruction, written the way we expect
yours. Read it, then write `trace/add_x3.md` for `add x3, x1, x2` yourself. Your instruction is a
different type (R-type, not I-type), so several answers below are **different** for yours. The
questions at the end show you which ones.

---

# Trace: ADDI x5, x5, -1 through Kalam-SoC
Name: (example)    Date: (example)

The instruction, as the assembler writes it: `addi x5, x5, -1`. It counts a loop down by one.
Before it runs: **x5 = 10** (0x0000_000A), and the **PC = 0x0000_0018**.

Its 32-bit word, in hex: **0xFFF28293**. Its fields, decoded by hand as in Week 2 (I-type):

| Bits | 31:20 imm[11:0] | 19:15 rs1 | 14:12 funct3 | 11:7 rd | 6:0 opcode |
| --- | --- | --- | --- | --- | --- |
| Binary | 1111 1111 1111 | 00101 | 000 | 00101 | 0010011 |
| Meaning | −1 | x5 | ADDI | x5 | OP-IMM |

Check: 1111 1111 1111 0010 1000 0010 1001 0011 = F F F 2 8 2 9 3.

## Fetch
**B1, the PC unit**, holds `pc_q = 0x0000_0018` from the last clock edge. The PC goes to
**B2, the instruction memory**, which returns the 32-bit word stored at byte address 0x18 (word 6):
`0xFFF28293`. Nothing is computed here: the PC only says *where* to read.

*If B1 had a bug*: a PC that never left reset, or skipped by 8, fetches the wrong word, and every
later stage faithfully does the wrong thing. That is why a PC bug looks like "the program goes mad".

## Decode
**B3, the decoder**, reads the opcode `0010011` (OP-IMM) and funct3 `000`: ADDI. It sets the
`ctrl_t` fields:

| Field | Value | Why |
| --- | --- | --- |
| `reg_we` | 1 | ADDI writes its result to rd |
| `alu_src_a` | `SRC_A_RS1` | first operand: register rs1 |
| `alu_src_b` | `SRC_B_IMM` | second operand: the **immediate**, not a register |
| `alu_op` | `ALU_ADD` | add |
| `imm_type` | `IMM_I` | the immediate is in bits 31:20 |
| `wb_sel` | `WB_ALU` | the ALU result is what gets written |
| `mem_re`, `mem_we`, `branch`, `jal`, `jalr`, `illegal`, `halt_req` | 0 | none of these |

**B4, the immediate generator**, takes bits 31:20, `0xFFF`, and sign-extends bit 31 (a 1) into the
upper 20 bits: `imm = 0xFFFF_FFFF`, which is −1. Your Week 2 sign extension, at work.

*If B3 had a bug*: `alu_src_b = SRC_B_RS2` would add x31 instead of −1. *If B4 zero-extended*:
the immediate would be `0x0000_0FFF` = 4095, x5 would become 4105, and the loop would never end.

## Register read
**B5, the register file**. Read port 1 gets `rs1 = 5` and returns **10** (`0x0000_000A`). Read
port 2 gets bits 24:20 = `11111`, so it reads x31 as well, but nobody uses that value:
`alu_src_b` chose the immediate. (In an I-type, bits 24:20 are part of the immediate, not a
register number. The register file reads anyway; the multiplexer ignores it.)

*If B5 had a bug*: a read of the wrong register gives a wrong but plausible result, which is the
hardest kind of bug to see.

## Execute
**B6, the ALU**, gets `a = 0x0000_000A` and `b = 0xFFFF_FFFF`, with `ALU_ADD`. In 32 bits,
10 + 0xFFFF_FFFF = 0x1_0000_0009: the carry out of bit 31 is dropped, leaving **9**
(`0x0000_0009`). Adding −1 in two's complement *is* subtracting 1; the ALU does not know the
number was negative. **B7**, the branch comparator, also sees operands, but `branch = 0`, so its
answer is ignored. **B8**, the load/store unit, does nothing: `mem_re = mem_we = 0`.

*If B6 had a bug*: a carry bug in the adder gives a wrong result only for some values. This
example (a carry across all 32 bits) is a good test of it.

## Write back
`wb_sel = WB_ALU`, so the write data is the ALU result, **9**. B5's write port gets `rd = 5`,
`wdata = 9`, `we = 1`. At the **rising clock edge that ends this cycle**, x5 becomes 9. Until that
edge, x5 still reads as 10.

*If B5 had a bug*: if writes to x0 were not dropped, `addi x0, x0, 0` (the NOP) would still be
fine, but any instruction writing x0 would corrupt "zero" for every later instruction.

## Next PC
**B1**: ADDI is not a branch, a JAL or a JALR (all three control fields are 0), so the next PC is
**PC + 4 = 0x0000_001C**, loaded at the **same edge** as the write back. One cycle, one
instruction: this is a single-cycle processor.

*If B1 had a bug*: choosing the branch target when `branch = 0` would jump somewhere random after
an ordinary add.

---

## Now yours: questions to answer before you write `add_x3.md`

1. ADD is R-type. Draw its field table. Which bits hold rs2? Which hold funct7, and what is its
   value for ADD (and how does it differ for SUB)?
2. Which `ctrl_t` fields are **different** from ADDI's? (Think about `alu_src_b` and `imm_type`.)
   Is B4 used at all? What does it output, and why does nobody care?
3. Which read ports of B5 are used, with which register numbers? Choose values for x1 and x2 and
   say what comes out of each port.
4. What does B6 compute, with your values? Pick values that test something: for example, one
   negative, or a sum that carries.
5. What is written, where, and when? What would happen if rd were x0?
6. What is the next PC, and why?
7. For each stage: *what would go wrong for this instruction if that block had a bug?* This is the
   question the mentors ask in the walkthrough.

## For the 5-minute walkthrough
- Start with the word in hex and the field table: it proves you decoded it yourself.
- Walk the stages in order, **with your values**, pointing at the block (B1 to B8) each time.
- For each stage, one sentence on what a bug there would look like.
- Finish with the clock edge: what changes at the edge (x3, the PC), and what does not.
