/-
Hold: the laws about one step.

`Hold.tla` checks the laws over every order of steps, for one deal and a small clock. This file proves the
laws about one step for every price, every split, every set of dates the buyer and the seller can sign,
and every moment. Core Lean only: it imports nothing.
-/

namespace Hold

/-- The dates and choices the buyer and the seller signed. -/
structure Terms where
  /-- the seller delivers before this time -/
  deliverBy : Nat
  /-- the delivery is accepted or decided before this time -/
  decideBy : Nat
  /-- after a reject, the buyer may still accept for this long -/
  grace : Nat
  /-- once the seller's key is due, it is handed in within this long -/
  keyWindow : Nat
  /-- the terms name someone who may end the deal alone before a delivery -/
  mayCancel : Bool

/-- Where one deal stands. -/
structure State where
  /-- the seller delivered the locked work -/
  delivered : Bool
  /-- when a reject was applied, if one was -/
  rejectedAt : Option Nat
  /-- when the seller's key became due, if it did: an accept by the buyer or by the adjudicator -/
  keyDueAt : Option Nat
  /-- the deal has ended: the payment went out -/
  ended : Bool

/-- The steps a program can take. -/
inductive Step where
  | deliver
  | cancel
  | accept
  | applyDecision
  | applyKey
  | endIt
  deriving DecidableEq, Repr

/-- The date the terms give the step that is due. From then on the buyer or the seller may end the deal. -/
def date (t : Terms) (s : State) : Nat :=
  match s.keyDueAt with
  | some k => k + t.keyWindow
  | none =>
    match s.rejectedAt with
    | some r => r + t.grace
    | none => if s.delivered then t.decideBy else t.deliverBy

/-- The program takes a step at the moment `now`.
`signed`: the one the terms name for the step signed it (for `endIt`: the buyer or the seller).
`keyHandedIn`: the seller's key was handed in. -/
def takes (t : Terms) (s : State) (now : Nat) (signed keyHandedIn : Bool) : Step → Bool
  | .deliver => signed && !s.ended && !s.delivered && decide (now < t.deliverBy)
  | .cancel => signed && t.mayCancel && !s.ended && !s.delivered && decide (now < t.deliverBy)
  | .accept =>
    signed && !s.ended && s.delivered && s.keyDueAt.isNone &&
      (match s.rejectedAt with
       | some r => decide (now < r + t.grace)
       | none => decide (now < t.decideBy))
  | .applyDecision =>
    signed && !s.ended && s.delivered && s.keyDueAt.isNone && s.rejectedAt.isNone && decide (now < t.decideBy)
  | .applyKey =>
    keyHandedIn && !s.ended &&
      (match s.keyDueAt with
       | some k => decide (now < k + t.keyWindow)
       | none => false)
  | .endIt => signed && !s.ended && decide (date t s ≤ now)

/-! ## Law 1. Only the buyer and the seller set the deal -/

/-- 1a. The program cannot take a step without the signature of the one the terms name for it. -/
theorem law_1a (t : Terms) (s : State) (now : Nat) (signed keyHandedIn : Bool) (step : Step)
    (hstep : step ≠ .applyKey) (h : takes t s now signed keyHandedIn step = true) : signed = true := by
  cases step <;> simp_all [takes]

/-- 1b. The program cannot take anyone's step after the date the two signed for it: a delivery, -/
theorem law_1b_deliver (t : Terms) (s : State) (now : Nat) (signed keyHandedIn : Bool)
    (h : takes t s now signed keyHandedIn .deliver = true) : now < t.deliverBy := by
  simp_all [takes]

/-- a cancel, -/
theorem law_1b_cancel (t : Terms) (s : State) (now : Nat) (signed keyHandedIn : Bool)
    (h : takes t s now signed keyHandedIn .cancel = true) : now < t.deliverBy := by
  simp_all [takes]

/-- a decision, -/
theorem law_1b_applyDecision (t : Terms) (s : State) (now : Nat) (signed keyHandedIn : Bool)
    (h : takes t s now signed keyHandedIn .applyDecision = true) : now < t.decideBy := by
  simp_all [takes]

