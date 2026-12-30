# DKSF Week 3: State and control

Dr. Kalam Silicon Forge, Cohort 1 · Session A Wednesday 16 December 2026 · Session B Saturday 19 December 2026

**Name:** Manojit Das

**College:** Rashtriya Raksha University (RRU), Gandhinagar

**Pair partner:** Individual (Self)

Until now everything you built had **no memory**: the outputs depended only on the inputs at that
moment. This week your blocks **remember**. You will build:

1. a 4-bit **shift register**, the smallest thing that remembers, and meet the most common bug in
   clocked code;
2. the **register file** of Kalam-SoC (block B5): 32 registers, with x0 wired to zero;
3. the **PC unit** of Kalam-SoC (block B1): the program counter and the choice of the next PC;
4. an **SPI transfer controller**: your first finite state machine (FSM);
5. **assertions**: rules about a design, written in code, that the simulator checks every cycle;
6. a written **trace of ADD x3, x1, x2** through the whole processor, which you will also present in
   a five-minute walkthrough at the end of the week (milestone M1).

The register file and the PC unit have the chip's exact module names and ports: in Step 3 they run
inside Kalam-SoC.

**New to clocked SystemVerilog?** Start with [the examples](#new-to-clocked-systemverilog-start-here):
nine short, fully commented files on flip-flops, `<=`, arrays, state machines and assertions.

**Plan for the week.** After Session A (Wednesday): finish **A1, A2 and A3**. Before Session B
(Saturday): read **[PREREAD_SessionB.md](PREREAD_SessionB.md)** (state machines, SPI, assertions;
about 45 minutes), run examples 10 to 15, and draw the A4 state diagram on paper. Saturday's lab is
for **A4, A5 and A6**.

---

## Contents

- [What is in this folder](#what-is-in-this-folder)
- [Pre-read for Session B](PREREAD_SessionB.md)
- [Step 1: set up your workspace (once)](#step-1-set-up-your-workspace-once)
- [Step 2: run the self-check](#step-2-run-the-self-check)
- [Waveforms: seeing a bug](#waveforms-seeing-a-bug)
- [New to clocked SystemVerilog? Start here](#new-to-clocked-systemverilog-start-here)
- [Points, and when you are done](#points-and-when-you-are-done)
- [A1: shift4](#a1-shift4-rtlshift4sv)
- [A2: the register file](#a2-the-register-file-rtlregfilesv)
- [A3: the PC unit](#a3-the-pc-unit-rtlpc_unitsv)
- [A4: the SPI transfer controller](#a4-the-spi-transfer-controller-rtlspi_xfersv)
- [A5: assertions](#a5-assertions-sva)
- [A6: trace ADD x3, x1, x2](#a6-trace-add-x3-x1-x2-traceadd_x3md)
- [Lint](#lint)
- [Specs, debug log and reflection](#specs-debug-log-and-reflection)
- [Step 3: your blocks inside the chip](#step-3-your-blocks-inside-the-chip)
- [When something goes wrong](#when-something-goes-wrong)
- [Reading for Week 3](#reading-for-week-3)

---

## What is in this folder

```text
dksf-week3/
├── README.md              this file
├── PREREAD_SessionB.md    read before Saturday: state machines, SPI in Kalam-SoC, assertions
├── dksf_check.py          the self-check: runs every test and prints your score (do not edit)
├── rtl/                   YOUR CODE: the four blocks
│   ├── shift4.sv            A1, a shift register (one planted bug)
│   ├── regfile.sv           A2, the register file B5 (one planted bug)
│   ├── pc_unit.sv           A3, the PC unit B1 (one planted bug, two TODOs)
│   └── spi_xfer.sv          A4, the SPI transfer controller (one planted bug, one TODO)
├── sva/                   YOUR ASSERTIONS (A5)
│   ├── regfile_props.sv     three properties of the register file
│   └── spi_xfer_props.sv    four properties of the SPI controller
├── trace/add_x3.md        YOUR TRACE (A6): ADD x3, x1, x2 through the processor
│                          (worked example of another instruction: examples/trace_example_addi.md)
├── spec/                  YOUR SPECS: templates to copy (one for an FSM)
├── DEBUG.md               YOUR DEBUG LOG: at least three real bugs
├── REFLECTION.md          YOUR REFLECTION: five answers
├── examples/              clocked SystemVerilog examples with full comments, and their runner
├── tb/                    the testbenches and trace players the self-check uses (do not edit)
└── lib/kalam/             the chip's frozen rv32i_pkg.sv (pc_unit uses its ctrl_t) and lint waiver
```

You edit only `rtl/`, `sva/`, `trace/`, `spec/`, `DEBUG.md` and `REFLECTION.md`. Do not edit `tb/`,
`lib/` or `dksf_check.py`: the auto-grader uses its own copies, with a secret seed.

---

## Step 1: set up your workspace (once)

Every command runs in a terminal on Crucible. Lines starting with `#` are comments: you do not type
them. This is the same as Week 2, with `week3` in the names.

```sh
# 1. Get the Week 3 files (or git pull, if you already cloned the repository)
git clone https://github.com/siliconsetu/dksf-mentor.git
cd dksf-mentor

# 2. Set up igny for this folder, and make a fresh environment for Week 3.
#    CRUCIBLE_ENV may still point at another environment; unset it first.
igny init
unset CRUCIBLE_ENV
igny env create dksf-week3
igny workspace create --path ./dksf-week3 --env dksf-week3
cd dksf-week3

# 3. Install the tools: Verilator (simulator and linter) and GTKWave (waveform viewer).
igny tool install verilator
igny tool install gtkwave
```

You do this once. After that, in **every new terminal**, enter the environment first, from the
`dksf-week3` folder:

```sh
igny env shell dksf-week3
```

**Use Verilator this week.** The assertion part (A5) needs it: Icarus Verilog cannot run concurrent
assertions. Everything else also runs on Icarus, if you have it.

---

## Step 2: run the self-check

From the `dksf-week3` folder, inside `igny env shell dksf-week3`:

```sh
python dksf_check.py --only shift4       # A1
python dksf_check.py --only regfile      # A2
python dksf_check.py --only pc_unit      # A3
python dksf_check.py --only spi_xfer     # A4
python dksf_check.py --only assertions   # A5
python dksf_check.py --only trace        # A6
python dksf_check.py                     # everything, with your score out of 100
```

Other parts you can name after `--only`: `lint`, `specs`, `debug`, `reflection`.

**Run with different seeds.** The random part of every test depends on a seed, and the grader uses
one you do not know:

```sh
python dksf_check.py --seed 7
python dksf_check.py --seed 42
```

### How a clocked block is tested

Each test drives **one line of stimulus per clock cycle**: the inputs for that cycle. Just before
each rising edge it compares the block's outputs with a cycle-by-cycle model of the block written in
Python (the golden model). So every line of output is about **one cycle**:

```text
  FAIL regfile    5027/6080 cycles checked  ->  0/20 pts
      FAIL cycle=4 kind=x0  in: rst_n=1 we_i=0 rd_i=0 rd_data_i=0 rs1_i=0 rs2_i=0  got: rs1_data_o=ffffffff ...  expected: rs1_data_o=0 ...
      BY-KIND failures: x0=3 same-cycle=3 random=1047
```

- `5027/6080 cycles checked`: in how many cycles every output was right.
- `cycle=4`: the cycle number, counted from 0. The cycles before the first reset are not checked,
  because nothing is known yet.
- `kind=x0`: which kind of check that cycle belongs to. The test starts with short directed checks
  (reset, x0, write-read, dual-read, same-cycle, no-write ...) and then runs thousands of random
  cycles.
- `BY-KIND failures:` counts failures per kind. **Fix the directed kinds first**: they are short and
  each one tests one rule. Random failures usually disappear with them.

A clocked bug often shows **one cycle after** its cause. When a FAIL line puzzles you, look at the
cycle before it, or open the waveform.

---

## Waveforms: seeing a bug

Add `--wave` and the checker also writes a waveform: every signal, every cycle.

```sh
python dksf_check.py --only spi_xfer --wave
gtkwave .dksf_build/waves/tb_spi_xfer.vcd
```

In GTKWave: on the left, open the testbench and click `dut`; select the signals you want (`clk`,
`state_q`, `busy_o`, `sclk_o` ...) and press **Insert** (or drag them into the Signals pane). Press
**Zoom Fit**. The `cycle` counter in the testbench tells you where a FAIL line's cycle is: time =
10 ns × cycle. Right-click a bus and choose *Data Format > Hex* or *Decimal*.

What to look for:
- a flop that changes in a cycle where nothing should change it, or does not change when it should;
- a signal that is `x` (red in GTKWave): a flop with no reset, or a signal nobody drives;
- a state machine that stops moving, or never leaves one state.

---

## New to clocked SystemVerilog? Start here

The `examples/` folder teaches every construct Week 3 needs, one small block per file, none of them
a lab block: a traffic signal, a railway delay line, a seat reservation counter, a pedestrian
crossing, a school bell, a level-crossing code detector, a lift door and a canteen token printer.
Every line is commented.

```sh
python examples/run_examples.py              # lint and run all nine; each should print PASS
python examples/run_examples.py ex10 --wave  # one, with a waveform: .dksf_build/examples/ex10_fsm/waves.vcd
python examples/run_examples.py --lint-bad   # broken files: see the lint warning each one gets
python examples/run_examples.py ex14 --mutant 2   # plant a bug in the bell: which assertion fires?
```

| Example | You learn | You need it for |
| --- | --- | --- |
| `ex07_flop_reset.sv` | `always_ff @(posedge clk)`, `<=`, synchronous reset, why every flop needs a reset, a clocked testbench | everything |
| `ex08_nonblocking.sv` and `lint_bad/bad_blocking.sv` | why flops use `<=` and never `=`; Verilator's BLKSEQ warning | A1 |
| `lint_bad/bad_noreset.sv` | a flop with no reset, which lint does not catch | A3 |
| `ex09_memory.sv` | arrays of registers, a reset loop, two combinational read ports, read during write | A2 |
| `ex10_fsm.sv` | state machines: `typedef enum`, `state_q` and `state_d`, `unique case`, a timer, every state's way out | A4 |
| `ex12_bell.sv` | an FSM that repeats a step N times: start / busy / done, a loop with a counter and an exit, a 2-cycle state, start ignored while busy | A4 |
| `ex13_seq_detect.sv` | Moore and Mealy versions of one detector, side by side; working out each arrow from what a state means | A4 |
| `ex11_lift_props.sv` (+ `ex11_lift_door.sv`) | immediate and concurrent assertions, `|->`, `|=>`, `$past`, `$rose`, `disable iff`, an auxiliary counter | A5 |
| `ex14_bell_props.sv` (+ `ex12_bell.sv`) | the four steps from rule to assertion; `$past(x, 2)`, `$fell`; a scoreboard; mutants with `--mutant 1` to `3` | A5 |
| `ex15_handshake_props.sv` (+ `ex15_sender.sv`) | a request / acknowledge handshake; `$stable`; rules for both sides of an interface; checking at the edge; mutants | A5 |

Week 2's examples (modules, `always_comb`, `case`, packages, bits, signed numbers, lint) still
apply: look back at them whenever you need to.

Words you will see everywhere:

- **Flip-flop (flop)**: one bit of memory that takes a new value only at the clock's rising edge.
- **Synchronous reset**: the reset acts only at a rising edge, like any other input.
- **Non-blocking assignment `<=`**: all right-hand sides are read first, then all flops change
  together. Use it in `always_ff`, and only there.
- **FSM**: a block whose behaviour depends on which **state** it is in; it moves between states at
  clock edges.
- **Moore machine**: the outputs depend only on the state, never directly on the inputs.
- **Assertion**: a rule about a design that the simulator checks for you, every cycle.
- **Mutant**: a copy of a design with one deliberate bug, used to prove that a test or an assertion
  would catch it.

---

## Points, and when you are done

| Part | What you do | Points |
| --- | --- | --- |
| A1 `rtl/shift4.sv` | Find the planted bug in a 4-bit shift register | 5 |
| A2 `rtl/regfile.sv` | Find the planted bug in the register file; x0, dual-read and random tests | 20 |
| A3 `rtl/pc_unit.sv` | Finish two TODOs and find the planted bug in the PC unit | 15 |
| A4 `rtl/spi_xfer.sv` | Finish one TODO and find the planted bug in the SPI FSM; directed and random streams | 20 |
| A5 `sva/` | Write 7 assertions; quiet on a correct design, firing on every mutant | 10 |
| A6 `trace/add_x3.md` | Trace ADD x3, x1, x2 through the processor, stage by stage | 5 |
| Lint | Zero warnings with Verilator `-Wall`; never switch a warning off | 10 |
| Specs and code | `spec/regfile.md`, `spec/pc_unit.md`, `spec/spi_xfer.md`; a header in every file; no TODO | 5 |
| `DEBUG.md` | At least three real bugs, every field filled | 5 |
| `REFLECTION.md` | Five answers | 5 |

A test part earns full points only when every checked cycle is right; 90% or more earns half.

**You are done when** (the curriculum's Week 3 exit):

1. the register file passes its x0 and dual-read tests, and every other cycle;
2. the FSM passes its directed and random streams;
3. each of your assertions fires on its mutant, and none fires on the correct design;
4. lint shows zero warnings, and your total is 70 or more;
5. your register file and PC unit run inside the chip in shadow mode with no mismatch (Step 3);
6. you can walk through ADD x3, x1, x2 in five minutes, from your trace (milestone M1).

---

## A1: shift4, `rtl/shift4.sv`

*Constructs: [`ex07_flop_reset.sv`](examples/ex07_flop_reset.sv), [`ex08_nonblocking.sv`](examples/ex08_nonblocking.sv).*

A 4-bit serial-in, parallel-out shift register. At each rising edge with `en_i = 1`, `d_i` enters at
bit 0 and every other bit moves up one place. Feed 1, 0, 1, 1 and `q_o` must be `1011`.

The starter compiles and looks right, and it is wrong. Run the check, read the FAIL lines, then run
`python dksf_check.py --only lint`: the linter is the first debugger.

---

## A2: the register file, `rtl/regfile.sv`

*Constructs: [`ex09_memory.sv`](examples/ex09_memory.sv).*

Block B5 of Kalam-SoC. Do not change the module name or the ports.

| Rule | |
| --- | --- |
| Registers | 32 registers, x0 to x31, 32 bits each |
| x0 | **always reads 0**, on both ports, and a write to x0 changes nothing |
| Reads | two ports, combinational: `rs1_data_o = x[rs1_i]` and `rs2_data_o = x[rs2_i]`, in the same cycle |
| Write | at the rising edge, if `we_i = 1`: `x[rd_i] = rd_data_i` |
| Read during write | a read of the register being written shows the **old** value; the new one appears next cycle |
| Reset | `rst_n = 0` at a rising edge clears every register |

Why x0 is zero: RISC-V has no "load zero" or "move" instruction. The assembler writes `li a0, 5` as
`addi a0, x0, 5` and `mv a1, a0` as `addi a1, a0, 0`, and branches compare against x0. All of them
trust that x0 is zero, always.

The test kinds: `reset`, `x0`, `write-read`, `dual-read`, `same-cycle`, `no-write`, then 6,000
random cycles. The starter has one planted bug.

---

## A3: the PC unit, `rtl/pc_unit.sv`

*Constructs: [`ex07_flop_reset.sv`](examples/ex07_flop_reset.sv), `examples/lint_bad/bad_noreset.sv`.*

Block B1 of Kalam-SoC. Do not change the module name or the ports. `ctrl_i` is the decoder's
`ctrl_t` from the chip's package, `lib/kalam/rv32i_pkg.sv`; B1 reads only three of its fields:
`ctrl_i.jal`, `ctrl_i.jalr` and `ctrl_i.branch`.

| Output | Rule |
| --- | --- |
| `pc_o` | a flop: the address of the current instruction |
| next PC | **JALR**: `alu_res_i` with bit 0 cleared (the ALU has computed rs1 + imm). **JAL, or a branch with `br_taken_i = 1`**: `pc_o + imm_i`. **Otherwise**: `pc_o + 4` |
| `pc4_o` | `pc_o + 4`, always (the return address that JAL and JALR save) |
| `misaligned_o` | 1 when a jump or a taken branch has a next PC that is not a multiple of 4 (bits [1:0] not 00) |
| `halt_i = 1` | at the edge: the PC stays where it is and `halted_o` becomes 1; it stays 1, and the PC stays frozen |
| `rst_n = 0` or `core_hold_i = 1` | at the edge: `pc_o = 0` and `halted_o = 0` |

Two TODOs (JALR, and `misaligned_o`) and one planted bug. Test kinds: `reset`, `pc+4`, `jal`,
`jalr`, `branch`, `misaligned`, `halt`, `hold`, then 4,000 random cycles.

---

## A4: the SPI transfer controller, `rtl/spi_xfer.sv`

*Constructs: [`ex10_fsm.sv`](examples/ex10_fsm.sv), [`ex12_bell.sv`](examples/ex12_bell.sv), [`ex13_seq_detect.sv`](examples/ex13_seq_detect.sv). Background: [PREREAD_SessionB.md](PREREAD_SessionB.md), sections 3 and 4.*

SPI is the serial bus that your SPI team will build from Week 4. This controller runs one transfer:
8 bits, most significant bit first, **mode 0**: SCLK idles low; both sides put a new bit out as SCLK
**falls** (the first bit before SCLK first rises), and read the other side's bit as SCLK **rises**,
half a period later. It sends `tx_i` on MOSI and collects the slave's answer from MISO into `rx_o`.
Background, a waveform and the state diagram: [PREREAD_SessionB.md](PREREAD_SessionB.md).

| State | cs_n_o | sclk_o | Lasts | Next state | Also at that edge |
| --- | --- | --- | --- | --- | --- |
| IDLE | 1 | 0 | until `start_i = 1` | LEAD | load `tx_i`; clear `rx` and the bit counter |
| LEAD | 0 | 0 | 1 cycle | HIGH | SCLK rises: shift `miso_i` into `rx` |
| HIGH | 0 | **1** | 1 cycle | LOW | SCLK falls: shift `tx` left (the next bit onto MOSI), except after the 8th bit |
| LOW | 0 | 0 | 1 cycle | HIGH, or **TRAIL after the 8th bit** | going to HIGH (SCLK rises): shift `miso_i` into `rx`, counter + 1 |
| TRAIL | 0 | 0 | 1 cycle | DONE | |
| DONE | 1 | 0 | 1 cycle, `done_o = 1` | IDLE | |

`busy_o = 1` in every state except IDLE. `mosi_o` shows bit 7 of the shift register while busy, and
0 in IDLE. `start_i` is ignored in every state except IDLE. A transfer is busy for **19 cycles**:
LEAD, eight HIGH-LOW pairs, TRAIL and DONE. Every output comes from the state or a register: a Moore
machine. Reset returns to IDLE from anywhere.

**Draw the state diagram on paper first.** Then check that every arrow is a line of code. The starter
has one TODO (sampling MISO) and one planted bug. Test kinds: `reset`, `idle`, `transfer`, `done`,
`busy-start`, then 4,000 random cycles. If a run looks strange, open the waveform and watch
`state_q`.

---

## A5: assertions, `sva/`

*Constructs: [`ex11_lift_props.sv`](examples/ex11_lift_props.sv), [`ex14_bell_props.sv`](examples/ex14_bell_props.sv), [`ex15_handshake_props.sv`](examples/ex15_handshake_props.sv). Background: [PREREAD_SessionB.md](PREREAD_SessionB.md), sections 5 to 7.*

You write two **property modules**. Each has every port of its block as an **input**, outputs
included: it only watches. Write these seven properties, each with a label and an
`else $error("...")` message:

| Label | Property | Kind |
| --- | --- | --- |
| RP1 | when `rs1_i = 0`, `rs1_data_o = 0`; when `rs2_i = 0`, `rs2_data_o = 0` | immediate, in `always_comb` |
| RP2 | if in the previous cycle a write happened (`we_i`, `rd_i != 0`, not in reset), and this cycle reads that register, the read returns the value written. **On both ports** | concurrent, with `$past` |
| RP3 | in the cycle after a reset, both read ports return 0 | concurrent, with `$past` |
| SP1 | whenever `cs_n_o = 1`, `sclk_o = 0` | concurrent, `|->` |
| SP2 | `start_i` in a cycle that is not busy: busy in the next cycle | concurrent, `|=>` |
| SP3 | `done_o`: not busy in the next cycle | concurrent, `|=>` |
| SP4 | no transfer is busy for more than 19 cycles in a row | a counter plus an immediate assertion |

How they are graded: the checker replays recorded traces into your module. **One clean trace**, from
a correct design: no assertion may fire, or you get 0 for that module (a false alarm is a broken
assertion). Then **four mutant traces** per module, each from a design with one bug: at least one of
your assertions must fire on each. The mutants:

| Register file mutant | SPI mutant |
| --- | --- |
| x0 can be written | the transfer never ends |
| writes to x16 to x31 are lost | start is ignored for some bytes |
| reset does not clear the registers | DONE goes straight into a new transfer |
| read port 2 returns the register named by rs1 | SCLK stays high after the first transfer |

Points: for each module, 5 × (mutants caught / 4), and 0 if the clean trace fires.

Hints: use `disable iff (!rst_n)` where checking during reset makes no sense (but think about RP3).
`$past(x)` is the value of `x` at the previous rising edge. Test your properties on your own blocks
too: if an assertion fires on your **working** regfile, the assertion is wrong.

---

## A6: trace ADD x3, x1, x2, `trace/add_x3.md`

The milestone M1 walkthrough. Fill in `trace/add_x3.md`: for one instruction, `add x3, x1, x2`, say
what every stage of the single-cycle processor does, with the actual values. Under each heading
(Fetch, Decode, Register read, Execute, Write back, Next PC): which block (B1 to B8) does the work,
which signals carry which values for THIS instruction, and what would go wrong if that block had a
bug. Include the instruction's 32-bit word in hex (decode it by hand, as in Week 2). At least 250
words.

**A worked example** of a different instruction, `addi x5, x5, -1`, written the way we expect yours:
[examples/trace_example_addi.md](examples/trace_example_addi.md). Read it first. It ends with seven
questions that show what is different for an R-type like ADD, and tips for the walkthrough.

The checker only checks the headings, the word and the length (5 points). The real test is your
five-minute walkthrough at the end of the week, in front of mentors, as in a design review.

---

## Lint

The chip lints every block with Verilator `-Wall` and refuses a block with any warning. Run

```sh
python dksf_check.py --only lint
```

New warnings this week: **BLKSEQ** (blocking `=` in `always_ff`: a real bug, see example 8),
**LATCH** and **CASEINCOMPLETE** in state machines, **UNUSEDSIGNAL** for a port you do not use yet
(the `_unused` idiom, Week 2 example 6). A missing reset is **not** a lint warning: only a test that
checks after reset finds it.

---

## Specs, debug log and reflection

- **Specs.** Copy `spec/_template.md` to `spec/regfile.md` and `spec/pc_unit.md`, and
  `spec/_fsm_template.md` to `spec/spi_xfer.md` (it adds `## States` and `## Transitions` tables).
  Numbered, testable requirements (R1., R2. ...), no `<placeholder>` left.
- **Header comments.** Every file in `rtl/` and `sva/` starts with a comment saying what it does.
  Remove the STARTER CODE lines once fixed.
- **`DEBUG.md`.** At least **three** real bugs, every field filled: Symptom (the exact FAIL or
  warning line), Hypothesis (written **before** you look at the code), Root cause, Fix, Proof, Lesson.
  This week a waveform is often your best proof: say which signal, which cycle.
- **`REFLECTION.md`.** Five answers, at least 10 words each, and your hours as numbers.

---

## Step 3: your blocks inside the chip

Your `regfile.sv` and `pc_unit.sv` have the chip's module names and ports. Run them inside
Kalam-SoC, in shadow mode, while it runs real firmware: every cycle, your block and the chip's model
compute side by side, and the first difference stops the run.

**DKSF kit v1.3.0** (copy `dksf-week3` inside the kit folder, then from the kit folder):

```sh
make -C sc RTL="regfile pc_unit" \
    SRC_regfile="../dksf-week3/rtl/regfile.sv" SRC_pc_unit="../dksf-week3/rtl/pc_unit.sv"
python3 tools/kalam_vp.py check --set views.regfile=shadow --set views.pc_unit=shadow
```

It runs the kit's 19 programs. Pass means `SCORE 19/19` with no `SHADOW` mismatch line. Then try
`--set views.regfile=rtl --set views.pc_unit=rtl`: your blocks alone must give the same score.

**Ignytion VP (`igny-kalam-soc-vp`):** the register file and PC unit views are not in that VP yet;
your mentor will tell you when they are. Use the kit for this step.

A shadow line names the block, the output, both values and the program counter. A register file
mismatch is usually x0 or a reset; a PC mismatch is usually JALR's bit 0 or a halt.

---

## When something goes wrong

| You see | It means | Do this |
| --- | --- | --- |
| `verilator: not found` | you are not in the environment | `igny env shell dksf-week3` |
| `COMPILE ERROR` with `%Error` lines | a syntax error | read the first `%Error`: it names the file and line |
| `assertions needs Verilator` | you ran with Icarus | `python dksf_check.py --sim verilator` |
| Every cycle of a block fails, from the start | a reset problem: a flop with no reset, or a reset that does nothing | check that every flop is reset in the `if (!rst_n)` branch |
| A value is right one cycle late | a flop where combinational logic belongs, or the reverse | open the waveform at that cycle |
| `x` in the waveform | a flop with no reset, or a signal that nobody drives | find who should drive it |
| `BLKSEQ` | `=` inside `always_ff` | use `<=` (example 8) |
| `LATCH` in an FSM | `state_d` not assigned on every path | `state_d = state_q;` as the first line of the `always_comb` |
| An FSM stays busy forever | a state with no way out | draw the diagram; check every arrow has code |
| `clean trace FIRED (false alarm)` | an assertion fires on a correct design | read the message; check `disable iff`, `$past`, and same cycle (`|->`) against next cycle (`|=>`) |
| `not caught: mutant ...` | none of your assertions covers that bug | which property in the A5 table should catch it? |
| Step 3: `SHADOW` mismatch | your block differs from the chip's model in real firmware | look at the PC in the line; find which instruction ran |

---

## Reading for Week 3

- Harris and Harris, *Digital Design and Computer Architecture, RISC-V Edition*: chapter 3
  (sequential logic, finite state machines) and section 7.3 (the single-cycle processor).
- Sutherland, *RTL Modeling with SystemVerilog*: `always_ff`, non-blocking assignments, FSM coding.
- Sutherland, *SystemVerilog Assertions Handbook*, chapter 1 (or any SVA introduction): immediate
  and concurrent assertions, `|->`, `|=>`.
- RISC-V Unprivileged ISA, section 2.5 (control transfer instructions: JAL, JALR, branches).

## Forge Code

> I will build honestly, own my bugs, test like lives depend on it, respect my teammates and others' work, and share what I learn.

The planted bugs only teach if you find them yourself. Do not publish solutions.
