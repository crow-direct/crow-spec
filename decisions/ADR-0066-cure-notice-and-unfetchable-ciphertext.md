# ADR-0066: Every broken delivery gets a signed notice before `deliverBy` and a reject after it, a missing ciphertext included

- **Status:** Accepted, 2026-12-09. Rafa took the drafted answer on all four open points the same day: "take all four as drafted and merge both PRs."
- **Date:** 2026-12-09
- **Raised by:** crow-spec#16 (ADR-0062 open point 5) and crow#981 (ADR-0062 open point 6). Rafa, 2026-12-09, through the coordinator: "a broken delivery should not get a rejection. It should get a retry, as the adjudication protocol's right to cure says." Before `deliverBy`, the adjudicator records the fault in a signed, attributable notice, not a verdict, and nothing is paid or refunded on it. At `deliverBy`, what `adjudication.md` says applies. No broken delivery may lead to silence, or to a default outcome that pays the seller for work no one could open.
- **Builds on:** ADR-0001 (neutrality), ADR-0058 (sealed record text), ADR-0059 (per-deal adjudicator keys), ADR-0061 (`adjudication.md`), ADR-0062 (the right to cure); D26, D31, D32, D120.
- **Changes:** `adjudication.md` v0.10003 to v0.10004: sections 2, 8.2, 8.3 (rule 2 narrowed, a new case 3), 8.4, a new 8.7, 11.1, 14 (C12, new C19) and Appendix A. `protocol.md` does not change: P 2 already counts a fact not established through the seller's fault as a defect, and P 7.3 rule 7 already lets a deployment that does not apply `cure` decide otherwise. No signed field changes.

Labels: **measured** (read in the source or run on 2026-12-09), **inferred**.

## Context

