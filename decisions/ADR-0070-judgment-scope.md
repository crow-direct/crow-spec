# ADR-0070: A judgment-scope clause for reports with many items

- **Status:** Draft, 2026-12-10. Not adopted; no code. It combines two reviews of that day and replaces the judged-view draft, whose code stays parked in crow draft PR 1103. Rafa decides the open questions below.
- **Builds on:** D108 (judgment reads at most 1 MiB), ADR-0006 (defended multi-model judgment), ADR-0050 (coded verdicts), D28 and D32 (agreed terms bind; the buyer writes its protection into the terms), D31 (parametrize, don't restrict).
- **Would change:** the acceptance body (`spec/schemas`, a version bump), `packages/judgment` (batching and composing), the judgment record, the seller's preflight, and an adjudicator's listing (its window and fee). crow-direct/crow#1089.

Labels: **measured** (read in crow's code or run there), **inferred**.

## Context

A pilot seller's review of two repositories answered 2,180,681 bytes with about 360 findings [measured, 2026-12-10]. Crow's hosted seller refused it before delivery.

What limits judgment today [measured, crow `packages/judgment`]:

1. **One judge call reads at most 100,000 characters** of the deliverable (`DEFAULT_MAX_DATA_CHARS`, `prompt.ts`). The 1 MiB judged limit bounds the checks and the screen, not what a judge reads.
2. **A sampled rubric run ends in a refund.** A longer input is sampled; the first instance then escalates, and the escalated appeal counts sampling as a reason it may not accept (`aggregate.ts`, the flagged-appeal branch), so it rejects.

So a large report cannot pass a rubric panel today, however it is trimmed, unless it fits one call.

## Decision (proposed)

An optional **judgment-scope clause** in the acceptance body, chosen by the parties at signing. Terms without one keep today's rules.

1. **Judged items.** A declarative selector: a JSON pointer with `*` to the list of items, at most one filter on one field (equals, or not one of), and fields to leave out of each item. The selected key items are judged in full, in batches that each fit the adjudicator's window, by the same seats. Per criterion, the score that counts is the lowest batch score, or the share of items that pass, as the clause says. A criterion that spans items, such as "no two findings describe the same bug", reads a short index of all items.
2. **An optional seeded sample of the rest.** The clause states the sample size, its accept number (the most failures that still accept) and a seed the seller cannot predict at delivery.
3. **An optional challenge list.** Within its review window the buyer names up to N disputed items. Only those, plus the key items, are judged. Silence accepts (D28, D32).
4. **A judged bound.** The adjudicator states its window; the fee is quoted at signing from the bound. A delivery whose judged part exceeds the bound is the seller-fault "too large" reject, which the seller's preflight catches before delivery. An item the judges cannot read counts as a failure. No sampling the clause did not declare.
5. **The record** states the items judged of the total, each batch's item range and hash, and each seat's coded verdict per batch.
6. **Parked:** inclusion proofs for items (the adjudicator already holds the whole delivery), deliveries over 1 MiB, and a retry at a larger fee.

## Where the parts come from

- **Acceptance sampling** (ISO 2859-1, AQL): a sample size and an accept number, fixed before inspection.
- **Audit sampling** (ISA 530): key items examined in full and the rest sampled; an item that cannot be examined counts as a deviation (paragraph 11).
- **E-discovery** (technology-assisted review): review the responsive set in full, sample the rest to measure what was missed.
- **Scott schedules:** a table of only the disputed items, with each side's position, is what gets judged.
- **Mass claims** (the UN Compensation Commission): many similar claims decided in batches under one stated method.
- **Optimistic rollups and UMA:** a claim stands unless challenged within a window, so silence accepts.

## Alternatives

- **The judged view** (this ADR's first draft): the terms name the part of a JSON delivery judgment reads. Parked: a view larger than one call is still sampled and refunded (Context, 2), and a view that fits one call drops most of the work.
- **Raise the judged limit to 10 MiB:** rejected by D108's measurements, and it would not change what one call reads.
- **Trim in the seller's adapter, outside the terms:** stays the seller's option; the buyer has not agreed what is judged.

## Litmus tests

- **Neutrality:** the clause, its seed rule and the bound are signed by `acceptanceHash`; every adjudicator applies the same selection, batching and composition to the same bytes. To check: that no seller-set field can move items out of judgment against the terms (open question 2).
- **The hold:** unchanged; the clause decides what is judged, never what is paid.
- **Defended judgment:** each batch is judged by the same pinned seats under the existing defences; the record shows every batch, so nothing is sampled silently.

## Open questions for Rafa

1. **The default compose rule:** the lowest batch score, or an item share. Decide after a shadow run on the real report.
2. **The seller-set status that decides which items are judged,** such as "known" or "duplicate": how the clause keeps a seller from moving items out of judgment by setting it.
3. **Faults compounding across seats and batches:** with B batches and S seats, one fault in B times S calls is more likely; what share of faulted calls still lets a decision stand.
4. **The fee schedule** from the judged bound.
5. **The length of the buyer's challenge window.**