/-- or the key. -/
theorem law_1b_applyKey (t : Terms) (s : State) (now : Nat) (signed keyHandedIn : Bool)
    (h : takes t s now signed keyHandedIn .applyKey = true) :
    ∃ k, s.keyDueAt = some k ∧ now < k + t.keyWindow := by
  cases hk : s.keyDueAt with
  | none => simp_all [takes]
  | some k => exact ⟨k, rfl, by simp_all [takes]⟩

/-! ## Law 2. Nobody can stall the deal -/

/-- 2a. The program cannot keep a deal open once its date has passed: it cannot refuse the buyer or the
seller who ends it. -/
theorem law_2a (t : Terms) (s : State) (now : Nat) (keyHandedIn : Bool)
    (hopen : s.ended = false) (hpast : date t s ≤ now) : takes t s now true keyHandedIn .endIt = true := by
  simp [takes, hopen, hpast]

/-- 2b. The program cannot refuse a step that the terms give someone, in its time: a delivery, -/
theorem law_2b_deliver (t : Terms) (s : State) (now : Nat) (keyHandedIn : Bool)
    (hopen : s.ended = false) (hnot : s.delivered = false) (hin : now < t.deliverBy) :
    takes t s now true keyHandedIn .deliver = true := by
  simp [takes, hopen, hnot, hin]

/-- the buyer's accept, before a decision, -/
theorem law_2b_accept (t : Terms) (s : State) (now : Nat) (keyHandedIn : Bool)
    (hopen : s.ended = false) (hd : s.delivered = true) (hk : s.keyDueAt = none) (hr : s.rejectedAt = none)
    (hin : now < t.decideBy) : takes t s now true keyHandedIn .accept = true := by
  simp [takes, hopen, hd, hk, hr, hin]

/-- the buyer's accept after a reject, in the grace period, -/
theorem law_2b_accept_after_reject (t : Terms) (s : State) (now r : Nat) (keyHandedIn : Bool)
    (hopen : s.ended = false) (hd : s.delivered = true) (hk : s.keyDueAt = none) (hr : s.rejectedAt = some r)
    (hin : now < r + t.grace) : takes t s now true keyHandedIn .accept = true := by
  simp [takes, hopen, hd, hk, hr, hin]

/-- and the seller's key, once it is due. -/
theorem law_2b_applyKey (t : Terms) (s : State) (now k : Nat) (signed : Bool)
    (hopen : s.ended = false) (hk : s.keyDueAt = some k) (hin : now < k + t.keyWindow) :
    takes t s now signed true .applyKey = true := by
  simp [takes, hopen, hk, hin]

/-- Every deal can end. Whatever was signed and whatever happened, there is a moment from which the program
cannot refuse the buyer or the seller who ends the deal. -/
theorem every_deal_can_end (t : Terms) (s : State) (keyHandedIn : Bool) (hopen : s.ended = false) :
    ∃ T, ∀ now, T ≤ now → takes t s now true keyHandedIn .endIt = true :=
  ⟨date t s, fun now h => law_2a t s now keyHandedIn hopen h⟩

/-- At every moment of an open deal, either the step that is due still has time, or the deal can be ended. -/
theorem no_stall (t : Terms) (s : State) (now : Nat) (keyHandedIn : Bool) (hopen : s.ended = false) :
    now < date t s ∨ takes t s now true keyHandedIn .endIt = true := by
  by_cases h : date t s ≤ now
  · exact Or.inr (law_2a t s now keyHandedIn hopen h)
  · exact Or.inl (Nat.lt_of_not_le h)

/-! ## Law 3. The program pays out once -/

/-- 3b. The program cannot change a deal that has ended: it takes no step at all. -/
theorem law_3b (t : Terms) (s : State) (now : Nat) (signed keyHandedIn : Bool) (step : Step)
    (hended : s.ended = true) : takes t s now signed keyHandedIn step = false := by
  cases step <;> simp [takes, hended]

/-- 3e. The program cannot refund the buyer before a date the two signed has passed, -/
theorem law_3e_endIt (t : Terms) (s : State) (now : Nat) (signed keyHandedIn : Bool)
    (h : takes t s now signed keyHandedIn .endIt = true) : date t s ≤ now := by
  simp_all [takes]

