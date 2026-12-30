#!/usr/bin/env python3
"""
DKSF Week 3 self-check  -  Dr. Kalam Silicon Forge, Cohort 1
=============================================================
Run it from the dksf-week3 folder, inside your Crucible environment:

    python dksf_check.py                     # check everything, show score out of 100
    python dksf_check.py --only regfile      # one part: shift4, regfile, pc_unit, spi_xfer,
                                             #   assertions, trace, lint, specs, debug, reflection
    python dksf_check.py --seed 42           # different random stimulus
    python dksf_check.py --only spi_xfer --wave   # also write a waveform: .dksf_build/waves/tb_spi_xfer.vcd

Every block this week has a clock. The testbench drives one line of stimulus per clock cycle and
compares the block's outputs, just before each rising edge, with a cycle-by-cycle model written in
Python (the golden model). The assertion part replays recorded traces into YOUR property modules:
one clean trace, where no assertion may fire, and one trace per mutant, where at least one must.

The auto-grader runs this same script on every push, with Verilator and a secret seed.

Needs only Python 3.8+ and a SystemVerilog simulator. Verilator is required for the assertion part
(Icarus Verilog cannot run concurrent assertions); everything else also runs on Icarus.
"""
import argparse
import json
import os
import random
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BUILD = ROOT / ".dksf_build"
FROZEN_PKG = "lib/kalam/rv32i_pkg.sv"
WAIVERS = "lib/kalam/lint_waivers.vlt"
M = 0xFFFFFFFF

# name, testbench top, files, points, stimulus generator
TESTS = [
    ("shift4",   "tb_shift4",   ["rtl/shift4.sv"], 5, "shift4"),
    ("regfile",  "tb_regfile",  ["rtl/regfile.sv"], 20, "regfile"),
    ("pc_unit",  "tb_pc_unit",  [FROZEN_PKG, "rtl/pc_unit.sv"], 15, "pc_unit"),
    ("spi_xfer", "tb_spi_xfer", ["rtl/spi_xfer.sv"], 20, "spi_xfer"),
]
ASSERT_POINTS = {"regfile": 5, "spi_xfer": 5}
TRACE_POINTS, LINT_POINTS, SPEC_POINTS, CODE_POINTS, DEBUG_POINTS, REFL_POINTS = 5, 10, 3, 2, 5, 5
SPEC_DOCS = {
    "spec/regfile.md":  ["## Ports", "## Behaviour", "## Corner cases"],
    "spec/pc_unit.md":  ["## Ports", "## Behaviour", "## Corner cases"],
    "spec/spi_xfer.md": ["## Ports", "## States", "## Transitions", "## Corner cases"],
}
TRACE_DOC = "trace/add_x3.md"
TRACE_HEADINGS = ["## Fetch", "## Decode", "## Register read", "## Execute", "## Write back", "## Next PC"]

USE_COLOR = sys.stdout.isatty() and os.name != "nt"


def c(text, code):
    return f"\033[{code}m{text}\033[0m" if USE_COLOR else text


def ok(t): return c(t, "32")
def bad(t): return c(t, "31")
def warn(t): return c(t, "33")


# ========================================================================================== golden models
# Each model is a cycle-by-cycle description of the block's contract: outputs() gives what the block
# must show during a cycle, from its state and this cycle's inputs; edge() is the rising clock edge.
# A stimulus line holds this cycle's inputs, a check flag (0 before the first reset: state unknown),
# a kind (which kind of check, for the summary line), and the expected outputs.

class Shift4:
    KINDS = ["reset", "shift", "hold", "random"]

    def __init__(self, bug=None):
        self.q = None

    def outputs(self, i):
        return {"q": self.q}

    def edge(self, i):
        if not i["rst_n"]:
            self.q = 0
        elif i["en"] and self.q is not None:
            self.q = ((self.q << 1) | i["d"]) & 0xF


