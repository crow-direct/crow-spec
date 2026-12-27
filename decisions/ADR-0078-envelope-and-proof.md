# ADR-0078: Sealed work and proofs about it become two documents, `envelope.md` and `proof.md`

- **Status:** Proposed, 2026-12-27. Rafa approved both names that day ("Approve both").
- **Date:** 2026-12-27
- **Builds on:** ADR-0046 (the committed key), ADR-0058 (the rails keep no deal plaintext) with D146, ADR-0059 (a key per deal), ADR-0060 (the Vault as its own document).
- **Changes:** adds `envelope.md` and `proof.md` at v0.10001, two figures and one of the whole system. `README.md`, `CONTRIBUTING.md` and `CHANGELOG.md` name them. `hold.md` and its version stay as they are.

## Context

- **The rules for sealed work sit inside the deal.** `hold.md` section 8 and `adjudication.md` section 8 say how the work is encrypted, who opens it and what the buyer gets. A signed verdict (ADR-0074) needs the same rules with no deal around it.
- **What happens after a deal is final is half written.** `adjudication.md` 8.6, ADR-0058, ADR-0059 and D146 say that the adjudicators' keys and readable copies go once a deal is final. No normative text says how long the encrypted work stays.
- **Proofs have a place and no rules.** `hold.md` 8.4 lets an adjudicator rely on a proof of correct encryption, and a delivery has a field for it. No text says what such a proof must be tied to.

## Decision

1. **`envelope.md` defines sealed work:** who may open it, from when, until when, and how each reader knows it is the work the sender signed.
2. **Retention is a term.** The terms state a retention period. From final, a store keeps the encrypted work for that long, and the reviewers' keys are gone.
3. **`proof.md` defines proofs about sealed work:** the statement fixed in the terms, the proof tied to one envelope, the check anyone can run, and three results. It covers facts a program can compute. A verdict covers whether the work meets the terms.
4. **`hold.md` takes precedence in a deal.** Section 10 of each document maps its words to the deal's.

## What follows

- **`hold.md` needs the retention period in its terms.** That adds a signed field, so it moves the first part of that document's version, and it is a change of its own.
- **`checks` and `run` proofs in a deal** need changes to `hold.md` 8.1 and 13 and to `adjudication.md` 5.
- **Both documents need a binding** with test vectors before anyone can conform.

## Alternatives

- **Keep the rules in `hold.md`.** Rejected: a verdict without a deal would need them again.
- **Name the second document Sealed Review.** Rejected: it would also cover a judge in trusted hardware, which opens the work. Proof covers cryptographic proofs.
