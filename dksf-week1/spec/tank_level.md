# Block: tank_level
Purpose: Show a village water tank's level on 4 LEDs, control the fill pump, and flag a faulty sensor.

## Ports
| Name | Dir | Width | Description |
|---|---|---|---|
| level | in | 4 | Tank level, 0 (empty) to 15 (full) |
| sensor_ok | in | 1 | 1 = sensor working, 0 = sensor fault |
| state | out | 2 | tank_state_e: EMPTY, LOW, HALF or FULL |
| led | out | 4 | Level indicator LEDs |
| pump_on | out | 1 | 1 = pump running |
| fault | out | 1 | 1 = sensor fault |

## Behaviour
R1. When sensor_ok = 1, level 0-2 gives state EMPTY, 3-6 LOW, 7-11 HALF, 12-15 FULL.
R2. When sensor_ok = 1, led is 0001 for EMPTY, 0011 for LOW, 0111 for HALF, 1111 for FULL.
R3. pump_on = 1 only when state is EMPTY and sensor_ok = 1; otherwise pump_on = 0.
R4. When sensor_ok = 1, fault = 0.
R5. When sensor_ok = 0, fault = 1, pump_on = 0, led = 1010 and state = EMPTY, whatever level is.

## Corner cases
- Band boundaries: level 2/3, 6/7 and 11/12.
- level = 0 and level = 15.
- sensor_ok = 0 with every level value (0 to 15).
- Pump must never run during a sensor fault, even at level 0.

## Assumptions
- level is an unsigned 4-bit value, so only 0 to 15 can occur.
- Outputs are purely combinational (no clock, no stored state).

## How it is tested
- Exhaustive: all 32 combinations of level (16) and sensor_ok (2), checked with python dksf_check.py --only tank_level.