/-- unless the one the terms name ends the deal, before a delivery. -/
theorem law_3e_cancel (t : Terms) (s : State) (now : Nat) (signed keyHandedIn : Bool)
    (h : takes t s now signed keyHandedIn .cancel = true) :
    signed = true ∧ t.mayCancel = true ∧ s.delivered = false := by
  simp_all [takes]

/-- Where the payment is. -/
structure Money where
  /-- held by the program -/
  held : Nat
  /-- paid to the seller -/
  toSeller : Nat
  /-- paid back to the buyer -/
  toBuyer : Nat

/-- None of the payment was lost, kept or created. -/
def Money.whole (price : Nat) (m : Money) : Prop := m.held + m.toSeller + m.toBuyer = price

/-- The three ways the payment goes out: to the seller, back to the buyer, or to both as they signed. -/
def release (m : Money) : Money := ⟨0, m.toSeller + m.held, m.toBuyer⟩
def refund (m : Money) : Money := ⟨0, m.toSeller, m.toBuyer + m.held⟩
def split (sellerPart : Nat) (m : Money) : Money := ⟨0, m.toSeller + sellerPart, m.toBuyer + (m.held - sellerPart)⟩

/-- 3a. The program cannot lose, keep or create any of the payment: not by a release, -/
theorem release_whole (price : Nat) (m : Money) (h : m.whole price) : (release m).whole price := by
  simp only [Money.whole, release] at *
  omega

/-- not by a refund, -/
theorem refund_whole (price : Nat) (m : Money) (h : m.whole price) : (refund m).whole price := by
  simp only [Money.whole, refund] at *
  omega

/-- and not by a split, whatever part the two signed for the seller. -/
theorem split_whole (price sellerPart : Nat) (m : Money) (hp : sellerPart ≤ m.held) (h : m.whole price) :
    (split sellerPart m).whole price := by
  simp only [Money.whole, split] at *
  omega

/-- After any of the three the program holds nothing: there is no second payment to make. -/
theorem nothing_left (sellerPart : Nat) (m : Money) :
    (release m).held = 0 ∧ (refund m).held = 0 ∧ (split sellerPart m).held = 0 := by
  simp [release, refund, split]

/-- A funded deal that ends by its date gives the buyer the whole payment back. -/
theorem refund_is_whole (price : Nat) (m : Money) (h : m.whole price)
    (hs : m.toSeller = 0) (hb : m.toBuyer = 0) : (refund m).toBuyer = price := by
  simp only [Money.whole, refund] at *
  omega

/-- A release gives the seller the whole payment, and the buyer none of it. -/
theorem release_is_whole (price : Nat) (m : Money) (h : m.whole price)
    (hs : m.toSeller = 0) (hb : m.toBuyer = 0) : (release m).toSeller = price ∧ (release m).toBuyer = 0 := by
  simp only [Money.whole, release] at *
  omega

/-! The laws are about things that happen. One example of each step, in its time and out of it. -/

def terms1 : Terms := ⟨3, 6, 2, 2, true⟩
def funded : State := ⟨false, none, none, false⟩
def delivered1 : State := ⟨true, none, none, false⟩
def rejected1 : State := ⟨true, some 5, none, false⟩
def keyDue1 : State := ⟨true, none, some 4, false⟩
def ended1 : State := ⟨true, none, some 4, true⟩

example : takes terms1 funded 2 true false .deliver = true := by decide
example : takes terms1 funded 3 true false .deliver = false := by decide
example : takes terms1 funded 2 true false .cancel = true := by decide
example : takes terms1 funded 3 true false .endIt = true := by decide
example : takes terms1 delivered1 5 true false .accept = true := by decide
example : takes terms1 delivered1 5 true false .applyDecision = true := by decide
example : takes terms1 rejected1 6 true false .accept = true := by decide
example : takes terms1 rejected1 7 true false .accept = false := by decide
example : takes terms1 rejected1 7 true false .endIt = true := by decide
example : takes terms1 keyDue1 5 false true .applyKey = true := by decide
example : takes terms1 keyDue1 6 true false .endIt = true := by decide
example : takes terms1 ended1 9 true true .endIt = false := by decide
example : (split 3 ⟨10, 0, 0⟩).toSeller = 3 ∧ (split 3 ⟨10, 0, 0⟩).toBuyer = 7 := by decide

end Hold
