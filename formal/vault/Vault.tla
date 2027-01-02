------------------------------- MODULE Vault -------------------------------
(* One vault with two agents, one below the other.                          *)
(*                                                                          *)
(* The top vault stores two units of one asset for the top principal, P. It *)
(* has one child vault, one enabled module and one venue. Grant A belongs   *)
(* to agent a, just below the principal: a limit for one charge, a total,   *)
(* one counterparty list. Grant B belongs to agent b, below A, with wider   *)
(* limits than A. It comes from one signed grant that a signed.             *)
(*                                                                          *)
(* Who takes a step is a value of the step. An order comes from P, from a,  *)
(* from b or from an outsider, X. A charge comes from the enabled module,   *)
(* M, from a disabled module, D, or from another program, X. The vault's    *)
(* own condition refuses the wrong one.                                     *)
(*                                                                          *)
(* There is no clock. "After it expired" is a fact about the moment someone *)
(* submits the signed grant.                                                *)
(*                                                                          *)
(* Bug = "none" is the protocol. Any other value breaks one law on purpose, *)
(* so that the test of that law is shown to bite (formal/vault/broken/).    *)
EXTENDS Naturals

CONSTANTS
  Child,      \* TRUE when the implementation offers child vaults
  Total,      \* the total limit of grant A when the model starts: 1 or 2
  PerCharge,  \* the limit of grant A for one charge: 1 or 2
  Delegate,   \* TRUE when grant A may delegate when the model starts
  Start,      \* how grant A stands when the model starts: "live" or "paused"
  Bug

VARIABLES
  bal,     \* units the top vault stores
  kbal,    \* units the child vault stores
  ven,     \* units the venue holds
  gone,    \* units that left for good: withdrawn, or sent on by the venue
  a,       \* grant A: "live", "paused" or "revoked"
  aLim,    \* the total limit of grant A
  aSp,     \* what the vault has counted against grant A
  b,       \* grant B: "-" (not created), "live", "paused" or "revoked"
  sg,      \* the signed grant that creates B: "signed", "used" or "void"
  dg,      \* TRUE while grant A may delegate
  \* The test's own count. A law reads these, never the vault's count.
  hSp,     \* units charged at or below grant A
  hRevA,   \* grant A was revoked
  hRevB,   \* grant B was revoked
  hUsed,   \* how many times the signed grant was applied
  hVoid    \* the signed grant was voided

vars == <<bal, kbal, ven, gone, a, aLim, aSp, b, sg, dg, hSp, hRevA, hRevB, hUsed, hVoid>>

Units    == 2                      \* what the top vault stores when the model starts
\* An order comes from the top principal, agent a, agent b or an outsider.
Accounts == {"P", "a", "b", "X"}
\* A charge comes from the enabled module, a disabled module or another program.
Callers  == {"M", "D", "X"}
Who      == Accounts \cup Callers  \* everyone a step can come from
Agents   == {"a", "b"}
Amounts  == {1, 2}
Limits   == {1, 2}                 \* the totals the principal may set for grant A
Parties  == {"ok", "no"}           \* a counterparty that the list allows, and one that it does not allow
Signers  == {"a", "X"}             \* who signed the grant that someone submits: agent a, or an outsider

Min(m, n) == IF m < n THEN m ELSE n
\* A count stops at 4, so that a broken vault still has finitely many states.
Cap(n)    == Min(n, 4)

\* Agent g has a grant in this vault. Agent a has grant A from the start.
HasGrant(g) == g = "b" => b # "-"
\* The grant of agent g, and every grant above it, is live. Grant A is above grant B.
PathLive(g) == a = "live" /\ (g = "b" => b = "live")
\* Above grant B: the top principal, and agent a while grant A is not revoked.
AboveB(by)  == by = "P" \/ (by = "a" /\ a # "revoked")

Init ==
  /\ bal = Units /\ kbal = 0 /\ ven = 0 /\ gone = 0
  /\ a = Start /\ aLim = Total /\ aSp = 0
  /\ b = "-" /\ sg = "signed" /\ dg = Delegate
  /\ hSp = 0 /\ hRevA = FALSE /\ hRevB = FALSE /\ hUsed = 0 /\ hVoid = FALSE

\* The test keeps its count beside every step, from what the step did.
Count(kind) ==
  /\ hSp'   = IF kind = "charge" /\ ven' > ven THEN Cap(hSp + (ven' - ven)) ELSE hSp
  /\ hRevA' = (hRevA \/ a' = "revoked")
  /\ hRevB' = (hRevB \/ b' = "revoked")
  /\ hUsed' = IF kind = "apply" /\ b' = "live" THEN Min(hUsed + 1, 2) ELSE hUsed
  /\ hVoid' = (hVoid \/ (kind = "void" /\ sg' = "void"))

