/-
Vault: the laws about one call.

`Vault.tla` checks the laws over every order of steps, for two units of one asset, two grants and a signed grant. This
file proves the laws about one call for every amount, every limit, every deadline and every chain of
grants, however long. Core Lean only: it imports nothing.
-/

namespace Vault

/-- One grant, as the vault sees it when a charge arrives. Its limits are for the asset of that charge. -/
structure Grant where
  /-- an account above the grant paused it -/
  paused : Bool
  /-- an account above the grant revoked it -/
  revoked : Bool
  /-- spending through the grant stops at this time -/
  spendBy : Nat
  /-- the most one charge may take -/
  perCharge : Nat
  /-- the most all charges together may take -/
  total : Nat
  /-- what charges at or below the grant have taken so far, by the vault's own count -/
  spent : Nat
  /-- the grant names the asset of this charge -/
  namesAsset : Bool
  /-- the grant's list allows the counterparty of this charge -/
  allowsCounterparty : Bool

/-- A grant is live: not paused, not revoked, before its deadline. -/
def live (now : Nat) (g : Grant) : Bool :=
  !g.paused && !g.revoked && decide (now < g.spendBy)

/-- A charge of `n` fits a grant: the asset, the counterparty, the limit for one charge, the limit for all. -/
def fits (n : Nat) (g : Grant) : Bool :=
  g.namesAsset && g.allowsCounterparty && decide (n ≤ g.perCharge) && decide (g.spent + n ≤ g.total)

/-- The vault applies a charge of `n`. `path` is the agent's own grant, then every grant above it, up to the
top vault. `stored` is what the vault stores of the asset. -/
def chargeApplies (now n stored : Nat) (path : List Grant) : Bool :=
  decide (n ≤ stored) && path.all (fun g => live now g && fits n g)

theorem live_iff (now : Nat) (g : Grant) :
    live now g = true ↔ g.paused = false ∧ g.revoked = false ∧ now < g.spendBy := by
  simp [live, and_assoc]

theorem fits_iff (n : Nat) (g : Grant) :
    fits n g = true ↔
      g.namesAsset = true ∧ g.allowsCounterparty = true ∧ n ≤ g.perCharge ∧ g.spent + n ≤ g.total := by
  simp [fits, and_assoc]

theorem chargeApplies_iff (now n stored : Nat) (path : List Grant) :
    chargeApplies now n stored path = true ↔
      n ≤ stored ∧ ∀ g ∈ path, live now g = true ∧ fits n g = true := by
  simp [chargeApplies]

/-! ## Law 2. An agent spends only within its own limits and every limit above it -/

/-- 2a. The vault cannot let an agent spend more than a limit of its own grant, or of any grant above it,
allows. -/
theorem law_2a (now n stored : Nat) (path : List Grant) (h : chargeApplies now n stored path = true) :
    ∀ g ∈ path, n ≤ g.perCharge ∧ g.spent + n ≤ g.total := by
  intro g hg
  have hf := (fits_iff n g).mp (((chargeApplies_iff now n stored path).mp h).2 g hg).2
  exact ⟨hf.2.2.1, hf.2.2.2⟩

/-- 2b. The vault cannot spend for an agent while its grant or any grant above it is paused, revoked or
past its deadline. -/
theorem law_2b (now n stored : Nat) (path : List Grant) (h : chargeApplies now n stored path = true) :
    ∀ g ∈ path, g.paused = false ∧ g.revoked = false ∧ now < g.spendBy := by
  intro g hg
  exact (live_iff now g).mp (((chargeApplies_iff now n stored path).mp h).2 g hg).1

/-- 2c. The vault cannot apply a charge with a counterparty that a list above it does not allow, or in an
asset that a grant above it does not name. -/
theorem law_2c (now n stored : Nat) (path : List Grant) (h : chargeApplies now n stored path = true) :
    ∀ g ∈ path, g.namesAsset = true ∧ g.allowsCounterparty = true := by
  intro g hg
  have hf := (fits_iff n g).mp (((chargeApplies_iff now n stored path).mp h).2 g hg).2
  exact ⟨hf.1, hf.2.1⟩

