/-
Envelope: the laws about one call.

`Envelope.tla` checks the laws over every order of steps, on a small clock. This file proves the laws about
one step for every set of times the sender and the recipient can sign, and every moment. Core Lean only:
it imports nothing.
-/

namespace Envelope

/-- The times and choices the sender and the recipient signed. -/
structure Terms where
  /-- the sender delivers before this time -/
  deliverBy : Nat
  /-- the condition is met before this time -/
  conditionBy : Nat
  /-- once the condition is met, the recipient's key is released within this long -/
  keyWindow : Nat
  /-- the store keeps the encrypted work this long after the terms end -/
  retention : Nat
  /-- a reviewer may keep what opens the work this long after the terms end -/
  reviewerKeeps : Nat
  /-- the terms name someone who may end them alone before a delivery -/
  mayEndEarly : Bool

/-- Where one envelope stands. -/
structure State where
  /-- the sender delivered the encrypted work -/
  delivered : Bool
  /-- when the condition in the terms was met, if it was -/
  conditionMetAt : Option Nat
  /-- when the terms ended, if they have -/
  endedAt : Option Nat

/-- The steps a setting can apply. -/
inductive Step where
  | deliver
  | endEarly
  | meetCondition
  | release
  | endIt
  deriving DecidableEq, Repr

/-- The time the terms give the step that is due. From then on the sender or the recipient may end the terms. -/
def time (t : Terms) (s : State) : Nat :=
  match s.conditionMetAt with
  | some m => m + t.keyWindow
  | none => if s.delivered then t.conditionBy else t.deliverBy

/-- The setting applies a step at the moment `now`.
`signed`: the one the terms name for the step signed it (for `endIt`: the sender or the recipient).
`holds`: the condition in the terms holds. `keyShown`: the committed key was shown to the setting. -/
def applies (t : Terms) (s : State) (now : Nat) (signed holds keyShown : Bool) : Step → Bool
  | .deliver => signed && s.endedAt.isNone && !s.delivered && decide (now < t.deliverBy)
  | .endEarly => signed && t.mayEndEarly && s.endedAt.isNone && !s.delivered && decide (now < t.deliverBy)
  | .meetCondition =>
    signed && holds && s.endedAt.isNone && s.delivered && s.conditionMetAt.isNone && decide (now < t.conditionBy)
  | .release =>
    keyShown && s.endedAt.isNone &&
      (match s.conditionMetAt with
       | some m => decide (now < m + t.keyWindow)
       | none => false)
  | .endIt => signed && s.endedAt.isNone && decide (time t s ≤ now)

/-! ## Law 1. Only the sender and the recipient set the terms -/

/-- 1a. The setting cannot apply a step without the signature of the one the terms name for it. -/
theorem law_1a (t : Terms) (s : State) (now : Nat) (signed holds keyShown : Bool) (step : Step)
    (hstep : step ≠ .release) (h : applies t s now signed holds keyShown step = true) : signed = true := by
  cases step <;> simp_all [applies]

/-- 1b. The setting cannot apply anyone's step after the terms have ended, -/
theorem law_1b_ended (t : Terms) (s : State) (now : Nat) (signed holds keyShown : Bool) (step : Step)
    (h : applies t s now signed holds keyShown step = true) : s.endedAt = none := by
  cases step <;> simp_all [applies]

/-- or after the time the terms give for it. -/
theorem law_1b_deliver (t : Terms) (s : State) (now : Nat) (signed holds keyShown : Bool)
    (h : applies t s now signed holds keyShown .deliver = true) : now < t.deliverBy := by
  simp_all [applies]

theorem law_1b_endEarly (t : Terms) (s : State) (now : Nat) (signed holds keyShown : Bool)
    (h : applies t s now signed holds keyShown .endEarly = true) : now < t.deliverBy := by
  simp_all [applies]

theorem law_1b_meetCondition (t : Terms) (s : State) (now : Nat) (signed holds keyShown : Bool)
    (h : applies t s now signed holds keyShown .meetCondition = true) : now < t.conditionBy := by
  simp_all [applies]

