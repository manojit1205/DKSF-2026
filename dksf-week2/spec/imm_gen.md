# Block: RV32I Immediate Generator

Purpose: Extracts and constructs 32-bit immediate values from RV32I instruction words for use by the processor datapath.

## Ports

| Name | Dir | Width | Description |
|---|---|---|---|
| insn_i | in | 32 | Complete 32-bit instruction word |
| imm_type_i | in | 3 | Immediate format selector from imm_type_e |
| imm_o | out | 32 | Constructed 32-bit immediate value |

## Behaviour

R1. For IMM_I, imm_o shall contain the sign-extended immediate insn_i[31:20].

R2. For IMM_S, imm_o shall contain the sign-extended immediate formed by concatenating insn_i[31:25] and insn_i[11:7].

R3. For IMM_B, imm_o shall contain the sign-extended branch immediate formed from insn_i[31], insn_i[7], insn_i[30:25], insn_i[11:8] and an implicit zero as bit 0.

R4. For IMM_U, imm_o shall contain insn_i[31:12] followed by twelve zero bits.

R5. For IMM_J, imm_o shall contain the sign-extended jump immediate formed from insn_i[31], insn_i[19:12], insn_i[20], insn_i[30:21] and an implicit zero as bit 0.

R6. For an unsupported immediate format, imm_o shall be zero.

## Corner cases

- Negative I-type and S-type immediates.
- Negative B-type and J-type offsets.
- Zero immediate values.
- Maximum positive and minimum negative immediate values.
- B-type and J-type implicit zero bit.
- U-type values with different upper 20-bit patterns.
- Instruction words with nonzero opcode bits.

## Assumptions

- insn_i is a 32-bit RV32I instruction word.
- imm_type_i uses the imm_type_e enumeration.
- I, S, B and J immediates are sign-extended using the instruction sign bit.
- B-type and J-type offsets are even, so bit 0 is always zero.
- U-type immediates have twelve zero bits at the least significant end.
- The opcode bits are not used to select the immediate format.

## How it is tested

- R1: I-type immediate tests.
- R2: S-type immediate tests.
- R3: B-type immediate tests.
- R4: U-type immediate tests.
- R5: J-type immediate tests.
- R6: Default immediate-format test.
- Run python3 dksf_check.py --only imm_gen with multiple seeds.
- Run python3 dksf_check.py --only lint.
