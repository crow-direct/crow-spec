# ADR-0070: A judged view lets a report over 1 MiB be delivered and judged

- **Status:** Parked at design, 2026-12-10. Rafa adopted an independent review's list: this waits for a second measured case of a large report (one incident is not enough for a terms-format change and new judging code). The built and measured code is parked in crow draft PR 1103.
- **Date:** 2026-12-10
- **Builds on:** D108 (judgment reads at most 1 MiB, so every host judges alike), ADR-0006 (defended multi-model judgment), ADR-0036 (a kept version never changes its record), D28 and D32 (agreed terms bind; the buyer writes its protection into the terms), D31 (parametrize, don't restrict).
- **Changes:** crow `spec/schemas` v0.22 to v0.23 (`commitment.schema.json` `JudgedView` and `acceptance.judgedView`, `judgment.schema.json` `intake.view`, the OpenAPI `prepareOffer` field `judgedView`), `packages/judgment` (`view.ts`, `intake.ts`, `preflight.ts`), `apps/adjudicator` (`service.ts`), `apps/operator` (`prepare.ts`), `examples/seller-adapter-*` (`deliveryCapBytes`, a template's `judgedView`), `examples/report-converter.ts` (`compact`). crow-direct/crow#1089. No signed type changes; the EIP-712 domain stays 0.8.

Labels: **measured** (run on crow branch `crow-1089-judged-view`), **inferred**.

## Context

A pilot seller's deep review of two repositories answered 2,180,681 bytes [measured, 2026-12-10]. Crow's hosted seller refused it before delivery: the adapter reads and delivers at most 1 MiB (`DELIVERY_CAP_BYTES`).

Raising the cap alone does not help. Judgment reads at most 1 MiB (D108), because the checks and the screen need a heap of about 40 to 50 times their input, and a 128 MB Durable Object must judge as a large Node host does. A 2 MB delivery would be rejected at intake. The judges cannot read it either: about 600,000 tokens [inferred, bytes divided by about 3.5].

Most of that report is not what anyone judges. About 944 KB is proof-of-concept code; each finding's write-up (root cause, impact, fix) is in its own field [measured].

## Decision

1. **The terms may name a judged view.** `acceptance.judgedView` is `{kind: "select-1", include: [...], exclude: [...]}`. Each entry is a JSON pointer (RFC 6901) of at most 32 tokens; a token that is exactly `*` matches every key of an object and every item of a list. `include` names what judgment reads (`""` is the whole delivery); `exclude` names what it leaves out, even inside an included value. Only for `deliverable.format` `application/json`. The language is data, not code: no expressions, no constants, no restructuring.
2. **What the view is.** Every value an include pointer reaches, less every value an exclude pointer reaches, with the objects and lists on the way to them. It is written as compact JSON, each kept key and value copied byte for byte from the delivery. A list keeps its kept items in order; an object or list with nothing kept is left out; a view that keeps nothing is `null`. A key matches a pointer token once its JSON escapes are decoded, so `"poc"` matches `/poc`. A delivery that is not one valid UTF-8 JSON value is refused as `view_not_applied`.
3. **Judgment reads only the view.** Intake checks the whole delivery's hash, then applies the view. The deterministic checks, the screen and the panel read the view and nothing else. The view must be at most `JUDGED_MAX_PLAINTEXT_BYTES` (1 MiB) and pass the normalized-length limit; otherwise `payload_too_large`, the existing seller-fault reject. The delivery itself may be up to the 10 MiB a delivery holds.
4. **The record states it.** The judgment record's `intake.view` carries the view's SHA-256 and size; `intake.bytes` stays the whole delivery's size. Records of terms without a view do not change, so no kept version's replay hash moves.
5. **The seller's preflight applies the same view** and refuses to deliver when the view is over the limit, so a seller never delivers what the panel cannot read. The hosted seller's delivery cap becomes a setting, `deliveryCapBytes`, from 1 MiB up to 10,485,732 bytes (what 10,485,760 bytes of ciphertext hold).
6. **Terms without a view keep today's rule:** the whole delivery is judged, at most 1 MiB.
7. **The primary declines a view it cannot apply** (malformed, or a format other than JSON) when it reviews the offer, so no deal agrees to one.
8. **The report converter may write compact JSON** (`"compact": true` in a mapping), about a tenth smaller than its pretty output [inferred from the pilot report: +12% pretty].

## Why the checks read the view, not the whole delivery

The task asked for the checks to run on the full delivery if their work budgets hold at 10 MiB. They do not [measured, T-624]: stage 1 and the screen fail at a 128 MB heap from 4 MiB on several shapes. Running them on the view keeps D108's property, one result on every host. The view itself is applied by a streaming scan that holds its output and one byte per nesting level, not a parsed tree. On seven 10 MiB shapes, applying the view and then running the checks and all three kept screens on it gives the same record at a 64 MB heap as at 512 MB, each in under 1 s; a view that would exceed 1 MiB is refused the same way at both [measured, `view-heap.test.ts`]. A buyer that wants a field checked includes it in the view (D28).

## The panel reads less than the view may hold

A panel reads at most 100,000 characters whole (`DEFAULT_MAX_DATA_CHARS`). A longer judged input is sampled, and the deal escalates, as before this change [measured on SimChain: a 2,589,179-byte report with a 518,902-byte view escalated with "the judges saw a sample of the deliverable, not all of it"; the same report with a 19,330-byte view of each finding's id, severity and title settled Released]. So for a rubric deal the view should hold what the panel must read within 100,000 characters, such as each finding's id, severity, title and root cause; the 1 MiB limit is what the checks and the screen read. A checks-only deal can use the full 1 MiB.

## Alternatives

- **Raise the judged limit to 10 MiB.** Rejected: D108's measurements; the frozen screens would need byte-identical lean rewrites (D108 option B).
- **The report-mapping language as the view.** Rejected for now: it restructures and adds constants, so terms text could join the judged data, and it needs the whole delivery parsed in memory. JSON pointers select only, stream, and are a standard any implementation has.
- **Split the delivery into a judged part and an attachment.** Rejected: a second ciphertext, envelope set and hash in the signed delivery; a schema change to settlement for what selection does inside intake.
- **Trim in the seller's adapter, outside the terms.** Rejected as the general fix: the buyer would not have agreed what is judged, and the delivered report would lose what the buyer paid for. It stays a seller's option.

## Litmus tests

- **Neutrality:** unchanged. Both parties sign the view by `acceptanceHash`; every adjudicator applies the same function to the same bytes; an adjudicator that cannot apply it declines before the deal is agreed. The fallback and the appeal judge the same view.
- **The hold:** unchanged. The view selects what is judged, never what is delivered or paid.
- **Defended judgment:** the defences run on what the panel reads. The view is bytes of the delivery in the data position; no terms text and no pointer reaches the prompt, and nothing in the excluded part reaches a judge.

## Residuals

- **Version skew.** An adjudicator on a build before schema v0.23 cannot parse terms with a view, so it cannot decide them; the deal passes to the next adjudicator or the default outcome. Advertising view support on the adjudicator record is a follow-up.
- **The live store is 1 MiB.** Crow's Durable Object stores at most 1,048,576 ciphertext bytes (`DEMO_MAX_CIPHERTEXT_BYTES`), so the public operators still refuse a larger delivery. Raising it is a deploy, with its own measurement of the World's memory.
- **The intake constant and the schema differ by 28 bytes.** `MAX_CIPHERTEXT_BYTES` in intake is 10 MiB plus 28, while a stored or signed ciphertext is at most 10,485,760 bytes. The seller adapter uses the smaller number.
- **What the view leaves out is unjudged.** By design: the buyer agrees to it (D28, D32).

## Open questions (for a revival)

1. **Is the 1 MiB judged limit what bounds what judges read?** No [measured]. The panel prompt holds at most 100,000 characters of the deliverable (`DEFAULT_MAX_DATA_CHARS`, crow `packages/judgment/src/prompt.ts`); a longer judged input is sampled and the deal escalates. The 1 MiB limit bounds the checks and the screen. A large report therefore needs either a view of at most 100,000 characters for the panel, or a checks-only deal.
2. **Should the checks read the view or the whole delivery?** At 10 MiB the checks do not fit a 128 MB host (D108), so this draft has them read the view. A buyer who wants a field checked must include it.
3. **Which selection language?** JSON pointers with a wildcard stream and select only; the report-mapping language restructures and could put terms text into the judged data.
4. **Should the seller's preflight warn when a rubric deal's view exceeds 100,000 characters,** since the panel would sample it and escalate?
5. **The live store.** Crow's Durable Object stores 1,048,576 ciphertext bytes; a larger delivery needs that raised and the World's memory measured.
6. **Version skew.** Should adjudicators advertise view support on their record, so a party sees which can judge a view before signing?
7. **Seller-side pieces** (a configurable read cap and compact output) landed separately in crow PR 1090; a revival builds on those.

