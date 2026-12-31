/-
Proof: the laws about one call.

`Proof.tla` checks the laws over every order of steps, for four kinds of proof. This file proves the laws
about one call of the verifier, and one decision of the reviewer, for every statement, every delivery and
every proof. Core Lean only: it imports nothing.
-/

namespace Proof

/-- What a verifier finds. -/
inductive Result where
  | valid
  | invalid
  | notChecked
  deriving DecidableEq, Repr

/-- Everything a verifier works from. The work and its key are not in it: that is law 2a. -/
structure Input (Statement Delivery : Type) where
  /-- the statement the signed terms name -/
  named : Statement
  /-- the signed delivery: the terms, the encrypted work and the work hash -/
  delivery : Delivery
  /-- the statement the proof was made for -/
  proofStatement : Statement
  /-- the delivery the proof was made for -/
  proofDelivery : Delivery
  /-- the proof system's own check of the proof passes -/
  checkPasses : Bool
  /-- the verifier could run the check -/
  canRun : Bool

section Verifier

variable {Statement Delivery : Type} [DecidableEq Statement] [DecidableEq Delivery]

/-- The verifier's checks, in order. -/
def verify (i : Input Statement Delivery) : Result :=
  if i.canRun = false then .notChecked
  else if i.proofStatement ≠ i.named then .invalid
  else if i.proofDelivery ≠ i.delivery then .invalid
  else if i.checkPasses = true then .valid
  else .invalid

/-- When exactly a verifier calls a proof valid. The laws below read off this. -/
theorem valid_iff (i : Input Statement Delivery) :
    verify i = .valid ↔
      i.canRun = true ∧ i.proofStatement = i.named ∧ i.proofDelivery = i.delivery ∧ i.checkPasses = true := by
  unfold verify
  by_cases h1 : i.canRun = false <;> by_cases h2 : i.proofStatement = i.named <;>
    by_cases h3 : i.proofDelivery = i.delivery <;> by_cases h4 : i.checkPasses = true <;> simp_all

/-- 1a. A verifier cannot call a proof valid for a statement that the signed terms do not name. -/
theorem law_1a (i : Input Statement Delivery) (h : verify i = .valid) : i.proofStatement = i.named :=
  ((valid_iff i).mp h).2.1

/-- 1b. A verifier cannot call a proof valid for other terms, other encrypted work or another work hash
than it was made for. -/
theorem law_1b (i : Input Statement Delivery) (h : verify i = .valid) : i.proofDelivery = i.delivery :=
  ((valid_iff i).mp h).2.2.1

/-- 2a. A verifier cannot need the work, or its key, to reach a result. From what `Input` holds, a verifier
that can run the check always says valid or invalid. -/
theorem law_2a (i : Input Statement Delivery) (h : i.canRun = true) :
    verify i = .valid ∨ verify i = .invalid := by
  unfold verify
  by_cases h2 : i.proofStatement = i.named <;> by_cases h3 : i.proofDelivery = i.delivery <;>
    by_cases h4 : i.checkPasses = true <;> simp_all

/-- 2b. A verifier cannot call a proof invalid when every check of it passes. -/
theorem law_2b (i : Input Statement Delivery) (h : i.canRun = true)
    (hs : i.proofStatement = i.named) (hd : i.proofDelivery = i.delivery) (hp : i.checkPasses = true) :
    verify i = .valid :=
  (valid_iff i).mpr ⟨h, hs, hd, hp⟩

/-- 2c. A verifier cannot call a proof valid or invalid when it could not check it. -/
theorem law_2c (i : Input Statement Delivery) (h : i.canRun = false) : verify i = .notChecked := by
  simp [verify, h]

/-- 3a. Nobody can make a proof that verifies as valid when its fact is false. This rests on the proof
system: its check passes only for a true fact. Given that, a valid proof shows the fact the terms name,
about the delivery that was signed. -/
theorem law_3a (fact : Statement → Delivery → Prop) (i : Input Statement Delivery)
    (sound : i.checkPasses = true → fact i.proofStatement i.proofDelivery)
    (h : verify i = .valid) : fact i.named i.delivery := by
  obtain ⟨_, hs, hd, hp⟩ := (valid_iff i).mp h
  rw [← hs, ← hd]
  exact sound hp

