------------------------------- MODULE Proof -------------------------------
(* One delivery that comes with a proof.                                    *)
(*                                                                          *)
(* The terms name one statement, "the recipient's key opens the work", and  *)
(* may name a second, "the work passes the checks". The sender delivers.    *)
(* Two verifiers run the same verifier on the first proof: verifier 1 is    *)
(* the reviewer, verifier 2 is anyone else, such as the recipient.          *)
(*                                                                          *)
(* The fact is true or false of the delivered work. The proof beside the    *)
(* delivery is one of four:                                                 *)
(*   "good"     made for this delivery and the statement the terms name     *)
(*   "other"    made for another delivery                                   *)
(*   "unnamed"  made for a statement the terms do not name                  *)
(*   "none"     missing                                                     *)
(*                                                                          *)
(* Bug = "none" is the protocol. Any other value breaks one law on purpose, *)
(* so that the test of that law is shown to bite (formal/proof/broken/).    *)
EXTENDS Naturals

CONSTANTS
  Required,   \* TRUE when the terms require the proof
  Reviewer,   \* "opens": the reviewer opens the work. "proofs": it reviews by proofs alone
  Second,     \* TRUE when the terms also name the statement about the checks
  Bug

VARIABLES
  stage,   \* "terms" (signed) or "delivered"
  fact,    \* whether the statement is true of the delivered work
  pf,      \* the proof beside the delivery
  cf,      \* the proof of the second statement: "good", "none", or "-" when the terms name no second statement
  r,       \* r[v]: what verifier v found: "-", "valid", "invalid" or "not-checked"
  c1,      \* what the reviewer found for the second proof: "-" or "valid"
  op,      \* what opening the work showed the reviewer: "-", "true", "false" or "cannot"
  df,      \* the reviewer counted a defect
  rely,    \* the reviewer relied on the second proof
  shown,   \* the reviewer took the fact as shown
  leak     \* someone learned the work from a proof

vars == <<stage, fact, pf, cf, r, c1, op, df, rely, shown, leak>>

Verifiers == {1, 2}
Delivered == stage = "delivered"

Init ==
  /\ stage = "terms" /\ fact = TRUE /\ pf = "none" /\ cf = "-"
  /\ r = [v \in Verifiers |-> "-"]
  /\ c1 = "-" /\ op = "-"
  /\ df = FALSE /\ rely = FALSE /\ shown = FALSE /\ leak = FALSE

(* ------------------------------ the sender ------------------------------ *)

