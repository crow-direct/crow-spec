# ADR-0073: The seller may cancel before it delivers, and the buyer gets its money back

- **Status:** Accepted, 2026-12-10 (D134), under the autonomy rule; Rafa may overrule. Nothing is built. The rule stays marked "(proposed)" in `hold.md` until a deployment applies it; the phase-one contracts do not.
- **Since this record (2026-12-17):** built on the next contract version, 0.9, which is not deployed. The amendment at the end says how 0.9 applies the rule, and corrects what this record says about a decision or an accept during a cancel's window; `hold.md` v0.40004 corrects 7.7 rule 5 the same way. The rule stays "(proposed)" until a deployment applies it.
- **Date:** 2026-12-10
- **Raised by:** Rafa, 2026-12-10: "Seller side cancellation should be in hold.md protocol if it isn't already." It was not: the only early refund was the waiver, which both parties sign (`hold.md` 7.6 rule 1). The feature is crow-direct/crow#1159.
- **Builds on:** ADR-0001 (neutrality), ADR-0002 (the hold), ADR-0019 (mutual settlement and the buyer's early accept), ADR-0039 (amending a funded deal), ADR-0062 (the seller's right to cure); D26, D28, D31, D32.
- **Changes:** `hold.md` v0.20017 to v0.20018: sections 2, 6.10, 7.2, 7.4, 7.5, a new 7.7, 11.1, 12, 13 and 14. `adjudication.md` v0.10006 to v0.10007, its "Refines" line only. One new signed message and one new fee end; no existing message's fields change, so the signing domain stays `0.2`.

Labels: **measured** (read or observed on 2026-12-10), **inferred**.

## Context

- **A seller that cannot deliver has no way to give the money back early.** Before `deliverBy`, the hold ends only by a delivery, a waiver or a variation, and the last two need the buyer's signature (`hold.md` 7.2, 7.6) [measured]. After `deliverBy`, anyone may trigger the reclaim, which refunds the buyer.
- **This happened on 2026-12-10.** Two funded deals with Crow's hosted pilot seller could not be delivered. The first deal's agreed checks could never pass; the second deal's seller lost track of its start call. Neither was delivered. Both sellers knew they would not deliver, yet 4,087 tUSDC stays held until the deals' `deliverBy`, 2026-12-16 and 2026-12-17, because the buyer's agent had no command to co-sign a waiver [measured, crow#1159].
- **The buyer already has the mirror step.** The buyer alone may accept a delivery before any decision, which pays the seller (`hold.md` 7.2, ADR-0019). It gives up the buyer's claim in favour of the seller. The seller had no step that gives up its claim in favour of the buyer.
- **Industry practice** [inferred from general knowledge, not read for this record]. A card merchant may void an authorization before capture, on its own, and the hold returns to the cardholder in full. Neither needs the payer's consent, because the payer only gains.

## Decision

