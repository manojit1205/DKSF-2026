# Debug log - Week 3

Log every real bug you find: at least three this week (there are four planted ones). Write the
Hypothesis BEFORE you look at the code. A waveform is often the best Proof: say which signal, which
cycle.

## Bug 1: Blocking assignments in shift register
Date: 31 Dec 2026    Block: shift4    Found by: checker / lint

Symptom: Checker reported incorrect q_o values during shift and hold cycles. Lint reported five BLKSEQ warnings in rtl/shift4.sv.

Hypothesis: The shift operation might be updating multiple register bits within the same clock edge.

Root cause: Blocking assignments (=) updated q_o immediately, so each subsequent assignment used the newly updated value instead of the previous clock-cycle value.

Fix: Replaced the individual blocking assignments with the non-blocking assignment:
q_o <= {q_o[2:0], d_i};

Proof: python dksf_check.py --only shift4 passed 518/518 cycles (5/5). Lint passed with zero warnings (10/10).

Lesson: Use non-blocking assignments (<=) for sequential register updates.

## Bug 2: Register x0 was writable and readable
Date: 31 Dec 2026    Block: regfile    Found by: checker

Symptom: Register file behavior did not satisfy the x0 hardwired-zero requirement.

Hypothesis: The register file might not be enforcing the special behavior of register x0.

Root cause: The write logic allowed writes to x_q[0], and both combinational read ports directly accessed the register array without checking whether the requested address was zero.

Fix: Prevented writes when rd_i == 0 and added conditional read logic that always returns 32'd0 when rs1_i or rs2_i is zero.

Proof: python dksf_check.py --only regfile passed 6080/6080 cycles for seeds 1, 7, 42 and 2026. Lint passed with zero warnings.

Lesson: RISC-V register x0 must always return zero, regardless of attempted writes.

## Bug 3: Incorrect JALR misalignment detection

Date: 31 Dec 2026    Block: pc_unit    Found by: checker

Symptom: The checker reported incorrect misaligned_o values for JALR instructions.

Hypothesis: The JALR target alignment calculation might not account for the bit-zero clearing operation.

Root cause: The misalignment logic checked both lower bits of alu_res_i before accounting for the fact that JALR clears bit 0.

Fix: Changed the JALR misalignment calculation to check only alu_res_i[1], because bit 0 is cleared when forming the JALR target. Also combined the sequential PC and halted-state updates into one always_ff block to avoid multiple procedural drivers.

Proof: python dksf_check.py --only pc_unit passed 4026/4026 cycles (15/15). python dksf_check.py --only lint passed with zero warnings (10/10).

Lesson: Check alignment using the final target address after applying the instruction's address-modification rules.

## Bug 4: SPI transfer did not complete after eight bits

Date: 31 Dec 2026    Block: spi_xfer    Found by: checker

Symptom: The SPI controller did not correctly complete the eight-bit transfer and produced incorrect timing and output signals.

Hypothesis: The SPI state transition and bit-counting logic might not correctly identify the final bit.

Root cause: The LOW state did not transition to TRAIL after the final bit. The 3-bit counter also could not represent eight completed bits.

Fix: Changed the counter to 4 bits, added the final-bit transition from LOW to TRAIL, and implemented MISO sampling on all eight rising edges.

Proof: python dksf_check.py --only spi_xfer passed 4081/4081 cycles (20/20).

Lesson: FSM transition conditions and counter width must support the complete transfer length.
