# ADR-0060: The Vault's rules are a second standalone protocol document, `vault.md`

- **Status:** Proposed, 2026-12-05 (T-714). Adopted under the repository's autonomy rule; Rafa may overrule any line. Rafa, 2026-12-05: "write the hard small-core protocol spec for vault (scope is commerce controls and approvals) and add to spec repo".
- **Since this record (reviewed 2026-12-10):** adopted (D118). `vault.md` is the text: read its section 3 for the seed rules, which ADR-0063 changed. `protocol.md` is `hold.md` since v0.20016.
- **Date:** 2026-12-05
- **Builds on:** ADR-0001 (neutrality), ADR-0002 (the hold), ADR-0038 (mandate limits), ADR-0041 (spend controls are a protocol of their own), ADR-0053 (the seed is a short normative spec); D26, D31, D32, D84.
- **Amends:** ADR-0041, on where the protocol's definition lives: its rules are now written in this repository, beside Holdback's, as their own document. The contracts stay in the reference implementation.
- **Changes:** adds `vault.md` at v0.10001, this record and D118. The README links it in one line. `CONTRIBUTING.md` gives `vault.md` its own version and tags. No change to `protocol.md`, so its version stays v0.20013.

Labels: **measured** (read in the source on 2026-12-05), **inferred**.

## Context

- **ADR-0041 made spend controls a protocol of their own,** with Holdback seeing only a funded payer. Its rules live in the reference contracts, their interface descriptions, a design record and an audit-readiness note, not in one normative text [measured: crow-direct/crow `vault/src/ICrestVault.sol`, `vault/docs/design.md`, `vault/docs/audit/readiness.md`].
- **Contract signers widen who can approve.** The next version (`vault-next-version`, merged pull request 962) accepts ERC-1271 program accounts as principals, controllers and signers, and its red team on 2026-12-05 fixed a relabelling gap. Its known limit K-22 depends on onboarding admitting only accounts that bind their own address, a rule that lives outside the contracts [measured: `vault/docs/audit/readiness.md`, K-22].
- **Approval surfaces now exist.** approve.crow.direct shows owner changes for passkey approval, and its red team asked that every seller address and every copied cap be shown in full [measured: crow-direct/crow commit `e2df2a76`].
- **Other implementations and auditors need one text** that says what any implementation of agent spend controls must do to be compatible and safe, without reading Solidity.

## Decision

1. **`vault.md` defines the Vault protocol.** It is written in BCP 14 keywords, stands alone and depends only on the external standards it names, like `protocol.md`.
2. **Two protocols, no dependency between their texts.** `protocol.md` defines Holdback; `vault.md` defines the Vault. Neither cites the other normatively. A Holdback deployment is one venue a vault may pay, named only as an example in the Vault's EVM binding. This keeps ADR-0041's one-way dependency: Holdback never needs the Vault.
3. **Precedence.** Each document takes precedence over every implementation of its own protocol. `vault.md` section 1 states its own; the README's line says so.
4. **Its own version.** `vault.md` is versioned `v0.1` plus a four-digit counter and tagged `vault-v0.1nnnn`, apart from `protocol.md`'s `v0.2nnnn` tags, so a change to one never moves the other's pin.
5. **Scope: commerce controls and approvals.** The core is eleven seed rules (its section 3): money leaves only by its routes; a grant never widens its parent; no one widens, resumes or reopens their own grant; a stop by authority always lands; checks and money move in one atomic step; every signed grant is bound and used once; a signature counts only for its signer; root powers belong to the principal, by transaction; no admin; committed money is out of the vault's reach; money is exact. Child vaults and fees are optional sections. Gas, storage layout and function selectors stay out unless a rule needs them.
6. **Rules that the reference build does not yet meet are kept.** Where the spec asks for more than the deployed build, the rule stands and the implementation's map records the gap. The reference implementation keeps that map beside its code, as the README's Implementations section asks.

## Alternatives

- **A section inside `protocol.md`.** Rejected: it would make the Holdback seed depend on spend controls, which ADR-0041 ruled out, and move Holdback's version for Vault changes.
- **A description of today's Solidity.** Rejected: an auditor could not tell a rule from an accident of the code, and a second implementation would copy defects.
- **Keep the rules in the reference repository's design record.** Rejected: the design record mixes decisions, measurements and history; it is informative and changes with the code.

## Consequences

- An auditor can check one document of about 400 lines against any implementation, with a conformance list (its section 12) that names the rule each test checks.
- The deployed Sepolia build meets most rules; the contract-signer rules (program accounts in 8.2 and 8.4, 8.3.8, 8.5.1) and the module's check after the charge (9.3) need the next version's deploy [inferred from the source of both builds].
- Onboarding gets a protocol rule (8.4.4): admit as program-account principals or controllers only accounts that bind their own address.

## Litmus tests

- **Neutrality:** the spec forbids any reach into money a venue holds (seed rule 10, section 5.6), any admin and any role for a deployer (section 10.1). A vault cannot stop a funded deal from settling by its terms.
- **The hold:** unchanged. A vault funds a hold exactly as any payer does; money returns only by the venue's rules.
- **Defended judgment:** not touched.