class Regfile:
    KINDS = ["reset", "x0", "write-read", "dual-read", "same-cycle", "no-write", "random"]

    def __init__(self, bug=None):
        self.x = None                         # None until the first reset
        self.bug = bug

    def read(self, r, port):
        if self.bug == "x0_writable":
            return self.x[r]
        if self.bug == "port2_uses_rs1" and port == 2:
            r = self.rs1_now
        return 0 if r == 0 else self.x[r]

    def outputs(self, i):
        if self.x is None:
            return {"r1": None, "r2": None}
        self.rs1_now = i["rs1"]
        return {"r1": self.read(i["rs1"], 1), "r2": self.read(i["rs2"], 2)}

    def edge(self, i):
        if not i["rst_n"]:
            if self.x is None or self.bug != "reset_ignored":
                self.x = [0] * 32
        elif self.x is not None and i["we"]:
            if self.bug == "write_lost" and i["rd"] >= 16:
                return
            if i["rd"] != 0 or self.bug == "x0_writable":
                self.x[i["rd"]] = i["wd"]


class PcUnit:
    KINDS = ["reset", "pc+4", "jal", "jalr", "branch", "misaligned", "halt", "hold", "random"]

    def __init__(self, bug=None):
        self.pc = None
        self.halted = None

    def next_pc(self, i):
        if i["jalr"]:
            return i["alu"] & ~1 & M
        if i["jal"] or (i["branch"] and i["taken"]):
            return (self.pc + i["imm"]) & M
        return (self.pc + 4) & M

    def outputs(self, i):
        if self.pc is None:
            return {"pc": None, "pc4": None, "halted": None, "mis": None}
        redirect = i["jal"] or i["jalr"] or (i["branch"] and i["taken"])
        return {"pc": self.pc, "pc4": (self.pc + 4) & M, "halted": self.halted,
                "mis": int(bool(redirect) and (self.next_pc(i) & 3) != 0)}

    def edge(self, i):
        if not i["rst_n"] or i["hold"]:
            self.pc, self.halted = 0, 0
        elif self.pc is not None and not self.halted:
            if i["halt"]:
                self.halted = 1
            else:
                self.pc = self.next_pc(i)


IDLE, LEAD, HIGH, LOW, TRAIL, DONE = range(6)


class SpiXfer:
    KINDS = ["reset", "idle", "transfer", "done", "busy-start", "random"]

    def __init__(self, bug=None):
        self.s = None
        self.bug = bug

    def outputs(self, i):
        if self.s is None:
            return {k: None for k in ("busy", "done", "sclk", "mosi", "csn", "rx")}
        s = self.s
        sclk = int(s == HIGH or (self.bug == "sclk_idle_high" and s in (TRAIL, DONE, IDLE) and self.sticky))
        return {"busy": int(s != IDLE), "done": int(s == DONE), "sclk": sclk,
                "mosi": (self.tx >> 7) & 1 if s != IDLE else 0, "csn": int(s in (IDLE, DONE)), "rx": self.rx}

    def edge(self, i):
        if not i["rst_n"]:
            self.s, self.tx, self.rx, self.cnt, self.sticky = IDLE, 0, 0, 0, False
            return
        if self.s is None:
            return
        s = self.s
        if s == IDLE:
            if i["start"] and not (self.bug == "start_dropped" and i["tx"] & 1):
                self.s, self.tx, self.rx, self.cnt = LEAD, i["tx"], 0, 0
        elif s == LEAD:                                  # SCLK rises: sample the first bit
            self.rx = ((self.rx << 1) | i["miso"]) & 0xFF
            self.s = HIGH
        elif s == HIGH:                                  # SCLK falls: the next bit onto MOSI (none after bit 8)
            if self.cnt != 7:
                self.tx = (self.tx << 1) & 0xFF
            self.s = LOW
        elif s == LOW:
            if self.cnt == 7 and self.bug != "hang":
                self.s = TRAIL
            else:                                        # SCLK rises again: sample, count the bit
                self.rx = ((self.rx << 1) | i["miso"]) & 0xFF
                self.cnt = self.cnt + 1 if self.cnt != 7 else 7
                self.s = HIGH
        elif s == TRAIL:
            self.s = DONE
            if self.bug == "sclk_idle_high":
                self.sticky = True
        elif s == DONE:
            self.s = LEAD if self.bug == "done_restarts" else IDLE


