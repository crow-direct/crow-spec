/-
Verdict: the laws about one decision.

`Verdict.tla` checks the laws over every order of steps, for one delivery and a small clock. This file proves
the laws about one decision for every outcome of the checks, every count of the votes under every voting
rule two parties can sign, and every moment. Core Lean only: it imports nothing.
-/

namespace Verdict

/-- What the checks and the votes can give. -/
inductive Outcome where
  | accept
  | reject
  deriving DecidableEq, Repr

/-- What an adjudicator can sign. -/
inductive Decision where
  | accept
  | reject
  | escalate
  | revision
  deriving DecidableEq, Repr

/-- What an adjudicator has in front of it for one delivery. -/
structure Facts where
  /-- it ran its checks on the delivery -/
  checked : Bool
  /-- it could not check: the store does not respond, or it lost the secret of its receiving key -/
  cannotCheck : Bool
  /-- the work key opens the encrypted work, the work is the committed work, the recipient's key is the committed one -/
  keyCheckPasses : Bool
  /-- every required check passes -/
  requiredChecksPass : Bool
  /-- the criteria score nothing, so the checks alone decide -/
  scoresNothing : Bool
  /-- the drawn panel was called -/
  panelCalled : Bool
  /-- what the judges' votes give, counted by the voting rule both signed; `none` when they give no verdict -/
  votesGive : Option Outcome
  /-- the terms still let the sender correct the delivery: before the deadline, under the cap on revisions -/
  mayCorrect : Bool

/-- A defect: a fault of the delivery itself, found by a check that ran. -/
def defect (f : Facts) : Bool :=
  f.checked && !f.cannotCheck && (!f.keyCheckPasses || !f.requiredChecksPass)

/-- What the checks and the votes give. -/
def ground (f : Facts) : Option Outcome :=
  if !f.checked || f.cannotCheck then none
  else if defect f then some .reject
  else if f.scoresNothing then some .accept
  else if f.panelCalled then f.votesGive
  else none

/-- The verdict. A defect the sender may still correct gives no verdict yet. -/
def verdict (f : Facts) : Option Outcome :=
  if defect f && f.mayCorrect then none else ground f

/-- What the laws let an adjudicator sign. -/
def maySign (f : Facts) : Decision → Bool
  | .accept => f.checked && f.keyCheckPasses && decide (ground f = some .accept)
  | .reject => !f.cannotCheck && decide (ground f = some .reject) && !(defect f && f.mayCorrect)
  | .escalate => f.checked && f.keyCheckPasses && decide (verdict f = none)
  | .revision => f.mayCorrect && decide (verdict f = none)

/-! ## Law 1. An adjudicator decides by the rules both signed, and by nothing else -/

/-- 1c. An adjudicator cannot sign an accept that the checks and the judges' votes do not give. -/
theorem law_1c_accept (f : Facts) (h : maySign f .accept = true) : ground f = some .accept := by
  simp [maySign] at h
  exact h.2

/-- 1c. An adjudicator cannot sign a reject that the checks and the judges' votes do not give. -/
theorem law_1c_reject (f : Facts) (h : maySign f .reject = true) : ground f = some .reject := by
  simp [maySign] at h
  exact h.1.2

/-- 1d. An adjudicator cannot accept or escalate a delivery before its key check has passed. -/
theorem law_1d (f : Facts) (d : Decision) (hd : d = .accept ∨ d = .escalate) (h : maySign f d = true) :
    f.checked = true ∧ f.keyCheckPasses = true := by
  cases hd with
  | inl ha => subst ha; simp [maySign] at h; exact h.1
  | inr he => subst he; simp [maySign] at h; exact h.1

/-! ## Law 3. One delivery gets one verdict, and it stands -/

/-- An accept that the laws let an adjudicator sign is the verdict. -/
theorem accept_is_the_verdict (f : Facts) (h : maySign f .accept = true) : verdict f = some .accept := by
  obtain ⟨checked, cannotCheck, keyOk, checksOk, scoresNothing, panelCalled, votesGive, mayCorrect⟩ := f
  cases checked <;> cases cannotCheck <;> cases keyOk <;> cases checksOk <;> cases scoresNothing <;>
    cases panelCalled <;> cases mayCorrect <;> simp_all [maySign, verdict, ground, defect]

/-- A reject that the laws let an adjudicator sign is the verdict. -/
theorem reject_is_the_verdict (f : Facts) (h : maySign f .reject = true) : verdict f = some .reject := by
  obtain ⟨checked, cannotCheck, keyOk, checksOk, scoresNothing, panelCalled, votesGive, mayCorrect⟩ := f
  cases checked <;> cases cannotCheck <;> cases keyOk <;> cases checksOk <;> cases scoresNothing <;>
    cases panelCalled <;> cases mayCorrect <;> simp_all [maySign, verdict, ground, defect]

/-- 3a. One delivery cannot get both an accept and a reject: the laws never allow both on the same facts. -/
theorem law_3a (f : Facts) : ¬ (maySign f .accept = true ∧ maySign f .reject = true) := by
  intro ⟨ha, hr⟩
  have h1 := law_1c_accept f ha
  have h2 := law_1c_reject f hr
  rw [h1] at h2
  cases h2

/-- 3b. An adjudicator that has reached a verdict cannot escalate or ask for a revision. -/
theorem law_3b (f : Facts) (v : Outcome) (hv : verdict f = some v) :
    maySign f .escalate = false ∧ maySign f .revision = false := by
  simp [maySign, hv]