/-- 2e. The vault cannot refuse an agent a charge that every grant above it allows. -/
theorem law_2e (now n stored : Nat) (path : List Grant) (hs : n ≤ stored)
    (hp : ∀ g ∈ path, live now g = true ∧ fits n g = true) : chargeApplies now n stored path = true :=
  (chargeApplies_iff now n stored path).mpr ⟨hs, hp⟩

/-- The vault counts an applied charge against the agent's grant and against every grant above it. -/
def count (n : Nat) (path : List Grant) : List Grant :=
  path.map (fun g => { g with spent := g.spent + n })

/-- After a charge the vault applied, every grant on the path is still within its total. -/
theorem count_within_total (now n stored : Nat) (path : List Grant)
    (h : chargeApplies now n stored path = true) : ∀ g ∈ count n path, g.spent ≤ g.total := by
  intro g hg
  simp only [count, List.mem_map] at hg
  obtain ⟨g0, hg0, rfl⟩ := hg
  exact (law_2a now n stored path h g0 hg0).2

/-- A series of charges of any sizes. A charge the vault applies is counted; a refused one changes nothing. -/
def series (now : Nat) : List Nat → Nat → List Grant → List Grant
  | [], _, path => path
  | n :: rest, stored, path =>
    if chargeApplies now n stored path then series now rest (stored - n) (count n path)
    else series now rest stored path

/-- 2a, for good. However many charges an agent sends, of whatever sizes, no grant on its path ever goes
over its total. -/
theorem series_within_total (now : Nat) (charges : List Nat) (stored : Nat) (path : List Grant)
    (h : ∀ g ∈ path, g.spent ≤ g.total) : ∀ g ∈ series now charges stored path, g.spent ≤ g.total := by
  induction charges generalizing stored path with
  | nil => simpa [series] using h
  | cons n rest ih =>
    simp only [series]
    split
    · rename_i hc
      exact ih (stored - n) (count n path) (count_within_total now n stored path hc)
    · exact ih stored path h

/-! ## Law 1. Assets leave a vault only by the principal's withdrawal or an agent's charge -/

/-- Where the units of one asset are, by the test's own count. -/
structure Books where
  /-- stored in the vault -/
  stored : Nat
  /-- charged to a venue and held there -/
  atVenues : Nat
  /-- withdrawn by the top principal -/
  left : Nat
  /-- everything ever deposited -/
  deposited : Nat

/-- No unit was created or lost. -/
def Books.balanced (b : Books) : Prop := b.stored + b.atVenues + b.left = b.deposited

def depositBooks (n : Nat) (b : Books) : Books :=
  { b with stored := b.stored + n, deposited := b.deposited + n }

def chargeBooks (n : Nat) (b : Books) : Books :=
  { b with stored := b.stored - n, atVenues := b.atVenues + n }

def withdrawBooks (n : Nat) (b : Books) : Books :=
  { b with stored := b.stored - n, left := b.left + n }

/-- 1a. The vault cannot create or lose a unit of an asset: not by a deposit, -/
theorem deposit_balanced (n : Nat) (b : Books) (h : b.balanced) : (depositBooks n b).balanced := by
  simp only [Books.balanced, depositBooks] at *
  omega

/-- not by a charge it applies, -/
theorem charge_balanced (n : Nat) (b : Books) (hn : n ≤ b.stored) (h : b.balanced) :
    (chargeBooks n b).balanced := by
  simp only [Books.balanced, chargeBooks] at *
  omega

/-- and not by a withdrawal it applies. -/
theorem withdraw_balanced (n : Nat) (b : Books) (hn : n ≤ b.stored) (h : b.balanced) :
    (withdrawBooks n b).balanced := by
  simp only [Books.balanced, withdrawBooks] at *
  omega

/-- The vault applies a withdrawal of `n`. `byPrincipal`: the top principal sent it, in its own transaction.
`owed`: a fee the vault owes. -/
def withdrawApplies (byPrincipal : Bool) (n stored owed : Nat) : Bool :=
  byPrincipal && decide (n + owed ≤ stored)

