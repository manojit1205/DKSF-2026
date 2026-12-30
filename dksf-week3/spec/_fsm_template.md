# Block: <name>
Purpose: <one sentence: what the machine controls>

## Ports
| Name | Dir | Width | Description |
|---|---|---|---|
| <port> | <in/out> | <bits> | <what it means> |

## States
| State | What the outputs are in this state | How long it lasts |
|---|---|---|
| <STATE> | <cs_n, sclk, busy, done ...> | <one cycle / until ...> |

## Transitions
| From | Condition | To | Also happens at that edge |
|---|---|---|---|
| <STATE> | <start_i = 1 / always / cnt = 7> | <STATE> | <load tx, shift rx ...> |

## Behaviour
R1. <a numbered, testable rule, with exact values>
R2. <...>

## Corner cases
- <start while busy, reset in the middle of a transfer, back-to-back transfers ...>

## How it is tested
- <directed cases, random streams, assertions: which one catches what>