theorem law_1b_release (t : Terms) (s : State) (now : Nat) (signed holds keyShown : Bool)
    (h : applies t s now signed holds keyShown .release = true) :
    ∃ m, s.conditionMetAt = some m ∧ now < m + t.keyWindow := by
  cases hm : s.conditionMetAt with
  | none => simp_all [applies]
  | some m => exact ⟨m, rfl, by simp_all [applies]⟩

/-! ## Law 2. Nobody can stall the terms, or cut them short -/

/-- 2a. The setting cannot keep terms open once their time has passed: it cannot refuse the sender or the
recipient who ends them. -/
theorem law_2a (t : Terms) (s : State) (now : Nat) (holds keyShown : Bool)
    (hopen : s.endedAt = none) (hpast : time t s ≤ now) : applies t s now true holds keyShown .endIt = true := by
  simp [applies, hopen, hpast]

/-- 2b. The setting cannot refuse a step that the terms give someone, in its time: a delivery, -/
theorem law_2b_deliver (t : Terms) (s : State) (now : Nat) (holds keyShown : Bool)
    (hopen : s.endedAt = none) (hnot : s.delivered = false) (hin : now < t.deliverBy) :
    applies t s now true holds keyShown .deliver = true := by
  simp [applies, hopen, hnot, hin]

/-- the condition, once it holds, -/
theorem law_2b_meetCondition (t : Terms) (s : State) (now : Nat) (keyShown : Bool)
    (hopen : s.endedAt = none) (hd : s.delivered = true) (hnot : s.conditionMetAt = none)
    (hin : now < t.conditionBy) : applies t s now true true keyShown .meetCondition = true := by
  simp [applies, hopen, hd, hnot, hin]

/-- and the release of the key, once it is shown. -/
theorem law_2b_release (t : Terms) (s : State) (now m : Nat) (signed holds : Bool)
    (hopen : s.endedAt = none) (hmet : s.conditionMetAt = some m) (hin : now < m + t.keyWindow) :
    applies t s now signed holds true .release = true := by
  simp [applies, hopen, hmet, hin]

/-- 2c. The setting cannot end terms without a release before their time has passed, -/
theorem law_2c_endIt (t : Terms) (s : State) (now : Nat) (signed holds keyShown : Bool)
    (h : applies t s now signed holds keyShown .endIt = true) : time t s ≤ now := by
  simp_all [applies]

/-- unless the one the terms name ends them, before a delivery. -/
theorem law_2c_endEarly (t : Terms) (s : State) (now : Nat) (signed holds keyShown : Bool)
    (h : applies t s now signed holds keyShown .endEarly = true) :
    signed = true ∧ t.mayEndEarly = true ∧ s.delivered = false := by
  simp_all [applies]

/-- Every set of terms can end. Whatever was signed and whatever happened, there is a moment from which the
setting cannot refuse the sender or the recipient who ends the terms. -/
theorem every_terms_can_end (t : Terms) (s : State) (holds keyShown : Bool) (hopen : s.endedAt = none) :
    ∃ T, ∀ now, T ≤ now → applies t s now true holds keyShown .endIt = true :=
  ⟨time t s, fun now h => law_2a t s now holds keyShown hopen h⟩

/-- At every moment before the end, either the step that is due still has time, or the terms can be ended.
Nobody can stall them. -/
theorem no_stall (t : Terms) (s : State) (now : Nat) (holds keyShown : Bool) (hopen : s.endedAt = none) :
    now < time t s ∨ applies t s now true holds keyShown .endIt = true := by
  by_cases h : time t s ≤ now
  · exact Or.inr (law_2a t s now holds keyShown hopen h)
  · exact Or.inl (Nat.lt_of_not_le h)

/-! ## Law 3. Only those the terms name open the work, each in its time -/

/-- 3c. The setting cannot release the recipient's key before the condition in the terms is met. -/
theorem law_3c (t : Terms) (s : State) (now : Nat) (signed holds keyShown : Bool)
    (h : applies t s now signed holds keyShown .release = true) : s.conditionMetAt ≠ none := by
  intro hnone
  simp_all [applies]