/-- 1b. Nobody but the top principal can withdraw an asset. -/
theorem law_1b (byPrincipal : Bool) (n stored owed : Nat)
    (h : withdrawApplies byPrincipal n stored owed = true) : byPrincipal = true := by
  simp [withdrawApplies] at h
  exact h.1

/-- 1c. The vault cannot refuse the top principal who withdraws what the vault stores beyond a fee it owes. -/
theorem law_1c (n stored owed : Nat) (h : n + owed ≤ stored) : withdrawApplies true n stored owed = true := by
  simp [withdrawApplies, h]

/-! ## Law 3. Whoever is above an agent can always stop it, and the agent cannot undo that -/

/-- What can be done to a grant. -/
inductive Act where
  | pause
  | resume
  | revoke
  | setLimits (perCharge total : Nat)

/-- The vault applies an act to a grant. `above`: the account that sent it is above the grant. -/
def act (above : Bool) (a : Act) (g : Grant) : Grant :=
  if above = false then g
  else match a with
    | .pause => { g with paused := true }
    | .resume => { g with paused := false }
    | .revoke => { g with revoked := true }
    | .setLimits p t => { g with perCharge := p, total := t }

/-- 3a. A grantee cannot widen the limits of its own grant, or resume it. An act from an account that is
not above the grant changes nothing. -/
theorem law_3a (a : Act) (g : Grant) : act false a g = g := by
  simp [act]

/-- 3b. Nobody can bring a revoked grant back. -/
theorem law_3b (above : Bool) (a : Act) (g : Grant) (h : g.revoked = true) : (act above a g).revoked = true := by
  cases above <;> cases a <;> simp [act, h]

/-- 3c. The vault cannot refuse an account above a grant that pauses it, resumes it, revokes it or alters
its limits. -/
theorem law_3c (g : Grant) (p t : Nat) :
    (act true .pause g).paused = true ∧ (act true .resume g).paused = false ∧
      (act true .revoke g).revoked = true ∧
      (act true (.setLimits p t) g).perCharge = p ∧ (act true (.setLimits p t) g).total = t := by
  simp [act]

/-- A stopped grant stops every charge below it. -/
theorem stopped_refuses (now n stored : Nat) (path : List Grant) (g : Grant) (hg : g ∈ path)
    (hs : g.paused = true ∨ g.revoked = true) : chargeApplies now n stored path = false := by
  cases hc : chargeApplies now n stored path with
  | false => rfl
  | true =>
    have h := law_2b now n stored path hc g hg
    cases hs with
    | inl hp => rw [hp] at h; exact Bool.noConfusion h.1
    | inr hr => rw [hr] at h; exact Bool.noConfusion h.2.1

/-! ## Law 4. Nobody else has a hand on the vault -/

/-- The vault applies a signed grant. -/
def signedGrantApplies (applied voided : Bool) (now expiresAt : Nat) : Bool :=
  !applied && !voided && decide (now ≤ expiresAt)

/-- 4b. The vault cannot apply a signed grant a second time, after it expires, or after it was voided. -/
theorem law_4b (applied voided : Bool) (now expiresAt : Nat)
    (h : signedGrantApplies applied voided now expiresAt = true) :
    applied = false ∧ voided = false ∧ now ≤ expiresAt := by
  simpa [signedGrantApplies, and_assoc] using h

/-! The laws are about things that happen. One example of each. -/

def open1 : Grant := ⟨false, false, 10, 5, 8, 0, true, true⟩

example : chargeApplies 3 5 20 [open1, open1] = true := by decide
example : chargeApplies 3 6 20 [open1, open1] = false := by decide
example : chargeApplies 3 5 20 [open1, act true .pause open1] = false := by decide
example : (series 3 [5, 5, 3] 20 [open1]).all (fun g => g.spent == 8) = true := by decide
example : withdrawApplies true 7 10 3 = true := by decide
example : withdrawApplies false 7 10 3 = false := by decide
example : signedGrantApplies false false 4 9 = true := by decide
example : signedGrantApplies true false 4 9 = false := by decide

end Vault
