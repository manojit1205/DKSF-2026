#!/usr/bin/env python3
"""Run the DKSF Week 3 SystemVerilog examples (clocked logic, FSMs, assertions).

    python examples/run_examples.py              every example: lint it, then simulate its testbench
    python examples/run_examples.py ex04         one example
    python examples/run_examples.py --lint-bad   lint the broken files in examples/lint_bad/ and show
                                                 the warning each one gets
    python examples/run_examples.py --sim iverilog   use Icarus Verilog instead of Verilator
    python examples/run_examples.py ex10 --wave      also write .dksf_build/examples/ex10_fsm/waves.vcd
    python examples/run_examples.py ex14 --mutant 2  run an assertion example on a design with a
                                                     planted bug (mutant): an assertion should fire

Run it from the dksf-week3 folder (or anywhere: paths are found from this file).
"""
import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
BUILD = HERE.parent / ".dksf_build" / "examples"     # next to the self-check's own build files
EXAMPLES = ["ex07_flop_reset", "ex08_nonblocking", "ex09_memory", "ex10_fsm", "ex11_lift_props",
            "ex12_bell", "ex13_seq_detect", "ex14_bell_props", "ex15_handshake_props"]
EXTRA = {"ex11_lift_props": ["ex11_lift_door"],        # other files an example needs
         "ex14_bell_props": ["ex12_bell"],
         "ex15_handshake_props": ["ex15_sender"]}
LINT_TOP = {"ex11_lift_props": "ex11_lift_door",       # lint the block, not the property module
            "ex14_bell_props": "ex12_bell",
            "ex15_handshake_props": "ex15_sender"}
NEEDS_VERILATOR = {"ex11_lift_props", "ex14_bell_props", "ex15_handshake_props"}   # concurrent assertions
HAS_MUTANTS = {"ex14_bell_props": 3, "ex15_handshake_props": 3}                   # --mutant N


def run(cmd, timeout=300, cwd=None):
    try:
        p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=timeout, cwd=cwd)
        return p.returncode, p.stdout
    except FileNotFoundError as e:
        return 127, str(e)


def pick_sim(choice):
    order = ["verilator", "iverilog"] if choice == "auto" else [choice]
    for s in order:
        if shutil.which(s) and (s != "iverilog" or shutil.which("vvp")):
            return s
    return None


def sources(name):
    return [str(HERE / f"{x}.sv") for x in EXTRA.get(name, [])] + [str(HERE / f"{name}.sv")]


def lint(name):
    """Verilator -Wall on the block alone, as the chip lints. Returns (ok, text)."""
    if not shutil.which("verilator"):
        return None, "verilator not found: lint skipped"
    top = LINT_TOP.get(name, name)
    rc, log = run(["verilator", "--lint-only", "-Wall", str(HERE / f"{top}.sv"), "--top-module", top])
    lines = [l for l in log.splitlines() if l.startswith("%")]
    return rc == 0 and not lines, "\n".join(lines)


def simulate(sim, name, wave=False, mutant=0):
    tb = HERE / "tb" / f"tb_{name[:4]}.sv"
    top = tb.stem
    out = BUILD / name
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir(parents=True, exist_ok=True)
    srcs = sources(name) + [str(tb)]
    if sim == "verilator":
        rc, log = run(["verilator", "--binary", "--timing", "--assert", "--trace", "-Wno-fatal", "-Wno-lint",
                       "-Wno-style", "-Wno-TIMESCALEMOD", f"-DMUTANT={mutant}", "--top-module", top, "--Mdir", str(out), "-o", "simv"]
                      + srcs, 600)
        exe = out / "simv"
        if rc != 0 or not exe.exists():
            return None, log
        return run([str(exe)] + (["+vcd"] if wave else []), cwd=out)[1], log
    rc, log = run(["iverilog", "-g2012", f"-DMUTANT={mutant}", "-s", top, "-o", str(out / "simv.vvp")] + srcs)
    if rc != 0:
        return None, log
    return run(["vvp", "-n", str(out / "simv.vvp")] + (["+vcd"] if wave else []), cwd=out)[1], log