1. **One signature.** The seller signs a new message, Cancel: `commitmentId`, `seller`, an optional `reasonCode`, `nonce`, `expiresAt` (`hold.md` 13). Its `seller` field must equal the terms' seller, and settlement checks the signature against that account (ECDSA or ERC-1271 on the EVM binding). It needs nothing from the buyer or any adjudicator. The message names the seller, as Accept names the buyer, so a program-account seller sees whom it signs for and a signature cannot be replayed between program accounts.
2. **Only before any delivery.** A cancel is allowed in Held, before `deliverBy`, while no delivery has been posted: exactly while the seller could still make its first delivery (`hold.md` 7.7 rule 2). It is refused in Delivered, FallbackJudging, Escalated and Rejected, in Held after a return for cure, and after `deliverBy`. A binding compares `deliverBy` the same way for a cancel as for a delivery, so no time unit allows both a cancel and the reclaim. The table below gives the reasons stage by stage.
3. **The price to the buyer; a cancel is its own fee end.** A cancel pays the whole price to the buyer's payment account and releases no key. A fee is paid at a cancel only when its ends name the cancel, under the rule every fee already follows (`hold.md` 7.5 rule 2); every other fee, and always the adjudicator's, returns to the buyer. Terms that pay no fee at a cancel, the default, return the whole hold. The deal ends Refunded.
4. **Once, and idempotent.** A cancel ends the deal, so settlement applies at most one and refuses any later or repeated cancel without effect. A relay given a cancel the deal already applied SHOULD answer with the final stage. Crow's API makes the same cancel with the same `Idempotency-Key` replay its first answer (crow#1159).
5. **The first step applied wins.** While a cancel is allowed, the only other steps are the seller's own delivery, or a waiver or variation that needs the seller's signature. No reclaim, decision, default outcome or buyer accept can be due then.
6. **The signed cancel stays in the record.** Settlement records a new `Cancelled` event with the cancel's structure hash, before `Paid` and `Closed` (stage Refunded). The event shows when; the signed cancel shows who and, optionally, why: attributable evidence (D26). The reason code is at most 32 bytes, such as the ASCII `cannot-deliver`; settlement does not read it, and readers treat it as untrusted data.
7. **A signed cancel cannot be withdrawn.** Anyone who holds it may submit it until it expires. A seller signs one only to submit it at once, with a short expiry (`hold.md` 7.7 rule 7).
8. **Scope is the seller's own.** The buyer signs nothing, so no counterparty checks the seller agent's mandate. A seller that limits what its agent or key may sign enforces it in its own key or account policy (`hold.md` 7.7 rule 8). A cancel signed outside an agent's scope harms only the seller's principal; the buyer gains.
9. **Proposed until a deployment applies it.** A deployment states whether its settlement program applies the cancel (`hold.md` 14), as with `cure`; one that does not refuses every cancel. L0 includes the cancel where the deployment applies it.
10. **A step under the terms, not a change of them.** Seed rule 1 says the terms change only by both. A cancel changes no term: like the reclaim and the buyer's accept, it is a step the protocol defines. Whether it applies to a deal is set by the deployment both parties sign under (the domain's `verifyingContract`), not by the document's version counter, which never enters a signature.

## When a cancel is allowed

| Stage | Allowed? | Why |
| --- | --- | --- |
| Held, before `deliverBy`, no delivery posted | Yes | The seller can already force a refund here by not delivering; a cancel only brings it forward. The buyer has no step it can take to get the work. |
| Held after `deliverBy`, no delivery | No | Anyone may already reclaim, and the seller may trigger the reclaim itself. A cancel would add nothing but a race with the reclaim. |
| Held after a return for cure | No | A delivery is posted, and the buyer may accept it in Held (`hold.md` 7.2). A cancel would take that option away. |
| Delivered, before any decision | No | The buyer may accept the delivery, and the adjudicator is judging it. A cancel would take the buyer's option away, let the seller pull its work from a panel mid-judgment, and let it front-run a reject it sees coming. |
| FallbackJudging, Escalated | No | As in Delivered. |
| Rejected, in the grace period | No | The buyer may still accept after the reject. The refund comes anyway when the grace period ends. The adjudicator has already earned its fee. |

The issue proposed "before any decision or acceptance". This record narrows it to "before any delivery", because every later stage gives the buyer an option a seller's signature must not remove. Both reviews agreed. The two deals that raised the issue were never delivered, so the narrower rule covers them [measured, crow#1159].

## Neutrality, the hold and fees

