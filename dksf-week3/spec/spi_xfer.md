# Block: SPI Transfer Controller
Purpose: Controls one eight-bit, most-significant-bit-first SPI mode-0 transfer.

## Ports
| Name | Dir | Width | Description |
|---|---|---|---|
| clk | in | 1 | Rising-edge clock |
| rst_n | in | 1 | Active-low synchronous reset |
| start_i | in | 1 | Starts a transfer when idle |
| tx_i | in | 8 | Byte to transmit |
| miso_i | in | 1 | Serial data received from the SPI slave |
| busy_o | out | 1 | Indicates that a transfer is active |
| done_o | out | 1 | Indicates completion of a transfer |
| rx_o | out | 8 | Received byte |
| sclk_o | out | 1 | SPI serial clock |
| mosi_o | out | 1 | Master-out serial data |
| cs_n_o | out | 1 | Active-low chip select |

## States
| State | What the outputs are in this state | How long it lasts |
|---|---|---|
| IDLE | cs_n_o=1, sclk_o=0, busy_o=0, done_o=0, mosi_o=0 | Until start_i=1 |
| LEAD | cs_n_o=0, sclk_o=0, busy_o=1, done_o=0 | 1 cycle |
| HIGH | cs_n_o=0, sclk_o=1, busy_o=1, done_o=0 | 1 cycle |
| LOW | cs_n_o=0, sclk_o=0, busy_o=1, done_o=0 | 1 cycle |
| TRAIL | cs_n_o=0, sclk_o=0, busy_o=1, done_o=0 | 1 cycle |
| DONE | cs_n_o=1, sclk_o=0, busy_o=1, done_o=1 | 1 cycle |

## Transitions
| From | Condition | To | Also happens at that edge |
|---|---|---|---|
| IDLE | start_i=0 | IDLE | No transfer starts |
| IDLE | start_i=1 | LEAD | Load tx_i, clear rx and bit counter |
| LEAD | Always | HIGH | Sample first MISO bit into rx |
| HIGH | Always | LOW | Shift transmit register for the next bit when more bits remain |
| LOW | Counter less than 8 | HIGH | Sample MISO and increment bit counter |
| LOW | Counter equals 8 | TRAIL | Finish the eight-bit transfer |
| TRAIL | Always | DONE | Keep serial clock low and chip select active |
| DONE | Always | IDLE | Deassert done and chip select |
| Any state | rst_n=0 at rising edge | IDLE | Clear transmit, receive and counter registers |

## Behaviour
R1. A transfer starts only when start_i is asserted while the controller is in IDLE.
R2. A start request during any non-IDLE state is ignored.
R3. tx_i is loaded when a transfer starts.
R4. The controller transmits eight bits, most significant bit first, on mosi_o.
R5. The controller samples miso_i on each rising edge of sclk_o and shifts the sampled bits into rx_o.
R6. sclk_o is low in IDLE, LEAD, LOW, TRAIL and DONE, and high only in HIGH.
R7. cs_n_o is high in IDLE and DONE and low during the active transfer states.
R8. busy_o is high in every state except IDLE.
R9. done_o is high only in DONE.
R10. A transfer takes 19 busy cycles: LEAD, eight HIGH-LOW pairs, TRAIL and DONE.
R11. Reset returns the controller to IDLE and clears its transfer registers.

## Corner cases
- Reset while a transfer is active.
- start_i asserted while the controller is busy.
- Consecutive transfer requests.
- Received data containing all zeros or all ones.
- Correct handling of the eighth received bit.
- SCLK and chip-select levels during IDLE and DONE.

## How it is tested
- Directed and random SPI tests check reset, idle, transfer, completion and start-while-busy behaviour.
- SP1 checks SCLK while chip select is inactive, SP2 checks start acceptance, SP3 checks completion, and SP4 checks the maximum busy duration.