/-- The laws never stop an adjudicator from signing the verdict it reached: an accept, -/
theorem can_sign_accept (f : Facts) (hv : verdict f = some .accept) : maySign f .accept = true := by
  obtain ⟨checked, cannotCheck, keyOk, checksOk, scoresNothing, panelCalled, votesGive, mayCorrect⟩ := f
  cases checked <;> cases cannotCheck <;> cases keyOk <;> cases checksOk <;> cases scoresNothing <;>
    cases panelCalled <;> cases mayCorrect <;> simp_all [maySign, verdict, ground, defect]

/-- or a reject. -/
theorem can_sign_reject (f : Facts) (hv : verdict f = some .reject) : maySign f .reject = true := by
  obtain ⟨checked, cannotCheck, keyOk, checksOk, scoresNothing, panelCalled, votesGive, mayCorrect⟩ := f
  cases checked <;> cases cannotCheck <;> cases keyOk <;> cases checksOk <;> cases scoresNothing <;>
    cases panelCalled <;> cases mayCorrect <;> simp_all [maySign, verdict, ground, defect]

/-! ## Law 4. An adjudicator sends a mistake back. It does not reject it -/

/-- 4a. An adjudicator cannot reject a delivery for a failure that may not be the sender's. -/
theorem law_4a (f : Facts) (h : f.cannotCheck = true) : maySign f .reject = false := by
  simp [maySign, h]

/-- 4b. The primary cannot reject a delivery for a defect while the terms still let the sender correct it. -/
theorem law_4b (f : Facts) (hd : defect f = true) (hc : f.mayCorrect = true) : maySign f .reject = false := by
  simp [maySign, hd, hc]

/-- A defect the sender may still correct can be sent back: the laws allow a revision. -/
theorem can_send_back (f : Facts) (hd : defect f = true) (hc : f.mayCorrect = true) :
    maySign f .revision = true := by
  simp [maySign, verdict, hd, hc]

/-! ## Law 5. An adjudicator's only power is its decision, on its turn -/

/-- The roles an adjudicator can have. -/
inductive Role where
  | primary
  | backup
  | escalation
  deriving DecidableEq, Repr

/-- The decisions the terms give an adjudicator in its role. -/
def gives (role : Role) (escalationNamed mayCorrect : Bool) : Decision → Bool
  | .accept => true
  | .reject => true
  | .escalate => decide (role ≠ .escalation) && escalationNamed
  | .revision => decide (role = .primary) && mayCorrect

/-- The setting applies a decision. `signedByNamed`: the adjudicator the terms name for this turn signed it. -/
def settingApplies (signedByNamed : Bool) (now turnEnd : Nat) (role : Role) (escalationNamed mayCorrect : Bool)
    (d : Decision) : Bool :=
  signedByNamed && decide (now < turnEnd) && gives role escalationNamed mayCorrect d

/-- 5a. The setting cannot apply a decision without the signature of the adjudicator the terms name for it. -/
theorem law_5a (s : Bool) (now turnEnd : Nat) (role : Role) (e c : Bool) (d : Decision)
    (h : settingApplies s now turnEnd role e c d = true) : s = true := by
  simp [settingApplies] at h
  exact h.1.1

/-- 5b. The setting cannot apply a decision outside its adjudicator's turn, or one the terms do not give
that adjudicator. -/
theorem law_5b (s : Bool) (now turnEnd : Nat) (role : Role) (e c : Bool) (d : Decision)
    (h : settingApplies s now turnEnd role e c d = true) : now < turnEnd ∧ gives role e c d = true := by
  simp [settingApplies] at h
  exact ⟨h.1.2, h.2⟩

/-- 5c. The setting cannot refuse a decision that an adjudicator signed in its turn. -/
theorem law_5c (now turnEnd : Nat) (role : Role) (e c : Bool) (d : Decision)
    (hin : now < turnEnd) (hg : gives role e c d = true) : settingApplies true now turnEnd role e c d = true := by
  simp [settingApplies, hin, hg]

/-- Once a turn is over, the setting lets the sender or the recipient move the terms on. -/
def moveOnApplies (now turnEnd : Nat) : Bool := decide (turnEnd ≤ now)

/-- Every turn can end. At every moment, either the adjudicator's turn is still running, or the setting
cannot refuse the sender or the recipient who moves the terms on. -/
theorem every_turn_can_end (now turnEnd : Nat) : now < turnEnd ∨ moveOnApplies now turnEnd = true := by
  by_cases h : turnEnd ≤ now
  · exact Or.inr (by simp [moveOnApplies, h])
  · exact Or.inl (Nat.lt_of_not_le h)

/-- An escalation adjudicator cannot escalate, and only the primary can ask for a revision. -/
theorem escalation_ends_it (e c : Bool) : gives .escalation e c .escalate = false ∧
    gives .backup e c .revision = false ∧ gives .escalation e c .revision = false := by
  simp [gives]

/-! The laws are about things that happen. One example of each decision. -/

def clean : Facts := ⟨true, false, true, true, false, true, some .accept, true⟩
def split_ : Facts := ⟨true, false, true, true, false, true, none, false⟩
def badKey : Facts := ⟨true, false, false, true, false, false, none, true⟩
def badKeyLate : Facts := ⟨true, false, false, true, false, false, none, false⟩
def silentStore : Facts := ⟨true, true, false, false, false, false, none, true⟩

example : maySign clean .accept = true := by decide
example : maySign clean .reject = false := by decide
example : maySign split_ .escalate = true := by decide
example : maySign badKey .revision = true := by decide
example : maySign badKey .reject = false := by decide
example : maySign badKeyLate .reject = true := by decide
example : maySign silentStore .reject = false := by decide
example : maySign silentStore .revision = true := by decide
example : settingApplies true 2 5 .primary true true .accept = true := by decide
example : settingApplies true 5 5 .primary true true .accept = false := by decide
example : moveOnApplies 5 5 = true := by decide

end Verdict
