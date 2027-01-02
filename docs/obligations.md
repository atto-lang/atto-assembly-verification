# Memory proof scope

Run `z3 smt/access.smt2`. Only an unsat result discharges the obligation. The model checks all i32 addresses against a widened end-exclusive calculation. It covers the 4-byte unsigned-offset predicate for the 256-byte v3 region, including wraparound.

Assumptions include a valid private allocation, correct stack layout, a separate writable aligned output, unsigned comparison and control dependence of every access on the guard. Compiler preservation, machine-level isolation, speculation, ownership and general validation soundness remain open. The preliminary Lean model concerns v0 stack depth only.

## Masked accesses

Run `z3 smt/mask.smt2`. Every result must be unsat. The model leaves out the bounds branch on purpose, because a mispredicted branch executes the access anyway. It shows that a masked v3 access stays inside its 260-byte region and that a masked access under the proposed v4 layout stays inside the region plus its guard. The last three queries cover the implemented v4 memory, the actor slots, and v5 atomics, whose access also stays aligned. It also shows that masking never changes an address that passes the check.

Assumptions: the base, size and limit are trusted and not themselves mispredicted; the mask reaches machine code; the masked offset is not spilled and reloaded before use. Branch target injection, return misprediction, shared-core channels and speculation inside the host remain open.

# Scope of the mask proofs

`smt/mask.smt2` covers v3 to v5 and `smt/mask-v9.smt2` covers v7 and v9. They show that the address of a guest access stays in its region and the padding behind it for every offset, whether or not the bounds check was predicted right, and that the mask changes no offset that passes the check. v6 and v8 have the accesses of v4, v5 and v7.

`smt/mask-v9.smt2` has five queries: accesses of eight bytes in v7, single accesses in v9, one round of a copy, comparison or clearing loop, the two places of the kept tail, and a tail behind the words of a message or reply. Each is asked twice. `sat` says that its assumptions do not contradict each other, and `unsat` proves the claim.

The models are written by hand from the two backends, and nothing ties them to the code. The tests of the backends count the masks in the machine code from Cranelift and in the optimized LLVM IR. Still open: that clang keeps them in machine code, branch targets and returns that another tenant could steer, and channels that two tenants share on one core.
