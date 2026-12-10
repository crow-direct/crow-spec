# ADR-0068: Crow's adjudicator reads the panel's family minimums and shares from the policy

- **Status:** Proposed, 2026-12-09, under the in-repository autonomy rule. Rafa may overrule any line.
- **Since this record (reviewed 2026-12-10):** adopted (D128) and built in crow-direct/crow as `agg-9` and schema v0.21. ADR-0069 closes both points under "What this leaves open".
- **Date:** 2026-12-09
- **Builds on:** ADR-0064 (the protocol sets no safety floor), ADR-0036 (a deal is judged under the policy it bound), ADR-0043 (no one-family decision after a fault), D31.
- **Changes:** crow `spec/schemas` v0.20 to v0.21 (`adjudicator.schema.json`, `common.schema.json`'s Fraction description), `packages/core` (types, the registration parser), `packages/judgment` (`terms.ts`, `aggregate.ts`, `kept.ts`, `pipeline.ts`; aggregation `agg-9`), `apps/adjudicator` (`policy.ts`, `service.ts`, `kept-policies.json`, the shadow and calibration scripts), `apps/operator` (`registrations.ts`), `packages/testkit`. crow-direct/crow#983. No signed type changes; the EIP-712 domain stays 0.8.

Labels: **measured** (run on crow branch `crow-983-panel-parameters`), **inferred**.

## Context

ADR-0064 turned the protocol's family and share floors into parameters with defaults, and listed four gaps in Crow's adjudicator [measured, crow#983]:

1. `aggregate.ts` fixes the decision family minimum at 2, for the valid verdicts, the passes behind an accept, and the fails behind a reject after a fault.
2. `adjudicator.schema.json` sets `minimum: 2` on both family fields, plus floors the spec never had: panels of at least 3 and 5 judges, and at least 2 and 3 valid verdicts.
3. `validateFraction` refuses a share of one half or less, and aggregation keeps a pass-over-fail tie rule.
4. The judgment record does not state the panel's numbers.

## Decision

1. **The policy gains two optional fields,** `minDecisionFamilies` and `minDecisionFamiliesAppeal`: the model families a panel decision rests on, per role. When a field is absent, the value is 2. An optional field keeps the hash of every existing policy, Crow's default included [measured].
2. **The schema drops the floors** ADR-0064 removed. Panel sizes take 1 or more, family minimums 1 or more, and valid-verdict minimums 0 or more.
3. **One consistency rule replaces the one-half floor,** as ADR-0064 decision 2 says. Each share is above 0 and at most 1, and the accept and reject shares sum to more than 1. The registration parser, the binding check and the pipeline refuse a policy that breaks it.
4. **Self-contradictions are refused, nothing else (D31).** Refused: shares that sum to 1 or less; a family minimum above its panel size (the appeal's is new); a zero or fractional minimum. Allowed: a decision family minimum above the panel size. Such a panel never decides, and the undecided default applies (ADR-0064, "Borderline, kept").
5. **Only a new aggregation version, agg-9, reads the new numbers.** agg-9 is agg-8 (crow#994: a silent seat never counts toward an accept) plus the role's decision family minimum, and without the pass-over-fail tie rule, because the sum rule already keeps an accept and a reject from both holding. A party that picks an accept share of 1/2 gets an accept on a 2-2 split. agg-3 to agg-8 stay frozen (ADR-0036; agg-8 reached crow's main on 2026-12-09). With them, a policy that sets a decision family minimum other than 2, or a share at or below one half, is refused before the primary signs (`policy_mismatch`).
6. **Crow's default stays as it is.** Two families seated, two behind every decision, 2/3 shares. The default policy names neither new field.

## What this leaves open

- **The judgment record does not state the numbers yet** (ADR-0064 decision 3). Adding a field to the record moves the replay hash of every kept version under ADR-0036, so it needs its own aggregation version and a change to `judgment.schema.json`. That is a follow-up.
- **The primary serves the policy as registered.** It does not yet fill in the defaults for absent fields when it serves the policy before a party signs (ADR-0064 decision 3, 3.2).

## Alternatives

- **Honour the new numbers in agg-5 to agg-8 too.** At the default values nothing changes, and no deal bound to them could carry other values. Rejected: a frozen version would then mean different things on builds before and after this change, which ADR-0036's labels exist to prevent.
- **One field for both roles.** Rejected: ADR-0064 sets the numbers per role, and the existing family minimums are already per role.
- **Keep the tie rule in agg-8.** Rejected: it would quietly turn an accept share of 1/2 into a strict majority, the floor ADR-0064 removed.

## Litmus tests

- **Neutrality:** unchanged. A one-family or simple-majority panel still has the fallback, the escalation and the default outcome behind it. Both parties sign the policy hash, so neither can change the numbers alone.
- **The hold:** unchanged.
- **Defended judgment:** the defences against injection, gaming and steering are unchanged, and so is crow#994's rule that a silent seat never counts toward an accept. The defence against correlated error becomes the parties' choice, with Crow's default of two families and 2/3.
