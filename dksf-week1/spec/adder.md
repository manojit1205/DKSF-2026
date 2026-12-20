# Block: adder
Purpose: W-bit unsigned addition with carry-in and carry-out.

## Ports
| Name | Dir | Width | Description |
|---|---|---|---|
| a | in | W | First unsigned operand |
| b | in | W | Second unsigned operand |
| cin | in | 1 | Carry-in |
| sum | out | W | Lower W bits of a + b + cin |
| cout | out | 1 | Carry-out: the bit above the W-bit sum |

## Behaviour
R1. The full result {cout, sum} equals a + b + cin, treating a and b as unsigned.
R2. sum holds the lower W bits of the result.
R3. cout holds the extra carry bit (bit W of the result).
R4. cout = 1 exactly when a + b + cin >= 2^W (unsigned overflow).
R5. The block is purely combinational: outputs depend only on the current inputs.

## Corner cases
- Zero inputs: a = 0, b = 0, cin = 0 gives sum = 0, cout = 0.
- Zero inputs with carry-in: a = 0, b = 0, cin = 1 gives sum = 1, cout = 0.
- Maximum inputs: a = b = 2^W - 1, cin = 0 gives sum = 2^W - 2, cout = 1.
- Maximum inputs with carry-in: a = b = 2^W - 1, cin = 1 gives sum = 2^W - 1, cout = 1.
- Carry-in alone causing overflow: a = 2^W - 1, b = 0, cin = 1 gives sum = 0, cout = 1.
- Overflow in general: any case where a + b + cin >= 2^W wraps sum and sets cout.

## Assumptions
- W is at least 1.
- a and b are unsigned; two's complement or signed overflow is out of scope.

## How it is tested
- Exhaustive for W = 4: all 512 combinations of a (16), b (16) and cin (2).
- 1,000 random vectors for W = 32, compared against a reference model of a + b + cin.
- Run with python dksf_check.py --only adder.
