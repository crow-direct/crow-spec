# ADR-0062: The seller may cure a defect until `deliverBy`; a panel's reject stays a verdict

- **Status:** Accepted, 2026-12-05. Rafa approved the merge the same day, taking the recommended answer on all six open points: "Go ahead and merge when ready". Nothing is built yet. The new rules stay marked "(proposed)" in `protocol.md` and `adjudication.md` until a deployment applies `cure`.
- **Since this record (reviewed 2026-12-10):** ADR-0066 amends decision 11: on a deployment that does not apply `cure`, a defect before `deliverBy` gets a signed cure notice and rejects after it. ADR-0066 also answers open point 5. The cure notice runs in crow-direct/crow; settlement's `cure` outcome is not built.
- **Amended, 2026-12-11 (D138, crow-direct/crow#982):** only the primary cures, in Delivered. Rafa accepted the amendment proposed on 2026-12-10. Decision 2's "or Escalated" is withdrawn, because an escalation publishes the primary's seed and fixes the appeal adjudicator's round (section "Amendment: only the primary cures" below). `hold.md` v0.20020 and `adjudication.md` v0.10010 state the amended rule, and the next-version contract builds it.
- **Amended, 2026-12-12 (D142, crow-direct/crow#982):** the buyer may accept a returned delivery in Held only until `deliverBy`. Rafa: "Yes". It amends the answer to open point 3 and the last sentence of decision 7. From `deliverBy` the hold can be reclaimed, and an accept shows the key when it is sent, so a buyer could take both. `hold.md` v0.40002 states it.
- **Date:** 2026-12-05
- **Raised by:** Rafa, 2026-12-05: adjudication is benevolent, innocent until proven guilty. "A bad submission by a seller should be assumed they made a mistake in the submission so as to allow for resubmission up until the deadline agreed in contract." The standard term is the seller's right to cure (UCC §2-508).
- **Builds on:** ADR-0001 (neutrality), ADR-0006 (defended judgment), ADR-0043 (no one-family decision), ADR-0048 (the grace period), ADR-0054 (seller retry), ADR-0059 (per-deal adjudicator keys), ADR-0061 (`adjudication.md`); D26, D28, D29, D31, D32, D119.
- **Changes:** `protocol.md` v0.20013 to v0.20014: section 2 (two terms), seed rule 12, 7.1 rules 5 and 8, 7.2, 7.3 rules 5 to 7, 7.4, 8.4, 9.1, 13 and 14. `adjudication.md` v0.10001 to v0.10002: sections 2, 4.1, 5.3, 6.1, 6.4, 8.2 and 8.4, 11, 14 and Appendix A. No signed field changes, so the signing domain stays `0.2`.

Labels: **measured** (read in the source on 2026-12-05), **inferred**.

## Context

- **Today a sealing mistake ends the deal.** `adjudication.md` 8.4 rejects when the seller's envelope does not open with the key the adjudicator holds, or when the fetched ciphertext fails its hash. P 8.4 rejects when the plaintext fails its hash, and P 9.1 rejects on a failed required check. With a grace period of 0, or one attempt, the seller cannot try again, even with hours left before `deliverBy`.
- **The seller is presumed honest.** A wrong envelope or a hash computed over the wrong bytes is far more often a bug than an attack. A buyer who agreed to wait until `deliverBy` loses nothing if the seller fixes its delivery before then.
- **The reject in 8.4 exists for a reason** (ADR-0061, decision 4). If a defect signed nothing, a seller could corrupt its envelopes on purpose, skip every adjudicator and reach the default outcome it prefers. Any cure must keep that door shut.
- **A panel's reject is different.** If every new delivery drew a new panel, a seller could keep resubmitting until a lenient draw accepts. ADR-0054 already handles a panel reject: a grace period and the attempts the buyer agreed to, each with its own seed.

## Decision

1. **A defect is a mistake, not a verdict.** A defect is a fault the adjudicator finds before any judge is called, through the seller's fault: the envelope does not open with the secret the adjudicator holds; the fetched ciphertext fails its hash; the content key does not decrypt it; the plaintext fails its hash; the recomputed buyer's sealed key does not match its hash; or a required deterministic check fails (`adjudication.md` 8.4). A lost key or a ciphertext that cannot be fetched is not a defect. Neither is the seller's fault for certain, and both still pass the turn (8.3).
2. **Before `deliverBy`, the adjudicator returns the delivery.** The adjudicator whose turn it is signs a decision with the new outcome `cure`, which expires no later than `deliverBy`. Settlement moves the deal from Delivered or Escalated back to Held (amended 2026-12-11: the primary only, from Delivered; see the amendment below). The seller MAY deliver again before `deliverBy`.
3. **After `deliverBy`, a defect rejects**, as 8.4 says today. A seller that delivers late carries that risk (D32).
4. **A cure keeps its attempt.** The new delivery carries the returned delivery's `attempt`. It uses none of `maxSubmissions`, so a deal with one attempt still has a right to cure. A `cure` carries no seed and reveals none, so the attempt's panel stays secret and unchanged. Whichever delivery reaches the panel, the same panel judges it, once.
5. **A panel's reject stays a verdict.** A delivery that reaches the panel and fails there is rejected, and only ADR-0054's path (the grace period, the attempts left, a new seed per attempt) can bring a new delivery.
6. **No cap by default.** Each cure is the seller's own transaction, so retries limit themselves. The acceptance body MAY cap the number of returns, at any count from 0 (D31). A count of 0 waives cure. The cap lives in the acceptance body, which `acceptanceHash` already binds, so no terms field changes. An adjudicator that wants a cap can make its acceptance format require one (`adjudication.md` 4.2 rule 1), or decline deals without one (3.4).
7. **What the parties see.** A `cure` names the defect's class in its judgment record, and for a failed check the check's ID. It never discloses the plaintext or the content key. The buyer MAY accept the latest posted delivery at any time it could before, and also in Held after a return.
8. **No fee for a return.** An adjudicator earns its fee only at its first accept or reject (P 7.5 rule 3). A return earns nothing, like an escalation, so no adjudicator profits from returning work.
9. **Windows.** Each delivery's windows count from the later of `deliverBy` and the time it was posted (P 7.3 rule 5, amended). A cure lands before `deliverBy`, so it keeps `judgeBy` and `fallbackBy`.
10. **The name is `cure`, not `return`.** `return` is a reserved word in Solidity and other contract languages, and section 13 keeps names that a binding uses unchanged.
11. **A deployment says whether it applies `cure`** (P 14), while the rule is proposed. On a deployment that does not, a defect rejects at any time, as today.

## Do the windows still compose?

| Case | What happens | Gap? |
| --- | --- | --- |
| First delivery at `t < deliverBy` | The primary decides by `judgeBy`, the fallback by `fallbackBy` | Unchanged |
| A `cure` applied at `r < deliverBy` | The deal is in Held. Deliver is allowed before `deliverBy`; reclaim after it | None: Held always exits |
| A cure posted at `x`, with `r < x < deliverBy` | Same deadlines `judgeBy` and `fallbackBy`. The adjudicator has at least `judgeBy − deliverBy`, the time the terms give a delivery posted at the last moment | None: no deadline moves past the terms |
| The seller does not deliver again | Anyone reclaims after `deliverBy`; the buyer gets the price and every unearned fee back | None |
| A `cure` not applied by `deliverBy` | It expires. The deal is still Delivered, so the adjudicator decides again and the defect rejects; if it is silent, the turn passes as today | None |
| A `cure` from Escalated | Withdrawn by the amendment: a defect in Escalated rejects | None |
| The fallback's turn | It starts after `judgeBy`, which is later than `deliverBy`, so the fallback can never return a delivery | None |
| A redelivery after a reject (ADR-0054) | Its windows move later by the time it was posted after `deliverBy` | Fixed: the old wording, "counted from the redelivery instead of `deliverBy`", gave a redelivery before `deliverBy` a shorter window than the terms' |
| A `cure` applied just before `deliverBy` | The seller may have almost no time left to deliver again | Intended: the seller's risk, since it delivered late (D32) |

## Gaming check

**The seller.**

- **Skipping a panel.** A `cure` calls no judge, but it ends nothing. From Held the deal ends only by a new delivery, which meets the checks and the panel; by the buyer's accept or a waiver both sign; or by the reclaim, which refunds. No path from a return pays the seller without a judgment or the buyer's signature.
- **Shopping for a panel.** The panel is a function of the seed, the commitment ID and the registry (`adjudication.md` 6.2), never of the delivery. A cure keeps its attempt and its seed, and a `cure` reveals no seed. Every cure faces the same panel, still unknown to the seller. The only way to a new seed is a panel reject followed by ADR-0054's redelivery, which the buyer agreed to by signing the attempts.
- **Stalling past the buyer's interest.** Cures end at `deliverBy`, and a cure never moves `judgeBy` or `fallbackBy`. The worst case is a delivery at `deliverBy`, which the terms already allow.
- **Reaching the default outcome it prefers.** A return leads to Held, and Held after `deliverBy` ends only by the reclaim, a refund. It never reaches the default outcome. After `deliverBy` a defect rejects, so ADR-0061's closure holds: a corrupt envelope still cannot skip an adjudicator.
- **Probing the checks.** The deterministic checks sit in the acceptance body both parties hold. A return tells the seller nothing it could not compute itself. If a later version adds checks hidden from the seller, a failed hidden check must not be curable, or a cap must bound the probing.
- **Spam.** Each cure is the seller's own transaction and costs it at least as much as the return costs the adjudicator. The hold does not grow, and no fee is paid per return. A cap is available to the parties, and an adjudicator can require one.

**The buyer.** The buyer has no step in a return and cannot cause one: the envelopes, the hashes and the checks are the seller's. Its options grow by one: it may accept a returned delivery, which pays the seller.

**The adjudicator, or a buyer that colludes with it.** A false `cure` forces a redelivery before `deliverBy`; after `deliverBy` the adjudicator can no longer return anything. A false reject was already in its power and costs the seller more. A hash claim can be checked by anyone who fetches the ciphertext. An envelope claim can be checked by the seller, who knows the key it sealed to, and the signed record is evidence (D26). An adjudicator that sits on a defect until `deliverBy` turns a cure into a reject. Rejecting outright was already open to it. `adjudication.md` 8.4 says it SHOULD decide promptly, and a seller protects itself by delivering early and checking its own envelopes and hashes (D32).

## Litmus tests

- **Neutrality:** passes. A `cure` is a signed decision on the adjudicator's turn, its only act (`adjudication.md` 3.6). Every Held deal ends by the reclaim that anyone triggers after `deliverBy`. An operator that will not relay a cure is bypassed by direct submission. `adjudication.md` 11.2 gains a row: the seller silent after a `cure`.
- **The hold:** passes. The hold does not grow. A `cure` names the delivery's hash, so a stale one is refused (P 6.3). Settle-once holds, and every path ends at a timeout anyone can trigger.
- **Defended judgment:** passes. Checks still run first, and the panel still judges each attempt once under a seed fixed before the delivery and never drawn again. A panel's reject stays a verdict.

## Why no signed field changes

`cure` is a new value of the decision's `outcome`, not a new field. In the reference EVM build `outcome` is a `uint8` (`contracts/src/HoldbackTypes.sol`, `OUTCOME_*`), so the EIP-712 type strings stay the same [measured]. The defect's class travels in the judgment record, which the decision already binds by `judgmentRecordHash`. The cap travels in the acceptance body. So `v0.2` and the signing domain stay; the counter moves. A settlement program that does not know `cure` refuses it as malformed, which is why a deployment states whether it applies `cure` (P 14).

## Alternatives

- **Reject, and rely on ADR-0054's redelivery.** Rejected: it needs a grace period and two or more attempts, which many deals do not have; it spends an attempt and a seed on a mistake no judge saw.
- **Sign nothing on a defect.** Rejected: it reopens the corrupt-envelope route to the default outcome that ADR-0061 closed.
- **A new panel for every new delivery, a panel's reject included.** Rejected: judgment-shopping.
- **A cure counts as an attempt.** Rejected: a deal with one attempt would have no cure, and unlimited cures would need an unbounded seed chain.
- **A seller step that withdraws its own delivery before a decision.** Rejected: the seller could pull a delivery away from a panel mid-judgment. Only the adjudicator, which has seen the defect, returns a delivery.
- **A `defect` field on the decision, or a cap field in the terms.** Rejected: either moves the signing domain for a value the judgment record or the acceptance body already carries.

## Consequences

- **Reference implementation, later, after Rafa reads this record.** The next contract version: a `cure` outcome for the deciding role before `deliverBy`, Delivered or Escalated back to Held, a delivery in Held with the returned attempt, the buyer's accept in Held after a return, no fee for a return. The adjudicator: `cure` in `mapIntakeError` and the check path before `deliverBy`. The formal model and fixtures follow.
- **The two held adjudicator fixes** (reject when the held key does not open the envelope; reject a ciphertext that fails its hash) match 8.4 on a deployment that does not apply `cure`, such as the phase-one contracts [inferred]. Rafa answered that they ship for phase one (open point 6).
- **`adjudication.md` Appendix A** records the measured gap: the phase-one contract accepts only `accept`, `reject` and `escalate`, and the adjudicator never decides `cure`.

## Amendment: only the primary cures (proposed 2026-12-10, accepted 2026-12-11)

The red team of crow-direct/crow#982 tested decision 2 against the next-version contract and found two attacks on the Escalated case. Both are proven by tests in that contract's suite (`contracts/test/attack/CureEscalated.t.sol`).

1. **A known panel judges the redelivery.** A primary that escalates reveals its seed: the contract checks the seed against the acceptance's commitment and emits it. A cure from Escalated sends the redelivery back to Delivered, the primary's turn, and the primary must judge it with that same seed. So the seller writes its redelivery knowing the panel. This breaks decision 4: "every cure faces the same panel, still unknown to the seller".
2. **A fresh appeal panel for one attempt.** The appeal adjudicator's round is the first after the escalation's time. Each cycle of escalate, cure, redeliver and escalate moves that time, so the same attempt draws a new appeal panel each time. A seller that can trigger an escalation, for example with bait that a screen flags, can shop for an appeal panel. A redelivery sent straight back to Escalated would not help either: by then the appeal round is published, so the seller would know that panel too.

**Amended rule.** Only the primary may return a delivery for cure, on its own turn in Delivered, before `deliverBy`. In Escalated a defect rejects. The fallback could never cure: its turn starts after `judgeBy`, which is later than `deliverBy`.

**What it costs.** A seller whose envelope for the appeal adjudicator alone is wrong loses the cure if the primary escalates. The seller can check every envelope it seals before delivering (D32), and the primary's turn still cures every defect it finds.

**Open option.** Per-attempt seeds (`hold.md` 7.3 rule 6, OPEN-13) could let an escalated deal return without reusing a published seed. That is a design for a later version, not this one.

## Open points, answered by Rafa

Rafa took the recommended answer on each point, 2026-12-05.

1. **The list of defects goes beyond the four agreed.** It adds a content key that does not decrypt the ciphertext, and a buyer's sealed key that does not match its hash. Both are sealing mistakes found before any judge, like the four. Recommended: keep both. **Answered: keep both.**
2. **May the terms waive cure, with a cap of 0?** Recommended: yes, as Rafa answered for retries in ADR-0054 open point 1. The protocol honours a cure whenever the terms allow one; the terms may allow none. **Answered: yes.**
3. **May the buyer accept a returned delivery on its own, in Held?** Recommended: yes. It pays the seller and gives the buyer the work, as "accept after a reject" does. **Answered: yes.**
4. **Rule 5 of P 7.3 now counts windows from the later of `deliverBy` and the delivery's time.** This changes ADR-0054's proposed wording only for a redelivery posted before `deliverBy`. Recommended: accept. **Answered: accepted.**
5. **A ciphertext no one can fetch.** It still passes the turn at any time (8.3), so a seller who wants a default that pays it could post a location no one can fetch. Cure does not open this gap; it was there before. Recommended: a separate record. One option: return such a delivery for cure before `deliverBy`, and settle what happens after `deliverBy` in that record. **Answered: a separate record.**
6. **The two held adjudicator fixes for 8.4.** Recommended: ship them for the phase-one deployment, where 8.4 rejects at any time. Cure arrives with the next contract version. **Answered: ship them for phase one;** the coordinator schedules that work separately.
