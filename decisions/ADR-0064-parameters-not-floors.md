# ADR-0064: The protocol sets no safety floor; the parties set the numbers, with defaults

- **Status:** Accepted, 2026-12-05. Decided by Rafa, who set the principle on 2026-12-05 and approved this record for merge the same day.
- **Since this record (reviewed 2026-12-10):** the four gaps in Consequences are closed in crow-direct/crow for policies that bind `agg-9` (ADR-0068: the numbers come from the policy) or `agg-10` (ADR-0069: the record and the listing state them). Crow's default policy still binds `agg-7`.
- **Date:** 2026-12-05
- **Builds on:** ADR-0001 (neutrality), ADR-0006 (defended judgment), ADR-0015 (user choice), ADR-0043 (no one-family decision), ADR-0053 (the seed is a short normative spec), ADR-0061 (`adjudication.md`); D28, D31, D32.
- **Changes:** seed rule 7 and sections 5.5, 9.2, 11 and 11.1 of `protocol.md` (v0.20014 to v0.20015); sections 1, 2, 3.2, 4.2, 4.3, 6.3, 7.5, 9.2, 10.1, 10.2, 12, 14, 15 and Appendix A of `adjudication.md` (v0.10002 to v0.10003). It lands after ADR-0062, the seller's right to cure, and keeps its rules; `standards.md`; this record and D122. No signed message's fields change, so the domain version stays `0.2`.

Labels: **measured** (read in the source on 2026-12-05), **inferred**.

## Context

Rafa, 2026-12-05: "Do not set a safety floor, we aren't in the business of defining safety for a user, change to parameters".

- **The cores were parametric except for a few floors** [measured, in the text at v0.20013 and adjudication v0.10001; v0.20014 and v0.10002 kept them]:
  - seed rule 7 and P 9.2: a panel from "at least two model families", and "A decision MUST NOT rest on one family's verdicts alone";
  - `adjudication.md` 4.2 rule 4: a family minimum "at least 2", or a rule that "never gives less than 2";
  - `adjudication.md` 4.2 rule 7: accept and reject fractions "greater than one half";
  - `adjudication.md` 4.3 rule 3: the registry's active entries "from at least two model families";
  - `adjudication.md` 9.2 rules 1 to 3 and 12 rule 2: two families behind every panel decision, behind every accept, behind a reject after a fault, and under private inference.
- **Each floor protects one party's judgment of quality,** not the protocol's ability to settle. A buyer that wants one family, or a simple majority, harms no one but itself, and a buyer that wants protection writes it into the terms before it signs (D28, D32).
- **The rest of the protocol already works this way.** D31 says the protocol does not decide values the parties can manage; P 6.7 refuses only what is malformed, unrepresentable or self-contradictory; P 10.1 item 9 bans "limits on what the parties may agree beyond what settlement can process".
- **One format was overfitted.** P 5.5 fixed the body hash to canonical JSON [RFC 8785], and `adjudication.md` repeated JSON for the policy, the registry, the input hash and the record, while the same core leaves the cipher, the sealing scheme and the content hash to the binding [measured].

## Decision

1. **Floors become parameters with defaults.** The judging policy the terms bind by hash sets each number; when it is silent, the default applies:

   | Parameter | Where | Default when the policy is silent |
   | --- | --- | --- |
   | Family minimum, per role: families the panel seats | `adjudication.md` 4.2 rule 4, 6.3 | 2 |
   | Decision family minimum, per role: families a panel decision rests on | 4.2 rule 4, 9.2 | 2 |
   | Accept fraction and reject fraction | 4.2 rule 7, 9.3 | 2/3 each, the values every released Crow policy uses [measured: crow `apps/adjudicator/src/kept-policies.json`] |

   P 9.2 and seed rule 7 say the terms set the family numbers, two each when silent. The policy remains the place they live, because the terms bind it by hash and both parties sign that hash.

2. **One consistency rule replaces the one-half floor.** The two fractions MUST sum to more than 1, each above 0 and at most 1. Then the accept rule and the reject rule never both hold for the same votes, whatever the vote values, because pass and fail votes together never exceed the valid verdicts. A policy that breaks it, or seats more families than seats, is malformed, and the adjudicator declines the deal (3.4). Of the two options, a sum rule or a named winner for a tie, the sum rule was chosen: it is one inequality, needs no new field, and leaves 9.3's "anything else is undecided" intact.

