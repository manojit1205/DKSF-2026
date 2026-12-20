# Block: comparator
Purpose: Compare two W-bit numbers as unsigned or two's-complement signed values.

## Ports
| Name | Dir | Width | Description |
|---|---|---|---|
| a | in | W | First operand |
| b | in | W | Second operand |
| is_signed | in | 1 | Mode: 0 = unsigned comparison, 1 = two's-complement signed comparison |
| lt | out | 1 | 1 when a is less than b |
| eq | out | 1 | 1 when a equals b |
| gt | out | 1 | 1 when a is greater than b |

## Behaviour
R1. When is_signed = 0, a and b are compared as unsigned numbers.
R2. When is_signed = 1, a and b are compared as two's-complement signed numbers (for W = 4, 4'b1111 = -1, which is less than 4'b0001).
R3. lt = 1 exactly when a < b in the selected mode.
R4. eq = 1 exactly when a == b. This is the same result in both modes, since identical bit patterns are equal either way.
R5. gt = 1 exactly when a > b in the selected mode.
R6. Exactly one of lt, eq and gt is high for every input combination.
R7. The block is purely combinational: outputs depend only on the current inputs.

## Corner cases
- Equal values (a == b) in both modes: eq = 1, lt = 0, gt = 0.
- Zero: a = 0 and b = 0, and zero compared with nonzero values in both modes.
- Maximum unsigned values: a = 2^W - 1 against smaller values, with is_signed = 0.
- Same bit patterns, different modes: a = 4'b1111, b = 4'b0001 gives gt = 1 when unsigned (15 > 1) and lt = 1 when signed (-1 < 1).
- Signed negative values: both negative, and one negative with one positive.
- Most negative value (2^(W-1), for example 4'b1000 = -8) against the most positive value (4'b0111 = 7) with is_signed = 1.
- Switching is_signed with a and b held fixed, checking that the outputs change as expected.

## Assumptions
- W is positive (W >= 1); the default is W = 4.
- is_signed is a static or slowly changing mode input; the output is combinational.
- a and b are always fully driven (no X or Z values).

## How it is tested
- Exhaustive for W = 4: all 512 combinations of a (16), b (16) and is_signed (2).
- Each case checks the expected lt, eq and gt, plus the one-hot property (exactly one output high).
- Run with python dksf_check.py --only comparator.
