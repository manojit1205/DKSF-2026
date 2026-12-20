# Week 1 reflection

1. The hardest bug this week and how I found it: The hardest bug was the decoder missing an assignment in the disabled condition, which caused an unintended latch. I found it by checking the code paths and testing different input conditions.

2. One system-thinking moment (how my block affects another): I understood that a multiplexer must select the correct input because an incorrect output can affect the next block and cause the entire circuit to behave incorrectly.

3. One Forge Code value I practised, with an example: I practised engineering rigor by carefully debugging my Verilog designs, checking different input combinations, and ensuring that all test cases passed before submitting my work.

4. One thing I'd do differently: I would test more edge cases from the beginning, understand the expected behaviour before coding, and debug each module systematically.

5. Hours spent: live 2 hours — lab 3 hours — reading 2 hours