3. **The numbers are visible to both parties.** The primary states each role's family minimums and fractions, defaults included, when it serves the policy before it signs (3.2). When a panel judged, the judgment record states the numbers it ran under (P 9.2; `adjudication.md` 10.1 item 7). A `cure` or a decision by checks alone calls no panel, so its record has none to state. A party sees what it agreed to before signing, and a court sees what the decision ran under after.

4. **The encoding moves to the binding.** P 5.5 asks for a canonical encoding that gives one byte string for each body; the binding names it, as it names the cipher and the hashes. The EVM binding keeps JSON [RFC 8259] canonicalised by RFC 8785, and keccak256 over its bytes. `adjudication.md` says "the canonical encoding the binding names" for the policy, the registry, the input hash and the record, and the keccak example leaves 6.3; the binding's body-hash row now says it also serves raw bytes. The P 5.5 change was needed to keep `adjudication.md` from contradicting the seed, which it may not do (its section 1).

5. **Crow's default panel stays as it is.** Two families, 2/3 fractions. Crow's `CLAUDE.md` litmus test 3 now names the multi-family panel as Crow's default, not a protocol mandate (a separate pull request in crow-direct/crow).

## What stays fixed, and why

These rules protect the protocol's integrity: what a decision means, and whether anyone can steer or replay it. A party cannot waive them for itself without letting the other party or an outsider game the deal.

- Pinned model IDs (`adjudication.md` 2, 4.3 rule 2); no second draw (6.4); seeds by commitment and beacon (6.1); untrusted content kept out of instruction positions (7.1); no tools, network or secrets for judges (7.2); the output-schema check (7.3); neutrality: no adjudicator can stop settlement (11.3).
- **Borderline, kept: "entries from one developer carry the same family"** (4.3 rule 3). It is not a minimum; it keeps a family count honest. Without it a registry could label two routes to one model as two families, and any family number a party chose would mean nothing.
- **Borderline, kept: the three facts before an accept** (P 8.4, seed rule 6). They decide what an accept means for settlement, since an accept releases the committed key with the price. A buyer who wants to skip them can accept on its own signature (P 8.6).
- **Borderline, kept: the deadline order and a non-zero `appealDecideWindow`** (P 7.1 rule 3). Those are values settlement cannot process otherwise, which D31 allows.
- **Borderline, kept: a decision family minimum above the panel size is allowed.** Such a panel never decides, and its undecided default applies (9.4). Settlement can process that, so it is a party's choice, not a contradiction. A family minimum above the panel size is refused, because no panel can be seated.
- **Not touched: protocol fees "at least" their declared rate** (P 7.5 rule 6). That protects a service's declared terms, not a party's judgment of quality.

## Alternatives

- **Keep the floors.** Rejected by Rafa's ruling, and at odds with D31 and ADR-0015.
- **Drop the numbers and leave them wholly to each policy, with no default.** Rejected: a policy that names nothing would have no defined behaviour, and two adjudicators could read silence differently.
- **Name a tie winner instead of the sum rule.** Rejected for this version: it adds a field and a new failure mode, and a sum above 1 already rules out the tie.
- **Leave P 5.5 on JSON and move only `adjudication.md`.** Rejected: `adjudication.md` would then contradict the seed.

## Consequences

- A deal can now run a one-family panel, or accept on a simple majority, if both parties sign a policy that says so. Crow's adjudicator cannot yet run such a policy; `adjudication.md` Appendix A lists four gaps, all measured: the decision family minimum fixed at 2 in `packages/judgment/src/aggregate.ts`; the policy schema's `minimum: 2` on both family fields, plus floors on panel size and valid verdicts the spec never had; `validateFraction` refusing one half or less, and a pass-over-fail tie rule in aggregation; and no step that states the defaults, and no parameter fields in the judgment record.
- Changing Crow's policy schema needs an ADR and a version bump in that repository (its hard rules). It is not part of this change.
- A non-EVM binding may pick another canonical encoding, such as deterministic CBOR, without changing the seed.

## Litmus tests

- **Neutrality:** unchanged. A one-family panel still has the fallback, the escalation and the default outcome behind it; a provider that vanishes faults its seats, the panel is undecided, and the default applies (P 10).
- **The hold:** unchanged.
- **Defended judgment:** the defences against injection, gaming and steering are unchanged. The family count and thresholds, the defence against correlated error, become the parties' choice, with Crow's default of two families and 2/3.
