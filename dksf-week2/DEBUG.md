
# Debug log - Week 2

## Bug 1: Incorrect J-type immediate field width

Date: 2026-12-27
Block: rv32i_pkg
Found by: self-checker

Symptom:
The package checker reported:
FAIL every instruction struct must be exactly 32 bits

Initial result: 62/63 checks passed.

Hypothesis:
Reconstructed after the failure: one or more packed instruction structs probably had an incorrect field width, causing the total struct width to differ from 32 bits.

Root cause:
The J-type struct declared imm10_1 as logic [10:0], which is 11 bits wide. The field must be 10 bits wide.

Fix:
Changed:
logic [10:0] imm10_1;

To:
logic [9:0] imm10_1;

Proof:
python3 dksf_check.py --only pkg

PASS: 63/63 checks.

Additional verification:
Seeds 7, 42, and 2026 also passed 63/63 checks.

Lesson:
Always calculate the total width of a packed struct. Every RV32I instruction format must contain exactly 32 bits.


## Bug 2: Incorrect J-type immediate in decode.csv

Date: 2026-12-30
Block: A2 instruction decode
Found by: self-checker

Symptom:
The decode checker failed the immediate check for instruction 0000006f.

Hypothesis:
I suspected that I had incorrectly decoded the J-type immediate because its instruction bits are scattered across different positions.

Root cause:
The immediate was entered as 24, but the encoded J-type immediate in 0000006f is 0.

Fix:
Changed the J-type immediate in asm/decode.csv from 24 to 0.

Proof:
python3 dksf_check.py --only decode

PASS: 10/10 instructions.

Additional verification:
Seeds 7, 42, and 2026 also passed 10/10 instructions.

Lesson:
Always decode the immediate directly from the instruction bits instead of assuming the branch or jump target offset.


## A3: RV32I ALU Implementation

Date: 2026-12-30
Block: A3 ALU
Found by: Code inspection; verified by self-checker

Issues identified:
1. SLL operation returned zero instead of performing a logical left shift.
2. SLTU operation returned zero instead of performing an unsigned comparison.
3. SLT used an unsigned comparison instead of a signed comparison.
4. SRA used logical right shift instead of arithmetic right shift.

Fix:
- Implemented SLL using a_i << b_i[4:0].
- Implemented SLTU using unsigned comparison.
- Implemented SLT using signed comparison.
- Implemented SRA using $signed(a_i) >>> b_i[4:0].

Verification:
Seed 1: PASS 11000/11000 checks.
Seed 7: PASS 11000/11000 checks.
Seed 42: PASS 11000/11000 checks.
Seed 2026: PASS 11000/11000 checks.

Lesson:
Signed and unsigned operations must be implemented carefully.
Arithmetic right shift must preserve the sign bit.


## A4: RV32I Immediate Generator

Date: 2026-12-30
Block: A4 imm_gen
Found by: Code inspection; verified by self-checker

Issues identified:
1. I-type immediate used zero extension instead of sign extension.
2. S-type immediate had incorrect sign-extension and bit-field assembly.
3. B-type immediate was unimplemented and returned zero.
4. J-type immediate was unimplemented and returned zero.

Fix:
- Implemented correct sign extension for I-type and S-type immediates.
- Implemented B-type immediate extraction, including the sign bit and implicit zero bit.
- Implemented J-type immediate extraction, including the sign bit and implicit zero bit.
- Kept U-type immediate construction using the upper 20 bits shifted left by 12.

Verification:
Seed 1: PASS 10030/10030 checks.
Seed 7: PASS 10030/10030 checks.
Seed 42: PASS 10030/10030 checks.
Seed 2026: PASS 10030/10030 checks.

Lesson:
Immediate generation must follow the exact RISC-V instruction bit layout, including sign extension and implicit zero bits.