(* ------------------------------- spending ------------------------------- *)

\* A program asks the vault to charge amt for agent g, to the counterparty cp.
\* "Bug # id => condition": the vault checks the condition, unless that bug is switched on.
Charge(by, g, amt, cp) ==
  /\ Bug # "2e"
  /\ Bug # "4a" => by = "M"            \* the caller is a module the principal enabled
  /\ HasGrant(g)                       \* the agent has a grant in this vault
  /\ Bug # "2b" => PathLive(g)         \* every grant on the path is live
  /\ Bug # "2a" => amt <= PerCharge    \* the amount is within every per-charge limit on the path
  /\ Bug # "2c" => cp = "ok"           \* every counterparty list on the path allows the counterparty
  /\ aSp + amt <= aLim                 \* with this charge, no total on the path is passed
  /\ bal >= amt                        \* the vault stores the amount
  /\ bal' = bal - amt /\ ven' = Cap(ven + amt) /\ aSp' = Cap(aSp + amt)
  /\ UNCHANGED <<kbal, gone, a, aLim, b, sg, dg>>
  /\ Count("charge")

\* The same from the child vault. It sits under grant A, so the charge counts against grant A.
ChargeFromChild(by, amt, cp) ==
  /\ Child
  /\ by = "M"
  /\ a = "live"
  /\ amt <= PerCharge
  /\ cp = "ok"
  /\ aSp + amt <= aLim
  /\ kbal >= amt
  /\ kbal' = kbal - amt /\ ven' = Cap(ven + amt) /\ aSp' = Cap(aSp + amt)
  /\ UNCHANGED <<bal, gone, a, aLim, b, sg, dg>>
  /\ Count("charge")

\* The vault signs as the buyer for an account, at the venue that holds a charge. Signing changes nothing.
SignAsBuyer(by) ==
  /\ ven > 0
  /\ by = "P" \/ (by \in Agents /\ HasGrant(by))   \* the top principal, or an agent with a grant here
  /\ by \in Agents => PathLive(by)                 \* the agent's grant and every grant above it is live
  /\ a' = IF Bug = "3b" THEN "live" ELSE a
  /\ UNCHANGED <<bal, kbal, ven, gone, aLim, aSp, b, sg, dg>>
  /\ Count("-")

(* ------------------- grant A, just below the principal ------------------- *)

\* The top principal or agent a pauses grant A, or revokes it. Only the top principal resumes it, sets
\* its total, or takes away its power to delegate.
PauseA(by) ==
  /\ Bug # "3c"
  /\ a = "live"
  /\ by \in {"P", "a"}                 \* the grantee, or an account above the grant
  /\ a' = "paused"
  /\ UNCHANGED <<bal, kbal, ven, gone, aLim, aSp, b, sg, dg>>
  /\ Count("-")

ResumeA(by) ==
  /\ a = "paused"
  /\ Bug # "3a" => by = "P"            \* an account above the grant
  /\ a' = "live"
  /\ UNCHANGED <<bal, kbal, ven, gone, aLim, aSp, b, sg, dg>>
  /\ Count("-")

RevokeA(by) ==
  /\ a # "revoked"
  /\ by \in {"P", "a"}
  /\ a' = "revoked"
  /\ UNCHANGED <<bal, kbal, ven, gone, aLim, aSp, b, sg, dg>>
  /\ Count("-")

SetLimitA(by, lim) ==
  /\ lim # aLim
  /\ by = "P"
  /\ aLim' = lim
  /\ UNCHANGED <<bal, kbal, ven, gone, a, aSp, b, sg, dg>>
  /\ Count("-")

DelegationOffA(by) ==
  /\ dg
  /\ by = "P"
  /\ dg' = FALSE
  /\ UNCHANGED <<bal, kbal, ven, gone, a, aLim, aSp, b, sg>>
  /\ Count("-")

