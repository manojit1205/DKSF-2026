# Block: decoder
Purpose: Convert a 3-bit input into an 8-bit one-hot output when enabled.

## Ports
| Name | Dir | Width | Description |
|---|---|---|---|
| en | in | 1 | Enable: 1 = decode, 0 = all outputs low |
| a | in | 3 | Binary input selecting which output bit goes high |
| y | out | 8 | One-hot output (all zeros when disabled) |

## Behaviour
R1. When en = 0, y = 00000000, whatever the value of a.
R2. When en = 1, exactly one bit of y is high.
R3. When en = 1, the high bit position equals the unsigned value of a (y[a] = 1).
R4. The block is purely combinational: y depends only on the current en and a, and never holds a previous value.

## Corner cases
- a = 000 with en = 1 gives y = 00000001.
- a = 111 with en = 1 gives y = 10000000.
- Enable transitions: en going 1 to 0 must clear y immediately, and 0 to 1 must set the bit for the current a.
- en = 0 with every value of a: y must stay 00000000 each time.
- All eight values of a with en = 1, each checked for exactly one bit set at the right position.
- All 16 combinations

## Assumptions
- a is an unsigned 3-bit input ranging from 0 to 7.
- en is a single-bit enable signal.
- The output is purely combinational.

## How it is tested
- Test all eight input values with en = 1.
- Test all eight input values with en = 0.
- Run using: python dksf_check.py --only decoder.
