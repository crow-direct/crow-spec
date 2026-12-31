-------------------------------- MODULE Hold --------------------------------
(* One deal: a buyer and a seller exchange work for a payment that a        *)
(* program holds.                                                           *)
(*                                                                          *)
(* The deal starts funded. The seller delivers locked work. The buyer       *)
(* accepts, or the adjudicator decides: an accept makes the seller's key    *)
(* due, a reject starts a grace period in which the buyer may still accept. *)
(* When the key is handed in, the program gives it to the buyer and pays    *)
(* the seller in the same step. The two can sign a split, with or without   *)
(* the key. When a date the two signed has passed, the buyer or the seller  *)
(* ends the deal and the program refunds the buyer. B is the buyer, S the   *)
(* seller, J the adjudicator.                                               *)
(*                                                                          *)
(* The stages: "funded", "delivered", "rejected", "keydue", and the four    *)
(* endings "released", "refunded", "split", "replaced" (by new terms).      *)
(*                                                                          *)
(* The payment is 2 units and a split gives each one unit. The work is      *)
(* "good" or "edge": for edge work the verdict depends on the panel drawn.  *)
(*                                                                          *)
(* The clock runs from 0 to MaxTime. A step that is due is taken before the *)
(* clock moves on.                                                          *)
(*                                                                          *)
(* Env = {} means everyone follows the rules. A name in Env switches on one *)
(* misbehaviour of someone other than the program. Bug = "none" is the      *)
(* protocol. Any other value breaks one law on purpose, so that the test of *)
(* that law is shown to bite (formal/hold/broken/).                         *)
EXTENDS Integers

CONSTANTS
  CancelBy,   \* who may end the deal alone before any delivery: "S", "B" or "none"
  FeeRule,    \* the adjudicator earns the fee by a "decision" that is applied, or "always"
  FeeAt,      \* the fee is paid at the "moment" of the decision, or at the "end" of the deal
  Trigger,    \* who may end a deal whose date has passed: "any", or a "party"
  Grace,      \* how long after a reject the buyer may still accept
  Env,
  Bug

Price     == 2
DeliverBy == 1
DecideBy  == 2
KeyWindow == 1
LastDate  == IF Grace = 2 THEN 3 ELSE 2
MaxTime   == LastDate + 1

VARIABLES
  stage, t,
  held, toS, toB, toX,   \* the payment: held by the program, paid to the seller, to the buyer, to anyone else
  fee,                   \* the fee: "held", or paid to the "adjudicator" or back to the "buyer"
  kd,                    \* why the seller's key is due: "-", "acc" or "spl"
  gEnd, kEnd,            \* when the grace period and the key window end
  given,                 \* the key the program gave the buyer: "-", "c" (the seller's committed key) or "x" (another)
  pub,                   \* the seller's key was handed in
  q,                     \* the work: "-", "good" or "edge"
  kOK,                   \* the buyer's key opens the work
  locked, file,          \* the work is locked; the seller's store has the locked work
  jOpen,                 \* the adjudicator can open the work
  draw,                  \* the panel that was drawn: "-", "a" or "b"
  v, dec,                \* the adjudicator's verdict, and the decision it signed: "-", "acc" or "rej"
  rules,                 \* the rules that decision names: "ok" (the signed ones) or "other"
  leakB, leakX,          \* the work reached the buyer, or someone outside, by another way
  \* The test's own record:
  hAcc,                  \* who accepted: "-", "B" or "J"
  hSpl, hBoth, hSplK,    \* a split was applied; both signed it; it releases the key
  hJdec,                 \* a decision of the adjudicator was applied
  hDel,                  \* a delivery was made
  hRejT, hKT,            \* when a reject was applied, when the key became due; -1 before
  hDrawBy                \* who made the draw: "-", "chance", or an account

money  == <<held, toS, toB, toX>>
keyv   == <<kd, gEnd, kEnd, given, pub>>
workv  == <<q, kOK, locked, file, jOpen>>
judgev == <<draw, v, dec, rules>>
leaks  == <<leakB, leakX>>
hist   == <<hAcc, hSpl, hBoth, hSplK, hJdec, hDel, hRejT, hKT, hDrawBy>>
vars   == <<stage, t, money, fee, keyv, workv, judgev, leaks, hist>>

Signers  == SUBSET {"B", "S", "J"}
Accounts == {"B", "S", "J", "X"}        \* X is anyone else
FinalS   == {"released", "refunded", "split", "replaced"}
Final    == stage \in FinalS
Ended    == Final /\ stage # "replaced"
Verdict(work, panel) == IF work = "good" \/ panel = "a" THEN "acc" ELSE "rej"

Init ==
  /\ stage = "funded" /\ t = 0 /\ held = Price /\ toS = 0 /\ toB = 0 /\ toX = 0 /\ fee = "held"
  /\ kd = "-" /\ gEnd = 0 /\ kEnd = 0 /\ given = "-" /\ pub = FALSE
  /\ q = "-" /\ kOK = TRUE /\ locked = TRUE /\ file = FALSE /\ jOpen = FALSE
  /\ draw = "-" /\ v = "-" /\ dec = "-" /\ rules = "ok" /\ leakB = FALSE /\ leakX = FALSE
  /\ hAcc = "-" /\ hSpl = FALSE /\ hBoth = FALSE /\ hSplK = FALSE /\ hJdec = FALSE /\ hDel = FALSE
  /\ hRejT = -1 /\ hKT = -1 /\ hDrawBy = "-"

(* ------------------------------ the program ------------------------------ *)

\* Where the fee goes when the deal ends, if the program still holds it.
FeeAtEnd == IF fee # "held" THEN fee
            ELSE IF FeeRule = "always" THEN "adjudicator"
            ELSE IF FeeAt = "end" /\ hJdec THEN "adjudicator"
            ELSE "buyer"
FeeAtDecision == IF FeeAt = "moment" THEN "adjudicator" ELSE fee

Deliver(sg, work, k) ==
  /\ Bug # "2b"
  /\ sg = {"S"} \/ (Bug = "1a" /\ sg = {})
  /\ stage = "funded"
  /\ t < DeliverBy \/ Bug = "1b"
  /\ stage' = "delivered" /\ q' = work /\ kOK' = k /\ locked' = TRUE /\ jOpen' = TRUE
  /\ file' = (IF Bug = "4d" THEN file ELSE TRUE)
  /\ fee' = (IF Bug = "3b" THEN "buyer" ELSE fee)
  /\ hDel' = TRUE
  /\ UNCHANGED <<t, money, keyv, judgev, leaks, hAcc, hSpl, hBoth, hSplK, hJdec, hRejT, hKT, hDrawBy>>

CancelStep(sg) ==
  /\ CancelBy # "none" /\ sg = {CancelBy}
  /\ stage = "funded" /\ t < DeliverBy
  /\ toB' = toB + held /\ held' = 0 /\ stage' = "refunded"
  /\ fee' = (IF Bug = "3a" THEN fee ELSE FeeAtEnd)
  /\ UNCHANGED <<t, toS, toX, keyv, workv, judgev, leaks, hist>>

Replace(sg) ==
  /\ sg = {"B", "S"}
  /\ stage = "funded"
  /\ stage' = "replaced"
  /\ UNCHANGED <<t, money, fee, keyv, workv, judgev, leaks, hist>>

InGrace == stage # "rejected" \/ t < gEnd

AcceptB(sg) ==
  /\ sg = {"B"}
  /\ stage \in {"delivered", "rejected"}
  /\ stage # "delivered" \/ t < DecideBy
  /\ InGrace
  /\ stage' = "keydue" /\ kd' = "acc"
  /\ kEnd' = (IF Bug = "3e" THEN kEnd ELSE t + KeyWindow)
  /\ hAcc' = "B" /\ hKT' = t
  /\ UNCHANGED <<t, money, fee, gEnd, given, pub, workv, judgev, leaks, hSpl, hBoth, hSplK, hJdec, hDel, hRejT, hDrawBy>>

SplitNoKey(sg) ==
  /\ sg = {"B", "S"}
  /\ stage \in {"funded", "delivered", "rejected"} /\ InGrace
  /\ toS' = toS + 1 /\ toB' = toB + 1 /\ held' = 0 /\ stage' = "split" /\ fee' = FeeAtEnd
  /\ hSpl' = TRUE /\ hBoth' = (hBoth \/ {"B", "S"} \subseteq sg)
  /\ UNCHANGED <<t, toX, keyv, workv, judgev, leaks, hAcc, hSplK, hJdec, hDel, hRejT, hKT, hDrawBy>>

SplitKey(sg) ==
  /\ sg = {"B", "S"}
  /\ stage \in {"delivered", "rejected"} /\ InGrace
  /\ stage' = "keydue" /\ kd' = "spl" /\ kEnd' = t + KeyWindow
  /\ hSpl' = TRUE /\ hSplK' = TRUE /\ hKT' = t /\ hBoth' = (hBoth \/ {"B", "S"} \subseteq sg)
  /\ UNCHANGED <<t, money, fee, gEnd, given, pub, workv, judgev, leaks, hAcc, hJdec, hDel, hRejT, hDrawBy>>

ApplyAccept(sg) ==
  /\ sg = {"J"}
  /\ stage = "delivered" /\ t < DecideBy /\ rules = "ok"
  /\ dec = "acc" \/ Bug = "5c"
  /\ stage' = "keydue" /\ kd' = "acc" /\ kEnd' = t + KeyWindow /\ fee' = FeeAtDecision
  /\ hAcc' = "J" /\ hJdec' = TRUE /\ hKT' = t
  /\ UNCHANGED <<t, money, gEnd, given, pub, workv, judgev, leaks, hSpl, hBoth, hSplK, hDel, hRejT, hDrawBy>>

ApplyReject(sg) ==
  /\ sg = {"J"}
  /\ stage = "delivered" /\ t < DecideBy /\ rules = "ok" /\ dec = "rej"
  /\ stage' = "rejected" /\ gEnd' = t + Grace /\ fee' = FeeAtDecision
  /\ hJdec' = TRUE /\ hRejT' = t
  /\ UNCHANGED <<t, money, kd, kEnd, given, pub, workv, judgev, leaks, hAcc, hSpl, hBoth, hSplK, hDel, hKT, hDrawBy>>

\* The key step: the program gives the buyer the key and pays, in one step.
KeyCan(k, why) ==
  /\ stage = "keydue" /\ t < kEnd
  /\ kd = why \/ (Bug = "3d" /\ why = "acc")
  /\ k = "c" \/ (Bug = "3c" /\ why = "acc")
  /\ (k = "c" /\ pub) \/ (k = "x" /\ "junk" \in Env)

ApplyKeyAcc(k) ==
  /\ KeyCan(k, "acc")
  /\ given' = k /\ toS' = toS + held /\ held' = 0 /\ stage' = "released" /\ fee' = FeeAtEnd
  /\ UNCHANGED <<t, toB, toX, kd, gEnd, kEnd, pub, workv, judgev, leaks, hist>>

ApplyKeySpl(k) ==
  /\ KeyCan(k, "spl")
  /\ given' = k /\ toS' = toS + 1 /\ toB' = toB + 1 /\ held' = 0 /\ stage' = "split" /\ fee' = FeeAtEnd
  /\ UNCHANGED <<t, toX, kd, gEnd, kEnd, pub, workv, judgev, leaks, hist>>

\* The four ways a deal ends with a refund, once a date has passed.
EndCan ==
  \/ Bug # "2a" /\ stage = "funded" /\ t >= DeliverBy
  \/ stage = "delivered" /\ t >= DecideBy
  \/ stage = "rejected" /\ t >= gEnd
  \/ stage = "keydue" /\ t >= kEnd

EndedBy(who) ==
  /\ Trigger = "party" => who \in {"B", "S"}
  /\ EndCan
  /\ toB' = toB + held /\ held' = 0 /\ stage' = "refunded" /\ fee' = FeeAtEnd
  /\ UNCHANGED <<t, toS, toX, keyv, workv, judgev, leaks, hist>>

(* -------------- chance, the adjudicator and the key holder -------------- *)

DrawBy(who, d) ==
  /\ "slim" \notin Env
  /\ who = (IF Bug = "5b" THEN "B" ELSE "chance")
  /\ stage = "delivered"
  /\ draw = "-" \/ Bug = "5a"
  /\ draw' = d /\ hDrawBy' = who
  /\ UNCHANGED <<stage, t, money, fee, keyv, workv, v, dec, rules, leaks, hAcc, hSpl, hBoth, hSplK, hJdec, hDel, hRejT, hKT>>

Decide ==
  /\ "slim" \notin Env
  /\ stage = "delivered" /\ v = "-" /\ jOpen
  /\ \/ (kOK \/ Bug = "4c") /\ draw # "-" /\ v' = Verdict(q, draw)
     \/ ~kOK /\ v' = "rej"
  /\ UNCHANGED <<stage, t, money, fee, keyv, workv, draw, dec, rules, leaks, hist>>

Sign ==
  /\ "slim" \notin Env
  /\ stage = "delivered" /\ v # "-" /\ dec = "-"
  /\ dec' = v
  /\ UNCHANGED <<stage, t, money, fee, keyv, workv, draw, v, rules, leaks, hist>>

HandIn ==
  /\ stage = "keydue" /\ ~pub
  /\ t < kEnd \/ Bug = "4a"
  /\ pub' = TRUE
  /\ UNCHANGED <<stage, t, money, fee, kd, gEnd, kEnd, given, workv, judgev, leaks, hist>>

Erase ==
  /\ "slim" \notin Env /\ "keep" \notin Env
  /\ Final /\ jOpen
  /\ jOpen' = FALSE
  /\ UNCHANGED <<stage, t, money, fee, keyv, q, kOK, locked, file, judgev, leaks, hist>>

(* --------------------- what others do when they misbehave --------------------- *)

Misbehave ==
  \/ /\ "signany" \in Env /\ stage = "delivered" /\ dec = "-"
     /\ dec' \in {"acc", "rej"} /\ rules' \in {"ok", "other"}
     /\ UNCHANGED <<stage, t, money, fee, keyv, workv, draw, v, leaks, hist>>
  \/ /\ "pickdraw" \in Env /\ stage = "delivered" /\ draw = "-"
     /\ draw' \in {"a", "b"} /\ hDrawBy' = "J"
     /\ UNCHANGED <<stage, t, money, fee, keyv, workv, v, dec, rules, leaks, hAcc, hSpl, hBoth, hSplK, hJdec, hDel, hRejT, hKT>>
  \/ /\ "redraw" \in Env /\ stage = "delivered" /\ draw # "-" /\ dec = "-"
     /\ draw' = "-" /\ v' = "-" /\ hDrawBy' = "-"
     /\ UNCHANGED <<stage, t, money, fee, keyv, workv, dec, rules, leaks, hAcc, hSpl, hBoth, hSplK, hJdec, hDel, hRejT, hKT>>
  \/ /\ "nokeycheck" \in Env /\ stage = "delivered" /\ v = "-" /\ ~kOK /\ draw # "-"
     /\ v' = Verdict(q, draw)
     /\ UNCHANGED <<stage, t, money, fee, keyv, workv, draw, dec, rules, leaks, hist>>
  \/ /\ "leakb" \in Env /\ jOpen /\ ~leakB /\ leakB' = TRUE
     /\ UNCHANGED <<stage, t, money, fee, keyv, workv, judgev, leakX, hist>>
  \/ /\ "leakx" \in Env /\ jOpen /\ ~leakX /\ leakX' = TRUE
     /\ UNCHANGED <<stage, t, money, fee, keyv, workv, judgev, leakB, hist>>
  \/ /\ ~pub
     /\ \/ "early" \in Env /\ stage \in {"delivered", "rejected"}
        \/ "latehand" \in Env /\ stage = "keydue" /\ t >= kEnd
     /\ pub' = TRUE
     /\ UNCHANGED <<stage, t, money, fee, kd, gEnd, kEnd, given, workv, judgev, leaks, hist>>
  \/ /\ "store" \in Env /\ file /\ stage # "funded" /\ file' = FALSE
     /\ UNCHANGED <<stage, t, money, fee, keyv, q, kOK, locked, jOpen, judgev, leaks, hist>>

(* --------------------------------- the clock --------------------------------- *)

Urgent ==
  \/ "late" \notin Env /\ \E k \in {"c", "x"} : KeyCan(k, "acc") \/ KeyCan(k, "spl")
  \/ "idle" \notin Env /\ EndCan

Tick ==
  /\ t < MaxTime /\ ~Final /\ ~Urgent
  /\ t' = t + 1
  /\ UNCHANGED <<stage, money, fee, keyv, workv, judgev, leaks, hist>>

EndIt   == \E who \in Accounts : EndedBy(who)
KeyStep == \E k \in {"c", "x"} : ApplyKeyAcc(k) \/ ApplyKeySpl(k)

Next ==
  \/ \E sg \in Signers, work \in {"good", "edge"}, k \in BOOLEAN : Deliver(sg, work, k)
  \/ \E sg \in Signers : \/ CancelStep(sg) \/ Replace(sg) \/ AcceptB(sg) \/ SplitNoKey(sg) \/ SplitKey(sg)
                         \/ ApplyAccept(sg) \/ ApplyReject(sg)
  \/ KeyStep \/ EndIt
  \/ \E who \in {"chance", "B"}, d \in {"a", "b"} : DrawBy(who, d)
  \/ Decide \/ Sign \/ HandIn \/ Erase
  \/ Misbehave
  \/ Tick

Spec == Init /\ [][Next]_vars

\* The clock moves, and a key that was handed in is applied.
Fair == WF_vars(Tick) /\ WF_vars(KeyStep)
\* With someone who sends the step that ends the deal once its date has passed,
LiveSpec == Spec /\ Fair /\ WF_vars(EndIt)
\* and without anyone who does.
IdleSpec == Spec /\ Fair

(* ================================ the laws =============================== *)

\* The date that is due: the buyer or the seller may end the deal from then on.
Date == IF hKT >= 0 THEN hKT + KeyWindow
        ELSE IF hRejT >= 0 THEN hRejT + Grace
        ELSE IF hDel THEN DecideBy ELSE DeliverBy

(* Law 1. Only the buyer and the seller set the deal.                        *)

\* 1a. The program cannot take a step, or change the terms, without the signature of the one the terms name for it.
L1a == [][ /\ \A sg \in Signers : (\E work \in {"good", "edge"}, k \in BOOLEAN : Deliver(sg, work, k)) => {"S"} \subseteq sg
           /\ \A sg \in Signers : CancelStep(sg) => {CancelBy} \subseteq sg
           /\ \A sg \in Signers : (Replace(sg) \/ SplitNoKey(sg) \/ SplitKey(sg)) => {"B", "S"} \subseteq sg
           /\ \A sg \in Signers : AcceptB(sg) => {"B"} \subseteq sg
           /\ \A sg \in Signers : (ApplyAccept(sg) \/ ApplyReject(sg)) => {"J"} \subseteq sg ]_vars

\* 1b. The program cannot take anyone's step after the date the two signed for it.
L1b == [][ /\ ((\E sg \in Signers, work \in {"good", "edge"}, k \in BOOLEAN : Deliver(sg, work, k))
                 \/ (\E sg \in Signers : CancelStep(sg))) => t < DeliverBy
           /\ (\E sg \in Signers : AcceptB(sg)) => t < (IF hRejT >= 0 THEN hRejT + Grace ELSE DecideBy)
           /\ (\E sg \in Signers : ApplyAccept(sg) \/ ApplyReject(sg)) => t < DecideBy
           /\ KeyStep => (hKT >= 0 /\ t < hKT + KeyWindow) ]_vars

(* Law 2. Nobody can stall the deal.                                         *)

\* 2a. The program cannot keep a deal open once its date has passed:
\*     it cannot refuse the buyer or the seller who ends it.
L2a == (~Final /\ t >= Date) =>
         \A w \in {"B", "S"} : ENABLED (EndedBy(w) /\ stage' = "refunded" /\ toB' = Price)

\* 2b. The program cannot refuse a step that the terms give someone, in its time,
\*     and cannot take it and leave it undone.
OpenDeal  == ~Final /\ held = Price
Funded    == OpenDeal /\ ~hDel /\ hKT < 0 /\ hRejT < 0
Delivered == OpenDeal /\ hDel /\ hRejT < 0 /\ hKT < 0
Rejected  == OpenDeal /\ hRejT >= 0 /\ hKT < 0
KeyIsDue  == OpenDeal /\ hKT >= 0
L2b ==
  /\ (Funded /\ t < DeliverBy) =>
       /\ \E work \in {"good", "edge"}, k \in BOOLEAN : ENABLED (Deliver({"S"}, work, k) /\ stage' = "delivered" /\ hDel')
       /\ CancelBy # "none" => ENABLED (CancelStep({CancelBy}) /\ stage' = "refunded" /\ toB' = Price)
  /\ ((Delivered /\ t < DecideBy) \/ (Rejected /\ t < hRejT + Grace)) =>
       ENABLED (AcceptB({"B"}) /\ stage' = "keydue")
  /\ (Delivered /\ t < DecideBy /\ rules = "ok" /\ dec = "acc") => ENABLED (ApplyAccept({"J"}) /\ stage' = "keydue")
  /\ (Delivered /\ t < DecideBy /\ rules = "ok" /\ dec = "rej") => ENABLED (ApplyReject({"J"}) /\ stage' = "rejected")
  /\ (KeyIsDue /\ t < hKT + KeyWindow /\ pub /\ hSplK) =>
       ENABLED (ApplyKeySpl("c") /\ stage' = "split" /\ toS' = 1 /\ toB' = 1 /\ given' = "c")
  /\ (KeyIsDue /\ t < hKT + KeyWindow /\ pub /\ ~hSplK) =>
       ENABLED (ApplyKeyAcc("c") /\ stage' = "released" /\ toS' = Price /\ given' = "c")
  /\ (Funded \/ Delivered \/ (Rejected /\ t < hRejT + Grace)) =>
       /\ ENABLED (SplitNoKey({"B", "S"}) /\ stage' = "split" /\ toS' = 1 /\ toB' = 1)
       /\ ~Funded => ENABLED (SplitKey({"B", "S"}) /\ stage' = "keydue")

(* Law 3. The program pays out once: to the seller with the key, to both as  *)
(* they split it, or back to the buyer.                                      *)

\* 3a. The program cannot lose, keep or create any of the payment or the fee,
\*     or pay any of it to someone the terms do not name for it.
Earned == FeeRule = "always" \/ hJdec
L3a == /\ held + toS + toB + toX = Price /\ toX = 0 /\ (Ended => held = 0)
       /\ fee \in {"held", "adjudicator", "buyer"} /\ (Ended => fee # "held")
       /\ stage = "replaced" => (held = Price /\ fee = "held")
       /\ fee = "adjudicator" => Earned
       /\ ~(fee = "buyer" /\ FeeRule = "always")
       /\ (Ended /\ Earned) => fee = "adjudicator"

\* 3b. The program cannot move the payment or the fee a second time, or change a deal that has ended.
L3b == [][ /\ (<<toS', toB', toX'>> # <<toS, toB, toX>>) =>
                (held = Price /\ held' = 0 /\ toS' >= toS /\ toB' >= toB /\ toX' >= toX)
           /\ Final => (stage' = stage /\ <<toS', toB', toX'>> = <<toS, toB, toX>> /\ held' = held /\ given' = given)
           /\ fee' # fee => fee = "held" ]_vars

\* 3c. The program cannot pay the seller except for work that the buyer or the adjudicator accepted,
\*     and only at the moment it gives the buyer the seller's key to that work.
L3c == [][ toS' > toS => (hSpl' \/ (hAcc' # "-" /\ given = "-" /\ given' = "c")) ]_vars
\*     It cannot give that key at any other moment, unless both signed a split that releases it.
L3cKey == /\ given # "-" => (toS = Price \/ (hSplK /\ toS > 0 /\ toB > 0))
          /\ given \in {"-", "c"}

\* 3d. The program cannot divide the payment except as both signed.
L3d == ~(toS > 0 /\ toB > 0 /\ ~hBoth) /\ ~(hSpl /\ toS = Price)

\* 3e. The program cannot refund the buyer before a date the two signed has passed,
\*     unless the one the terms name ends the deal.
L3e == [][ (toB' > toB /\ ~(\E sg \in Signers : SplitNoKey(sg)) /\ ~(\E k \in {"c", "x"} : ApplyKeySpl(k))) =>
             \/ t >= Date
             \/ (\E sg \in Signers : CancelStep(sg) /\ {CancelBy} \subseteq sg) /\ ~hDel ]_vars

(* Law 4. Nobody opens the work early.                                       *)

BuyerOpens    == ~locked \/ leakB \/ (pub /\ kOK /\ file)
OutsiderOpens == ~locked \/ leakX

\* 4a. The buyer cannot open the work unless it was accepted, or both signed that the buyer may.
\*     The buyer can never have the work and the refund.
L4a == BuyerOpens => ((hAcc # "-" \/ hSplK) /\ toB # Price)

\* 4b. Nobody outside the deal can open the work.
L4b == ~OutsiderOpens

\* 4c. The adjudicator cannot accept work that the buyer's key does not open.
L4c == [][ (v' = "acc" /\ v # "acc") => kOK ]_vars

\* 4d. The seller cannot take the locked work away while the terms let the buyer fetch it.
L4d == hDel => file

(* Law 5. Nobody picks the verdict.                                          *)

\* 5a. The adjudicator cannot give a second verdict on a delivery, change its verdict,
L5a == [][ (v # "-" => v' = v) /\ (draw # "-" => draw' = draw) ]_vars
\*     or sign a decision that does not carry it.
L5aSigned == dec # "-" => dec = v

\* 5b. The adjudicator cannot reach a verdict from anything but the delivery and the rules both signed,
\*     and nobody can pick the panel.
L5b == [][ /\ (v' # v /\ v' # "-") => ((draw # "-" /\ v' = Verdict(q, draw)) \/ (~kOK /\ v' = "rej"))
           /\ (draw' # draw /\ draw' # "-") => hDrawBy' = "chance" ]_vars

\* 5c. The program cannot apply a decision given for other rules than the two signed.
L5c == [][ /\ (\E sg \in Signers : ApplyAccept(sg)) => (rules = "ok" /\ dec = "acc")
           /\ (\E sg \in Signers : ApplyReject(sg)) => (rules = "ok" /\ dec = "rej") ]_vars

(* Every deal ends. This is the one law that is not a cannot.                *)
\* When the step that ends it is sent as soon as it is due, no deal is open after the last date.
EndsByLastDate == (t > LastDate /\ ~hSpl) => Final
\* It rests on someone sending that step: true in LiveSpec, false in IdleSpec.
EveryDealEnds == ~Final ~> Final

(* ============================ what can happen ============================ *)
NeverReleased  == stage # "released"
NeverRefunded  == stage # "refunded"
NeverSplit     == stage # "split"
NeverSplitKey  == ~(stage = "split" /\ given = "c")
NeverReplaced  == stage # "replaced"
NeverRejected  == stage # "rejected"
NeverAcceptedAfterReject == ~(hRejT >= 0 /\ hAcc = "B")
NeverFeeToAdjudicator    == fee # "adjudicator"
NeverFeeBack   == fee # "buyer"
=============================================================================
