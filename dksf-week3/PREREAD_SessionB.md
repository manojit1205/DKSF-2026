# Week 3 Session B pre-read: state machines, SPI and assertions

Dr. Kalam Silicon Forge, Cohort 1 · Read this **before Saturday's lab**. About 45 minutes, with the
examples.

Saturday is a lab session: the talk is short, and the bench time is long. This page gives you the
background, so that on Saturday you spend the time building and debugging, not hearing ideas for the
first time.

## Before Saturday: the checklist

- [ ] **A1, A2 and A3 pass**: `python dksf_check.py --only shift4`, `--only regfile`,
      `--only pc_unit`. Saturday's lab time is for A4, A5 and A6.
- [ ] At least two entries in `DEBUG.md`, from the bugs in A1 to A3.
- [ ] Read this page.
- [ ] Run the state machine and assertion examples, and read their comments:
      ```sh
      python examples/run_examples.py ex10 ex12 ex13 ex11 ex14 ex15
      python examples/run_examples.py ex14 --mutant 2      # watch an assertion catch a planted bug
      ```
- [ ] **Draw the A4 state diagram on paper**, from the table in README, A4. Bring it on Saturday.
- [ ] Answer the [ten self-check questions](#self-check-ten-questions) at the end of this page.

---

## Contents

1. [Why state machines?](#1-why-state-machines)
2. [How to build any state machine](#2-how-to-build-any-state-machine)
3. [SPI: the bus, and why Kalam-SoC needs it](#3-spi-the-bus-and-why-kalam-soc-needs-it)
4. [A4: the problem statement](#4-a4-the-problem-statement)
5. [Why assertions?](#5-why-assertions)
6. [How to write an assertion](#6-how-to-write-an-assertion)
7. [A5: how your assertions are graded](#7-a5-how-your-assertions-are-graded)
8. [The examples, and what each one teaches](#8-the-examples-and-what-each-one-teaches)
9. [Self-check: ten questions](#self-check-ten-questions)

---

## 1. Why state machines?

Everything you built in Weeks 1 and 2 answers **one question in one cycle**: what is a + b, which
immediate does this instruction hold. Many jobs are not like that. They are a **sequence of steps
over many cycles**, and the block must remember which step it is on:

- a traffic signal: green, then amber for 2 seconds, then red;
- a lift: doors closing, moving, stopping, doors opening;
- a bus controller: select the device, send eight bits one at a time, deselect, report "done".

A **finite state machine (FSM)** is the standard way to build such a block. It has a small number
of named **states**. In each state the outputs have fixed values, and at each clock edge the machine
either stays or moves to another state, depending on its inputs.

Kalam-SoC is full of them: the SPI master and slave, the I2C master and slave, the boot loader that
fills instruction memory, and the timers. From Week 4, each track builds one.

## 2. How to build any state machine

**Step 1. Draw it.** One circle per state. One arrow per transition, labelled with its condition.
Write the outputs inside each circle. Mark the reset state. This drawing is the design; the code is
a translation of it.

**Step 2. Check the drawing**, before any code:

| Check | Why |
| --- | --- |
| Every state has at least one arrow **out** | a state with no way out is a machine that hangs forever |
| From every state, the arrows cover **every input combination** | otherwise the behaviour is undefined |
| A state that lasts N cycles has a **timer** or **counter**, and says what it counts | "wait 2 cycles" is not an arrow; "timer = 1" is |
| A loop (do this N times) has an **exit**, decided by a counter | the most common FSM bug is a loop that never ends |
| The machine can always get back to its **idle** state | so it can be used again |
| Inputs that must be ignored in some states (start while busy) are marked | otherwise a second request corrupts the first |

**Step 3. Write it in three parts**, kept apart (example 10 shows the pattern):

```systemverilog
typedef enum logic [2:0] { IDLE, ARM, STRIKE, REST, DONE } state_e;   // names, not numbers
state_e state_q, state_d;

// 1. the state flops
always_ff @(posedge clk)
  if (!rst_n) state_q <= IDLE;            // reset to a safe state
  else        state_q <= state_d;

// 2. the next state: one case branch per state = one group of arrows per circle
always_comb begin
  state_d = state_q;                      // default: stay. Every path now has a value: no latch
  unique case (state_q)
    IDLE:    if (start_i) state_d = ARM;
    ...
    default: state_d = IDLE;              // unused codes go somewhere safe
  endcase
end

// 3. the outputs, from the state (a Moore machine: no glitches)
assign busy_o = (state_q != IDLE);
```

**Step 4. Check the code against the drawing**, arrow by arrow: put a tick on each arrow when you
find its line of code. An arrow with no tick is a bug.

**Moore or Mealy?** A **Moore** machine's outputs depend only on the state: they change only at a
clock edge and never glitch, but react one cycle later. A **Mealy** machine's outputs also use the
current inputs: they react in the same cycle, but an input glitch reaches the output. Example 13
builds the same detector both ways so you can see the one-cycle difference in GTKWave. Outputs that
leave the chip, like SPI's clock and chip select, are almost always Moore.

## 3. SPI: the bus, and why Kalam-SoC needs it

**SPI** (Serial Peripheral Interface) moves bytes between a **master** and one or more **slaves**
over four wires:

| Wire | Driven by | Meaning |
| --- | --- | --- |
| `CS_n` (chip select, active low) | master | 0 = "slave, I am talking to you". One per slave |
| `SCLK` (serial clock) | master | one pulse per bit; the slave uses it, it has no clock of its own for SPI |
| `MOSI` (master out, slave in) | master | the master's bits |
| `MISO` (master in, slave out) | slave | the slave's bits, **at the same time**: SPI is full duplex |

Every transfer **swaps** a byte: while the master shifts its byte out on MOSI, the slave shifts its
byte out on MISO. After 8 clock pulses, each side holds the other's byte. If the master only wants to
read, it sends a dummy byte; if it only wants to write, it ignores what comes back.

**Mode 0**, the most common mode and the one in A4: SCLK idles low. Each side **puts out** a new bit
as SCLK **falls** (the first bit as soon as CS_n goes low), and **reads** the other side's bit as
SCLK **rises**, half a period later. So every bit is stable around the moment it is read.

A whole transfer, one column per system clock cycle (start_i was 1 in cycle 0):

```text
cycle   0     1     2     3     4     5     6      ...  15    16    17    18    19    20
state   IDLE  LEAD  HIGH  LOW   HIGH  LOW   HIGH   ...  LOW   HIGH  LOW   TRAIL DONE  IDLE
CS_n    1     0     0     0     0     0     0      ...  0     0     0     0     1     1
SCLK    0     0     1     0     1     0     1      ...  0     1     0     0     0     0
MOSI    0     b7    b7    b6    b6    b5    b5     ...  b0    b0    b0    b0    b0    0
busy    0     1     1     1     1     1     1      ...  1     1     1     1     1     0
done    0     0     0     0     0     0     0      ...  0     0     0     0     1     0
```

Read it edge by edge. SCLK **rises** at the edges into cycles 2, 4, 6 ... 16: at each of those edges
the master **reads MISO** (the slave's bit 7 at the first one, bit 0 at the last). SCLK **falls** at
the edges into cycles 3, 5 ... 15: there the next bit moves onto **MOSI**. After the 8th bit nothing
moves. Bit 7 is on MOSI from cycle 1, so it is already stable when SCLK first rises.

(Each SCLK level lasts one system clock here. A real master usually divides: Kalam-SoC's SPI master
has a CLKDIV register.)

**Where SPI lives in Kalam-SoC.** The chip has two SPI blocks:

- **P1, the SPI master** (`spim`, at address `0x2000_0200`). Firmware writes a byte to its TXDATA
  register, the block runs one transfer like the one above, and firmware reads RXDATA. It talks to
  sensors, flash memory, displays, or another Kalam chip. Its CTRL register chooses the mode, and
  STATUS shows BUSY.
- **P2, the SPI slave with the boot loader** (`spis`). This answers a question many of you asked:
  *how does a program get into the chip?* After reset the core is held, and an external host (a PC
  through a USB-to-SPI adapter, or a microcontroller) sends commands over SPI that write the program
  into instruction memory, word by word. Then it releases the core, which starts at address 0. The
  VP's `run` command does exactly this before every program: "boots blink over SPI".

**Your A4 controller is the heart of P1.** It is P1 with the registers taken away and a fixed clock
speed. In Week 4, the SPI team adds the register interface (CTRL, CLKDIV, TXDATA, RXDATA, STATUS),
the other three modes, and the clock divider, and connects it to the bus.

## 4. A4: the problem statement

> Build a controller that, when `start_i` is 1 in IDLE, sends the byte `tx_i` to a slave on MOSI
> and at the same time receives the slave's byte from MISO into `rx_o`, in SPI mode 0, most
> significant bit first. It is busy for exactly 19 cycles, pulses `done_o` for one cycle at the end,
> and ignores `start_i` while busy. All outputs come from the state or from registers.

The states, from the table in README, A4, drawn as a diagram:

```mermaid
stateDiagram-v2
    [*] --> IDLE : reset
    IDLE --> IDLE : start_i = 0
    IDLE --> LEAD : start_i = 1 / load tx, clear rx and count
    LEAD --> HIGH : SCLK rises, sample MISO
    HIGH --> LOW : SCLK falls, next bit onto MOSI (not after bit 8)
    LOW --> HIGH : not the 8th bit / SCLK rises, sample MISO, count + 1
    LOW --> TRAIL : after the 8th bit
    TRAIL --> DONE
    DONE --> IDLE
```

| State | CS_n | SCLK | busy | done |
| --- | --- | --- | --- | --- |
| IDLE | 1 | 0 | 0 | 0 |
| LEAD | 0 | 0 | 1 | 0 |
| HIGH | 0 | 1 | 1 | 0 |
| LOW | 0 | 0 | 1 | 0 |
| TRAIL | 0 | 0 | 1 | 0 |
| DONE | 1 | 0 | 1 | 1 |

Why LEAD and TRAIL? A slave needs time after CS_n falls before the first clock edge (LEAD), and the
last bit must stay valid for a while after the last edge before CS_n rises (TRAIL). Real devices
give these times in their data sheets.

Besides the state, the controller needs three registers: a **transmit shift register** (bit 7 drives
MOSI; it shifts left as SCLK falls), a **receive shift register** (`miso_i` enters at bit 0 as SCLK
rises, so after 8 bits the first one is in bit 7) and a **bit counter** that decides the loop's exit.

Your starter has one TODO (receiving) and one planted bug. Draw the diagram, then tick off each arrow
in the code.

## 5. Why assertions?

A **test** checks the cases someone thought of: the directed kinds and the random stream. An
**assertion** is a rule about the design, written in code, that the simulator checks **every cycle
of every test**, including the situations no one thought of. When it breaks, it tells you **which
rule**, and **when**, instead of a wrong value hundreds of cycles later.

Three reasons every real chip project uses them:

1. **They find bugs close to the cause.** A test notices a wrong byte at the end of a transfer; an
   assertion notices the cycle where SCLK went high with CS_n high.
2. **They are the spec, in a form the computer can check.** "SCLK is low whenever CS is high" in a
   data sheet is a hope; as an assertion it is checked millions of times.
3. **They protect interfaces between teams.** In Week 4, five teams build blocks that talk to each
   other. An assertion on an interface tells you immediately **which side** broke the rule.

In Kalam-SoC you have already used one kind of checker: **shadow mode**, which compares your block
with a reference model every cycle. That needs a model. Assertions need no model, only rules, so they
also work on a new block that has no model yet: exactly your situation from Week 4.

## 6. How to write an assertion

**Four steps.** Example 14 follows them for the bell of example 12.

1. Write the rule as **one English sentence about the ports**, taken from the spec, not from your
   code. (If you write it from your code, it repeats your bug.)
2. Decide **when** it is checked:
   - all the time, about the present: an **immediate** assertion in `always_comb`;
   - at every clock edge, possibly about the next cycle or the previous one: a **concurrent**
     assertion;
   - over a long stretch ("never more than N cycles", "as many strikes as asked for"): an
     **auxiliary counter** or **scoreboard** in ordinary code, plus an immediate assertion on it.
3. Write it as **trigger, then consequence**. The trigger is the "whenever ...". When the trigger is
   false, the assertion says nothing.
4. **Prove it both ways**: quiet on a correct design, firing on a design with the bug it is meant to
   catch. An assertion that has never fired has never been tested.

**The syntax you need:**

| You write | It means |
| --- | --- |
| `assert (c) else $error("...");` | immediate: `c` must be true when this line runs |
| `assert property (@(posedge clk) A |-> B)` | concurrent: at every rising edge, whenever A, then B **in the same cycle** |
| `assert property (@(posedge clk) A |=> B)` | whenever A, then B **in the next cycle** |
| `disable iff (!rst_n)` | do not check while reset is active |
| `$past(x)`, `$past(x, 2)` | x one edge ago, two edges ago |
| `$rose(x)`, `$fell(x)` | x was 0 and is now 1; was 1 and is now 0 |
| `$stable(x)` | x is the same as one edge ago |
| `L1: assert ...` | a label: the simulator prints it when the assertion fires |

**A worked example**, from the canteen handshake of example 15. The spec says: *"the sender keeps
req_o high and data_o unchanged until the printer answers with ack_i"*.

1. Sentence: whenever the sender is asking and has not been answered, in the next cycle it is still
   asking, with the same data.
2. When: at every edge, about the next cycle: concurrent, `|=>`.
3. Trigger: `req_o && !ack_i`. Consequence, next cycle: `req_o && $stable(data_o)`.
   ```systemverilog
   H1: assert property (@(posedge clk) disable iff (!rst_n)
           req_o && !ack_i |=> req_o && $stable(data_o))
       else $error("H1 request dropped, or data changed, before ack");
   ```
4. Prove it: `run_examples.py ex15` stays quiet; `run_examples.py ex15 --mutant 1` and `--mutant 2`
   make H1 fire.

Notice `!ack_i` in the trigger. Without it, the rule would also demand that req_o stays high after
the printer answered, which is wrong, and the assertion would fire on a correct design.

**Three traps:**

- **`|->` or `|=>`?** Ask: in the spec, does the consequence happen in the same cycle as the trigger,
  or one cycle later? A flop's output changes one cycle after its input: that is usually `|=>`.
- **Reset.** `disable iff (!rst_n)` switches a property off during reset. That is right for most
  rules, but a rule **about** reset ("after reset, X is 0") must not be switched off by it: use
  `$past(rst_n)` instead.
- **Checking between clock edges.** An `always_comb` assertion runs every time a signal changes,
  including the moment between two blocks updating their outputs. For a rule that relates two
  different blocks, check at the clock edge (example 15, H3, explains this).

## 7. A5: how your assertions are graded

You write two **property modules**: every port of the block is an input; the module only watches.
The checker replays recorded traces into them:

- **One clean trace**, from a correct block. **No** assertion may fire. A false alarm scores 0 for
  that module, because in a real project an assertion that fires on correct designs gets switched
  off, and then it protects nothing.
- **Four mutant traces**, each from a block with one planted bug. At least one of your assertions
  must fire on each. The mutants are listed in README, A5.

Before you write each property, ask: **which mutant is this one for?** And test your properties on
your own blocks too: if an assertion fires on your working register file, the assertion is wrong.

## 8. The examples, and what each one teaches

| Example | The problem it solves | What to look at |
| --- | --- | --- |
| `ex10_fsm.sv` | a pedestrian crossing | the three-part FSM pattern; a timed state; the way out of WALK |
| `ex12_bell.sv` | a school bell that strikes N times | a start / busy / done handshake; a loop with a counter and an **exit**; a 2-cycle state; ignoring start while busy |
| `ex13_seq_detect.sv` | a level crossing that listens for the code 1101 | Moore and Mealy side by side; working out arrows from "what the state means"; overlapping codes. Run with `--wave` |
| `ex11_lift_props.sv` | a lift door that must never open while moving | immediate and concurrent assertions; `|->`, `|=>`, `$past`, `$rose`; a counter for "never longer than N" |
| `ex14_bell_props.sv` | rules for the bell of example 12 | the four steps; `$past(x, 2)`, `$fell`; a **scoreboard**; mutants: `--mutant 1`, `2`, `3` |
| `ex15_handshake_props.sv` | a canteen counter sending tokens to a slow printer | a request / acknowledge handshake (every bus uses one); `$stable`; rules for **both sides** of an interface; mutants |

None of them is a lab block, and none of them contains a lab answer: they teach the ideas with other
problems. Run each one, read every comment, then change one line and predict what will happen before
you run it again.

---

## Self-check: ten questions

Answer on paper first, then open the answers.

1. A state machine has 6 states, stored in a `logic [2:0]`. How many codes are unused, and why does
   the `case` need a `default`?
2. What does `state_d = state_q;` as the first line of the `always_comb` prevent?
3. In ex12, strokes_i = 4. How many cycles is the bell busy?
4. In mode 0, on which SCLK edge does the master read MISO, and on which does it change MOSI?
5. Why must MOSI show bit 7 already in LEAD, before the first SCLK pulse?
6. After 8 bits, where in `rx` is the first bit the slave sent, if bits enter at bit 0?
7. What is the difference between `A |-> B` and `A |=> B`?
8. Why is an assertion that fires on a correct design worse than no assertion?
9. In ex13, write in one English sentence a rule linking `mealy_o` and `moore_o`. Is it `|->` or
   `|=>`?
10. In ex15, why does H1's trigger include `!ack_i`?

<details>
<summary>Answers</summary>

1. 8 − 6 = 2 unused codes. If the machine ever lands in one (a bug, a glitch, no reset), the
   `default` sends it somewhere safe instead of leaving it stuck in a state with no arrows.
2. A latch, and an undefined next state: every path through the block gives `state_d` a value.
3. 1 (ARM) + 4 × (1 STRIKE + 2 REST) + 1 (DONE) = 14 cycles.
4. It reads MISO as SCLK rises, and changes MOSI as SCLK falls.
5. Because the slave reads MOSI at the first rising edge of SCLK: the bit must already be there,
   stable, before that edge.
6. In bit 7: each new bit pushes the earlier ones one place up, eight times.
7. `|->`: B must hold in the same cycle as A. `|=>`: B must hold in the next cycle.
8. Because people stop trusting it and switch it off; then it catches nothing. It also wastes
   everyone's debug time on a design that was right.
9. "Whenever mealy_o is 1, moore_o is 1 in the next cycle": the consequence is one cycle later,
   so `mealy_o |=> moore_o`. (Try adding it to a property module for ex13: it should never fire.)
10. Because once the printer has answered, the sender is allowed (and required) to drop req_o. Without
    `!ack_i`, the rule would fire on a correct sender.

</details>

## Words you will see

| Word | Meaning |
| --- | --- |
| FSM | a block whose behaviour depends on its current state; it moves between states at clock edges |
| Moore / Mealy | outputs from the state only / from the state and the current inputs |
| Full duplex | both directions at the same time (SPI's MOSI and MISO) |
| Mode 0 | SPI with SCLK idle low, data read on the rising edge, changed on the falling edge |
| Handshake | two signals (request, acknowledge) that let two blocks pass data at their own speeds |
| Assertion | a rule about the design that the simulator checks every cycle |
| Immediate / concurrent | checked when the statement runs / checked at every clock edge, and can talk about time |
| Scoreboard | ordinary code that remembers what was asked for and compares it with what happened |
| Mutant | a copy of a design with one planted bug, used to prove a test or assertion catches it |
| False alarm | an assertion firing on a correct design |