- **The seller moves the price only to the party with the competing claim.** The hold has two claimants, the buyer and the seller. A cancel sends the whole price to the buyer's payment account, which the buyer chose in the terms. It cannot pay the seller any part of the price, or pay a partial refund. Fees move only as both parties signed them for a cancel.
- **No party loses a right it holds.** Before any delivery, the buyer's only path is the reclaim after `deliverBy`; a cancel gives it the price sooner. The buyer never had a step that compels a delivery. The adjudicator has no turn before a delivery. A fee recipient is paid at a cancel exactly when the terms say so.
- **No one can stop a cancel.** An operator or relay that refuses to submit one is bypassed by direct submission (seed rule 10). The buyer cannot block it, and does not need to.
- **The hold.** Funds still leave only by a rule of `hold.md`, once, to accounts the terms name. The cancel names the commitment ID, so it cannot apply to another deal, to a deal that a variation or replacement ended, or under another deployment's domain.
- **The adjudicator's fee** returns to the buyer, as at a reclaim, a default or a waiver before any decision (`hold.md` 7.5 rule 3). The primary adjudicator accepted the deal and committed to a seed, and earns nothing, as at a reclaim. It never received a delivery, so its seed stays secret.
- **Protocol fees.** A service that wants its protocol fee at a cancel declares the cancel among its ends, and then settlement refuses terms that do not pay it there (7.5 rule 6). A fee paid at the reclaim end is not paid at a cancel unless its ends name both.
- **Why a new fee end changes no signed field.** `paidAt` is an existing set of ends. A new member of that set is a new value, not a new field, as `cure` was a new value of `outcome` (ADR-0062). The domain stays `0.2`.

## Gaming check

- **A seller that cancels to dodge a reject.** No delivery exists, so no reject can come. A seller that expects to fail its checks may cancel instead of delivering. That is the intended use: the first 2026-12-10 deal had checks that could never pass.
- **A seller that front-runs a decision.** No decision can be due while a cancel is allowed.
- **A seller that griefs a buyer who wants the work.** Before a delivery, the buyer cannot compel one; the seller could stay silent until `deliverBy`. A cancel shortens the buyer's wait. If the seller broke a promise made outside the terms, the signed cancel is evidence (D26).
- **A seller that griefs a buyer who wants late work.** Late work arrives after `deliverBy`, when a cancel is no longer allowed. A waiver with late work before `deliverBy` needs the seller's signature anyway. If the seller signs a waiver and then cancels first, the buyer's waiver transaction fails; on a public platform it still reveals the buyer's sealed key (`hold.md` 7.6 rule 2). That loss is the seller's own.
- **A stolen seller key.** The thief can only refund the buyer. It can already do worse with the same key, such as deliver junk.
- **Repeated cancels by one seller.** Each costs the seller its own transaction and ends a deal the buyer chose to fund. A buyer that sees a pattern stops dealing with that seller (D32).

## Reviews

Two reviews read `hold.md` after the change and the diff, independently of this record's reasoning: a `red-teamer` subagent (Anthropic) and Google's Gemini 4 Neon (served as `gemini-4-neon`, 15,664 input and 44,294 output tokens, measured). Both found no blocker and agreed the window, "Held, before `deliverBy`, before any delivery", is right. Every finding and its answer:

| # | From | Finding | Answer |
| --- | --- | --- | --- |
| 1 | Both (Gemini: high; red-team: should-fix) | The first draft paid no fee at a cancel, whatever the terms said. A seller could cancel at `deliverBy` minus one second to deny a fee the terms pay at the reclaim, or the parties could cancel in place of a full-refund waiver to skip its fee. It also contradicted 7.5 rule 6 for a service that declares a fee at every end. | **Fixed.** A cancel is its own fee end under 7.5 rule 2 (decision 3). A fee recipient or a service that wants paying at a cancel names it; the default still refunds the whole hold. |
| 2 | Red-team (should-fix) | `reasonCode` was unbounded free text on a public chain: a place to hide instructions for a buyer agent, and a value settlement could not refuse for size. | **Fixed.** At most 32 bytes (`bytes32` on the EVM binding), and readers treat it as untrusted data, as delivered content. |
| 3 | Both (medium; should-fix) | L0 listed the cancel, but section 14 lets a deployment leave it out, so the phase-one contracts would meet no level. | **Fixed.** L0 includes it "where the deployment applies it", and 7.7 says which deployments it binds. |
| 4 | Gemini (low) | Nothing said the cancel's `seller` field must equal the terms' seller. | **Fixed** in 7.7 rule 1. |
| 5 | Both (low; nit) | The exact instant of `deliverBy` is not defined, so a binding could allow a cancel and the reclaim at once. | **Fixed for the cancel:** a binding compares `deliverBy` the same way for a cancel as for a delivery. Defining "before" and "after" for the whole document is wider than this change; noted as a follow-up for `hold.md`. |
| 6 | Gemini (low) | 7.7 said the signed cancel shows "when", but it carries no time. | **Fixed.** The event shows when; the signed cancel shows who and why. |
| 7 | Red-team (nit) | A signed cancel cannot be withdrawn; anyone holding it may land it before the seller's delivery. | **Fixed** with a SHOULD: sign only to submit at once, with a short expiry (7.7 rule 7). |
| 8 | Red-team (nit) | No counterparty checks the seller agent's mandate, since the buyer signs nothing. | **Fixed** with 7.7 rule 8: scope is the seller's own policy. The harm falls only on the seller's principal. |
| 9 | Red-team (nit) | Decision 10 said the parties accept the cancel "by signing terms under this version", but the version counter never enters a signature. | **Fixed.** The deployment both parties sign under decides. |
| 10 | Red-team (nit) | A `cancel` end in `paidAt` was undefined, and silently overridden. | **Fixed** by answer 1: it is now a defined end. |
| 11 | Gemini (medium) | A replacement (7.6 rule 4) can be split: the seller cancels the old deal, and the buyer's agreement and funding authorization for the new terms fund it from the refund, so the old deal's settlement, with a key or a fee in it, never applies. | **No rule change.** The buyer ends with one hold, the one it signed for, so the atomicity that protects it from two holds or none still holds. What it loses is a key or a payment the seller would have signed over voluntarily and could withhold anyway. Gemini notes the split already exists whenever the buyer has spare balance, since the new terms' agreement and funding are not bound to the old settlement. That gap predates the cancel; binding them is a follow-up for the replacement rule. |

## Alternatives

- **Keep the waiver only.** Rejected: a refund needs a buyer signature the buyer's agent may not be able to give, as on 2026-12-10.
- **Allow a cancel until the first decision.** Rejected: in Delivered the buyer may accept the work, and a seller that sees a reject coming could front-run it.
- **Allow a cancel in every stage before the deal is final.** Rejected for the same reasons, and in Rejected the adjudicator has already earned its fee.
- **Pay no fee at a cancel, whatever the terms say** (the first draft). Rejected after both reviews: it let one signature take away a fee both parties signed for, and contradicted 7.5 rule 6.
- **Pay the cancel exactly as a reclaim.** Rejected: a fee the terms pay at the reclaim end would then reach its recipient through one seller signature before `deliverBy`, when the terms did not name the cancel. A separate end lets the terms say which fees a cancel pays.
- **Allow partial refunds by the seller.** Rejected: a partial refund leaves money with the seller, so the buyer must agree; that is the waiver.
- **A new final stage, Cancelled.** Rejected: buyer agents already read Refunded. The `Cancelled` event tells a cancel apart from a reclaim.
- **No reason code.** Rejected: the record is the buyer's evidence (D26), and a 32-byte code costs nothing. It stays optional, so disclosure stays the seller's choice.
- **A buyer's one-sided cancel before the seller starts work** (crow#1159 open question 3). Not decided here. It moves money away from the seller, the party with the competing claim, so it needs its own neutrality analysis.

## Bindings

- **EVM.** The next contract version adds an entry point that takes the Cancel and the seller's signature; checks the stage, `deliverBy`, that no delivery is posted, the expiry, the `seller` field and the signature (ECDSA or ERC-1271); and pays as in decision 3. Type string: `Cancel(bytes32 commitmentId,address seller,bytes32 reasonCode,bytes32 nonce,uint64 expiresAt)`. Event: `Cancelled(bytes32 indexed commitmentId, bytes32 cancelHash)`, then `Paid` and `Closed` (`hold.md` 11.1). No new primitive. The fee list's set of ends gains the cancel.
- **Phase one.** The phase-one contracts stay unchanged and refuse a cancel. Until the next version, a seller-signed refund uses the waiver both parties sign; a separate session builds Crow's interim co-sign command.
- **API and implementation:** crow-direct/crow#1159: `POST /v1/commitments/{id}/cancel` with the seller's signature and an `Idempotency-Key`, the schema change, SimChain, the formal model, the seller adapter's route, buyer agents that read a cancel as refunded, and fixtures the red-team suggested: `neutrality.operator-refuses-cancel`, `attack.cancel-after-cure-return` (refused), `attack.cancel-at-deliverby-instant` (refused at `deliverBy`), `attack.cancel-reason-code-smuggling` (a code a buyer agent reads as data) and `attack.cancel-skips-reclaim-fee` (paid only where the terms name the cancel).

