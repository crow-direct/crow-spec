# ADR-0061: Adjudication gets its own normative document, `adjudication.md`, refining the seed

- **Status:** Proposed, 2026-12-05. Adopted under the repository's autonomy rule; Rafa may overrule any line. Rafa confirmed on 2026-12-05 that adjudication is the third pillar, beside escrow (`protocol.md`) and the Vault (`vault.md`).
- **Superseded in part.** Decision 4 is superseded. Its first reading by ADR-0062 (a defect is cured before `deliverBy`), ADR-0066 (a missing ciphertext is a defect; the cure notice) and ADR-0067 (`hold.md` 8.4 now says it). Its second reading by ADR-0064: the family count is a parameter, two when the policy is silent. Read `adjudication.md` 8.3, 8.4 and 9.2.
- **Since this record (reviewed 2026-12-10):** adopted (D119).
- **Date:** 2026-12-05
- **Builds on:** ADR-0001 (neutrality), ADR-0006 (defended judgment), ADR-0031 (phase one: no party appeals or bonds), ADR-0036 (a deal is judged under the policy it bound), ADR-0043 (no one-family decision), ADR-0049 (overlong free text is cut), ADR-0050 (coded verdicts), ADR-0053 (the seed is a short normative spec), ADR-0058 (no plaintext on the rails after settlement), ADR-0060 (the Vault's own document); D27 to D29, D35, D57.
- **Changes:** adds `adjudication.md` at v0.10001, this record and D119. The README links it in one line. `CONTRIBUTING.md` gives it its own version and tags. No change to `protocol.md`, so its version stays v0.20013.

Labels: **measured** (read in the source on 2026-12-05), **inferred**.

## Context

- **The parties choose their adjudicator** (property 1; P 3). Today only Crow's adjudicator exists, and what an adjudicator must do is spread across `protocol.md` section 9 (five rules), the reference implementation's judgment document and a dozen decision records [measured].
- **Another party cannot build a compatible adjudicator from that.** Panel selection, the policy's contents, the output check, the family rules, the record's fields and hash, and what an adjudicator does when it cannot open its envelope are written only in code or in records that mix decisions with measurements [measured: crow-direct/crow `packages/judgment`, `apps/adjudicator`].
- **The seed stays short on purpose** (ADR-0053). Putting these rules into `protocol.md` would double its length and move its version for every judging change.

## Decision

1. **`adjudication.md` holds the adjudicator's rules,** in BCP 14 keywords: roles and declining, the judging basis and what the policy pins, the order of judgment, panel selection (with `panel-1` written out), the defences as testable rules, aggregation and its defaults, the key duties, the judgment record, deadlines and the default outcome, private inference, a reserved place for appeals and bonds, and a conformance list.
2. **It refines `protocol.md` and keeps every rule in it.** Unlike `vault.md`, it is part of the Holdback protocol: it cites `protocol.md` normatively and `protocol.md` takes precedence over it.
3. **Its own version.** `v0.1` plus a four-digit counter, tagged `adjudication-v0.1nnnn`, so a judging change does not move the seed's pin. Its "Refines" line names the `protocol.md` version it was checked against.
4. **No seed rule changes.** Two readings are recorded here so a reviewer can contest them:
   - P 8.4 says a fact not established rejects. `adjudication.md` 8.3 and 8.4 keep that, with one narrow case: when the fault may be the adjudicator's own or nobody's (it lost the secret for the key it published, or the ciphertext cannot be fetched), it signs nothing and its turn passes, as ADR-0059 section 2 says. When it holds the matching secret and the seller's envelope still does not open, or a fetched ciphertext fails its hash, it rejects; otherwise a seller could corrupt its envelopes to shop for a turn or a default (coordinator's ruling, 2026-12-05). The reference build signs nothing in the held-key case and retries the wrong-hash case [measured: `apps/adjudicator/src/service.ts`, `mapIntakeError`]; Appendix A records both as gaps.
   - P 9.2 forbids a decision on one family's verdicts. `adjudication.md` 9.2 applies it to every panel decision. Negotiated dispute clauses (D29) are reserved for a critical extension (13.2), as are party appeals and bonds. D27a's flagged appeal can reject after a timeout on fewer than two families' verdicts (ADR-0043 section 4), so the reference build does not meet 9.2 in that path; Appendix A records it.
5. **Appendix A is informative.** It states what the reference adjudicator meets today, labelled measured or inferred, and moves to the implementation's own map when that map covers this document.

## Alternatives

- **Grow `protocol.md` section 9.** Rejected: ADR-0053's short seed, and one version for two rates of change.
- **A standalone protocol like `vault.md`.** Rejected: adjudication is a role inside a Holdback deal; its rules cannot stand without the terms, the decision and settlement's checks.
- **Leave the rules in the reference implementation's judgment document.** Rejected: it mixes defaults, measurements and history, and a second implementation would copy accidents of the code.

## Consequences

- An independent party can build an adjudicator and check it against seventeen conformance items.
- The reference build has six gaps against the new rules, listed in Appendix A: the check kinds outside `policyHash`, no output schema named in the policy, the buyer's sealed key not recomputed deterministically, no reject for a wrongly sealed envelope or a ciphertext that fails its hash, the flagged-appeal path of D27a, and two record fields.
- `panel-1` becomes a written rule; the reference build's selection function must keep matching it.

## Litmus tests

- **Neutrality:** strengthened in text. Section 11 states that silence, lateness or a decline passes the turn, and that no adjudicator holds any power but a signed decision on its turn.
- **The hold:** unchanged.
- **Defended judgment:** written down as testable rules: checks first, pinned models from two families, a recomputable panel, no second draw, data never in instruction positions, schema or abstain with two bounded exceptions, and no panel decision on one family.