# ---------------------------------------------------------------------------------------- stimulus
def stim_shift4(rnd):
    rows = []
    rows += [("reset", dict(rst_n=0, en=0, d=0))] * 2
    for d in (1, 0, 1, 1):                                   # the curriculum's example: 1, 0, 1, 1 -> 1011
        rows.append(("shift", dict(rst_n=1, en=1, d=d)))
    rows += [("hold", dict(rst_n=1, en=0, d=rnd.randrange(2))) for _ in range(4)]
    for d in (0, 1, 1, 0, 1, 0, 0, 1):
        rows.append(("shift", dict(rst_n=1, en=1, d=d)))
    rows.append(("reset", dict(rst_n=0, en=1, d=1)))
    for _ in range(500):
        rows.append(("random", dict(rst_n=int(rnd.random() > 0.02), en=int(rnd.random() < 0.7), d=rnd.randrange(2))))
    return rows, ["rst_n", "en", "d"], ["q"]


def stim_regfile(rnd, n=6000):
    rows = []
    z = dict(rst_n=1, we=0, rd=0, wd=0, rs1=0, rs2=0)
    rows += [("reset", dict(z, rst_n=0))] * 2
    rows.append(("reset", dict(z, rs1=5, rs2=31)))                     # every register reads 0 after reset
    rows.append(("x0", dict(z, we=1, rd=0, wd=0xFFFFFFFF)))           # try to write x0
    rows.append(("x0", dict(z, rs1=0, rs2=0)))
    rows.append(("x0", dict(z, we=1, rd=0, wd=0x12345678, rs1=0, rs2=0)))
    rows.append(("x0", dict(z, rs1=0, rs2=0)))
    for r in range(1, 32):                                            # write every register with its own pattern
        rows.append(("write-read", dict(z, we=1, rd=r, wd=(0x01010101 * r) ^ 0xA5A5A5A5, rs1=r, rs2=r)))
    for r in range(1, 32):                                            # read them back, two different ones at once
        rows.append(("dual-read", dict(z, rs1=r, rs2=32 - r)))
    for r in (3, 17, 31):                                             # a read in the cycle of a write sees the OLD value
        rows.append(("same-cycle", dict(z, we=1, rd=r, wd=0xDEAD0000 | r, rs1=r, rs2=r)))
        rows.append(("same-cycle", dict(z, rs1=r, rs2=0)))
    for r in (4, 20):                                                 # we = 0: nothing changes
        rows.append(("no-write", dict(z, we=0, rd=r, wd=0xFFFFFFFF, rs1=r, rs2=r)))
        rows.append(("no-write", dict(z, rs1=r, rs2=r)))
    rows.append(("reset", dict(z, rst_n=0, rs1=7, rs2=8)))            # reset in the middle clears everything
    rows.append(("reset", dict(z, rs1=7, rs2=8)))
    for _ in range(n):
        we = int(rnd.random() < 0.6)
        rd = 0 if rnd.random() < 0.08 else rnd.randrange(32)
        wd = rnd.choice([0, M, 0x80000000, 1]) if rnd.random() < 0.1 else rnd.getrandbits(32)
        rs1 = 0 if rnd.random() < 0.08 else rnd.randrange(32)
        rs2 = 0 if rnd.random() < 0.08 else rnd.randrange(32)
        rows.append(("random", dict(rst_n=int(rnd.random() > 0.005), we=we, rd=rd, wd=wd, rs1=rs1, rs2=rs2)))
    return rows, ["rst_n", "we", "rd", "wd", "rs1", "rs2"], ["r1", "r2"]