/-- A reviewer may keep the work, or a key that opens it. -/
def reviewerMayKeep (t : Terms) (s : State) (now : Nat) : Bool :=
  match s.endedAt with
  | none => true
  | some e => decide (now ≤ e + t.reviewerKeeps)

/-- 3d. A reviewer cannot keep the work, or a key that opens it, after the time the terms give it. -/
theorem law_3d (t : Terms) (s : State) (now e : Nat) (hended : s.endedAt = some e)
    (hlate : e + t.reviewerKeeps < now) : reviewerMayKeep t s now = false := by
  simp [reviewerMayKeep, hended]
  omega

/-! ## Law 4. Every reader opens the same work -/

/-- A reader may use the work it opened. `opened` and `committed` are the hash of the work it opened and
the hash the sender committed. -/
def mayUse {Hash : Type} [DecidableEq Hash] (opened committed : Hash) : Bool := decide (opened = committed)

/-- 4a. A reader cannot use work that does not match what the sender committed. -/
theorem law_4a {Hash : Type} [DecidableEq Hash] (opened committed : Hash)
    (h : mayUse opened committed = true) : opened = committed := by
  simpa [mayUse] using h

/-! ## Law 5. The store keeps the encrypted work for the window, and no longer -/

/-- The store must have the encrypted work, for anyone who asks. -/
def storeMustHave (s : State) (retention now : Nat) : Bool :=
  s.delivered &&
    (match s.endedAt with
     | none => true
     | some e => decide (now < e + retention))

/-- The store must have erased the encrypted work. -/
def storeMustErase (s : State) (retention now : Nat) : Bool :=
  match s.endedAt with
  | none => false
  | some e => decide (e + retention < now)

/-- 5a and 5b never pull against each other: at no moment must the store both have the work and have
erased it. -/
theorem store_rules_agree (s : State) (retention now : Nat) :
    ¬ (storeMustHave s retention now = true ∧ storeMustErase s retention now = true) := by
  cases he : s.endedAt with
  | none => simp [storeMustErase, he]
  | some e =>
    simp [storeMustHave, storeMustErase, he]
    omega

/-- 5a. Until the window ends, the store must have the work. -/
theorem law_5a (s : State) (retention now e : Nat) (hd : s.delivered = true) (hended : s.endedAt = some e)
    (hin : now < e + retention) : storeMustHave s retention now = true := by
  simp [storeMustHave, hd, hended, hin]

/-- 5b. After the window ends, it must be gone. A longer window that both signed moves that moment later,
never earlier. -/
theorem law_5b (s : State) (retention now e : Nat) (hended : s.endedAt = some e)
    (hlate : e + retention < now) : storeMustErase s retention now = true := by
  simp [storeMustErase, hended, hlate]

theorem longer_window_keeps_longer (s : State) (retention longer now : Nat) (hl : retention ≤ longer)
    (h : storeMustHave s retention now = true) : storeMustHave s longer now = true := by
  cases he : s.endedAt with
  | none => simp_all [storeMustHave]
  | some e =>
    simp [storeMustHave, he] at h ⊢
    exact ⟨h.1, by omega⟩

/-! The laws are about things that happen. One example of each step, in its time and out of it. -/

def terms1 : Terms := ⟨3, 6, 2, 4, 1, true⟩
def fresh : State := ⟨false, none, none⟩
def delivered1 : State := ⟨true, none, none⟩
def met1 : State := ⟨true, some 4, none⟩
def ended1 : State := ⟨true, none, some 6⟩

example : applies terms1 fresh 2 true false false .deliver = true := by decide
example : applies terms1 fresh 3 true false false .deliver = false := by decide
example : applies terms1 fresh 3 true false false .endIt = true := by decide
example : applies terms1 delivered1 5 true true false .meetCondition = true := by decide
example : applies terms1 met1 5 false false true .release = true := by decide
example : applies terms1 met1 6 false false true .release = false := by decide
example : applies terms1 met1 6 true false false .endIt = true := by decide
example : applies terms1 ended1 7 true true true .endIt = false := by decide
example : storeMustHave ended1 4 9 = true := by decide
example : storeMustErase ended1 4 11 = true := by decide

end Envelope
