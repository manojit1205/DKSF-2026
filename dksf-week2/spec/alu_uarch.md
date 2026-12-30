# Microarchitecture: RV32I Arithmetic Logic Unit

Purpose: Describes the internal combinational datapath that selects and performs the ten RV32I ALU operations.

## Sub-blocks

| Sub-block | Operations it serves | Inputs | Output |
|---|---|---|---|
| Arithmetic unit | ALU_ADD, ALU_SUB | a_i, b_i | Arithmetic result |
| Shift unit | ALU_SLL, ALU_SRL, ALU_SRA | a_i, b_i[4:0] | Shift result |
| Comparison unit | ALU_SLT, ALU_SLTU | a_i, b_i | Comparison result |
| Logic unit | ALU_XOR, ALU_OR, ALU_AND | a_i, b_i | Logical result |
| Result selector | All operations | op_i and operation results | res_o |

## Datapath

The two 32-bit operands a_i and b_i are supplied to the combinational ALU. The operation selector op_i determines which operation is performed.

The arithmetic unit performs addition and subtraction. The shift unit uses only b_i[4:0] as its shift amount. The comparison unit performs signed or unsigned comparisons depending on the selected operation. The logic unit performs bitwise XOR, OR and AND operations.

A case statement selects the result corresponding to op_i and drives res_o. If no supported operation matches, the output is set to zero.

There is no clock, pipeline register or internal state in this ALU.

## Decisions

- A combinational implementation was selected instead of a clocked implementation because the ALU must produce a result without waiting for a clock edge.
- The shift amount uses only b_i[4:0] because a 32-bit operand has 32 possible shift positions.
- Signed comparison uses $signed operands, while unsigned comparison uses the original unsigned operands.
- Arithmetic right shift uses the signed right-shift operator so that the sign bit is preserved.
- A default zero result is used for unsupported operation values.

## Review questions

- Is the operation selection and result generation sufficiently clear and easy to verify?
- Are the signed and unsigned comparison implementations correct for all 32-bit operand combinations?
- Are the shift operations correctly handling shift amounts from 0 to 31?
