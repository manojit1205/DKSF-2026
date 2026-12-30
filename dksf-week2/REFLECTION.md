# Week 2 reflection

1. The bug that took longest, and what finally showed you the cause:
   The J-type packed structure had an incorrect immediate field width, and calculating the total 32-bit instruction width revealed the problem.

2. Where the contract (the RV32I spec and rv32i_pkg) stopped an argument or a guess:
   The RV32I instruction formats defined the exact bit positions, immediate layouts, signed operations, and unsigned operations, preventing assumptions.

3. One instruction you traced from its 32 bits to the ALU result, in your own words:
   I traced an ADD instruction by identifying its opcode, registers, funct3 and funct7 fields, then understanding how the ALU adds both operands.

4. One thing you would do differently next week:
   I would read the specifications more carefully, calculate bit widths before coding, and verify each module with corner cases earlier.

5. Hours spent: live 4  lab 12  reading 5