def stim_pc_unit(rnd, n=4000):
    rows = []
    z = dict(rst_n=1, hold=0, halt=0, jal=0, jalr=0, branch=0, taken=0, imm=0, alu=0)
    rows += [("reset", dict(z, rst_n=0))] * 2
    rows += [("pc+4", dict(z))] * 4
    rows.append(("jal", dict(z, jal=1, imm=0x100)))
    rows.append(("jal", dict(z, jal=1, imm=(-8) & M)))
    rows.append(("branch", dict(z, branch=1, taken=0, imm=0x40)))
    rows.append(("branch", dict(z, branch=1, taken=1, imm=0x40)))
    rows.append(("branch", dict(z, branch=1, taken=1, imm=(-0x10) & M)))
    rows.append(("jalr", dict(z, jalr=1, alu=0x00000201)))           # bit 0 cleared
    rows.append(("jalr", dict(z, jalr=1, alu=0x00000400)))
    rows.append(("misaligned", dict(z, jal=1, imm=2)))
    rows.append(("misaligned", dict(z, jalr=1, alu=0x00000102)))
    rows.append(("misaligned", dict(z, branch=1, taken=0, imm=2)))   # not taken: not a jump, not misaligned
    rows.append(("halt", dict(z, halt=1)))
    rows += [("halt", dict(z, jal=1, imm=0x40))] * 3                 # halted: PC stays, halted stays set
    rows.append(("hold", dict(z, hold=1)))                           # core_hold clears PC and halted
    rows += [("pc+4", dict(z))] * 2
    rows.append(("halt", dict(z, halt=1)))
    rows.append(("reset", dict(z, rst_n=0)))                          # reset clears halted too
    rows += [("reset", dict(z))] * 2
    for _ in range(n):
        kind = rnd.random()
        r = dict(z, rst_n=int(rnd.random() > 0.01), hold=int(rnd.random() < 0.01), halt=int(rnd.random() < 0.02))
        imm = rnd.choice([4, 8, (-4) & M, (-8) & M, 2, 0x800]) if rnd.random() < 0.3 else (rnd.randrange(-2048, 2048) * 4) & M
        if kind < 0.15:
            r.update(jal=1, imm=imm)
        elif kind < 0.25:
            r.update(jalr=1, alu=rnd.getrandbits(32) if rnd.random() < 0.3 else rnd.getrandbits(14) & ~1)
        elif kind < 0.5:
            r.update(branch=1, taken=rnd.randrange(2), imm=imm)
        else:
            r.update(imm=rnd.getrandbits(32), alu=rnd.getrandbits(32))   # ignored when nothing jumps
        rows.append(("random", r))
    return rows, ["rst_n", "hold", "halt", "jal", "jalr", "branch", "taken", "imm", "alu"], ["pc", "pc4", "halted", "mis"]


