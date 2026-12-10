# ADR-0069: Crow's record and listing state the panel's numbers

- **Status:** Proposed, 2026-12-09, under the in-repository autonomy rule. Rafa may overrule any line.
- **Since this record (reviewed 2026-12-10):** adopted (D129) and built in crow-direct/crow as `agg-10` and schema v0.22. Crow's default stays on `agg-7` until a deploy moves it.
- **Date:** 2026-12-09
- **Builds on:** ADR-0064 decision 3 (the numbers are visible to both parties), ADR-0068 (agg-9 reads them), ADR-0036 (a kept version never changes its record), ADR-0030 section 3 (what a node observed is unsigned).
- **Changes:** crow `spec/schemas` v0.21 to v0.22 (`common.schema.json` `PanelNumbers`, `judgment.schema.json` `panel.numbers`, the OpenAPI listing's `observed.panelNumbers`), `packages/judgment` (`terms.ts`, `kept.ts`, `pipeline.ts`; aggregation `agg-10`), `apps/adjudicator` (`service.ts`, `kept-policies.json`), `apps/operator` (`server.ts`), `packages/testkit`. crow-direct/crow#1062. No signed type changes; the EIP-712 domain stays 0.8.

Labels: **measured** (run on crow branch `claude/crow-1062-panel-params-92722c`), **inferred**.

## Context

ADR-0068 left two of ADR-0064's rules open in Crow [measured, crow#1062]:

1. The judgment record does not state the numbers a panel ran under (`adjudication.md` 10.1 item 7).
2. The primary serves its policy as registered, so a party reads an absent decision family minimum as absent, not as 2 (`adjudication.md` 3.2).

A new record field moves the replay hash of every kept aggregation version (ADR-0036). Filling the defaults into the served policy would move its hash away from the registered `policyHash`.

## Decision

1. **`PanelNumbers`:** one role's family minimum, decision family minimum, valid-verdict minimum, and accept and reject shares. All five are required, so a reader never applies a default itself.
2. **The record states them under a new version, agg-10.** agg-10 is agg-9's rule. When a panel judged, the record carries `panel.numbers`, the role's numbers with a missing decision family minimum written as 2. The family minimum is the one the panel was seated under. A decision by checks alone, or a cure notice, has no panel and no numbers. agg-3 to agg-9 keep their records and their replay hashes [measured: 24 new replay records, none changed].
3. **The listing states them before a party signs.** `GET /v1/adjudicators/{address}` serves `observed.panelNumbers.firstInstance` and `.appeal`, derived from the policy. The policy and `policyHash` stay as registered.
4. **The numbers sit in `observed`.** Clients that check or re-post a served record already drop `observed` and `bond` before they hash the body (crow `site/ref/adjudicators.txt`, `docs/api.md`). A new top-level field would have broken both [measured: crow's own registration test failed with it].
5. **Crow's default stays on agg-7.** Moving it to agg-10 is a deploy, after the deals bound to agg-7 are served.

## Alternatives

- **Add the field under agg-9.** Rejected: agg-9 reached crow's main on 2026-12-09, so ADR-0036 freezes its record.
- **Serve the policy with the defaults written in.** Rejected: its hash would no longer equal `policyHash`, and a party could not check the body it signs.
- **A top-level `panelNumbers` on the listing.** Rejected, as decision 4 says.
- **Leave the numbers to the reader.** Rejected: ADR-0064 decision 3 asks the adjudicator to state them, so two readers never apply different defaults.

## Litmus tests

- **Neutrality:** unchanged. The listing's numbers are derived and unsigned; a party checks them against the policy it signs by hash.
- **The hold:** unchanged.
- **Defended judgment:** the record becomes better evidence. A court or a party reads the numbers a decision ran under from the signed record itself.