## Litmus tests

- **Neutrality:** passes. A single signature moves the price only to the buyer, the party with the competing claim, and only when the seller could force the same refund by doing nothing. Fees move only as both parties signed them. No party loses a step it holds. No operator can stop a cancel, since anyone may submit it.
- **The hold:** passes. Funds leave once, by a rule of `hold.md`, to accounts the terms name. The cancel names the commitment ID and expires. Every hold still ends.
- **Defended judgment:** unchanged. A cancel happens before any delivery, so nothing is judged and no seed is revealed.

## Amendment: how the 0.9 contracts apply the cancel (2026-12-17, crow#1159)

The rule is unchanged: one seller signature, in Held, before `deliverBy`, before any delivery was posted. Building it showed one statement that is too strong and two places where 0.9 differs from the binding this record describes [measured: the 0.9 source and its tests, crow-direct/crow#1339]. `hold.md` v0.40004 corrects 7.7 rule 5 to match point 1.

1. **A decision or an accept can be waiting while a cancel is allowed.** This record says otherwise in decision 5, under "Neutrality, the hold and fees" ("The adjudicator has no turn before a delivery") and in the gaming check ("No decision can be due while a cancel is allowed"). That is so only when every delivery is posted before anyone acts on it. In 0.9 the primary's accept or cure, and the buyer's accept, may carry a delivery the seller signed and nobody posted, and land it in the same call. An adjudicator may also have judged such a delivery and be about to post it and reject. In each case a cancel that lands first ends the deal.
   - **What it costs.** The buyer gets the whole hold back and may already have seen its key in the call that lost. The adjudicator is not paid for work it did.
   - **Why the rule stands.** The seller gains nothing: it gives up the price, and the buyer loses no money. A posted delivery closes the window, anyone who holds the signed delivery can post it, and the adjudicator can wait for that before it works.
   - **What protects the adjudicator.** Whoever relays for an adjudicator posts the delivery before it submits a decision or an accept on it. An adjudicator that submits directly does the same before it judges. `hold.md` 7.7 rule 5 now requires this of every relay in a binding with such a step. Crow's operators do it: a node that follows a live chain posts every delivery in its own transaction first (`postDeliveryFirst`, crow-direct/crow#1344).
   - **How it was measured.** The attack review of crow#1339 reproduced the race on the contract (`test_r_cancelAheadOfACarriedAccept_judgeUnpaid_keyPublic`): the buyer had the whole hold back, the adjudicator nothing, and the failed call's calldata held the buyer's envelope and the primary's seed. It also showed it with TLC: the invariant "never is a cancel enabled together with a primary's accept or a buyer's accept" fails in the model's phase-one safety configuration with messages signed ahead. A cure carried the same way leaves the delivery posted, so a cancel is then refused. The crow repository records the race as known issue CX-1.
2. **No fee end in 0.9.** Its terms name one fee, the adjudicator's, and no list of ends, so a cancel always returns the whole hold. Decision 3's other case, a fee paid because its ends name the cancel, applies once a contract version's terms carry a fee list. Adding one changes the signed terms, so it is not part of this step.
3. **0.9 keeps its own event names.** It emits `Cancelled`, then `Refunded` with price + fee. It has no `Paid` and no `Closed`, at a cancel as at a reclaim. The deal's stored reason, `Cancelled`, tells a cancel from a reclaim.
