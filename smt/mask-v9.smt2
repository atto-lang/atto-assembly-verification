; Speculative confinement of the memory of v7 and v9. Every query has two answers. The first must be sat: what the query assumes
; can happen at all. The second must be unsat: nothing breaks the claim.
; No bounds branch is assumed unless a query says so: a mispredicted branch executes the access anyway.
; The models follow `address`, `Range`, `TurnMemory` and `tail_room` in both backends. They are not derived from the code.
(set-logic QF_BV)

; 1. v7: offset & (size-1), eight-byte access, sizes 2^8 to 2^20, followed by 16 padding bytes.
(push 1)
(declare-const o (_ BitVec 32))
(declare-const size (_ BitVec 32))
(define-fun masked () (_ BitVec 32) (bvand o (bvsub size (_ bv1 32))))
(assert (and (bvuge size (_ bv256 32)) (bvule size (_ bv1048576 32))))
(assert (= (bvand size (bvsub size (_ bv1 32))) (_ bv0 32)))
(check-sat)
(assert (or
  (bvugt (bvadd masked (_ bv8 32)) (bvadd size (_ bv16 32)))
  (and (bvule o (bvsub size (_ bv8 32))) (distinct masked o))))
(check-sat)
(pop 1)

; 2. v9: a 64-bit offset, an access of 1, 4 or 8 bytes, and a turn that has `used` bytes of its memory in use.
(push 1)
(declare-const o (_ BitVec 64))
(declare-const w (_ BitVec 64))
(declare-const size (_ BitVec 64))
(declare-const used (_ BitVec 64))
(define-fun masked () (_ BitVec 64) (bvand o (bvsub size (_ bv1 64))))
; The check of `inside` and `outside`, for the range of w bytes at o.
(define-fun passes () Bool (and (bvule o used) (bvule w used) (bvule (bvadd o w) used)))
(assert (and (bvuge size (_ bv4096 64)) (bvule size (_ bv1048576 64))))
(assert (= (bvand size (bvsub size (_ bv1 64))) (_ bv0 64)))
(assert (bvule used size))
(assert (or (= w (_ bv1 64)) (= w (_ bv4 64)) (= w (_ bv8 64))))
(push 1)
(assert passes)
(check-sat)
(pop 1)
(assert (or
  ; the access leaves the memory and its padding
  (bvugt (bvadd masked w) (bvadd size (_ bv16 64)))
  ; or the mask changes an offset that passes the check, or a sum wrapped and passed it
  (and passes (or (distinct masked o) (bvugt (bvadd masked w) used)))))
(check-sat)
(pop 1)

; 3. v9, one round of a copy, comparison or clearing loop: (at + n) & (size-1), 1 or 8 bytes. The range has eight bytes more than
; its size, a power of two from 2^6 to 2^20. Nothing is assumed about at, n or the length.
(push 1)
(declare-const at (_ BitVec 64))
(declare-const n (_ BitVec 64))
(declare-const step (_ BitVec 64))
(declare-const length (_ BitVec 64))
(declare-const size (_ BitVec 64))
(define-fun masked () (_ BitVec 64) (bvand (bvadd at n) (bvsub size (_ bv1 64))))
; The range passed its check, and the loop runs this round for a reason.
(define-fun passes () Bool (and
  (bvule at size) (bvule length size) (bvule (bvadd at length) size)
  (bvule n length) (bvule (bvadd n step) length)))
(assert (and (bvuge size (_ bv64 64)) (bvule size (_ bv1048576 64))))
(assert (= (bvand size (bvsub size (_ bv1 64))) (_ bv0 64)))
(assert (or (= step (_ bv1 64)) (= step (_ bv8 64))))
(push 1)
(assert passes)
(check-sat)
(pop 1)
(assert (or
  (bvugt (bvadd masked step) (bvadd size (_ bv8 64)))
  (and passes (or (distinct masked (bvadd at n)) (bvugt (bvadd masked step) (bvadd at length))))))
(check-sat)
(pop 1)

; 4. v9, the two places of the kept tail: (which & 1) * (most + 8), then a masked access as in query 3. `which` is any number,
; because it comes from a word that also holds a length from the guest.
(push 1)
(declare-const which (_ BitVec 64))
(declare-const n (_ BitVec 64))
(declare-const most (_ BitVec 64))
(define-fun start () (_ BitVec 64) (bvmul (bvand which (_ bv1 64)) (bvadd most (_ bv8 64))))
(define-fun end () (_ BitVec 64) (bvadd start (bvand n (bvsub most (_ bv1 64))) (_ bv8 64)))
(assert (and (bvuge most (_ bv64 64)) (bvule most (_ bv65536 64))))
(assert (= (bvand most (bvsub most (_ bv1 64))) (_ bv0 64)))
(check-sat)
(assert (or
  (bvugt end (bvmul (_ bv2 64) (bvadd most (_ bv8 64))))
  ; place 0 never reaches place 1, and a place that exists is not changed
  (and (= (bvand which (_ bv1 64)) (_ bv0 64)) (bvugt end (bvadd most (_ bv8 64))))
  (and (bvule which (_ bv1 64)) (distinct start (bvmul which (bvadd most (_ bv8 64)))))))
(check-sat)
(pop 1)

; 5. v9, a tail in what a turn gets, sends or replies: after up to 136 bytes of words, in a room of 144 bytes plus the memory size.
(push 1)
(declare-const words (_ BitVec 64))
(declare-const n (_ BitVec 64))
(declare-const size (_ BitVec 64))
(assert (bvule words (_ bv136 64)))
(assert (and (bvuge size (_ bv4096 64)) (bvule size (_ bv1048576 64))))
(assert (= (bvand size (bvsub size (_ bv1 64))) (_ bv0 64)))
(check-sat)
(assert (bvugt (bvadd words (bvand n (bvsub size (_ bv1 64))) (_ bv8 64)) (bvadd (_ bv144 64) size)))
(check-sat)
(pop 1)