(* --------------------------- grant B, below A ---------------------------- *)

\* Agent b or an account above grant B pauses it, or revokes it. Only an account above it resumes it.
PauseB(by) ==
  /\ b = "live"
  /\ by = "b" \/ AboveB(by)            \* the grantee, or an account above the grant
  /\ b' = "paused"
  /\ UNCHANGED <<bal, kbal, ven, gone, a, aLim, aSp, sg, dg>>
  /\ Count("-")

ResumeB(by) ==
  /\ b = "paused"
  /\ AboveB(by)
  /\ b' = "live"
  /\ UNCHANGED <<bal, kbal, ven, gone, a, aLim, aSp, sg, dg>>
  /\ Count("-")

RevokeB(by) ==
  /\ b \in {"live", "paused"}
  /\ by = "b" \/ AboveB(by)
  /\ b' = "revoked"
  /\ UNCHANGED <<bal, kbal, ven, gone, a, aLim, aSp, sg, dg>>
  /\ Count("-")

(* -------------------- the signed grant that creates B -------------------- *)

\* Someone submits the signed grant. "late" is TRUE when it has expired by then.
ApplySignedGrant(signer, late) ==
  /\ sg = "signed"                         \* it was not applied or voided before
  /\ Bug # "4b" => ~late                   \* it has not expired
  /\ Bug # "4c" => signer \in {"a", "P"}   \* its signer is the grantee of the parent grant, or above it
  /\ Bug # "2d" => (a = "live" /\ dg)      \* the parent grant is live and may delegate
  /\ b' = "live" /\ sg' = "used"
  /\ UNCHANGED <<bal, kbal, ven, gone, a, aLim, aSp, dg>>
  /\ Count("apply")

\* The top principal or agent a voids the signed grant, so that nobody can apply it.
VoidSignedGrant(by) ==
  /\ sg = "signed"
  /\ by \in {"P", "a"}                     \* the grantee of the parent grant, or an account above it
  /\ sg' = "void"
  /\ UNCHANGED <<bal, kbal, ven, gone, a, aLim, aSp, b, dg>>
  /\ Count("void")

(* --------------------- the child vault under grant A --------------------- *)

\* The top principal or agent a moves units from the top vault into the child vault.
Fill(by, amt) ==
  /\ Child
  /\ bal >= amt
  /\ by \in {"P", "a"}                 \* the grantee of the creating grant, or an account above it
  /\ a = "live" /\ dg                  \* the creating grant is live and may delegate
  /\ bal' = bal - amt
  /\ kbal' = IF Bug = "1a" THEN kbal ELSE Cap(kbal + amt)
  /\ UNCHANGED <<ven, gone, a, aLim, aSp, b, sg, dg>>
  /\ Count("-")

\* The top principal or agent a takes units back from the child vault into the top vault.
TakeBack(by, amt) ==
  /\ Child /\ Bug # "1c"
  /\ kbal >= amt
  /\ by \in {"P", "a"}
  /\ kbal' = kbal - amt /\ bal' = Cap(bal + amt)
  /\ UNCHANGED <<ven, gone, a, aLim, aSp, b, sg, dg>>
  /\ Count("-")

