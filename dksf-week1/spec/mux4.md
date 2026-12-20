# Block: mux4
Purpose: Select one of four W-bit inputs.

## Ports
| Name | Dir | Width | Description |
|---|---|---|---|
| d0 | in | W | Data input selected when sel = 00 |
| d1 | in | W | Data input selected when sel = 01 |
| d2 | in | W | Data input selected when sel = 10 |
| d3 | in | W | Data input selected when sel = 11 |
| sel | in | 2 | Select code |
| y | out | W | Selected data input |

## Behaviour
R1. When sel = 00, y = d0.
R2. When sel = 01, y = d1.
R3. When sel = 10, y = d2.
R4. When sel = 11, y = d3.
R5. The block is purely combinational: y depends only on the current inputs.
R6. The unselected inputs never affect y.

## Corner cases
- All four sel values (00, 01, 10, 11), each checked against its matching input.
- All inputs equal: y equals that value for every sel.
- Only the selected input differs from the others: y must follow it.
- All zeros (every d = 0) and all ones (every d = 2^W - 1).
- Alternating patterns (for example 8'hAA and 8'h55) on neighbouring inputs, to catch swapped inputs.
- Changing sel while the data inputs stay fixed, and the reverse.

## Assumptions
- W is positive (W >= 1); the default is W = 8.
- sel is always a valid 2-bit value (0 to 3).

## How it is tested
- 1,000 checker tests with random data and sel values, run with python dksf_check.py --only mux4.
