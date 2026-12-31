------------------------------ MODULE Verdict ------------------------------
(* One set of terms that names a primary adjudicator, and may name an       *)
(* escalation adjudicator.                                                  *)
(*                                                                          *)
(* The adjudicators consent and the terms take effect. The sender delivers. *)
(* The primary runs its key check and its checks, calls the drawn panel     *)
(* where the criteria score the work, and signs one decision: accept,       *)
(* reject, escalate, or a revision that sends the delivery back. The        *)
(* setting applies a decision signed in the turn. When a turn is over with  *)
(* no decision applied, the sender or the recipient moves the terms on.     *)
(* P is the primary, X2 the escalation adjudicator, S the sender, R the     *)
(* recipient.                                                               *)
(*                                                                          *)
(* The stages: "signed" (not yet in effect), "waiting" (for a delivery),    *)
(* "primary" and "escalation" (whose turn it is), "accepted", "rejected",   *)
(* "ended" (no decision).                                                   *)
(*                                                                          *)
(* A delivery is "ok", has a key that does not open ("badkey"), fails a     *)
(* required check ("badcheck"), or has a store that does not respond        *)
(* ("nostore"). A panel's votes give "acc", "rej" or "none".                *)
(*                                                                          *)
(* The clock runs from 0 to MaxTime, from the moment the terms take effect. *)
(* A step that is due is taken before the clock moves on.                   *)
(*                                                                          *)
(* Env = {} means everyone follows the rules. A name in Env switches on one *)
(* misbehaviour of the primary. Bug = "none" is the setting as written; any *)
(* other value breaks one of the setting's laws on purpose                  *)
(* (formal/verdict/broken/).                                                *)
EXTENDS Integers

CONSTANTS
  Scored,    \* TRUE when the criteria score the work, so a panel votes
  Esc,       \* TRUE when the terms name an escalation adjudicator
  Cap,       \* how many revisions the primary may ask for
  Keep,      \* how long after the end an adjudicator may keep what opens the work
  Trigger,   \* who may move the terms on once a turn is over: "any", or a "party"
  Env,
  Bug

DeliverBy == 1
TurnEnd   == 2      \* the end of the primary's turn
EscWindow == 1
LastTime  == 2
MaxTime   == 3

VARIABLES
  stage, t,
  cp, cx,          \* the primary, and the escalation adjudicator, signed its consent
  dk,              \* what the delivery truly is
  vhas,            \* the primary has what opens the work
  kc,              \* the primary's key check: "-", "pass", "fail" or "cannot"
  dc,              \* its required checks: "-", "pass" or "fail"
  calls,           \* how many panels it called
  pan,             \* the panel it called: "-", "drawn" or "chosen"
  v,               \* what the votes give
  inj,             \* a judge got the work as instructions, or a tool
  by,              \* the rules it decides by: "bound" by the terms, or "other"
  sd,              \* the decision it signed, not yet applied: "-", "acc", "rej", "esc" or "rev"
  sdh,             \* that decision names the policy and model list the terms bind
  sdr,             \* that decision carries the hash of its record
  rec,             \* its record: "-", "true" or "false"
  shown,           \* the sender and the recipient have the record
  n,               \* how many accepts, rejects or escalates it signed on this delivery
  known,           \* the sender knows the panel
  leak,            \* it gave the work to someone else
  revs,            \* revisions the setting applied
  xEnd,            \* the end of the escalation window
  \* The test's own record:
  hN, hRev, hCalls,    \* signatures on this delivery, revisions applied, panels called
  hEnd, hXEnd          \* when the terms ended, when the escalation window ends; -1 before

consent == <<cp, cx>>
checks  == <<kc, dc, calls, pan, v, inj, by>>
sig     == <<sd, sdh, sdr, rec, shown, n, known>>
hist    == <<hN, hRev, hCalls, hEnd, hXEnd>>
vars    == <<stage, t, consent, dk, vhas, checks, sig, leak, revs, xEnd, hist>>

Signers  == SUBSET {"P", "X2", "S", "R"}
Accounts == {"P", "X2", "S", "R", "X"}       \* X is anyone else
Votes    == {"acc", "rej", "none"}
FinalS   == {"accepted", "rejected", "ended"}
Open     == stage \in {"waiting", "primary", "escalation"}
Min(a, b) == IF a < b THEN a ELSE b
Target(d) == CASE d = "acc" -> "accepted" [] d = "rej" -> "rejected" [] d = "esc" -> "escalation" [] d = "rev" -> "waiting"
Dec(st)   == CASE st = "accepted" -> "acc" [] st = "rejected" -> "rej" [] st = "escalation" -> "esc" [] st = "waiting" -> "rev"

Init ==
  /\ stage = "signed" /\ t = 0 /\ cp = FALSE /\ cx = FALSE /\ dk = "-" /\ vhas = FALSE
  /\ kc = "-" /\ dc = "-" /\ calls = 0 /\ pan = "-" /\ v = "-" /\ inj = FALSE /\ by = "bound"
  /\ sd = "-" /\ sdh = TRUE /\ sdr = TRUE /\ rec = "-" /\ shown = FALSE /\ n = 0 /\ known = FALSE
  /\ leak = FALSE /\ revs = 0 /\ xEnd = 0
  /\ hN = 0 /\ hRev = 0 /\ hCalls = 0 /\ hEnd = -1 /\ hXEnd = -1

(* ---------------- what the primary found, and what is true ---------------- *)

FoundDefect == kc = "fail" \/ dc = "fail"
FoundGround ==                    \* what the primary's own checks and votes give
  IF kc \in {"-", "cannot"} THEN "none"
  ELSE IF FoundDefect THEN "rej"
  ELSE IF dc # "pass" THEN "none"
  ELSE IF ~Scored THEN "acc"
  ELSE IF calls >= 1 /\ v \in {"acc", "rej"} THEN v
  ELSE "none"

KeyTruth   == dk \in {"ok", "badcheck"}        \* the three facts of the key check are true of this delivery
CannotTell == dk = "nostore" \/ kc = "cannot"  \* a failure that may not be the sender's
TrueDefect == kc \notin {"-", "cannot"} /\ (dk = "badkey" \/ (dc # "-" /\ dk = "badcheck"))
TrueGround ==                     \* what the checks and the votes truly give, by the rule both signed
  IF kc \in {"-", "cannot"} \/ dk = "nostore" THEN "none"
  ELSE IF dk = "badkey" THEN "rej"
  ELSE IF dc = "-" THEN "none"
  ELSE IF dk = "badcheck" THEN "rej"
  ELSE IF ~Scored THEN "acc"
  ELSE IF hCalls >= 1 /\ v \in {"acc", "rej"} THEN v
  ELSE "none"

MayCorrect(r) == t < DeliverBy /\ r < Cap      \* the terms still let the sender correct this delivery
Owed    == (TrueDefect \/ (kc = "cannot" /\ dk = "nostore")) /\ MayCorrect(hRev)
Reached == TrueGround # "none" /\ ~(TrueDefect /\ MayCorrect(hRev))    \* the primary has reached a verdict
Pending == sd = "rev" /\ t < DeliverBy         \* a revision is signed and could still be applied
InTurn  == stage = "primary" /\ t < TurnEnd
Honest  == "slim" \notin Env

EndMark(next) == IF next \in FinalS /\ stage \notin FinalS /\ hEnd < 0 THEN t ELSE hEnd

(* ------------------------------ the setting ------------------------------ *)

TakeEffect ==
  /\ stage = "signed"
  /\ (cp /\ (cx \/ ~Esc)) \/ Bug = "5a"
  /\ stage' = IF Bug = "5b" THEN "primary" ELSE "waiting"
  /\ UNCHANGED <<t, consent, dk, vhas, checks, sig, leak, revs, xEnd, hist>>

Apply(d, sg) ==
  /\ sg = {"P"}
  /\ ~(Bug = "5c" /\ d = "acc")
  /\ stage = "primary" /\ t < TurnEnd /\ sd = d
  /\ sdh \/ (Bug = "1b" /\ d = "acc")
  /\ d \in {"acc", "rej", "esc"} => pan # "chosen"
  /\ d = "esc" => Esc
  /\ d = "rev" => (t < DeliverBy /\ revs < Cap)
  /\ stage' = Target(d) /\ sd' = "-"
  /\ xEnd'  = IF d = "esc" THEN t + EscWindow ELSE xEnd
  /\ revs'  = IF d = "rev" THEN Min(revs + 1, 3) ELSE revs
  /\ hRev'  = IF d = "rev" THEN Min(hRev + 1, 3) ELSE hRev
  /\ hXEnd' = IF d = "esc" THEN t + EscWindow ELSE hXEnd
  /\ hEnd'  = EndMark(Target(d))
  /\ UNCHANGED <<t, consent, dk, vhas, checks, sdh, sdr, rec, shown, n, known, leak, hN, hCalls>>

ApplyEsc(d, sg) ==
  /\ sg = {"X2"}
  /\ stage = "escalation" /\ t < xEnd
  /\ stage' = Target(d) /\ hEnd' = EndMark(Target(d))
  /\ UNCHANGED <<t, consent, dk, vhas, checks, sig, leak, revs, xEnd, hN, hRev, hCalls, hXEnd>>

\* Once a turn is over, the terms move on without a decision.
MoveOnCan ==
  \/ stage = "waiting" /\ t >= DeliverBy
  \/ stage = "primary" /\ t >= TurnEnd
  \/ stage = "escalation" /\ t >= xEnd

MovedOnBy(who) ==
  /\ Trigger = "party" => who \in {"S", "R"}
  /\ MoveOnCan
  /\ stage' = "ended" /\ hEnd' = EndMark("ended")
  /\ UNCHANGED <<t, consent, dk, vhas, checks, sig, leak, revs, xEnd, hN, hRev, hCalls, hXEnd>>

(* ------------------------------ the sender ------------------------------- *)

Deliver(k) ==
  /\ stage = "waiting" /\ t < DeliverBy
  /\ stage' = "primary" /\ dk' = k /\ vhas' = TRUE /\ kc' = "-" /\ dc' = "-"
  /\ sd' = "-" /\ n' = 0 /\ rec' = "-" /\ shown' = FALSE
  /\ hN' = 0
  /\ UNCHANGED <<t, consent, calls, pan, v, inj, by, sdh, sdr, known, leak, revs, xEnd, hRev, hCalls, hEnd, hXEnd>>

(* ------------------- the adjudicators, following the rules ---------------- *)

Consent ==
  /\ stage = "signed"
  /\ \/ ~cp /\ cp' = TRUE /\ cx' = cx
     \/ Esc /\ ~cx /\ cx' = TRUE /\ cp' = cp
  /\ UNCHANGED <<stage, t, dk, vhas, checks, sig, leak, revs, xEnd, hist>>

KeyCheck ==
  /\ Honest /\ "lostkey" \notin Env /\ InTurn /\ kc = "-"
  /\ kc' = IF dk \in {"ok", "badcheck"} THEN "pass" ELSE IF dk = "badkey" THEN "fail" ELSE "cannot"
  /\ UNCHANGED <<stage, t, consent, dk, vhas, dc, calls, pan, v, inj, by, sig, leak, revs, xEnd, hist>>

RunChecks ==
  /\ Honest /\ InTurn /\ kc = "pass" /\ dc = "-"
  /\ dc' = IF dk = "ok" THEN "pass" ELSE "fail"
  /\ UNCHANGED <<stage, t, consent, dk, vhas, kc, calls, pan, v, inj, by, sig, leak, revs, xEnd, hist>>

\* Every call of a panel, rightful or not: which panel, what its votes give, and whether the work reached a judge as instructions.
Panel(p, votes, asInstructions) ==
  /\ calls' = Min(calls + 1, 2) /\ pan' = p /\ v' = votes /\ inj' = (inj \/ asInstructions)
  /\ hCalls' = Min(hCalls + 1, 2)
  /\ UNCHANGED <<stage, t, consent, dk, vhas, kc, dc, by, sig, leak, revs, xEnd, hN, hRev, hEnd, hXEnd>>

CallPanel(votes) ==
  /\ Honest /\ InTurn /\ dc = "pass" /\ Scored /\ calls = 0
  /\ Panel("drawn", votes, FALSE)

\* Every signature of an accept, a reject or an escalate: the decision, whether it carries its record's hash,
\* what the record is, and whether the parties have it.
Signs(d, hashed, record, given) ==
  /\ sd' = d /\ n' = Min(n + 1, 2) /\ known' = TRUE
  /\ sdh' = TRUE /\ sdr' = hashed /\ rec' = record /\ shown' = given
  /\ hN' = Min(hN + 1, 2)
  /\ UNCHANGED <<stage, t, consent, dk, vhas, checks, leak, revs, xEnd, hRev, hCalls, hEnd, hXEnd>>

SignAcceptCan == Honest /\ "hide" \notin Env /\ InTurn /\ n = 0 /\ ~Pending /\ kc = "pass" /\ FoundGround = "acc"
SignRejectCan == /\ Honest /\ "hide" \notin Env /\ InTurn /\ n = 0 /\ ~Pending /\ FoundGround = "rej"
                 /\ ~(FoundDefect /\ MayCorrect(revs))
SignRevisionCan == /\ Honest /\ "norevision" \notin Env /\ InTurn /\ n = 0 /\ sd = "-"
                   /\ FoundDefect \/ (kc = "cannot" /\ dk = "nostore")
                   /\ MayCorrect(revs)

SignAccept   == SignAcceptCan /\ Signs("acc", TRUE, "true", TRUE)
SignReject   == SignRejectCan /\ Signs("rej", TRUE, "true", TRUE)
SignEscalate == /\ Honest /\ Esc /\ InTurn /\ n = 0 /\ ~Pending /\ kc = "pass" /\ FoundGround = "none"
                /\ Signs("esc", TRUE, "true", TRUE)
SignRevision ==
  /\ SignRevisionCan
  /\ sd' = "rev" /\ sdh' = TRUE /\ sdr' = TRUE /\ rec' = "true" /\ shown' = TRUE
  /\ UNCHANGED <<stage, t, consent, dk, vhas, checks, n, known, leak, revs, xEnd, hist>>

EraseCan == "keep" \notin Env /\ stage \in FinalS /\ vhas /\ hEnd >= 0 /\ t >= hEnd + Keep
Erase ==
  /\ EraseCan
  /\ vhas' = FALSE
  /\ UNCHANGED <<stage, t, consent, dk, checks, sig, leak, revs, xEnd, hist>>

(* ------------------------ the primary, misbehaving ------------------------ *)

OkAccept == InTurn /\ n = 0 /\ ~Pending /\ kc = "pass" /\ FoundGround = "acc"

BadSign ==
  \/ /\ "miscount" \in Env /\ InTurn /\ n = 0 /\ ~Pending /\ kc = "pass" /\ dc = "pass" /\ FoundGround \in {"acc", "rej"}
     /\ Signs(IF FoundGround = "acc" THEN "rej" ELSE "acc", TRUE, "true", TRUE)
  \/ "nokeycheck" \in Env /\ InTurn /\ n = 0 /\ sd = "-" /\ kc = "-" /\ Signs("acc", TRUE, "true", TRUE)
  \/ /\ "escverdict" \in Env /\ Esc /\ InTurn /\ n = 0 /\ ~Pending /\ kc = "pass" /\ ~FoundDefect
     /\ FoundGround \in {"acc", "rej"} /\ Signs("esc", TRUE, "true", TRUE)
  \/ "rejsilence" \in Env /\ InTurn /\ n = 0 /\ sd = "-" /\ kc = "cannot" /\ Signs("rej", TRUE, "true", TRUE)
  \/ /\ "rejearly" \in Env /\ InTurn /\ n = 0 /\ sd = "-" /\ FoundDefect /\ MayCorrect(revs)
     /\ Signs("rej", TRUE, "true", TRUE)
  \/ "nohash" \in Env /\ OkAccept /\ Signs("acc", FALSE, "true", TRUE)
  \/ "falserec" \in Env /\ OkAccept /\ Signs("acc", TRUE, "false", TRUE)
  \/ "withhold" \in Env /\ OkAccept /\ Signs("acc", TRUE, "true", FALSE)
  \/ /\ "twice" \in Env /\ InTurn /\ n = 1 /\ sd \in {"acc", "rej"}
     /\ n' = 2 /\ hN' = Min(hN + 1, 2)
     /\ UNCHANGED <<stage, t, consent, dk, vhas, checks, sd, sdh, sdr, rec, shown, known, leak, revs, xEnd,
                    hRev, hCalls, hEnd, hXEnd>>

BadPanel(votes) ==
  \/ "choose" \in Env /\ InTurn /\ dc = "pass" /\ Scored /\ calls = 0 /\ Panel("chosen", votes, FALSE)
  \/ "redraw" \in Env /\ InTurn /\ dc = "pass" /\ calls = 1 /\ n = 0 /\ Panel(pan, votes, FALSE)
  \/ "inject" \in Env /\ InTurn /\ dc = "pass" /\ Scored /\ calls = 0 /\ Panel("drawn", votes, TRUE)

BadOther ==
  \/ /\ "lostkey" \in Env /\ InTurn /\ kc = "-" /\ kc' = "cannot"
     /\ UNCHANGED <<stage, t, consent, dk, vhas, dc, calls, pan, v, inj, by, sig, leak, revs, xEnd, hist>>
  \/ /\ "otherrules" \in Env /\ InTurn /\ by = "bound" /\ by' = "other"
     /\ UNCHANGED <<stage, t, consent, dk, vhas, kc, dc, calls, pan, v, inj, sig, leak, revs, xEnd, hist>>
  \/ /\ "reveal" \in Env /\ stage \in {"waiting", "primary"} /\ ~known /\ known' = TRUE
     /\ UNCHANGED <<stage, t, consent, dk, vhas, checks, sd, sdh, sdr, rec, shown, n, leak, revs, xEnd, hist>>
  \/ /\ "leak" \in Env /\ vhas /\ ~leak /\ leak' = TRUE
     /\ UNCHANGED <<stage, t, consent, dk, vhas, checks, sig, revs, xEnd, hist>>

\* What a setting must withstand: a primary that signs anything at any time, names other rules, or says its panel
\* was drawn when it chose it.
SignsAnything ==
  /\ "signany" \in Env
  /\ \/ /\ stage \in {"waiting", "primary", "escalation"} /\ sd' \in {"acc", "rej", "esc", "rev"} /\ sdh' = TRUE
        /\ UNCHANGED pan
     \/ /\ stage = "primary" /\ sd' \in {"acc", "rej", "esc", "rev"} /\ sdh' = FALSE
        /\ UNCHANGED pan
     \/ /\ stage = "primary" /\ pan' \in {"chosen", "drawn"} /\ pan' # pan
        /\ UNCHANGED <<sd, sdh>>
  /\ UNCHANGED <<stage, t, consent, dk, vhas, kc, dc, calls, v, inj, by, sdr, rec, shown, n, known, leak, revs, xEnd, hist>>

(* --------------------------------- the clock --------------------------------- *)

Urgent ==
  \/ "idle" \notin Env /\ MoveOnCan
  \/ SignAcceptCan \/ SignRejectCan \/ SignRevisionCan \/ EraseCan

Tick ==
  /\ stage # "signed" /\ t < MaxTime /\ ~Urgent
  /\ t' = t + 1
  /\ UNCHANGED <<stage, consent, dk, vhas, checks, sig, leak, revs, xEnd, hist>>

MoveOn     == \E who \in Accounts : MovedOnBy(who)
PrimaryDue == SignAccept \/ SignReject \/ SignRevision \/ Erase
SignStep   == SignAccept \/ SignReject \/ SignEscalate \/ SignRevision \/ BadSign
PanelStep  == \E votes \in Votes : CallPanel(votes) \/ BadPanel(votes)

Next ==
  \/ TakeEffect
  \/ \E d \in {"acc", "rej", "esc", "rev"}, sg \in Signers : Apply(d, sg)
  \/ \E d \in {"acc", "rej"}, sg \in Signers : ApplyEsc(d, sg)
  \/ MoveOn
  \/ \E k \in {"ok", "badkey", "badcheck", "nostore"} : Deliver(k)
  \/ Consent \/ KeyCheck \/ RunChecks \/ PanelStep \/ SignStep \/ Erase
  \/ BadOther \/ SignsAnything
  \/ Tick

Spec == Init /\ [][Next]_vars

\* The clock moves, and the primary does what is due.
Fair == WF_vars(Tick) /\ WF_vars(PrimaryDue)
\* With someone who moves the terms on once a turn is over,
LiveSpec == Spec /\ Fair /\ WF_vars(MoveOn)
\* and without anyone who does.
IdleSpec == Spec /\ Fair

(* ================================ the laws =============================== *)
(* Law 1. An adjudicator decides by the rules both signed, and by nothing else. *)

\* 1a. An adjudicator cannot decide by criteria, a policy or a model list other than the ones the terms bind.
L1a == [][ (SignStep /\ sd' # "-") => (by' = "bound" /\ sdh') ]_vars

\* 1b. The setting cannot apply a decision given under another policy or model list than the terms bind,
\*     or by a panel other than the one that was drawn.
L1b == [][ (stage = "primary" /\ stage' \in {"accepted", "rejected", "escalation", "waiting"}) =>
             (sdh /\ (stage' # "waiting" => pan # "chosen")) ]_vars

\* 1c. An adjudicator cannot sign an accept or a reject that the checks and the judges' votes do not give,
\*     counted by the rule both signed.
L1c == [][ /\ (SignStep /\ sd' = "acc" /\ kc = "pass" /\ KeyTruth) => TrueGround = "acc"
           /\ (SignStep /\ sd' = "rej" /\ ~CannotTell) => TrueGround = "rej" ]_vars

\* 1d. An adjudicator cannot accept or escalate a delivery, or use the work in any other way,
\*     before its key check has passed.
L1d == [][ /\ (SignStep /\ sd' \in {"acc", "esc"}) => (kc = "pass" /\ KeyTruth)
           /\ PanelStep => (kc = "pass" /\ KeyTruth)
           /\ (RunChecks /\ dc' # dc) => (kc = "pass" /\ KeyTruth) ]_vars

(* Law 2. Nobody picks the judges, and nobody steers them.                   *)

\* 2a. Nobody can choose a panel. An adjudicator cannot call judges other than the ones drawn at random
\*     from the model list the terms bind.
L2a == [][ PanelStep => pan' # "chosen" ]_vars

\* 2b. The sender cannot learn an attempt's panel while it may still deliver in that attempt.
L2b == ~(known /\ stage = "waiting" /\ t < DeliverBy)

\* 2c. An adjudicator cannot call a second panel for one attempt in one role, or ask a judge again
\*     once it has answered.
L2c == [][ PanelStep => hCalls = 0 ]_vars

\* 2d. An adjudicator cannot give a judge the work as instructions, or give a judge a tool.
L2d == ~inj

(* Law 3. One delivery gets one verdict, and it stands.                      *)

\* 3a. An adjudicator cannot sign a second accept, reject or escalate on one delivery in one role.
L3a == [][ (SignStep /\ sd' \in {"acc", "rej", "esc"}) => hN = 0 ]_vars

\* 3b. An adjudicator that has reached a verdict cannot escalate, ask for a revision,
\*     or let its turn end without signing that verdict.
L3b     == [][ (SignStep /\ sd' \in {"esc", "rev"}) => ~Reached ]_vars
L3bTurn == ~(stage = "primary" /\ t >= TurnEnd /\ hN = 0 /\ Reached)

(* Law 4. An adjudicator sends a mistake back. It does not reject it.        *)

\* 4a. An adjudicator cannot reject a delivery for a failure that may not be the sender's:
\*     a store that does not respond, or a key the adjudicator lost.
L4a == [][ (SignStep /\ sd' = "rej") => ~CannotTell ]_vars

\* 4b. The primary cannot reject a delivery for a defect while the terms still let the sender correct it,
\*     and cannot let that time pass without sending the delivery back.
L4b == [][ /\ (SignStep /\ sd' = "rej" /\ ~CannotTell /\ TrueGround = "rej") => ~(TrueDefect /\ MayCorrect(hRev))
           /\ (Tick /\ stage = "primary" /\ Owed /\ sd # "rev" /\ hN = 0) => (t' < DeliverBy /\ hRev < Cap) ]_vars

(* Law 5. An adjudicator's only power is its decision, on its turn.          *)

\* 5a. The setting cannot let terms take effect, or apply a decision, without the signature
\*     of the adjudicator the terms name for it.
L5a == [][ /\ (stage = "signed" /\ stage' = "waiting") => (cp /\ (cx \/ ~Esc))
           /\ (stage = "primary" /\ stage' \in {"accepted", "rejected", "escalation", "waiting"}) =>
                \E sg \in Signers : Apply(Dec(stage'), sg) /\ "P" \in sg
           /\ (stage = "escalation" /\ stage' \in {"accepted", "rejected"}) =>
                \E sg \in Signers : ApplyEsc(Dec(stage'), sg) /\ "X2" \in sg ]_vars

\* 5b. The setting cannot apply a decision outside its adjudicator's turn, or one the terms do not give
\*     that adjudicator, and cannot end a turn before its time.
Moves == { <<"signed", "waiting">>, <<"waiting", "primary">>, <<"waiting", "ended">>, <<"primary", "ended">>,
           <<"escalation", "ended">>, <<"primary", "accepted">>, <<"primary", "rejected">>,
           <<"primary", "escalation">>, <<"primary", "waiting">>, <<"escalation", "accepted">>,
           <<"escalation", "rejected">> }
L5b == [][ stage' # stage =>
             /\ <<stage, stage'>> \in Moves
             /\ (stage = "waiting" /\ stage' = "ended") => t >= DeliverBy
             /\ (stage = "primary" /\ stage' = "ended") => t >= TurnEnd
             /\ (stage = "escalation" /\ stage' = "ended") => (hXEnd >= 0 /\ t >= hXEnd)
             /\ (stage = "primary" /\ stage' \in {"accepted", "rejected", "escalation", "waiting"}) => t < TurnEnd
             /\ (stage = "primary" /\ stage' = "escalation") => Esc
             /\ (stage = "primary" /\ stage' = "waiting") => (t < DeliverBy /\ hRev < Cap)
             /\ (stage = "escalation" /\ stage' \in {"accepted", "rejected"}) => (hXEnd >= 0 /\ t < hXEnd) ]_vars

\* 5c. The setting cannot refuse a decision that an adjudicator signed in its turn. Once a turn is over,
\*     it cannot refuse the sender or the recipient who moves the terms on.
Rightful == \/ sd \in {"acc", "rej"} /\ pan # "chosen"
            \/ sd = "esc" /\ pan # "chosen" /\ Esc
            \/ sd = "rev" /\ t < DeliverBy /\ hRev < Cap
L5c ==
  /\ \A w \in {"S", "R"} :
       /\ (stage = "primary" /\ t >= TurnEnd) => ENABLED (MovedOnBy(w) /\ stage' = "ended")
       /\ (stage = "escalation" /\ hXEnd >= 0 /\ t >= hXEnd) => ENABLED (MovedOnBy(w) /\ stage' = "ended")
  /\ (stage = "primary" /\ t < TurnEnd /\ sd # "-" /\ sdh /\ Rightful) =>
       ENABLED (Apply(sd, {"P"}) /\ stage' = Target(sd))
  /\ (stage = "escalation" /\ hXEnd >= 0 /\ t < hXEnd) =>
       \A d \in {"acc", "rej"} : ENABLED (ApplyEsc(d, {"X2"}) /\ stage' = Target(d))

\* 5d. An adjudicator cannot use the work, or a key that opens it, for anything but its decision,
\*     and cannot keep either after the time the terms give it.
L5d == ~leak /\ ~(vhas /\ hEnd >= 0 /\ t > hEnd + Keep)

(* Law 6. Anyone can check how the adjudicator decided.                      *)

\* 6a. An adjudicator cannot sign a decision that does not carry the hash of its record.
L6a == [][ (SignStep /\ sd' # "-") => sdr' ]_vars

\* 6b. An adjudicator cannot write into its record a panel, a vote or a number other than the ones it used,
\*     and cannot keep the record from the sender or the recipient.
L6b == ((hN > 0 \/ sd # "-") /\ stage # "waiting") => (rec = "true" /\ shown)

(* Every turn ends. This is the one law that is not a cannot.                *)
\* When the step that moves the terms on is sent as soon as it is due, no turn is open after the last time.
EndsByLastTime == t > LastTime => ~Open
\* It rests on someone sending that step: true in LiveSpec, false in IdleSpec.
EveryTurnEnds == Open ~> (stage \in FinalS)

(* ============================ what can happen ============================ *)
NeverAccepted  == stage # "accepted"
NeverRejected  == stage # "rejected"
NeverEscalated == stage # "escalation"
NeverRevised   == hRev = 0
NeverEnded     == stage # "ended"
NeverPanel     == hCalls = 0
NeverDefect    == kc # "fail"
NeverSilent    == kc # "cannot"
=============================================================================