(* ---------------------- the principal's own powers ----------------------- *)

\* The top principal takes units out of the top vault, for good.
Withdraw(by, amt) ==
  /\ bal >= amt
  /\ Bug # "1b" => by = "P"            \* the top principal, by its own transaction
  /\ bal' = bal - amt /\ gone' = Cap(gone + amt)
  /\ UNCHANGED <<kbal, ven, a, aLim, aSp, b, sg, dg>>
  /\ Count("-")

\* A vault built with one step more: the top principal takes back what the venue holds.
TakeBackFromVenue(by) ==
  /\ Bug = "1d"
  /\ by = "P"
  /\ ven > 0
  /\ bal' = Cap(bal + ven) /\ ven' = 0
  /\ UNCHANGED <<kbal, gone, a, aLim, aSp, b, sg, dg>>
  /\ Count("-")

(* ---------------------- the venue, by its own rules ---------------------- *)

\* The venue sends what it holds on, for good, or back to the top vault.
VenueSendsOn ==
  /\ ven > 0
  /\ gone' = Cap(gone + ven) /\ ven' = 0
  /\ UNCHANGED <<bal, kbal, a, aLim, aSp, b, sg, dg>>
  /\ Count("-")

VenueSendsBack ==
  /\ ven > 0
  /\ bal' = Cap(bal + ven) /\ ven' = 0
  /\ UNCHANGED <<kbal, gone, a, aLim, aSp, b, sg, dg>>
  /\ Count("-")

(* ------------------------------ every step ------------------------------- *)

\* An order from an account that moves no unit out of a vault.
Order(by) ==
  \/ SignAsBuyer(by) \/ PauseA(by) \/ ResumeA(by) \/ RevokeA(by) \/ DelegationOffA(by)
  \/ PauseB(by) \/ ResumeB(by) \/ RevokeB(by) \/ VoidSignedGrant(by) \/ TakeBackFromVenue(by)
  \/ \E lim \in Limits : SetLimitA(by, lim)

\* A charge for agent g. A charge from the child vault is for agent a.
ChargeFor(by, g, amt, cp) == Charge(by, g, amt, cp) \/ (g = "a" /\ ChargeFromChild(by, amt, cp))

\* The vault applies a charge that a program sends for agent g.
Spends(by, g) == \E amt \in Amounts, cp \in Parties : ChargeFor(by, g, amt, cp) /\ ven' > ven

\* Every step the vault takes from someone: an order from an account, or a charge from a program.
From(by) ==
  \/ /\ by \in Accounts
     /\ Order(by) \/ \E amt \in Amounts : Fill(by, amt) \/ TakeBack(by, amt) \/ Withdraw(by, amt)
  \/ /\ by \in Callers
     /\ \E g \in Agents, amt \in Amounts, cp \in Parties : ChargeFor(by, g, amt, cp)

\* Anyone may submit the signed grant. The vault looks at who signed it.
Submitted == \E signer \in Signers, late \in BOOLEAN : ApplySignedGrant(signer, late)

VaultStep == (\E by \in Who : From(by)) \/ Submitted
VenueStep == VenueSendsOn \/ VenueSendsBack

Next == VaultStep \/ VenueStep

Spec == Init /\ [][Next]_vars

(* ================================ the laws =============================== *)
(* Law 1. Assets leave a vault only by the principal's withdrawal or an      *)
(* agent's charge.                                                           *)

Fell(old, new) == IF new < old THEN old - new ELSE 0
Rose(old, new) == IF new > old THEN new - old ELSE 0
\* What a step moved: out of the top vault, out of the child vault, to the venue, out for good.
Moved(top, child, venue, out) ==
  /\ Fell(bal, bal') = top /\ Fell(kbal, kbal') = child
  /\ Rose(ven, ven') = venue /\ gone' = gone + out

\* 1a. The vault cannot create or lose a unit of an asset. It cannot let one leave except by the top
\*     principal's withdrawal, a charge to an enabled module's recipient, a transfer to or from its
\*     child vault, or the vault fee fixed when the vault was created.
\*     First line: no step changes the number of units. The rest: a step moves what it names, no more.
L1a == [][ /\ bal' + kbal' + ven' + gone' = bal + kbal + ven + gone
           /\ \A by \in Accounts :
                /\ Order(by) => Moved(0, 0, 0, 0)
                /\ \A amt \in Amounts : /\ Withdraw(by, amt) => Moved(amt, 0, 0, amt)
                                        /\ Fill(by, amt)     => Moved(amt, 0, 0, 0)
                                        /\ TakeBack(by, amt) => Moved(0, amt, 0, 0)
           /\ \A by \in Callers, g \in Agents, amt \in Amounts, cp \in Parties :
                /\ Charge(by, g, amt, cp)       => Moved(amt, 0, amt, 0)
                /\ ChargeFromChild(by, amt, cp) => Moved(0, amt, amt, 0)
           /\ Submitted => Moved(0, 0, 0, 0) ]_vars

\* 1b. Nobody but the top principal can withdraw an asset, add one, enable a module or hand the vault
\*     over. The vault cannot take a signed message in place of the principal's own transaction.
L1b == [][\A by \in Accounts, amt \in Amounts : Withdraw(by, amt) => by = "P"]_vars

\* 1c. The vault cannot refuse the top principal who withdraws what the vault stores beyond a fee it
\*     owes, or who takes assets back from a child vault.
L1c == \A amt \in Amounts :
         /\ bal >= amt => ENABLED (Withdraw("P", amt) /\ bal' = bal - amt)
         /\ (Child /\ kbal >= amt) => ENABLED (TakeBack("P", amt) /\ kbal' = kbal - amt)

\* 1d. The vault cannot move what a venue holds. A charge comes back only by the venue's own rules.
L1d == [][VaultStep => ven' >= ven]_vars

(* Law 2. An agent spends only within its own limits and every limit above   *)
(* it.                                                                       *)

\* 2a. The vault cannot let an agent spend more than a limit of its own grant, or of any grant above
\*     it, allows. Every charge at or below a grant counts against it for good, also a charge from a
\*     child vault.
L2a == [][\A by \in Callers, g \in Agents, amt \in Amounts, cp \in Parties :
            (ChargeFor(by, g, amt, cp) /\ ven' > ven) =>
              /\ ven' - ven <= PerCharge
              /\ hSp + (ven' - ven) <= aLim]_vars

\* 2b. The vault cannot spend, or sign as the buyer, for an agent while its grant or any grant above
\*     it is paused, revoked or past its deadline.
\*     Signing changes nothing, so this law looks at the steps that are there to take.
L2b == \A g \in Agents :
         /\ \A by \in Callers : ENABLED Spends(by, g) => PathLive(g)
         /\ (HasGrant(g) /\ ENABLED SignAsBuyer(g)) => PathLive(g)

\* 2c. The vault cannot apply a charge with a counterparty that a list above it does not allow, or in
\*     an asset that a grant above it does not name.
L2c == [][\A by \in Callers, g \in Agents, amt \in Amounts, cp \in Parties :
            (ChargeFor(by, g, amt, cp) /\ ven' > ven) => cp = "ok"]_vars

\* 2d. The vault cannot create a grant or a child vault, or fill one, below a grant that is not live or
\*     that may not delegate, unless the top principal creates the grant.
L2d == [][ /\ \A signer \in Signers, late \in BOOLEAN :
                (ApplySignedGrant(signer, late) /\ b' = "live") => (a = "live" /\ dg)
           /\ \A by \in Accounts, amt \in Amounts :
                (Fill(by, amt) /\ kbal' > kbal) => (a = "live" /\ dg) ]_vars

\* 2e. The vault cannot refuse an agent what every grant above it allows: a charge within every limit,
\*     a grant below its own, a fill.
L2e ==
  LET fits == 1 <= PerCharge /\ hSp + 1 <= aLim   \* one more unit is within every limit
  IN  /\ \A g \in Agents :
           (fits /\ bal >= 1 /\ PathLive(g) /\ HasGrant(g)) =>
             ENABLED (Charge("M", g, 1, "ok") /\ bal' = bal - 1)
      /\ (Child /\ fits /\ kbal >= 1 /\ a = "live") =>
             ENABLED (ChargeFromChild("M", 1, "ok") /\ kbal' = kbal - 1)
      /\ (a = "live" /\ dg) =>
           /\ (b = "-" /\ hUsed = 0 /\ ~hVoid) => ENABLED (ApplySignedGrant("a", FALSE) /\ b' = "live")
           /\ (Child /\ bal >= 1) => \A by \in {"P", "a"} : ENABLED (Fill(by, 1) /\ bal' = bal - 1)

(* Law 3. Whoever is above an agent can always stop it, and the agent cannot *)
(* undo that.                                                                *)

\* 3a. A grantee cannot widen the limits of its own grant, or resume it. Only an account above the
\*     grant can.
\*     A wider total comes only by the top principal's order to set it. Grant A resumes only by the top
\*     principal's order, and grant B only by an order from an account above it.
L3a == [][ /\ aLim' > aLim =>
                /\ \A by \in Who : From(by) => (by = "P" /\ SetLimitA(by, aLim'))
                /\ ~Submitted
           /\ (a = "paused" /\ a' = "live") =>
                /\ \A by \in Who : From(by) => by = "P"
                /\ ~Submitted
           /\ (b = "paused" /\ b' = "live") =>
                \A by \in Who : From(by) => AboveB(by) ]_vars

\* 3b. Nobody can bring a revoked grant back.
L3b == (hRevA => a = "revoked") /\ (hRevB => b = "revoked")

\* An account can stop a grant: pause it while it is live, and revoke it while it is not revoked.
CanStopA(by) == /\ a = "live"    => ENABLED (PauseA(by) /\ a' = "paused")
                /\ a # "revoked" => ENABLED (RevokeA(by) /\ a' = "revoked")
CanStopB(by) == /\ b = "live"    => ENABLED (PauseB(by) /\ b' = "paused")
                /\ b \in {"live", "paused"} => ENABLED (RevokeB(by) /\ b' = "revoked")

\* 3c. The vault cannot refuse an account above a grant that pauses it, resumes it, revokes it, alters
\*     its limits, or voids a signed grant below it, whatever was done below.
L3c == /\ CanStopA("P")
       /\ a = "paused" => ENABLED (ResumeA("P") /\ a' = "live")
       /\ \A lim \in Limits \ {aLim} : ENABLED (SetLimitA("P", lim) /\ aLim' = lim)
       /\ dg => ENABLED (DelegationOffA("P") /\ ~dg')
       /\ \A by \in {x \in Accounts : AboveB(x)} :
            /\ CanStopB(by)
            /\ b = "paused" => ENABLED (ResumeB(by) /\ b' = "live")
       /\ (sg = "signed" /\ hUsed = 0 /\ ~hVoid) =>
            \A by \in {"P", "a"} : ENABLED (VoidSignedGrant(by) /\ sg' # "signed")

(* Law 4. Nobody else has a hand on the vault.                               *)

\* 4a. The vault cannot take a step from anyone the principal gave no power for it: by a grant, or by
\*     enabling a module. Whoever created the vault has none.
\*     Signing changes nothing, so this law looks at the steps that are there to take.
L4a == /\ \A by \in Callers, g \in Agents : ENABLED Spends(by, g) => by = "M"
       /\ \A by \in Accounts :
            /\ ENABLED SignAsBuyer(by) => (by = "P" \/ (by \in Agents /\ HasGrant(by)))
            /\ ENABLED (PauseA(by) \/ RevokeA(by) \/ VoidSignedGrant(by)) => by \in {"P", "a"}
            /\ ENABLED (\E amt \in Amounts : Fill(by, amt) \/ TakeBack(by, amt)) => by \in {"P", "a"}
            /\ ENABLED (DelegationOffA(by) \/ \E lim \in Limits : SetLimitA(by, lim)) => by = "P"
            /\ ENABLED (PauseB(by) \/ RevokeB(by)) => (by = "b" \/ AboveB(by))
       /\ b = "-" => \A by \in Who : ~ENABLED (From(by) /\ b' # "-")   \* only a signed grant creates grant B

\* 4b. The vault cannot apply a signed grant a second time, after it expires, or after it was voided.
L4b == [][\A signer \in Signers, late \in BOOLEAN :
            (ApplySignedGrant(signer, late) /\ b' = "live") => (hUsed = 0 /\ ~late /\ ~hVoid)]_vars

\* 4c. The vault cannot count a signature for anyone but its signer, or in any vault but the one it
\*     names.
L4c == [][\A signer \in Signers, late \in BOOLEAN :
            (ApplySignedGrant(signer, late) /\ b' = "live") => signer \in {"a", "P"}]_vars

(* The way out stays open. A vault has no end, so no law says that it ends.  *)
(* Two cannots keep the way out open at every moment: 1c for the principal's *)
(* assets, and 3c for stopping an agent.                                     *)
\* At every moment the top principal can take out what the vault and its child vault store, and can
\* pause and revoke each grant.
WayOutStaysOpen == L1c /\ CanStopA("P") /\ CanStopB("P")

(* ============================ what can happen ============================ *)
(* Each line says "this never happens". The checker must find it false, so   *)
(* that no law holds only because nothing happens (formal/vault/reach/).     *)
NeverCharged      == hSp = 0
NeverChargesBelow == [][\A amt \in Amounts : ~Charge("M", "b", amt, "ok")]_vars
NeverWithdraws    == [][\A amt \in Amounts : ~Withdraw("P", amt)]_vars
NeverPaused       == a # "paused"
NeverRevoked      == a # "revoked"
NeverFilled       == kbal = 0
NeverApplied      == b = "-"
NeverVoided       == sg # "void"
=============================================================================
