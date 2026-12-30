# Week 3 reflection

1. The bug that a waveform showed you faster than the FAIL lines did, and what you saw: The SPI waveform helped me understand the transfer sequence, observe the counter progression, and identify why the controller was not completing correctly.

2. Why x0 must be wired to zero, and what would break in real programs if it were not: RISC-V register x0 must always return zero because instructions use it as a constant source. If writable, arithmetic, comparisons and other programs could produce incorrect results.

3. One assertion you wrote, and the bug it would catch in someone else's design: My SP4 assertion checks that the SPI controller does not remain busy for more than 19 consecutive cycles, catching a transfer FSM that gets stuck.

4. One thing you would do differently next week: Next week, I will draw the state diagram first, plan the verification cases earlier, and use waveforms alongside simulation results while debugging.

5. Hours spent: live 5  lab 15  reading 5
