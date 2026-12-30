# Block: RV32I Arithmetic Logic Unit (ALU)

Purpose: Performs arithmetic, logical, comparison and shift operations on two 32-bit operands according to the RV32I instruction set.

## Ports

| Name | Dir | Width | Description |
|---|---|---|---|
| a_i | in | 32 | First ALU operand |
| b_i | in | 32 | Second ALU operand |
| op_i | in | 4 | ALU operation selector from alu_op_e |
| res_o | out | 32 | Result of the selected operation |

## Behaviour

R1. ALU_ADD shall calculate a_i + b_i, retaining the lower 32 bits.

R2. ALU_SUB shall calculate a_i - b_i, retaining the lower 32 bits.

R3. ALU_SLL shall shift a_i left by b_i[4:0], filling vacant bits with zeros.

R4. ALU_SRL shall shift a_i right logically by b_i[4:0], filling vacant bits with zeros.

R5. ALU_SRA shall shift a_i right arithmetically by b_i[4:0], preserving the sign bit.

R6. ALU_SLT shall return 1 when a_i is less than b_i as signed two's-complement numbers, otherwise 0.

R7. ALU_SLTU shall return 1 when a_i is less than b_i as unsigned numbers, otherwise 0.

R8. ALU_XOR shall perform a bitwise exclusive-OR operation.

R9. ALU_OR shall perform a bitwise OR operation.

R10. ALU_AND shall perform a bitwise AND operation.

R11. For an unsupported operation value, res_o shall be zero.

## Corner cases

- Addition and subtraction overflow, with results retaining only 32 bits.
- Signed comparison involving negative and positive operands.
- Unsigned comparison involving values with bit 31 set.
- Arithmetic right shift of a negative operand.
- Shift amounts of 0 and 31.
- Values of b_i where upper 27 bits are nonzero; only b_i[4:0] shall affect shifts.
- Zero operands and all-one operands.

## Assumptions

- Both operands are 32-bit values.
- The operation selector uses the alu_op_e enumeration.
- The ALU is combinational and has no clock or internal state.
- Shift amounts are limited to the lower five bits of b_i.

## How it is tested

- R1 and R2: addition and subtraction test vectors.
- R3, R4 and R5: logical and arithmetic shift tests.
- R6 and R7: signed and unsigned comparison tests.
- R8, R9 and R10: bitwise operation tests.
- R11: default operation test.
- Run python3 dksf_check.py --only alu with multiple seeds.
- Run python3 dksf_check.py --only lint.