/-- Two verifiers find the same. Both are given the same proof, statement and delivery; either may have
failed to run the check. One cannot say valid while the other says invalid. -/
theorem verifiers_agree (i j : Input Statement Delivery)
    (h1 : i.named = j.named) (h2 : i.delivery = j.delivery) (h3 : i.proofStatement = j.proofStatement)
    (h4 : i.proofDelivery = j.proofDelivery) (h5 : i.checkPasses = j.checkPasses) :
    ¬ (verify i = .valid ∧ verify j = .invalid) := by
  intro ⟨hv, hi⟩
  obtain ⟨_, hs, hd, hp⟩ := (valid_iff i).mp hv
  by_cases hc : j.canRun = true
  · have hj : verify j = .valid :=
      (valid_iff j).mpr ⟨hc, by rw [← h3, ← h1]; exact hs, by rw [← h4, ← h2]; exact hd, by rw [← h5]; exact hp⟩
    rw [hj] at hi
    cases hi
  · have hc' : j.canRun = false := by simpa using hc
    rw [law_2c j hc'] at hi
    cases hi

end Verifier

/-- What a reviewer has in front of it for one fact. -/
structure Seen where
  /-- the terms require the proof -/
  required : Bool
  /-- what a verifier found for the proof; `none` when no proof came with the delivery -/
  found : Option Result
  /-- the reviewer has the work key -/
  canOpen : Bool
  /-- what the opened work shows about the fact; `none` when the reviewer has not opened it -/
  opened : Option Bool

/-- The reviewer takes the fact as shown. -/
def takesAsShown (s : Seen) : Bool :=
  decide (s.found = some .valid) || decide (s.opened = some true)

/-- The reviewer counts the proof as a defect of the delivery. -/
def countsDefect (s : Seen) : Bool :=
  s.required && (decide (s.found = some .invalid) || decide (s.found = none))
    && (!s.canOpen || decide (s.opened = some false))

/-- The reviewer relies on a second proof, one about the work itself. `first` is what a verifier found for
the proof that the recipient's key opens the work. -/
def reliesOnSecond (canOpen : Bool) (first second : Option Result) : Bool :=
  decide (second = some .valid) && (canOpen || decide (first = some .valid))

theorem countsDefect_iff (s : Seen) :
    countsDefect s = true ↔
      s.required = true ∧ (s.found = some .invalid ∨ s.found = none) ∧
        (s.canOpen = false ∨ s.opened = some false) := by
  simp [countsDefect, and_assoc]

/-- 3c. A reviewer cannot take a fact as shown unless a proof of it verified as valid, or the opened work
shows it. -/
theorem law_3c (s : Seen) (h : takesAsShown s = true) : s.found = some .valid ∨ s.opened = some true := by
  simpa [takesAsShown] using h

/-- 3d. A reviewer that has no work key cannot rely on a proof about the work without a valid proof that
the recipient's key opens that work. -/
theorem law_3d (first second : Option Result) (h : reliesOnSecond false first second = true) :
    first = some .valid := by
  simp [reliesOnSecond] at h
  exact h.2

/-- 4a. A reviewer cannot count a proof as a defect unless the terms require it and a verifier found it
invalid or missing. -/
theorem law_4a (s : Seen) (h : countsDefect s = true) :
    s.required = true ∧ (s.found = some .invalid ∨ s.found = none) := by
  obtain ⟨a, b, _⟩ := (countsDefect_iff s).mp h
  exact ⟨a, b⟩

/-- 4b. A reviewer that can open the work cannot count a bad or missing proof as a defect unless the
opened work shows the fact false. -/
theorem law_4b (s : Seen) (h : countsDefect s = true) (hopen : s.canOpen = true) : s.opened = some false := by
  obtain ⟨_, _, c⟩ := (countsDefect_iff s).mp h
  cases c with
  | inl hc => rw [hopen] at hc; cases hc
  | inr ho => exact ho

/-- A proof that could not be checked is never a defect. -/
theorem unchecked_is_no_defect (s : Seen) (h : s.found = some .notChecked) : countsDefect s = false := by
  simp [countsDefect, h]

/-! The laws are about things that happen. One example of each result, and of a defect. -/

example : verify (Statement := Nat) (Delivery := Nat) ⟨1, 7, 1, 7, true, true⟩ = .valid := by decide
example : verify (Statement := Nat) (Delivery := Nat) ⟨1, 7, 2, 7, true, true⟩ = .invalid := by decide
example : verify (Statement := Nat) (Delivery := Nat) ⟨1, 7, 1, 8, true, true⟩ = .invalid := by decide
example : verify (Statement := Nat) (Delivery := Nat) ⟨1, 7, 1, 7, true, false⟩ = .notChecked := by decide
example : takesAsShown ⟨true, some .valid, false, none⟩ = true := by decide
example : countsDefect ⟨true, some .invalid, true, some false⟩ = true := by decide
example : countsDefect ⟨true, none, false, none⟩ = true := by decide
example : reliesOnSecond false (some .valid) (some .valid) = true := by decide

end Proof
