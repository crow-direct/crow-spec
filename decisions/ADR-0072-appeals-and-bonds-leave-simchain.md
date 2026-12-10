# ADR-0072: Party appeals and bonds leave SimChain

- **Status:** Proposed, 2026-12-10. Rafa decided its main line the same day (D133). Rafa may overrule any line.
- **Date:** 2026-12-10
- **Raised by:** crow-direct/crow#1129, after a read-only study of the code the current product does not use (2026-12-10, crow `main` at `f3023aeb`).
- **Builds on:** ADR-0031 (the phase-one contract scope), ADR-0007 (bonded adjudicators), ADR-0014 (incentives and backers), ADR-0053 (the normative protocol spec), ADR-0061 (the adjudication spec); D21, D27, D43, D57.
- **Supersedes:** ADR-0031 section 8, open point 5, "SimChain keeps appeals and bonds, as the full protocol's reference", and the sentences that repeat it: the last sentence of ADR-0031's "Amends" line ("and SimChain keeps it"), "SimChain keeps the full rule" in section 8 point 2, "SimChain's behaviour" under its litmus tests, and D57's "SimChain keeps appeals and bonds as the full protocol's reference". Every other line of ADR-0031 and D57 stands.
- **Changes (by crow-direct/crow#1130 to #1133):** crow `packages/core`, `packages/settlement/sim`, `packages/settlement/src`, `packages/settlement/evm`, `packages/sdk`, `packages/testkit`, `apps/operator`, `apps/adjudicator`, `apps/demo`, `apps/demo-cloud`, `examples/`, `tools/`, `fixtures/`, `formal/`, `tests/cut-feature-alignment.test.ts`, the docs and the agent guides. **No contract, no Forge test, no signed type and no file in crow `spec/schemas/` changes.** In this repository: a new module spec, `appeals-and-bonds.md`, and one pointer in `adjudication.md` section 13.

Labels: **measured** (read or counted by this task at crow `main` `fbeb908976fdb51d1d7431f0de195e45331901c1`, 2026-12-10), **documented** (stated in the cited record), **inferred**.

## Context

- **No deployment runs a party appeal or a bond.** The phase-one contracts have neither since they went live on Sepolia on 2026-11-13 [documented: ADR-0031, D57]. The operators and the local worlds that partners rehearse on run core's `phase_one` profile [measured: `packages/settlement/sim/simchain.ts`, the `profile` of a genesis]. Only the scenario fixtures, the scripted demo and SimChain's own tests run the `full` profile, which keeps both.
- **The code is still carried everywhere.** At `fbeb9089`, outside the contracts, the Vault and the decision records, 214 source files and 156 test files name a party appeal or a bond in about 1,950 source lines and 860 test lines, and 22 whole files (67 KB) exist only for them [measured by text match; a lower bound, since a function body counts only its matching lines].

  | Area | Source files, lines | Test files, lines |
  | --- | --- | --- |
  | `packages/core` | 7, 91 | 9, 102 |
  | `packages/settlement/sim` | 3, 64 | 8, 113 |
  | `packages/settlement/evm` and `src` | 6, 30 | 4, 27 |
  | `apps/operator` | 10, 108 | 8, 88 |
  | `apps/adjudicator` | 5, 42 | 8, 157 |
  | `apps/demo`, `apps/demo-cloud` | 15, 91 | 25, 82 |
  | `packages/testkit`, `packages/sdk`, `packages/judgment` | 8, 62 | 12, 31 |
  | `examples/`, `tools/`, `scripts/` | 53, 271 | 32, 107 |
  | `fixtures/`, `tests/` | 0, 0 | 47, 152 |
  | `formal/` | 20, 230 | 0, 0 |
  | `docs/`, `site/`, `README.md`, `CLAUDE.md` | 51, 415 | 0, 0 |
  | `spec/` (not changed by this ADR) | 28, 206 | 0, 0 |

- **The carried code is not the design that returns.** ADR-0031 says appeals and bonds "return together, with the fixes their findings need: a minimum appeal bond in the signed terms, a bond for the appeal adjudicator, and a refusal of terms the bonds cannot pay" [documented]. Two findings in that code block mainnet (L-3 and L-5). SimChain is a reference to a design already known to change.
- **The protocol spec does not hold the design.** `hold.md` v0.20017 names the appeal adjudicator for escalations only and says nothing of a party appeal or a bond. `adjudication.md` v0.10006 section 13 reserves both: "This version has no party appeals and no adjudicator bonds" [measured: read at this repository's `a3f9af5`]. Filing, the appeal bond, the appeal decision's effect, expiry, the overturn payout, adjudicator bonds and backers are written down only in ADR-0007, ADR-0014, D21, D27, D43 and the code.
- **Rafa's decision, 2026-12-10:** "Appeals and bonds: remove from simulator, move to wherever we are tracking phase 2 build, if appeals and bonds are not in hold or adjudicator protocol spec, create new protocol spec specifically for that module."

## Decision

### 1. Party appeals and bonds leave SimChain and every part of crow that exists only for them

After the change, no code path outside crow's `spec/`, `contracts/` and `vault/` files a party appeal, decides one, expires one, posts or reserves a bond, checks bond coverage, or pays from a bond. The first decision by the primary or the fallback adjudicator is final in both of core's profiles, as it already is in `phase_one`.

**What leaves:**

| Area | What leaves |
| --- | --- |
| Core state machine | The appeal state of a first-instance decision, the events `file_appeal` and `expire_appeal`, `stepAppeal`, the appeal branch of a settled commitment, the open-appeal beacon round, the acceptance's bond-coverage check and its `unencumberedBond` input |
| SimChain | The `appeal` submission, the `appeal_expiry` timeout, the appeal bond and appeal fee accounts, the appeal decision's postings and the overturn payout, the bond pool (junior and senior tranches), reservations, the coverage refusal, the seller's compensation from bonds on a default, `bond.slashed` |
| Operator | The appeal prepare and submission, the `appeal-expiry` trigger, the bond reads of an adjudicator listing, the refusal of a selection whose fallback lacks free bond |
| Reference adjudicator | Its pass on a party appeal, the party-appeal clauses (D27c), the key an appeal decision carries, its bond-coverage refusal |
| Clients and tools | The SDK's appeal operation, `examples/e2e-scenarios-appeal.ts` and its test, the appeal and bond steps of the examples, the demo's appeal beat and bond review, the audit tools' appeal and bond rules |
| Test kit and fixtures | The scenario steps `appeal` and `expire_appeal`, the fixtures with a party appeal step or a bond-coverage refusal, the bond genesis, the SimChain-only exclusions and known differences that exist for bonds |
| Formal model | `FileAppeal`, `DecideAppeal`, `ExpireAppeal`, `TickAppeal`, the bond variables, the coverage precondition and the bond invariants, in both profiles |
| Docs and agent guides | Every sentence that says SimChain runs party appeals or bonds |

**What stays:**

- **Escalation.** The primary or the fallback may sign `escalate`; the appeal adjudicator decides `accept` or `reject` within `appealDecideSec`, under a seed from the beacon round after the escalation; it cannot escalate; when it is silent, anyone triggers the default outcome. The appeal adjudicator keeps its name, its role string `appeal`, its panel and the flagged-case rule (D27a).
- **The fallback, the default outcome (a refund to the buyer), early accept, mutual settlement and reclaim.**
- **Core's two profiles.** `full` and `phase_one` still differ in the funding scheme, third-party payouts in a mutual settlement, the recorded offer expiry, the two funding steps and the `Defaulted` state. This ADR does not collapse them.
- **Every contract, every contract event and every Forge test.**
- **The signed types and the schemas** (decision 4).

**Two rules now hold in both profiles,** as they already do in `phase_one` (ADR-0031 section 8, ADR-0033): `timing.appealWindowSec` is 0, and the acceptance's `bondReserved` is 0. A signed appeal window or bond reservation that nothing honours would be a false statement in the parties' record (D26).

### 2. The design moves to the protocol spec

A new module spec in this repository, `appeals-and-bonds.md`, holds the design of party appeals and bonds: who may appeal and when, the appeal bond and fee, the appeal adjudicator's decision, expiry, the overturn payout, adjudicator bonds, coverage, the default's compensation, backers, and the messages and events. It is written from the behaviour of crow at `fbeb9089` and its tests, and every rule in it is reserved: no version of `hold.md` or `adjudication.md` runs it. It marks each point the findings leave open. `adjudication.md` section 13 points to it.

### 3. The later phase starts from one commit

Crow `main` at `fbeb908976fdb51d1d7431f0de195e45331901c1` (2026-12-10) is the last commit that holds all of the code and its tests. The later phase reads it with `git show fbeb9089:<path>`; the paths are in decision 1's table and in the module spec's appendix. The work item for the return is kept on the maintainers' roadmap (crow `docs/private-materials.md`), with this ADR, the module spec and the commit.

### 4. The schemas and signed types wait for their own decision

These still name a party appeal or a bond, and nothing reads them [measured at `fbeb9089`]:

| In `spec/schemas/` | State after this ADR |
| --- | --- |
| `appeal.schema.json`, the signed `Appeal` type | No operator accepts one |
| `AdjudicatorAcceptance.bondReserved` | Signed; must be 0 |
| `timing.appealWindowSec` | Signed; must be 0 |
| `Decision.appealGround` | Refused when present |
| The event kinds `appeal.*` and `bond.*`, and `BondMovement` | Never produced |
| `appealState` in the commitment state | Always `none` |
| The rulebook's `appealBondRateBps`, `appealFee`, `windowCoverageRatioBps`, `firstLossShareMinBps`, `bondNoticePeriodMinSec`, the seller's compensation rate, and the adjudicator's `pool` | Required by the schema; not enforced |
| The problem type `coverage_exceeded`, the trigger kind `appeal-expiry`, the prepare kind `appeal` | Named; never returned or always refused |

Removing a signed field moves the EIP-712 domain version and every hash vector; removing a response field or an enum value changes what an integrator's validator accepts. Each is a schema change with its own ADR and a version bump (crow `CLAUDE.md`, hard rules). ADR-0031 left three candidates open; this ADR adds the rows above to that list and adopts none.

### 5. The sentence in `CLAUDE.md`

Litmus test 3 ends "SimChain keeps both." The proposed wording, which is Rafa's edit:

> Appeals are backed by the adjudicator's bond. Phase one sets this line aside: no party appeals and no bonds run, on chain or in SimChain, and the first decision by the primary or the fallback adjudicator is final (Rafa, 2026-11-11 and 2026-12-10; D57, D133; ADR-0031, ADR-0072). The protocol spec keeps their design for a later phase (crow-spec `appeals-and-bonds.md`).

## Alternatives considered

- **Keep both in SimChain (ADR-0031's choice).** A runnable reference stays. Every change to settlement or judgment keeps paying for code no deployment runs, and the reference is of a design with two findings that block mainnet. Rafa chose the removal.
- **Move the code to an archive folder or a long-lived branch.** It would still be read by searches and would drift from `main` with every refactor. Git history already holds it at a named commit, with its tests passing.
- **Collapse core to the phase-one profile.** One profile is simpler still, but it would also remove Permit2 funding, third-party payouts and the recorded offer expiry from SimChain, which Rafa's decision does not cover; D130 (proposed) plans Permit2 for the next contract version. Left as a question for Rafa.
- **Remove them from the signed types and schemas in the same change.** The types would say only what runs. It is a breaking change for anyone who validates against the schemas or checks a hash vector, so it gets its own ADR (decision 4).
- **Write no spec and rely on the ADRs and the commit.** The design would live in six records and in code that no longer runs. Rafa's decision asks for a spec.

## Consequences

- **Nothing runnable shows a party appeal or a bond.** The spec and the commit are the reference. The fixtures that showed their properties leave with them (the coverage refusal against a self-dealing adjudicator, the honest seller who survives an appeal, the seller's compensation on a default).
- **SimChain and the contracts agree on more.** A default refunds the buyer and pays the seller nothing in both. The list of SimChain-only fixtures shrinks, so the local comparison against the contract covers more of them.
- **The guard test gets stricter.** `tests/cut-feature-alignment.test.ts` stops excluding `packages/settlement/sim/`.
- **The scripted demo matches the live deployment:** no appeal beat and no bond review.
- **What phase one gave up stays given up, now everywhere.** A wrong first decision has no remedy in the protocol; the loss is bounded by one deal's price and fee, and the recourse is the signed record and the law (D26). ADR-0031's "What gets weaker" stands as written.
- **A stored SimChain journal replays only under the rules it was written with.** A journal written under the full profile that holds terms with an appeal window above 0, a party appeal, or an acceptance that reserved a bond is refused on replay, so a world that stores one does not open under the new code [measured by the removal's red teams]. Only the demo's cloud Worker stores a journal. Such a world fails to open with a message that names the refused entry and the remedy: the build that wrote it, or a new world name. The live Sepolia path replays nothing.
- **The return is a new build, not a revert.** It needs the fixes ADR-0031 names, a schema version, and the open points the module spec lists.

## Litmus tests

- **Neutrality:** passes. The removal takes away transitions after a final state and a refusal before funding; it adds no step and gives no actor a new way to stop a settlement. An adjudicator with no bond can accept a deal on SimChain, as on the contracts. Each `neutrality.*` fixture that stays still completes.
- **The hold:** passes. Fewer accounts hold money: no appeal bond, appeal fee or bond pool. A deal settles once, and the escrow's balance goes only to the two addresses the terms name and the deciding adjudicator.
- **Defended judgment:** the line "Appeals are backed by the adjudicator's bond" is set aside in SimChain too. The other lines stand: deterministic checks first, a panel of pinned models selected by commit-reveal, and the panel's defenses. Protocol property 2, "any capital holder can join the bonding", has nothing to join until bonds return.

## Research pass

This task read ADR-0007, ADR-0014, ADR-0031, D21, D27, D43 and D57, `hold.md` and `adjudication.md` at `a3f9af5`, and crow's core, SimChain, operator, adjudicator and test kit at `fbeb9089`, and counted the code by area. A red team and a review read each removal before it merges (crow-direct/crow#1130 to #1133).

## What waits on Rafa

1. The sentence in `CLAUDE.md` (decision 5).
2. Whether the schemas and signed types drop appeals and bonds, and when (decision 4).
3. Whether core keeps two profiles once this lands (the third alternative).
