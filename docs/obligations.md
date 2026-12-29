# Memory proof scope

Run `z3 smt/access.smt2`. Only an unsat result discharges the obligation. The model checks all i32 addresses against a widened end-exclusive calculation. It covers the 4-byte unsigned-offset predicate for the 256-byte v3 region, including wraparound.

Assumptions include a valid private allocation, correct stack layout, a separate writable aligned output, unsigned comparison and control dependence of every access on the guard. Compiler preservation, machine-level isolation, speculation, ownership and general validation soundness remain open. The preliminary Lean model concerns v0 stack depth only.