- **ADR-0062 gave the seller a right to cure, but only on a deployment whose settlement applies `cure`.** On any other deployment, 8.4 says a defect rejects at once. Crow's live deployment is one of those: the phase-one contract accepts only `accept`, `reject` and `escalate`, and takes one delivery per deal, in Held only (`HoldbackRules.sol`, `isValidOutcome` and `_acceptDelivery`) [measured]. So today the right to cure exists nowhere a deal can settle.
- **Two defects still sign nothing in the reference adjudicator** (crow#981). An envelope that does not open with the key the adjudicator holds, and a fetched ciphertext that fails its hash, are retried until the turn passes [measured]. 8.4 says both are defects.
- **A ciphertext no one can fetch passes the turn at any time** (8.3, crow-spec#16). A seller that wants the default outcome can post a location its adjudicators' stores do not hold, and every turn passes in silence. Where the default pays the seller, that pays for work no one could open [inferred; on Crow's live service the default refunds the buyer, measured by the week plan of 2026-12-09].
- **"Cannot be fetched" mixes two cases.** The store may not answer: an outage or a timeout, the adjudicator's own side (8.3 rule 1 already counts "a store outage" there). Or the store may answer that it holds no bytes under that location: the seller named bytes its adjudicator cannot read, the seller's side, the same class as a ciphertext that fails its hash.
- **The spec does not say how a notice of a defect is signed or delivered** on a deployment without `cure`. ADR-0062 decision 7 says a `cure` names the defect's class in its judgment record. The record is already signed, hashed and made available to both parties (10.2, 10.5), with its free text sealed to them (10.3).

## Decision

1. **A store that answers "not held" is a defect; a store that does not answer is not.** 8.4 gains a seventh case: the adjudicator's store answers that it holds no ciphertext under the location the delivery names. 8.3 rule 2 narrows to a store that does not answer, which joins rule 1 as the adjudicator's own fault. The turn still passes in silence only for the adjudicator's own fault.
2. **On a deployment that does not apply `cure`, a defect before `deliverBy` gets a cure notice, not a reject.** The cure notice is the judgment record of the defect with the decision `cure`. The adjudicator signs and publishes it as any record (10.2, 10.5), and signs no decision message: settlement never sees the notice, and nothing is paid, refunded or moved.
3. **A cure notice reveals no seed.** It carries the seed commitment, never the seed, so the panel stays secret if the defect is cured and the delivery reaches the panel (ADR-0062 decision 4).
4. **The adjudicator checks again on each pass.** If the defect is gone before `deliverBy`, because the store now returns the committed ciphertext, it judges the delivery as usual. A notice never locks the attempt: a corrected delivery for the same attempt, where settlement takes one, is judged.
5. **At `deliverBy`, 8.4 applies as written.** A defect found after `deliverBy` rejects, which refunds the buyer (P 8.4; `adjudication.md` 8.4 and 11.1). No new outcome.
6. **A notice needs time to reject in.** An adjudicator gives a notice only when its turn ends at least a margin after `deliverBy`; otherwise it rejects at once. The margin is a parameter the adjudicator states with its policy (3.3); Crow's adjudicator uses 60 seconds unless configured. Without the margin, a reject after `deliverBy` could miss the turn, and the defect would end in silence.
7. **The notice says what the seller can fix.** Where settlement takes no second delivery, the seller can fix only what the store holds: upload the missing ciphertext, or make the store serve the committed bytes. Other defects stand until settlement applies `cure`, and the notice says so.
8. **An appeal adjudicator that cannot open the work signs nothing for that reason.** At the appeal, the first decider has already opened or refused the delivery, and the key the appeal adjudicator holds may have been wrapped by the adjudicator that escalated. Its failure to open the work is not the seller's defect for certain, so 8.3 gains a third case, and the turn passes by the terms. Found by the red team on 2026-12-09: without this rule, an escalating primary that wraps a bad key turns its escalation into a final reject that blames the seller, and on SimChain's full profile a seller and buyer acting together can overturn an accept, and take the price from the primary's bond, by sealing a broken envelope for the appeal adjudicator only [measured on the reference adjudicator before the fix].
9. **ADR-0062 decision 11 is amended.** It said a defect on a deployment without `cure` "rejects at any time, as today". It now gets a cure notice before `deliverBy`, within the margin, and rejects after.

## Do the windows still compose?

| Case | What happens | Gap? |
| --- | --- | --- |
| A defect at `t < deliverBy`, turn ends at least the margin after `deliverBy` | Notice now; reject on the first pass after `deliverBy`, before the turn ends | None |
| A defect at `t < deliverBy`, turn ends less than the margin after `deliverBy` | Reject at once | None: never silence |
| A defect after `deliverBy` (the primary late in its turn, the fallback, the appeal) | Reject | None |
| The store answers "not held" before `deliverBy`; the seller uploads the bytes | Judged as usual on the next pass | None |
| The store does not answer, before or after `deliverBy` | Nothing signed; the turn passes (8.3, 11.2) | Unchanged: the adjudicator's own fault |
| The primary misses the reject after `deliverBy` | The fallback's turn starts after `judgeBy`, later than `deliverBy`; it rejects the same defect | None where a fallback is named |
| A notice publication fails | Nothing signed; tried again on the next pass | None |

## Gaming check

- **The seller.** A notice ends nothing and pays nothing. A seller that corrupts its delivery on purpose gets a notice and then a reject: the buyer is refunded, never the default outcome. A missing ciphertext no longer passes the turn, which closes crow-spec#16. The notice reveals no seed, so a seller learns nothing about the panel; the defect's class it names is one the seller can compute itself.
- **The buyer.** It has no step in a notice and cannot cause one: the envelopes, hashes and store contents are the seller's.
- **The adjudicator.** A false notice delays the deal until `deliverBy`, which the buyer agreed to wait for. A false reject after `deliverBy` was already in its power. Each claim is checkable: anyone can fetch the location and hash it, and the seller knows the key it sealed to; the signed record is evidence (D26).
- **The adjudicator that escalates.** It cannot use a bad key for the appeal adjudicator to turn its escalation into a reject that blames the seller: the appeal adjudicator signs nothing on a key it cannot open (decision 8).
- **The operator of the adjudicator's store.** A store that answers "not held" falsely after `deliverBy` turns an honest delivery into a refund. A store that stops answering already passed the turn. The adjudicator chooses its store, so the store's answer is the adjudicator's; a seller protects itself by checking, before `deliverBy`, that each named adjudicator's store serves its bytes (D32). Open point 1.

## Litmus tests

- **Neutrality:** passes. A notice is not a settlement message; no actor can use it to hold, move or stop funds. Every defect ends in a signed reject within the turn, or passes the turn only for the adjudicator's own fault, and every turn ends at a timeout anyone can trigger.
- **The hold:** passes. Nothing moves on a notice. The reject after `deliverBy` refunds the buyer under the rules that exist.
- **Defended judgment:** passes. No judge is called on a defect; no seed is revealed; the panel judges a cured delivery once, under the seed fixed before it.

## Alternatives

- **Reject at once on a deployment without `cure`, as 8.4 says today.** Rejected by Rafa, 2026-12-09: a broken delivery is a mistake, not a fail.
- **Sign nothing until `deliverBy`.** Rejected: the parties see no attributable reason for the wait, and it looks like silence.
- **A new signed message type for the notice.** Rejected: the judgment record already is a signed, hashed record both parties can read; a new type adds a field to the signing domain for no new fact.
- **Let a missing ciphertext pass the turn after `deliverBy` and fix it only with cure.** Rejected: it keeps crow-spec#16 open on every deployment without `cure`.
- **Wait for the store until the turn ends, then reject.** Rejected for now: a store that answers "not held" has answered. An adjudicator that distrusts its store MAY keep reading until its margin, and its policy says so.

## Consequences

- **Reference implementation:** crow, on branch `t-981-cure-notice`. Its red team (2026-12-09) found no blocking defect for phase one; its three should-fix findings are fixed there: decision 8, a held panel result that no longer opens is retried rather than rejected, and the demo service wakes at `deliverBy` for a deal under notice so the reject lands within the turn. The adjudicator's record schema gains `cure` (`judgment.schema.json`, schema v0.20); the signed `Decision` keeps its three outcomes. Tests cover each defect, the fix before `deliverBy`, a corrected delivery for the same attempt, the margin, a store that does not answer and a notice that fails to publish, on SimChain and on the phase-one profile.
- **Not covered here:** a failed required deterministic check still rejects at once in the reference adjudicator; ADR-0062 counts it as a defect. A cure cap in the acceptance body is not in the reference schema yet.

## Open points, answered by Rafa

Rafa took the recommended answer on each point, 2026-12-09.

1. **A store that answers "not held" after `deliverBy` rejects.** An operator store that lies can refund an honest delivery. Recommended: accept, for the reasons in the gaming check; the seller checks its adjudicators' stores before `deliverBy`. **Answered: accept.**
2. **The margin is a parameter, 60 seconds by default in Crow's adjudicator.** Recommended: accept. The repository's terms give 120 seconds from `deliverBy` to `judgeBy`. **Answered: accept.**
3. **On the phase-one contracts, an envelope or key defect cannot be fixed, so the notice only delays the refund until `deliverBy`.** Recommended: accept. The buyer agreed to wait until `deliverBy`, and the same rule then needs no change when settlement applies `cure`. **Answered: accept.**
4. **A failed required check.** Recommended: a separate change, so that this one stays limited to deliveries no one can open. **Answered: a separate change.**