def stim_spi_xfer(rnd, n=4000):
    rows = []
    z = dict(rst_n=1, start=0, tx=0, miso=0)
    rows += [("reset", dict(z, rst_n=0))] * 2
    rows += [("idle", dict(z))] * 3
    slave = 0x3C
    rows.append(("transfer", dict(z, start=1, tx=0xA5)))
    for k in range(22):                                    # the transfer; the slave answers 0x3C, MSB first
        rows.append(("transfer", dict(z, miso=(slave >> (7 - min(k // 2, 7))) & 1)))
    rows.append(("busy-start", dict(z, start=1, tx=0x0F)))   # starts a second transfer
    for k in range(6):
        rows.append(("busy-start", dict(z, start=1, tx=0xF0 if k % 2 else 0x55)))   # start while busy: ignored
    rows += [("transfer", dict(z, miso=1))] * 16
    rows.append(("done", dict(z, start=1, tx=0x81)))           # back to back
    rows += [("transfer", dict(z, miso=0))] * 20
    rows.append(("reset", dict(z, start=1, tx=0x42)))
    rows += [("transfer", dict(z))] * 5
    rows.append(("reset", dict(z, rst_n=0)))                    # reset in the middle of a transfer
    rows += [("idle", dict(z))] * 3
    for _ in range(n):
        rows.append(("random", dict(rst_n=int(rnd.random() > 0.004), start=int(rnd.random() < 0.12),
                                    tx=rnd.getrandbits(8), miso=rnd.randrange(2))))
    return rows, ["rst_n", "start", "tx", "miso"], ["busy", "done", "sclk", "mosi", "csn", "rx"]


MODELS = {"shift4": (Shift4, stim_shift4), "regfile": (Regfile, stim_regfile),
          "pc_unit": (PcUnit, stim_pc_unit), "spi_xfer": (SpiXfer, stim_spi_xfer)}


def play(model, rows, ins, outs):
    """Run the model over the stimulus. Each line: inputs, check flag, kind, expected outputs (hex)."""
    lines = []
    for kind, i in rows:
        o = model.outputs(i)
        known = all(o[k] is not None for k in outs)
        vals = [f"{i[k]:x}" for k in ins] + [str(int(known)), str(model.KINDS.index(kind))] + \
               [f"{(o[k] if known else 0):x}" for k in outs]
        lines.append(" ".join(vals))
        model.edge(i)
    return "\n".join(lines) + "\n"


def write_vectors(name, seed, path, bug=None):
    rnd = random.Random(f"{name}-{seed}")
    cls, gen = MODELS[name]
    rows, ins, outs = gen(rnd)
    path.write_text(play(cls(bug), rows, ins, outs))
    return len(rows)


MUTANTS = {
    "regfile": [("x0_writable", "x0 can be written"), ("write_lost", "writes to x16..x31 are lost"),
                ("reset_ignored", "reset does not clear the registers"),
                ("port2_uses_rs1", "read port 2 returns the register named by rs1")],
    "spi_xfer": [("hang", "the transfer never ends (missing transition)"),
                 ("start_dropped", "start is ignored when tx[0] = 1"),
                 ("done_restarts", "DONE goes straight into a new transfer"),
                 ("sclk_idle_high", "SCLK stays high after the first transfer")],
}


# ========================================================================================== simulation
def run(cmd, timeout=300, cwd=ROOT):
    try:
        p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout + p.stderr
    except subprocess.TimeoutExpired:
        return 124, "TIMEOUT: the run took too long"
    except FileNotFoundError as e:
        return 127, str(e)


def find_sim(choice):
    choice = choice or os.environ.get("DKSF_SIM", "auto")
    order = ["verilator", "iverilog"] if choice == "auto" else [choice]
    for s in order:
        if shutil.which(s) and (s != "iverilog" or shutil.which("vvp")):
            return s
    return None


def build(sim, top, files, extra_flags=()):
    out_dir = BUILD / top
    shutil.rmtree(out_dir, ignore_errors=True)
    out_dir.mkdir(parents=True, exist_ok=True)
    srcs = [str(ROOT / f) for f in files] + [str(ROOT / "tb" / f"{top}.sv")]
    if sim == "verilator":
        rc, log = run(["verilator", "--binary", "--timing", "--trace", "-Wno-fatal", "-Wno-lint", "-Wno-style",
                       "-Wno-TIMESCALEMOD", *extra_flags, "--top-module", top, "--Mdir", str(out_dir),
                       "-o", "simv"] + srcs, timeout=600)
        exe = out_dir / ("simv.exe" if os.name == "nt" else "simv")
        return ([str(exe)] if rc == 0 and exe.exists() else None), log
    rc, log = run(["iverilog", "-g2012", "-s", top, "-o", str(out_dir / "simv.vvp")] + srcs)
    return (["vvp", "-n", str(out_dir / "simv.vvp")] if rc == 0 else None), log


def compile_error(name, log):
    lines = [l for l in log.splitlines() if l.strip()]
    errors = [l for l in lines if "error" in l.lower()]
    return "\n".join((errors or lines)[:8])[:900]


def grade(passed, total, pts):
    return pts if passed == total else (pts // 2 if passed >= 0.9 * total else 0)


def score_tests(sim, seed, only, report, wave):
    total = 0
    for name, top, files, pts, vec in TESTS:
        if only and name not in only:
            continue
        missing = [f for f in files if not (ROOT / f).exists()]
        if missing:
            print(f"  {bad('FAIL')} {name:<10} missing file(s): {', '.join(missing)}")
            report[name] = {"points": 0, "max": pts, "note": "missing files"}
            continue
        BUILD.mkdir(parents=True, exist_ok=True)
        vpath = BUILD / f"{vec}_stimulus_seed{seed}.txt"
        write_vectors(vec, seed, vpath)
        exe, blog = build(sim, top, files)
        if exe is None:
            print(f"  {bad('FAIL')} {name:<10} does not compile:\n{compile_error(name, blog)}")
            report[name] = {"points": 0, "max": pts, "note": "compile error"}
            continue
        plus = [f"+vec={vpath}"]
        if wave:
            (BUILD / "waves").mkdir(parents=True, exist_ok=True)
            plus.append(f"+vcd={BUILD / 'waves' / (top + '.vcd')}")
        rc, log = run(exe + plus, timeout=300)
        m = re.search(r"RESULT \w+ passed=(\d+) total=(\d+)", log)
        if not m or int(m.group(2)) == 0:
            print(f"  {bad('FAIL')} {name:<10} test did not finish. Log:\n{log[-600:]}")
            report[name] = {"points": 0, "max": pts, "note": "no result"}
            continue
        passed, tot = int(m.group(1)), int(m.group(2))
        got = grade(passed, tot, pts)
        tag = ok("PASS") if got == pts else bad("FAIL")
        print(f"  {tag} {name:<10} {passed}/{tot} cycles checked  ->  {got}/{pts} pts")
        for line in [l for l in log.splitlines() if l.startswith("FAIL")][:5]:
            print(f"      {line}")
        summary = [l for l in log.splitlines() if l.startswith("BY-KIND")]
        if summary and got != pts:
            print(f"      {summary[0]}")
        if wave:
            print(f"      waveform: {(BUILD / 'waves' / (top + '.vcd')).relative_to(ROOT)}  (gtkwave it)")
        report[name] = {"points": got, "max": pts, "passed": passed, "total": tot}
        total += got
    return total


# ========================================================================================== assertions
def assertions(sim, seed, report):
    total = 0
    mx = sum(ASSERT_POINTS.values())
    if sim != "verilator":
        print(f"  {bad('FAIL')} assertions needs Verilator (Icarus cannot run concurrent assertions): "
              f"run with --sim verilator  ->  0/{mx} pts")
        report["assertions"] = {"points": 0, "max": mx, "note": "needs verilator"}
        return 0
    detail = {}
    for block, pts in ASSERT_POINTS.items():
        props = f"sva/{block}_props.sv"
        top = f"tb_props_{block}"
        if not (ROOT / props).exists():
            print(f"      {warn('assert')} {props} missing")
            detail[block] = 0
            continue
        exe, blog = build(sim, top, [props], ["--assert"])
        if exe is None:
            print(f"      {warn('assert')} {props} does not compile:\n{compile_error(block, blog)}")
            detail[block] = 0
            continue
        BUILD.mkdir(parents=True, exist_ok=True)

        def fires(bug):
            path = BUILD / f"trace_{block}_{bug or 'clean'}_seed{seed}.txt"
            write_vectors(block, seed, path, bug)
            rc, log = run(exe + [f"+vec={path}"], timeout=120)
            fired = "END OF TRACE" not in log
            first = next((l for l in log.splitlines() if "Assertion failed" in l or l.startswith("[") and "%Error" in l
                          or "%Error" in l), "")
            return fired, first.strip()

        clean_fired, why = fires(None)
        caught = []
        for bug, text in MUTANTS[block]:
            f, line = fires(bug)
            caught.append((bug, text, f, line))
        n = sum(1 for x in caught if x[2])
        got = 0 if clean_fired else round(pts * n / len(caught))
        detail[block] = got
        tag = ok("ok ") if got == pts else bad("!! ")
        print(f"      {tag} {props}: clean trace {'FIRED (false alarm)' if clean_fired else 'quiet'}; "
              f"{n}/{len(caught)} mutants caught  ->  {got}/{pts}")
        if clean_fired:
            print(f"          an assertion fired on a CORRECT design: {why[:160]}")
        for bug, text, f, line in caught:
            if not f:
                print(f"          not caught: mutant '{bug}': {text}")
    total = sum(detail.values())
    tag = ok("PASS") if total == mx else bad("FAIL")
    print(f"  {tag} assertions {total}/{mx} pts  (clean trace must stay quiet; every mutant must fire)")
    report["assertions"] = {"points": total, "max": mx, "detail": detail}
    return total


# ========================================================================================== lint
def lint(sim, report):
    jobs = [("rtl/shift4.sv", [], "shift4"), ("rtl/regfile.sv", [], "regfile"),
            ("rtl/pc_unit.sv", [FROZEN_PKG], "pc_unit"), ("rtl/spi_xfer.sv", [], "spi_xfer")]
    warnings = []
    for f, libs, top in jobs:
        if not (ROOT / f).exists():
            warnings.append(f"{f} is missing")
            continue
        if sim == "verilator":
            rc, log = run(["verilator", "--lint-only", "-Wall", WAIVERS] + libs + [f, "--top-module", top])
            warnings += [l for l in log.splitlines()
                         if l.startswith("%Warning") or (l.startswith("%Error") and "Exiting due to" not in l)]
        else:
            rc, log = run(["iverilog", "-g2012", "-Wall", "-o", os.devnull] + libs + [f])
            warnings += [l for l in log.splitlines() if "warning" in l.lower() or "error" in l.lower()]
        t = (ROOT / f).read_text(encoding="utf-8", errors="replace")
        if re.search(r"lint_off|lint_restore|pragma\s+translate", t):
            warnings.append(f"{f}: switching lint off is not allowed; fix the cause instead")
    n = len(warnings)
    got = LINT_POINTS if n == 0 else (LINT_POINTS // 2 if n <= 3 else 0)
    tag = ok("PASS") if n == 0 else bad("FAIL")
    print(f"  {tag} lint       {n} warning(s)  ->  {got}/{LINT_POINTS} pts")
    for w in warnings[:8]:
        print(f"      {w}")
    if sim != "verilator":
        print(f"      {warn('note')} Verilator -Wall finds what Icarus misses (BLKSEQ, for one): use --sim verilator")
    report["lint"] = {"points": got, "max": LINT_POINTS, "warnings": n}
    return got


# ========================================================================================== documents
def has_placeholder(text):
    return bool(re.search(r"<[a-zA-Z][^>\n]*>|\[Your name\]|\[Date\]", text))


def trace_doc(report):
    p = ROOT / TRACE_DOC
    why = ""
    if not p.exists():
        why = f"{TRACE_DOC} missing"
    else:
        t = p.read_text(encoding="utf-8", errors="replace")
        miss = [h for h in TRACE_HEADINGS if h.lower() not in t.lower()]
        if miss:
            why = "missing " + ", ".join(miss)
        elif has_placeholder(t):
            why = "still has <placeholders>"
        elif "002081b3" not in t.lower().replace("_", ""):
            why = "give the 32-bit word of ADD x3, x1, x2 in hex"
        elif len(t.split()) < 250:
            why = "too short: at least 250 words"
    got = 0 if why else TRACE_POINTS
    tag = ok("PASS") if got else bad("FAIL")
    print(f"  {tag} trace      {TRACE_DOC} {'complete' if got else why}  ->  {got}/{TRACE_POINTS} pts  (and your 5-minute walkthrough)")
    report["trace"] = {"points": got, "max": TRACE_POINTS}
    return got


def specs_and_code(report):
    good = 0
    for doc, need in SPEC_DOCS.items():
        p = ROOT / doc
        if not p.exists():
            print(f"      {warn('spec')} {doc} missing")
            continue
        t = p.read_text(encoding="utf-8", errors="replace")
        miss = [h for h in need if h.lower() not in t.lower()]
        if miss or not re.search(r"\bR1\.", t) or has_placeholder(t) or len(t.split()) < 80:
            why = (f"missing {', '.join(miss)}" if miss else "") or \
                  ("no R1. requirement" if not re.search(r"\bR1\.", t) else "") or \
                  ("still has <placeholders>" if has_placeholder(t) else "too short: at least 80 words")
            print(f"      {warn('spec')} {doc} incomplete: {why}")
            continue
        good += 1
    sp = round(SPEC_POINTS * good / len(SPEC_DOCS))
    files = sorted((ROOT / "rtl").glob("*.sv")) + sorted((ROOT / "sva").glob("*.sv"))
    clean = 0
    for p in files:
        t = p.read_text(encoding="utf-8", errors="replace")
        first = next((l for l in t.splitlines() if l.strip()), "")
        if first.strip().startswith("//") and "TODO" not in t:
            clean += 1
        else:
            print(f"      {warn('code')} {p.relative_to(ROOT)}: {'TODO left in file' if 'TODO' in t else 'add a header comment'}")
    cp = round(CODE_POINTS * clean / max(1, len(files)))
    got = sp + cp
    tag = ok("PASS") if got == SPEC_POINTS + CODE_POINTS else bad("FAIL")
    print(f"  {tag} specs+code {good}/{len(SPEC_DOCS)} documents, {clean}/{len(files)} clean files  ->  "
          f"{got}/{SPEC_POINTS + CODE_POINTS} pts")
    report["specs"] = {"points": got, "max": SPEC_POINTS + CODE_POINTS}
    return got


def debug_log(report):
    p = ROOT / "DEBUG.md"
    fields = ["Symptom", "Hypothesis", "Root cause", "Fix", "Proof", "Lesson"]
    valid = 0
    if p.exists():
        entries = re.split(r"^##\s+Bug", p.read_text(encoding="utf-8", errors="replace"), flags=re.M)[1:]
        for i, e in enumerate(entries, 1):
            if has_placeholder(e):
                print(f"      {warn('debug')} Bug entry {i} still has <placeholders>")
                continue
            short = [f for f in fields if not re.search(rf"^{f}\s*:\s*(\S+\s+){{2,}}\S+", e, flags=re.M | re.I)]
            if short:
                print(f"      {warn('debug')} Bug entry {i}: write at least 3 words for {', '.join(short)}")
            else:
                valid += 1
    else:
        print(f"      {warn('debug')} DEBUG.md missing")
    got = DEBUG_POINTS if valid >= 3 else (DEBUG_POINTS // 2 + 1 if valid == 2 else (1 if valid == 1 else 0))
    tag = ok("PASS") if got == DEBUG_POINTS else bad("FAIL")
    print(f"  {tag} debug log  {valid} complete bug entr{'y' if valid == 1 else 'ies'} (need 3)  ->  "
          f"{got}/{DEBUG_POINTS} pts  (mentors also review it)")
    report["debug"] = {"points": got, "max": DEBUG_POINTS, "entries": valid}
    return got


def reflection(report):
    p = ROOT / "REFLECTION.md"
    answered = 0
    if p.exists():
        t = p.read_text(encoding="utf-8", errors="replace")
        for q in range(1, 5):
            m = re.search(rf"^{q}\.[^:\n]*:(.*?)(?=^\d\.|\Z)", t, flags=re.M | re.S)
            if m and len(m.group(1).split()) >= 10 and not has_placeholder(m.group(1)):
                answered += 1
            else:
                print(f"      {warn('reflect')} answer {q} needs at least 10 words")
        if re.search(r"^5\..*live\s*\d+.*lab\s*\d+.*reading\s*\d+", t, flags=re.M | re.I):
            answered += 1
        else:
            print(f"      {warn('reflect')} answer 5: fill in hours as numbers (live, lab, reading)")
    else:
        print(f"      {warn('reflect')} REFLECTION.md missing")
    got = round(REFL_POINTS * answered / 5)
    tag = ok("PASS") if got == REFL_POINTS else bad("FAIL")
    print(f"  {tag} reflection {answered}/5 answers  ->  {got}/{REFL_POINTS} pts")
    report["reflection"] = {"points": got, "max": REFL_POINTS}
    return got


def main():
    ap = argparse.ArgumentParser(description="DKSF Week 3 self-check")
    ap.add_argument("--sim", choices=["auto", "verilator", "iverilog"], default=None)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--only", nargs="*", default=None)
    ap.add_argument("--wave", action="store_true", help="write a VCD waveform for each block tested")
    a = ap.parse_args()
    only = set(a.only) if a.only else None

    print(c("\nDr. Kalam Silicon Forge  -  Week 3 self-check", "1"))
    print("State and control. Bug-free silicon starts with you.\n")
    sim = find_sim(a.sim)
    if not sim:
        print(bad("No SystemVerilog simulator found. Run  igny env shell dksf-week3  and try again,"))
        print("or ask on the cohort GitHub issues / WhatsApp helpdesk 94456 83900.")
        sys.exit(2)
    print(f"Simulator: {sim}    seed: {a.seed}\n")

    report, total, maximum = {}, 0, 0
    total += score_tests(sim, a.seed, only, report, a.wave)
    maximum += sum(t[3] for t in TESTS if not only or t[0] in only)
    for key, fn, mx in [("assertions", lambda: assertions(sim, a.seed, report), sum(ASSERT_POINTS.values())),
                        ("trace", lambda: trace_doc(report), TRACE_POINTS),
                        ("lint", lambda: lint(sim, report), LINT_POINTS),
                        ("specs", lambda: specs_and_code(report), SPEC_POINTS + CODE_POINTS),
                        ("debug", lambda: debug_log(report), DEBUG_POINTS),
                        ("reflection", lambda: reflection(report), REFL_POINTS)]:
        if not only or key in only:
            total += fn()
            maximum += mx

    print(c(f"\nSCORE: {total} / {maximum}", "1"))
    if total == maximum:
        print(ok("All green. Now try --seed with other numbers, then push."))
    else:
        print("Fix the FAIL lines above, log every bug in DEBUG.md, and run again.")
    (ROOT / "dksf_report.json").write_text(json.dumps({"seed": a.seed, "simulator": sim, "score": total,
                                                        "max": maximum, "parts": report}, indent=2))
    sys.exit(0 if total == maximum else 1)


if __name__ == "__main__":
    main()