\* A proof made for this delivery exists only when the fact is true: the proof system is sound.
Deliver(f, p, c) ==
  /\ stage = "terms"
  /\ (p # "good" \/ f \/ Bug = "3a")
  /\ stage' = "delivered" /\ fact' = f /\ pf' = p /\ cf' = c
  /\ UNCHANGED <<r, c1, op, df, rely, shown, leak>>

(* ----------------------------- the verifier ----------------------------- *)

\* The verifier's checks, in order. It works from the proof, the statement, the signed delivery,
\* the terms and the encrypted work. "can" is FALSE when it could not run the check.
Result(can) ==
  IF Bug = "2a" THEN "-"
  ELSE IF ~can THEN (IF Bug = "2c" THEN "valid" ELSE "not-checked")
  ELSE IF pf = "unnamed" /\ Bug # "1a" THEN "invalid"
  ELSE IF pf = "other" /\ Bug # "1b" THEN "invalid"
  ELSE IF pf = "good" /\ Bug = "2b" THEN "invalid"
  ELSE "valid"

Verify(v, can) ==
  /\ Delivered /\ r[v] = "-" /\ pf # "none"
  /\ r' = [r EXCEPT ![v] = Result(can)]
  /\ UNCHANGED <<stage, fact, pf, cf, c1, op, df, rely, shown, leak>>

VerifySecond ==
  /\ Second /\ Delivered /\ c1 = "-" /\ cf = "good"
  /\ c1' = "valid"
  /\ UNCHANGED <<stage, fact, pf, cf, r, op, df, rely, shown, leak>>

(* ----------------------------- the reviewer ----------------------------- *)

OpenWork(out) ==
  /\ Reviewer = "opens" /\ Delivered /\ op = "-"
  /\ op' = IF out = "opened" THEN (IF fact THEN "true" ELSE "false") ELSE "cannot"
  /\ UNCHANGED <<stage, fact, pf, cf, r, c1, df, rely, shown, leak>>

TakeFactAsShown ==
  /\ Delivered /\ ~shown
  /\ \/ r[1] = "valid" \/ op = "true"
     \/ Bug = "3c"
  /\ shown' = TRUE
  /\ UNCHANGED <<stage, fact, pf, cf, r, c1, op, df, rely, leak>>

CountDefect ==
  /\ Delivered /\ ~df
  /\ \/ /\ Required
        /\ r[1] = "invalid" \/ pf = "none"
        /\ Reviewer = "proofs" \/ op = "false" \/ Bug = "4b"
     \/ /\ Bug = "4a"
        /\ r[1] = "not-checked"
        /\ Reviewer = "proofs" \/ op = "false"
  /\ df' = TRUE
  /\ UNCHANGED <<stage, fact, pf, cf, r, c1, op, rely, shown, leak>>

RelyOnSecond ==
  /\ Second /\ Delivered /\ ~rely /\ c1 = "valid"
  /\ Reviewer = "opens" \/ r[1] = "valid" \/ Bug = "3d"
  /\ rely' = TRUE
  /\ UNCHANGED <<stage, fact, pf, cf, r, c1, op, df, shown, leak>>

(* ------------------------ a proof that tells too much -------------------- *)

Leak ==
  /\ Bug = "3b" /\ Delivered /\ pf # "none" /\ ~leak
  /\ leak' = TRUE
  /\ UNCHANGED <<stage, fact, pf, cf, r, c1, op, df, rely, shown>>

Next ==
  \/ \E f \in BOOLEAN, p \in {"good", "other", "unnamed", "none"},
        c \in (IF Second THEN {"good", "none"} ELSE {"-"}) : Deliver(f, p, c)
  \/ \E v \in Verifiers, can \in BOOLEAN : Verify(v, can)
  \/ VerifySecond
  \/ \E out \in {"opened", "cannot"} : OpenWork(out)
  \/ TakeFactAsShown \/ CountDefect \/ RelyOnSecond \/ Leak

Spec == Init /\ [][Next]_vars

(* ================================ the laws =============================== *)
(* Law 1. A proof is for one fact and one delivery, and both are signed.     *)

\* 1a. A verifier cannot call a proof valid for a statement that the signed terms do not name.
L1a == [][\A v \in Verifiers : (Verify(v, TRUE) /\ r'[v] = "valid") => pf # "unnamed"]_vars

\* 1b. A verifier cannot call a proof valid for other terms, other encrypted work or another work hash.
L1b == [][\A v \in Verifiers : (Verify(v, TRUE) /\ r'[v] = "valid") => pf # "other"]_vars

(* Law 2. Anyone can verify a proof without opening the work, and every verifier finds the same. *)

\* 2a. A verifier cannot need the work, or its key, to reach a result.
L2a == \A v \in Verifiers :
         (Delivered /\ pf # "none" /\ r[v] = "-") =>
           ENABLED (Verify(v, TRUE) /\ r'[v] \in {"valid", "invalid"})

\* 2b. A verifier cannot call a proof invalid when every check of it passes.
L2b == [][\A v \in Verifiers : (Verify(v, TRUE) /\ r'[v] = "invalid") => pf # "good"]_vars

\* 2c. A verifier cannot call a proof valid or invalid when it could not check it.
L2c == [][\A v \in Verifiers : Verify(v, FALSE) => r'[v] \notin {"valid", "invalid"}]_vars

(* Law 3. A valid proof shows its one fact, and nothing more.                *)

\* 3a. Nobody can make a proof that verifies as valid when its fact is false.
L3a == [][\A v \in Verifiers : (Verify(v, TRUE) /\ r'[v] = "valid" /\ pf = "good") => fact]_vars

\* 3b. Nobody can learn the work from a proof.
L3b == ~leak

\* 3c. A reviewer cannot take a fact as shown unless a proof of it verified as valid, or the opened work shows it.
L3c == /\ shown => (r[1] = "valid" \/ (op = "true" /\ fact))
       /\ rely => c1 = "valid"

\* 3d. A reviewer that has no work key cannot rely on a proof about the work
\*     without a valid proof that the recipient's key opens that work.
L3d == (rely /\ Reviewer = "proofs") => r[1] = "valid"

(* Law 4. A reviewer treats a failed proof as a mistake to correct.          *)

\* 4a. A reviewer cannot count a proof as a defect unless the terms require it
\*     and a verifier found it invalid or missing.
L4a == df => (Required /\ (r[1] = "invalid" \/ pf = "none"))

\* 4b. A reviewer that can open the work cannot count a bad or missing proof as a defect
\*     unless the opened work shows the fact false.
L4b == (df /\ Reviewer = "opens") => (op = "false" /\ ~fact)

(* What follows from the laws: two verifiers find the same.                  *)
Agree == ~(\E v, w \in Verifiers : r[v] = "valid" /\ r[w] = "invalid")

(* ============================ what can happen ============================ *)
(* Each line says "this never happens". The checker must find it false, so   *)
(* that no law holds only because nothing happens (formal/proof/reach/).     *)
NeverValid      == r[1] # "valid"
NeverInvalid    == r[1] # "invalid"
NeverNotChecked == r[1] # "not-checked"
NeverShown      == ~shown
NeverDefect     == ~df
NeverRelied     == ~rely
=============================================================================