def main():
    ap = argparse.ArgumentParser(description="Run the DKSF Week 3 SystemVerilog examples")
    ap.add_argument("only", nargs="*", help="examples to run, e.g. ex01 ex05 (default: all)")
    ap.add_argument("--sim", choices=["auto", "verilator", "iverilog"], default="auto")
    ap.add_argument("--lint-bad", action="store_true", help="show the warnings of examples/lint_bad/*.sv")
    ap.add_argument("--wave", action="store_true", help="also write a waveform, waves.vcd, for each example")
    ap.add_argument("--mutant", type=int, default=0, help="ex14 or ex15 only: plant mutant N (1 to 3)")
    a = ap.parse_args()

    if a.lint_bad:
        if not shutil.which("verilator"):
            sys.exit("verilator not found: install it with  igny tool install verilator")
        for f in sorted((HERE / "lint_bad").glob("*.sv")):
            rc, log = run(["verilator", "--lint-only", "-Wall", str(f), "--top-module", f.stem])
            print(f"== {f.name}  (deliberately broken; the first comment line says how to fix it)")
            for l in log.splitlines():
                if l.startswith("%Warning") or l.startswith("%Error:"):
                    print("   " + l.replace(str(HERE) + os.sep, ""))
        return

    sim = pick_sim(a.sim)
    if not sim:
        sys.exit("no simulator found: install Verilator (igny tool install verilator) or Icarus Verilog")
    names = [n for n in EXAMPLES if not a.only or any(n.startswith(o) for o in a.only)]
    if not names:
        sys.exit(f"no example matches {a.only}; choose from {', '.join(n[:4] for n in EXAMPLES)}")
    if a.mutant:
        names = [n for n in names if n in HAS_MUTANTS]
        if not names or len(names) > 1 or not 1 <= a.mutant <= HAS_MUTANTS[names[0]]:
            sys.exit("--mutant N works with one assertion example: ex14 or ex15, and N from 1 to 3")
        if sim != "verilator":
            sys.exit("--mutant needs Verilator (concurrent assertions)")
        n = names[0]
        log, build_log = simulate(sim, n, a.wave, a.mutant)
        if log is None:
            sys.exit("COMPILE ERROR\n" + "\n".join(l for l in build_log.splitlines() if "rror" in l)[:2000])
        fired = [l for l in log.splitlines() if "Assertion failed" in l]
        print(f"{n} with mutant {a.mutant}:")
        if fired:
            print("   CAUGHT. The first assertion to fire (the simulation stops there):")
            print("   " + fired[0].replace(str(HERE) + os.sep, ""))
            print("   [time] is in ns: one cycle is 10 ns. Open the waveform (--wave) at that time to see why.")
        else:
            print("   NOT caught: no assertion fired. " + "; ".join(l for l in log.splitlines() if l.startswith(("PASS", "FAIL"))))
        if a.wave:
            print(f"   waveform: {(BUILD / n / 'waves.vcd').relative_to(HERE.parent)}  (gtkwave it)")
        return
    bad = 0
    for n in names:
        ok, text = lint(n)
        lint_s = "lint clean" if ok else ("lint skipped" if ok is None else "LINT WARNINGS")
        if n in NEEDS_VERILATOR and sim != "verilator":
            print(f"{n:20s} {lint_s:14s} skipped: needs Verilator (run without --sim iverilog)")
            continue
        log, build_log = simulate(sim, n, a.wave)
        if log is None:
            print(f"{n:20s} {lint_s:14s} COMPILE ERROR")
            print("\n".join(l for l in build_log.splitlines() if "rror" in l)[:2000])
            bad += 1
            continue
        result = [l for l in log.splitlines() if l.startswith(("PASS", "FAIL"))]
        print(f"{n:20s} {lint_s:14s} " + ("; ".join(result) if result else "no PASS/FAIL line"))
        if not ok and ok is not None:
            print("   " + text.replace("\n", "\n   "))
        if not result:
            print("   " + "\n   ".join(l for l in log.splitlines() if "%Error" in l or "Assertion" in l)[:1500])
        if a.wave:
            print(f"   waveform: {(BUILD / n / 'waves.vcd').relative_to(HERE.parent)}  (gtkwave it)")
        bad += 0 if (result and result[-1].startswith("PASS") and ok is not False) else 1
    print(f"\n{len(names) - bad} of {len(names)} examples clean and passing ({sim})")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
