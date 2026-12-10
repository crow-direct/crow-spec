# ADR-0063: A vault holds one or more assets, with caps kept per asset

- **Status:** Proposed, 2026-12-05. Adopted under the repository's autonomy rule; Rafa may overrule any line. Rafa, 2026-12-05: "a vault holds a minimum of one asset (not token)".
- **Since this record (reviewed 2026-12-10):** adopted (D121). The rules are in `vault.md`. No build of the reference vault is multi-asset yet; `vault/docs/spec-map.md` in crow-direct/crow tracks the gap.
- **Date:** 2026-12-05
- **Builds on:** ADR-0060 (the Vault protocol spec), ADR-0041 (spend controls are a protocol of their own); D31 (parametrize, don't restrict), D118.
- **Amends:** `vault.md` seed rules 1, 2, 8 and 11 and section 5.1, which held one token per vault.
- **Changes:** `vault.md` v0.10001 to v0.10002, this record and D121, one `CHANGELOG.md` entry. No change to `protocol.md` or `adjudication.md`.

Labels: **measured** (read in the source on 2026-12-05), **inferred**.

## Context

- **`vault.md` v0.10001 holds one token per vault,** fixed at creation (its 5.1), and says "token" throughout its core, though the core is meant to be platform-agnostic.
- **A principal's money comes in more than one asset.** A principal who pays in two stablecoins today needs two vaults, two grant trees and two sets of signed slips, and an approver reads two sets of limits for one agent.
- **Amounts in different assets are not comparable without a price.** A price source is an outside dependency, and a charge that depends on it can be stopped or skewed by whoever runs it. The core needs none today.
- **Both builds of the reference implementation hold one token.** Each vault keeps one `token` address, set once in `initialize`, and every charge, withdrawal, fill and return moves that token [measured: crow-direct/crow `vault/src/CrestVault.sol` and `ICrestVault.sol` on `main` at `7eb06267` and on `vault-next-version` at `c91b05d4`].

## Decision

1. **"Asset", not "token", in the core.** An asset is anything the platform can hold and move in exact integer base units. The binding defines its identifier. The honest-token primitive becomes the honest-asset primitive (4.10), unchanged in substance.
2. **A vault holds one or more assets.** Creating a top vault names at least one; a child vault's set is its top vault's. The top principal adds an asset later by transaction only, as a root power (seed rule 8, 5.4).
3. **No asset ever leaves the set.** The vault never drops an asset, so it never drops one that holds a balance or an open commitment. A principal who wants agents to stop spending an asset narrows the root grant's caps for it, or takes them away, and withdraws the balance.
4. **Caps, counters and refusals are kept per asset.** `perPayment`, `perPeriod`, `total` and `maxOpen`, and the counters `inPeriod`, `spent` and `open`, are kept for each asset a grant names. `period`, `expiresAt`, `mayDelegate`, `list` and the grant's state are kept once. A charge names its asset and is checked only against that asset's caps. A grant whose caps do not name an asset cannot spend it, and neither can any grant below it. A grant never widens its parent, per asset. Taking an asset's caps away is a narrowing that keeps that asset's counters, so caps given back restart no period or total.
5. **When an asset joins the set,** the root grants of the top vault and its child vaults get no limits for it, and no other grant gets caps for it. Adding an asset widens no agent's power.
6. **Every route moves one named asset:** withdrawal, charge, fill, return and fee. A fee is owed and paid in the asset of its charge, at the one rate fixed at creation. The top principal's withdrawal reaches any balance the vault holds, in its set or not, and a child's return any balance of an asset it holds, so nothing sent by mistake is stuck.
7. **Slips sign each asset beside its caps,** so a signed cap never applies to another asset. Caps that name an asset twice, or one outside the set, are malformed and refused.
8. **The approval surface shows each asset by its whole identifier,** never by a name or symbol alone, with each cap next to its asset in base units exactly as signed. A converted figure may sit beside it, since an asset reports its own decimals.
9. **No price in the core.** Seed rule 11 now says the rules never add or compare amounts in different assets. Caps valued across assets stay out of the document; an implementation may add them as a feature that only refuses more.
10. **The EVM binding.** An asset is the address of an ERC-20 token contract with ERC-3009. The slip type keeps its top-level fields; `Caps` now carries an `AssetCaps[]` array in strictly ascending order of address, compared as unsigned 160-bit integers, so each set of caps has one encoding. The domain stays `{name: "Crest", version: "1"}`: the changed `Caps` type changes the type hash, so a v0.10001 slip never verifies under v0.10002's encoding, which meets section 1's version rule. A vault answers an asset's ERC-1271 question only when the caller is the asset the charge named.
11. **The native coin is not an asset in the EVM binding.** It offers no transaction-scoped authorization (4.5), so a charge could only push it, and a push runs the receiver's code, which 4.10 rules out. The binding refuses the zero address, the address ERC-7528 reserves for the native coin, and any address with no code. A later binding version that finds a safe pull for the native coin would use the ERC-7528 address as its identifier.

## Alternatives

- **Assets fixed at creation.** Simpler, but a principal who takes up a new stablecoin would need a new vault, new grants and new slips. Adding later costs one root power and widens no agent's power, since a new asset has caps on the root only. Rejected.
- **Removing an asset.** Removal while a balance remains can be blocked by anyone who sends one unit, or it needs a forced withdrawal inside the removal. A zero or absent root cap stops every charge in that asset, and a withdrawal empties it. Rejected as machinery with no need.
- **Caps in one unit of account across assets.** Needs a price source, an outside dependency that can stop or skew charges. Rejected for the core.
- **Every grant field per asset,** including `period`, `expiresAt`, `mayDelegate` and `list`. Expiry, delegation and the counterparty list describe the agent, not the money. Kept once to stay small.
- **`maxOpen` once per grant.** A count of commitments is comparable across assets, but one rule for all caps is easier to state, check and show. Kept per asset.
- **A new domain version for the EVM binding.** Not needed: the type hash already changes. The existing name and version stay, as the brief asks.

## Consequences

- Neither build of the reference implementation meets the multi-asset rules, and neither follows the new slip type. The deployed slip type has no `signer` field; the next version's has `signer` but the single-asset `Caps` [measured: `SIGNED_GRANT_TYPEHASH` source string in `vault/src/CrestVault.sol` on both branches].

| Rule | Deployed | Next | Note |
| --- | --- | --- | --- |
| 5.1, one or more assets; 5.4, adding an asset | No | No | One `token`, set in `initialize` [measured] |
| 6.1, caps and counters per asset | No | No | One `Caps` per grant [measured] |
| 6.6.3, 6.6.5, 7.2 to 7.5, every route and fee per asset | No | No | Every transfer and the ERC-3009 domain use the one `token` [measured] |
| 8.3.9, assets signed beside their caps | No | No | |
| 8.6.4 and 8.6.5, each asset by its whole identifier, caps beside it | Not checked | Not checked | approve.crow.direct shows one token's limits [inferred] |
| 11.1, slip type and asset rules | No | No | |

- A single-asset vault is a vault whose set never grows past one. An implementation that never adds an asset still has to name the asset on charges, slips and the approval surface to conform.
- Gas per charge does not grow with the number of assets: a charge reads and writes one asset's caps at each level [inferred from the rules].

## Litmus tests

- **Neutrality:** no new actor gains power. Adding an asset is the top principal's, by transaction; no price source enters the core, so no oracle can stop or skew a charge.
- **The hold:** unchanged. A vault funds a hold in the asset the deal's terms name, as any payer does.
- **Defended judgment:** not touched.
