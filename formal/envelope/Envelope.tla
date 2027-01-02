------------------------------ MODULE Envelope ------------------------------
(* One envelope, under one set of terms.                                    *)
(*                                                                          *)
(* The sender delivers encrypted work. A reviewer checks it and approves,   *)
(* or a date comes: that is the condition. Once the condition is met, the   *)
(* key holder shows the recipient's key and the setting releases it. If a   *)
(* time in the terms passes first, the sender or the recipient ends the     *)
(* terms without a release. A store keeps the encrypted work for the        *)
(* retention window. S is the sender, R the recipient, V the reviewer.      *)
(*                                                                          *)
(* The stages: "signed", "delivered", "met" (the condition is met),         *)
(* "released" (ended with a release), "ended" (ended without one).          *)
(*                                                                          *)
(* The clock runs from 0 to MaxTime. A step that is due is taken before the *)
(* clock moves on: such a step is "urgent".                                 *)
(*                                                                          *)
(* Env = {} means everyone follows the rules. A name in Env switches on one *)
(* misbehaviour of someone other than the setting. Bug = "none" is the      *)
(* protocol. Any other value breaks one law on purpose, so that the test of *)
(* that law is shown to bite (formal/envelope/broken/).                     *)
EXTENDS Integers

CONSTANTS
  Cond,       \* what meets the condition: "approval" of the reviewer, or a "date"
  Reviewer,   \* how the deciding reviewer reviews: it "opens" the work, or by "proofs" alone
  Keep,       \* how long after the end a reviewer may keep what opens the work
  Trigger,    \* who may end terms whose time has passed: "any", or a "party"
  Cancel,     \* who may end the terms alone before a delivery: "none", or "S"
  Retention,  \* the retention window both signed at the start
  Env,
  Bug

DeliverBy   == 1
ConditionBy == 2
KeyWindow   == 1
CondDate    == 1
LastTime    == 2
MaxTime     == IF Retention = 2 THEN 6 ELSE 5     \* long enough for the longest window to end

VARIABLES
  stage, t,
  kOK,     \* the recipient's sealed key opens the work
  wOK,     \* the work matches what the sender committed
  file,    \* the store has the encrypted work
  vHas,    \* the reviewer has what opens the work
  pHas,    \* a reviewer that reviews by proofs alone has what opens the work
  chk,     \* the reviewer's key check: "-", "pass" or "fail"
  dec,     \* the reviewer's decision: "-", "ok" or "no"
  pub,     \* the recipient's key was shown
  given,   \* the key the setting gave the recipient: "-", "c" (the committed one) or "x" (another)
  rCopy,   \* the recipient opened the work
  rBad,    \* the recipient used work that does not match
  leakR, leakX, sealX,   \* the work reached the recipient, or someone outside, by another way
  kEnd,    \* the time the key window ends
  rw,      \* the retention window the setting holds
  \* The test's own record:
  hDel,    \* a delivery was made
  hCondT,  \* when the condition was truly met; -1 before
  hEndT,   \* when the terms ended; -1 before
  hRW      \* the retention window both truly signed

vars == <<stage, t, kOK, wOK, file, vHas, pHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, sealX,
          kEnd, rw, hDel, hCondT, hEndT, hRW>>

Signers  == SUBSET {"S", "R", "V"}
Accounts == {"S", "R", "V", "X"}        \* X is anyone else
FinalS   == {"released", "ended"}
Final    == stage \in FinalS
Min(a, b) == IF a < b THEN a ELSE b

Init ==
  /\ stage = "signed" /\ t = 0 /\ kOK = TRUE /\ wOK = TRUE /\ file = FALSE /\ vHas = FALSE /\ pHas = FALSE
  /\ chk = "-" /\ dec = "-" /\ pub = FALSE /\ given = "-" /\ rCopy = FALSE /\ rBad = FALSE
  /\ leakR = FALSE /\ leakX = FALSE /\ sealX = FALSE /\ kEnd = 0 /\ rw = Retention
  /\ hDel = FALSE /\ hCondT = -1 /\ hEndT = -1 /\ hRW = Retention

\* The test notes the moment the terms end.
EndMark(next) == IF next \in FinalS /\ stage \notin FinalS /\ hEndT < 0 THEN t ELSE hEndT

(* ------------------------------ the setting ------------------------------ *)

Deliver(sg, k, w) ==
  /\ Bug # "2b"
  /\ sg = {"S"} \/ (Bug = "1a" /\ sg = {})
  /\ stage = "signed"
  /\ t < DeliverBy \/ Bug = "1b"
  /\ stage' = "delivered" /\ kOK' = k /\ wOK' = w /\ file' = TRUE /\ vHas' = (Reviewer = "opens")
  /\ hDel' = TRUE /\ hEndT' = EndMark("delivered")
  /\ UNCHANGED <<t, pHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw, hCondT, hRW>>

CancelStep(sg) ==
  /\ Cancel # "none" /\ sg = {Cancel}
  /\ stage = "signed" /\ t < DeliverBy
  /\ stage' = "ended" /\ hEndT' = EndMark("ended")
  /\ UNCHANGED <<t, kOK, wOK, file, vHas, pHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                 hDel, hCondT, hRW>>

MeetCondCan ==
  /\ stage = "delivered" /\ t < ConditionBy
  /\ IF Cond = "approval" THEN dec = "ok" ELSE t >= CondDate

MeetCond(sg) ==
  /\ Cond = "approval" => sg = {"V"}
  /\ MeetCondCan
  /\ stage' = "met" /\ kEnd' = t + KeyWindow
  /\ hCondT' = IF hCondT < 0 /\ hDel /\ t < ConditionBy
                  /\ (IF Cond = "approval" THEN dec = "ok" /\ "V" \in sg ELSE t >= CondDate)
               THEN t ELSE hCondT
  /\ hEndT' = EndMark("met")
  /\ UNCHANGED <<t, kOK, wOK, file, vHas, pHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, sealX, rw, hDel, hRW>>

ReleaseCan(k) ==
  /\ stage = "met" /\ t < kEnd
  /\ k = "c" \/ Bug = "4c"
  /\ (k = "c" /\ pub) \/ (k = "x" /\ "junk" \in Env)

Release(k) ==
  /\ ReleaseCan(k)
  /\ given' = k /\ stage' = "released" /\ hEndT' = EndMark("released")
  /\ UNCHANGED <<t, kOK, wOK, file, vHas, pHas, chk, dec, pub, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                 hDel, hCondT, hRW>>

\* The three ways the terms end without a release, once a time has passed.
NoDeliveryCan  == Bug # "2a" /\ stage = "signed" /\ (t >= DeliverBy \/ Bug = "2c")
NoConditionCan == stage = "delivered" /\ t >= ConditionBy
NoKeyCan       == stage = "met" /\ t >= kEnd
EndCan         == NoDeliveryCan \/ NoConditionCan \/ NoKeyCan

EndedBy(who) ==
  /\ Trigger = "party" => who \in {"S", "R"}
  /\ EndCan
  /\ stage' = "ended" /\ hEndT' = EndMark("ended")
  /\ given' = IF Bug = "3c" /\ stage = "signed" THEN "c" ELSE given
  /\ UNCHANGED <<t, kOK, wOK, file, vHas, pHas, chk, dec, pub, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                 hDel, hCondT, hRW>>

Longer(sg) ==
  /\ sg = {"S", "R"}
  /\ Final /\ hEndT >= 0 /\ t < hEndT + rw /\ rw = Retention
  /\ rw' = Min(rw + 1, Retention + 2)
  /\ hRW' = IF {"S", "R"} \subseteq sg THEN Min(hRW + 1, Retention + 2) ELSE hRW
  /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd,
                 hDel, hCondT, hEndT>>

(* ------------- the reviewer, the key holder, the recipient, the store ------------- *)

VCheck ==
  /\ "slim" \notin Env
  /\ stage = "delivered" /\ chk = "-" /\ (vHas \/ Reviewer = "proofs")
  /\ chk' = IF (kOK /\ wOK) \/ Bug = "4b" THEN "pass" ELSE "fail"
  /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, dec, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                 hDel, hCondT, hEndT, hRW>>

VDecide(d) ==
  /\ "slim" \notin Env
  /\ stage = "delivered" /\ dec = "-"
  /\ chk = (IF d = "ok" THEN "pass" ELSE "fail")
  /\ dec' = d
  /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, chk, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                 hDel, hCondT, hEndT, hRW>>

ShowKey ==
  /\ stage = "met" /\ ~pub
  /\ t < kEnd \/ Bug = "3b"
  /\ pub' = TRUE
  /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, chk, dec, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                 hDel, hCondT, hEndT, hRW>>

ROpen ==
  /\ (pub \/ given = "c") /\ kOK /\ wOK /\ file /\ ~rCopy
  /\ rCopy' = TRUE
  /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, chk, dec, pub, given, rBad, leakR, leakX, sealX, kEnd, rw,
                 hDel, hCondT, hEndT, hRW>>

VEraseCan == Bug # "3d" /\ "keep" \notin Env /\ Final /\ vHas /\ hEndT >= 0 /\ t >= hEndT + Keep
VErase ==
  /\ VEraseCan
  /\ vHas' = FALSE
  /\ UNCHANGED <<stage, t, kOK, wOK, file, pHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                 hDel, hCondT, hEndT, hRW>>

StoreEraseCan ==
  /\ Bug # "5b" /\ "storekeep" \notin Env /\ Final /\ file
  /\ (hEndT >= 0 /\ t >= hEndT + rw) \/ Bug = "5a"
StoreErase ==
  /\ StoreEraseCan
  /\ file' = FALSE
  /\ UNCHANGED <<stage, t, kOK, wOK, vHas, pHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                 hDel, hCondT, hEndT, hRW>>

(* --------------------- what others do when they misbehave --------------------- *)

Misbehave ==
  \/ /\ "sealp" \in Env /\ hDel /\ ~pHas /\ pHas' = TRUE
     /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                    hDel, hCondT, hEndT, hRW>>
  \/ /\ "sealx" \in Env /\ hDel /\ ~sealX /\ sealX' = TRUE
     /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, kEnd, rw,
                    hDel, hCondT, hEndT, hRW>>
  \/ /\ "leakr" \in Env /\ vHas /\ ~leakR /\ leakR' = TRUE
     /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, chk, dec, pub, given, rCopy, rBad, leakX, sealX, kEnd, rw,
                    hDel, hCondT, hEndT, hRW>>
  \/ /\ "leakx" \in Env /\ vHas /\ ~leakX /\ leakX' = TRUE
     /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, chk, dec, pub, given, rCopy, rBad, leakR, sealX, kEnd, rw,
                    hDel, hCondT, hEndT, hRW>>
  \/ /\ stage = "delivered" /\ dec = "-"
     /\ \/ "nocheck" \in Env /\ ~(kOK /\ wOK) /\ dec' = "ok"
        \/ "signany" \in Env /\ dec' \in {"ok", "no"}
     /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, chk, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                    hDel, hCondT, hEndT, hRW>>
  \/ /\ ~pub
     /\ \/ "early" \in Env /\ stage = "delivered"
        \/ "latekey" \in Env /\ stage = "met" /\ t >= kEnd
        \/ "afterend" \in Env /\ stage = "ended" /\ hDel
     /\ pub' = TRUE
     /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, chk, dec, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                    hDel, hCondT, hEndT, hRW>>
  \/ /\ "usebad" \in Env /\ pub /\ kOK /\ ~wOK /\ file /\ ~rBad /\ rBad' = TRUE
     /\ UNCHANGED <<stage, t, kOK, wOK, file, vHas, pHas, chk, dec, pub, given, rCopy, leakR, leakX, sealX, kEnd, rw,
                    hDel, hCondT, hEndT, hRW>>
  \/ /\ "storeearly" \in Env /\ file /\ ~(hEndT >= 0 /\ t >= hEndT + rw) /\ file' = FALSE
     /\ UNCHANGED <<stage, t, kOK, wOK, vHas, pHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                    hDel, hCondT, hEndT, hRW>>

(* --------------------------------- the clock --------------------------------- *)

\* A step that is due is taken before the clock moves on.
Urgent ==
  \/ Cond = "date" /\ MeetCondCan
  \/ "late" \notin Env /\ \E k \in {"c", "x"} : ReleaseCan(k)
  \/ "idle" \notin Env /\ EndCan
  \/ VEraseCan \/ StoreEraseCan

Tick ==
  /\ t < MaxTime /\ ~Urgent
  /\ t' = t + 1
  /\ UNCHANGED <<stage, kOK, wOK, file, vHas, pHas, chk, dec, pub, given, rCopy, rBad, leakR, leakX, sealX, kEnd, rw,
                 hDel, hCondT, hEndT, hRW>>

EndIt     == \E who \in Accounts : EndedBy(who)
SettingDue == (\E sg \in Signers : MeetCond(sg)) \/ (\E k \in {"c", "x"} : Release(k))

Next ==
  \/ \E sg \in Signers, k, w \in BOOLEAN : Deliver(sg, k, w)
  \/ \E sg \in Signers : CancelStep(sg) \/ MeetCond(sg) \/ Longer(sg)
  \/ \E k \in {"c", "x"} : Release(k)
  \/ EndIt
  \/ VCheck \/ (\E d \in {"ok", "no"} : VDecide(d)) \/ ShowKey \/ ROpen \/ VErase \/ StoreErase
  \/ Misbehave
  \/ Tick

Spec == Init /\ [][Next]_vars

\* The clock moves, and what is due is done: the condition and the key by the setting, the erasing by those who erase.
Fair == WF_vars(Tick) /\ WF_vars(SettingDue) /\ WF_vars(VErase) /\ WF_vars(StoreErase)

\* With someone who sends the step that ends the terms once it is due,
LiveSpec == Spec /\ Fair /\ WF_vars(EndIt)
\* and without anyone who does.
IdleSpec == Spec /\ Fair

(* ================================ the laws =============================== *)

Time == IF hCondT >= 0 THEN hCondT + KeyWindow ELSE IF hDel THEN ConditionBy ELSE DeliverBy

(* Law 1. Only the sender and the recipient set the terms.                   *)

\* 1a. The setting cannot apply a step, or change the terms, without the signature of the one the terms name for it.
L1a == [][ /\ \A sg \in Signers : (\E k, w \in BOOLEAN : Deliver(sg, k, w)) => {"S"} \subseteq sg
           /\ \A sg \in Signers : CancelStep(sg) => {Cancel} \subseteq sg
           /\ \A sg \in Signers : (MeetCond(sg) /\ Cond = "approval") => {"V"} \subseteq sg
           /\ \A sg \in Signers : Longer(sg) => {"S", "R"} \subseteq sg ]_vars

\* 1b. The setting cannot apply anyone's step after the time the terms give for it, or after the terms have ended.
L1b == [][ /\ ((\E sg \in Signers, k, w \in BOOLEAN : Deliver(sg, k, w)) \/ (\E sg \in Signers : CancelStep(sg)))
                 => t < DeliverBy
           /\ (\E sg \in Signers : MeetCond(sg)) => t < ConditionBy
           /\ ((\E k \in {"c", "x"} : Release(k)) /\ hCondT >= 0) => t < hCondT + KeyWindow
           /\ (\E sg \in Signers : Longer(sg)) => (hEndT >= 0 /\ t < hEndT + hRW)
           /\ Final => stage' = stage ]_vars

(* Law 2. Nobody can stall the terms, or cut them short.                     *)

\* 2a. The setting cannot keep terms open once their time has passed:
\*     it cannot refuse the sender or the recipient who ends them.
L2a == (~Final /\ t >= Time) => \A w \in {"S", "R"} : ENABLED (EndedBy(w) /\ stage' = "ended")

\* 2b. The setting cannot refuse a step that the terms give someone, in its time,
\*     and cannot apply it and leave it undone.
L2b ==
  /\ (~Final /\ ~hDel /\ t < DeliverBy) =>
       /\ \E k, w \in BOOLEAN : ENABLED (Deliver({"S"}, k, w) /\ stage' = "delivered" /\ hDel' /\ file')
       /\ Cancel # "none" => ENABLED (CancelStep({Cancel}) /\ stage' = "ended")
  /\ (~Final /\ hDel /\ hCondT < 0 /\ t < ConditionBy) =>
       IF Cond = "approval"
       THEN dec = "ok" => ENABLED (MeetCond({"V"}) /\ stage' = "met")
       ELSE t >= CondDate => ENABLED (MeetCond({}) /\ stage' = "met")
  /\ (~Final /\ hCondT >= 0 /\ t < hCondT + KeyWindow /\ pub) =>
       ENABLED (Release("c") /\ stage' = "released" /\ given' = "c")
  /\ (hEndT >= 0 /\ t < hEndT + hRW /\ hRW = Retention) =>
       ENABLED (Longer({"S", "R"}) /\ rw' = rw + 1)

\* 2c. The setting cannot end terms without a release before their time has passed,
\*     unless the one the terms name ends them.
L2c == [][ (stage' = "ended" /\ stage # "ended") =>
             \/ t >= Time
             \/ (\E sg \in Signers : CancelStep(sg) /\ {Cancel} \subseteq sg) /\ ~hDel ]_vars

(* Law 3. Only those the terms name open the work, each in its time.         *)

RecipientOpens == leakR \/ rCopy \/ ((pub \/ given = "c") /\ kOK /\ wOK /\ file)
OutsiderOpens  == leakX \/ sealX \/ pHas \/ (Reviewer = "proofs" /\ vHas)

\* 3a. Nobody can open the work unless the terms say that one may.
L3a == ~OutsiderOpens

\* 3b. The recipient cannot open the work unless the condition in the terms was met.
\*     The recipient can never open it when the terms end without a release.
L3b == RecipientOpens => (hCondT >= 0 /\ stage # "ended")

\* 3c. The setting cannot release the recipient's key before the condition in the terms is met.
L3c == [][ (given' # "-" /\ given = "-") => hCondT' >= 0 ]_vars

\* 3d. A reviewer cannot keep the work, or a key that opens it, after the time the terms give it.
L3d == ~(vHas /\ hEndT >= 0 /\ t > hEndT + Keep)

(* Law 4. Every reader opens the same work.                                  *)

\* 4a. A reader cannot use work that does not match what the sender committed.
L4a == ~(rBad \/ (rCopy /\ ~wOK))

\* 4b. A reviewer cannot approve work before its key check has passed.
L4b == [][ (dec' = "ok" /\ dec # "ok") => (kOK /\ wOK) ]_vars

\* 4c. The setting cannot give the recipient any key but the one the sender committed.
L4c == given \in {"-", "c"}

(* Law 5. The store keeps the encrypted work for the window, and no longer.  *)

\* 5a. The store cannot withhold the encrypted work from anyone who asks, until the retention window ends.
L5a == ~(hDel /\ ~file /\ ~(hEndT >= 0 /\ t >= hEndT + hRW))

\* 5b. The store cannot keep the encrypted work after the retention window ends, unless both signed a longer one.
L5b == ~(file /\ hEndT >= 0 /\ t > hEndT + hRW)

(* Every set of terms ends. This is the one law that is not a cannot.        *)
\* When the step that ends them is sent as soon as it is due, no terms are open after the last time.
EndsByLastTime == t > LastTime => Final
\* It rests on someone sending that step: true in LiveSpec, false in IdleSpec.
EveryTermsEnd == ~Final ~> Final

(* ============================ what can happen ============================ *)
NeverReleased      == stage # "released"
NeverEndedWithout  == stage # "ended"
NeverOpened        == ~rCopy
NeverDeclined      == dec # "no"
NeverLonger        == rw = Retention
NeverErased        == ~(hDel /\ ~file)
NeverReviewerDone  == ~(hDel /\ Final /\ ~vHas /\ Reviewer = "opens")
=============================================================================
