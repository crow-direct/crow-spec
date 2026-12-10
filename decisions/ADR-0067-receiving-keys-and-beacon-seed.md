# ADR-0067: Adjudicators sign their receiving keys, and the beacon seed is written out

- **Status:** Proposed, 2026-12-09 (crow-spec#18).
- **Since this record (reviewed 2026-12-10):** merged on 2026-12-09 as `hold.md` v0.20017 and `adjudication.md` v0.10006 (pull request 25 of this repository), under the autonomy rule; Rafa may overrule any line.
- **Date:** 2026-12-09
- **Builds on:** ADR-0018 (panel seed from a beacon), ADR-0032 (beacon rounds), ADR-0059 (per-deal adjudicator keys), ADR-0061 (`adjudication.md`), ADR-0062 (right to cure), ADR-0064 (parameters, not floors), ADR-0066 (cure notice).
- **Changes:** `hold.md` v0.20016 to v0.20017: section 1 (refining documents), 7.3 rules 2, 3 and new rule 8, 8.1, 8.4, new 8.7, 11.1 (two rows), 12 and 13 (a new Deal key message). `adjudication.md` v0.10005 to v0.10006: 2, 6.1, 8.3, 8.4, 8.5, new 8.8, C12, new C20 and Appendix A. No existing signed message's fields change, so the domain version stays `0.2`. No contract change.

Labels: **measured** (read in crow-direct/crow at `5ea20dce` on 2026-12-09), **inferred**.

## Context

PR #9, which added `adjudication.md`, listed four follow-ups in `protocol.md` (now `hold.md`) or the EVM binding:

1. **Nothing binds an adjudicator's receiving key,** not the terms and not the Acceptance. So when an envelope does not open, no one can show whether the seller sealed to a wrong key or the adjudicator lost its own. `adjudication.md` 8.3 and 8.4 turn on exactly that question: the seller's fault is a defect, the adjudicator's fault passes the turn.
2. **No text says how a beacon value becomes the fallback's or the appeal adjudicator's seed.** `hold.md` 7.3 says the seed "comes from" a beacon round; `adjudication.md` 6.1 says "as the binding states", and the binding said nothing. Two adjudicators could derive different seeds from the same round, and a verifier program could not be written from the text.
3. **`hold.md` 13 carries no seller encryption key,** so `adjudication.md` 10.3 can only allow, not require, a copy of the record's sealed part for the seller.
4. **`hold.md` section 1 says nothing about refining documents,** though `adjudication.md` refines its sections 8.4 to 8.6 and 9.

PR #9's handoff also asked how to read P 8.4 ("the decision is `reject`") against `adjudication.md` 8.3, where an adjudicator that cannot open the work through its own fault signs nothing.

Crow already does what items 1 and 2 need:
- each adjudicator signs `DealKey(bytes32 commitmentId, address adjudicator, string encryptionPublicKey, uint64 issuedAt)` for each deal, and keeps a registration key for every deal (ADR-0059; `packages/core/src/eip712.ts`) [measured];
- the seed is `keccak256(abi.encodePacked(commitmentId, role, attempt, beaconValue))`, with the role as the string `fallback` or `appeal` and the attempt a `uint8` (`panelSeed` in `packages/core/src/state.ts` and `contracts/src/HoldbackTypes.sol`) [measured];
- the round is the first after `judgeBy − 1` plus the margin for the fallback, and the first after the escalation's time plus the margin for the appeal adjudicator (`_roundAfter`, `_fallbackRound`, `_escalationRound` in `contracts/src/HoldbackRules.sol`) [measured].

## Decision

1. **A receiving key is bound by the adjudicator's own signature** (`hold.md` 8.7, 13; `adjudication.md` 8.8). It is a deal key for one commitment, or a key the adjudicator signs for all its deals. An adjudicator signs at most one deal key per commitment. The seller seals only to a key the adjudicator's signature binds, and SHOULD prefer the deal key. If it finds two deal keys for one commitment, it seals to the key for all deals, so an adjudicator cannot stop a delivery by equivocating. Settlement never checks which key sealed an envelope. An adjudicator that signed no receiving key cannot open the work, and its turn passes.
   - The signature settles the fault question: an envelope sealed to a key the adjudicator never signed is the seller's defect; a lost secret of a signed key is the adjudicator's, and passes the turn.
   - The new **Deal key** message uses Crow's field names, so Crow's struct is already conforming.
   - Binding the key in the terms or the Acceptance was rejected: the fallback and the appeal adjudicator sign nothing before funding, and ADR-0059 rejected the Acceptance for the same reason.
2. **The beacon seed is written out** (`hold.md` 7.3 rule 8, 11.1). The core says the seed is a binding-named function of the commitment ID, the role, the attempt and the round's value, and of nothing else, and fixes the round from the deal's times. The EVM binding names Crow's `panelSeed` encoding exactly, and adds `maxSubmissions` and `attempt` as `uint8` to its widths, which the deployed contracts already use.
3. **Refining documents** (`hold.md` 1). A document may refine sections of `hold.md`. It names the sections and the version it was checked against, keeps every rule, and loses where it seems to contradict. `hold.md` reads nothing from it, so it still stands alone.
4. **P 8.4 binds an adjudicator that decides** (`hold.md` 8.4). One that cannot try the facts through no fault of the seller decides nothing, and its turn passes. This is the reading PR #9 and ADR-0059 section 2 already used; the sentence makes it explicit.
5. **The seller's encryption key waits for the next domain version.** Adding it to the terms changes a signed message's fields, which moves the `v0.2` part of the version by the editor's decision, and changes the settlement contracts. Until then `adjudication.md` 10.3 keeps the seller's copy optional. It is listed for the next settlement version.

## Why the domain stays `0.2`

`hold.md` section 1 moves the `v0.2` part when a signed message's fields change. A new message changes no existing message, so no signature or commitment ID moves. Settlement never reads a deal key.

## Alternatives

- **The receiving key in the terms** (one per role). Rejected: it changes the terms' fields, so the domain version, and it fixes a key before the adjudicator knows it will judge.
- **A key hash in each delivery envelope.** Not needed for the fault question, since the adjudicator tries each key it signed. Listed as a candidate for the next domain version, where it would make the envelope self-describing.
- **Leave the seed to each binding with no core rule.** Rejected: the core must say which inputs the seed may use, or a binding could add one an adjudicator steers.

## Litmus tests

- **Neutrality:** no adjudicator can stop a delivery: two deal keys send the seller to the key for all deals, and no key at all passes the turn. The round is fixed by settlement, never chosen by an adjudicator.
- **The hold:** unchanged. Settlement reads no key.
- **Defended judgment:** the seed depends only on public inputs fixed before the delivery's turn; the fault for an unreadable envelope is provable from signatures.
