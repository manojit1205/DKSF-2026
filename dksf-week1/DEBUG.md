# Debug log - Week 1

## Bug 1: Decoder holds old output when disabled (inferred latch)
Date: 20-12-2026    Block: decoder    Found by: checker
Symptom: FAIL en=0 (after a=3): got y=00001000, expected 00000000
Hypothesis: The enable condition was wrong, or y was not being cleared.
Root cause: y was only assigned inside if (en) in always_comb, with no else. When en=0 nothing drove y, so the hardware kept its previous value (a latch).
Fix: Assigned y = 8'b0 at the top of always_comb, then set y[a] = 1 inside if (en).
Proof: python dksf_check.py --only decoder passes; the en=0 (after a=N) cases would catch the latch again.
Lesson: Give every output a default at the top of always_comb so every path assigns it.

## Bug 2: mux4 output stuck at zero
Date: 20-12-2026    Block: mux4    Found by: checker
Symptom: FAIL sel=2 d0=25 d1=74 d2=cb d3=37: got y=00, expected cb
Hypothesis: The select decoding was wrong, or inputs were swapped.
Root cause: The body was still the placeholder assign y = '0, so y never followed any input.
Fix: Replaced it with always_comb and a case (sel) that picks d0, d1, d2 or d3.
Proof: python dksf_check.py --only mux4 passes; every sel value is checked against its matching input.
Lesson: A passing count like 7/1000 can just mean the cases that expect 0; read the first FAIL line.

## Bug 3: tank_level edit never reached the file
Date: 20-12-2026    Block: tank_level    Found by: checker, then cat
Symptom: FAIL sensor_ok=0 level=0: led=0000, expected 1010
Hypothesis: The fault branch in my logic was wrong.
Root cause: The new code was never saved into rtl/tank_level.sv. cat showed the original placeholder assign lines, so the checker was testing the old file.
Fix: Overwrote the file with the always_comb version and confirmed with cat and grep -c assign (0).
Proof: python dksf_check.py --only tank_level passes; the sensor_ok=0 cases check led=1010 and fault=1.
Lesson: After every edit, cat the file before blaming the logic.
