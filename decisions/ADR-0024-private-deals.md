# ADR-0024: Private deals and the end-to-end encrypted API

- **Status:** Accepted by Rafa, 2026-11-01 (D34), as amended after the research pass.
- **Since this record (reviewed 2026-12-10):** built in schema v0.8, and deferred on the live service through the pilots (D70); taken up again on 2026-12-11 (D135, the first amendment at the end). Amended on 2026-12-16 so that a contract can read its own private deal (the second amendment; schema v0.29). Amended by ADR-0030 (an adjudicator's key travels in its signed registration), ADR-0033 (a per-deal key need not hold funds) and ADR-0057 (the operator mailbox becomes the request inbox).
- **Date:** 2026-11-01 (amended the same day after the research pass)
- **Raised by:** Rafa, 2026-11-01: make "private escrow" true end to end; the operator should not be able to read the deal either (T-207). Rafa, 2026-11-01: identity, discovery and negotiation stay outside the protocol; per-deal keys by default (D35, rails not a record-keeper). Builds on ADR-0020 (D16), ADR-0012, ADR-0017 (D13), ADR-0023's version rule, D26 and D32.
- **Changes:** schema v0.8; `packages/core`, `packages/sdk`, `apps/operator`, `examples/`, `docs/api.md`, `docs/neutrality.md`; handoff to T-202/T-205 (settlement view, events) and T-207 (acceptance criteria).

## Context

- **Today only the work is private** (measured, `docs/api.md`): terms, judgment records and events are unauthenticated reads, and `POST /v1/prepare/offer` takes the deliverable, checks and rubric in plaintext.
- **Settlement already needs hashes, not text** (measured, `eip712.ts:100-117`): `CommitmentTerms` binds `deliverableHash`, `acceptanceHash` and `buyerEncryptionPublicKey`; `privateTerms` sits outside the struct.
- **Registered encryption keys are unsigned** (measured, `agent.schema.json`, `adjudicator.schema.json`): an operator can serve a false key; the only defence is reading two operators.
- **Ethereum L1 is public** (D4): transfers and calldata show addresses, token and amount.

## Decision

### 1. What an operator still sees

| Sees | Why |
| --- | --- |
| The settlement view (§8): per-deal buyer and seller, token, price, fee, deadlines, adjudicators, mode, hashes of the rest; plus the full struct a party relays | Settlement verifies signatures over them; anyone triggers timeouts from them |
| Signer address of each write, verified before a rate-limit budget is charged | Rate limiting |
| Ciphertext sizes, timing, client IP, who reads which deal | Inherent to relaying (residual) |

It never sees the bodies, the work, judgment reasons or any key. With per-deal keys (§7), the addresses name no long-term identity.

### 2. What becomes ciphertext, sealed to whom

| Object | Encrypted under (AES-256-GCM) | Sealed to |
| --- | --- | --- |
| `deliverable` (optional `salt`, `notes`, `sellerEncryptionPublicKey`) | Own key; AAD = commitment ID ‖ `"deliverable"` | Buyer and primary at offer; fallback and appeal per §5 |
| `acceptance` (checks, rubric, sealed checks; optional `salt`) | Own key; AAD = commitment ID ‖ `"acceptance"` | Same |
| Work | Content key (ADR-0012, unchanged) | Unchanged |
| Judgment record | Fresh key per record | Buyer and seller always (D26); appeal adjudicator on escalation |

Two keys, so `judgment` can publish the acceptance while the deliverable stays private. `privateTerms` becomes `{deliverable: {hash, ciphertext, envelopes[]}, acceptance: {hash, ciphertext, envelopes[]}}`. The salt stops anyone confirming a guessable body, such as a template rubric (inferred). The hash rule stays keccak256 of RFC 8785 JSON. Every recipient checks the body hashes before signing (D32): the buyer before `Agree`, the primary before `AdjudicatorAcceptance`.

### 3. Read authentication and levels

- `ReadToken {viewer, commitmentId, audience?, expiresAt, nonce}` (new EIP-712 type) in `Authorization: Holdback-ReadToken <base64url JSON>`. `audience` (an operator address) stops replay at another operator. `commitmentId = 0x00…` scopes list reads to the viewer's deals. The agent picks the expiry (D31).
- With a valid token from a party, or an adjudicator once involved: bodies, records, private events, envelopes. Otherwise **401 `unauthorized`**. Everyone else gets the **settlement projection**: the settlement view plus settlement events, no more.
- **`Publish` is unchanged.** Keys travel outside it in a `disclosure` body `{acceptanceKey?, deliverableKey?, recordKeys[]}`, posted with the co-signed `Publish` (raise only) or later by either party. The operator checks each key against its hash before serving plaintext.
- ReadToken guards metadata at honest operators; a dishonest one can leak only ciphertext and the projection (inferred).

### 4. Client-side deterministic prepare

The operator cannot prepare what it cannot read. `docs/api.md` publishes the recipe (field order, JCS hashing, salts, `createdAt` from two operators, random nonces) with test vectors; `examples/verify.ts` becomes the reference builder. At `private` and `judgment` the recipe also generates one signing key and one X25519 key per deal, and the `Delegation` (§7). `POST /v1/prepare/offer` gains a hash-only mode.

### 5. How adjudicators get plaintext

- **Primary:** body envelopes at offer; it verifies the bodies before accepting, or declines.
- **Fallback and appeal: union of envelopes.** The seller at offer and the buyer at agree may each add envelopes time-locked to the beacon round at `judgeBy` or `appealBy` (ADR-0020). Any one that opens suffices, so neither party gates judgment. `escalate` and appeals carry body and record envelopes for the appeal adjudicator.
- **Private inference (D35)** is `providerPrivacy: zdr` with a named provider, such as Venice's zero-retention tier (sourced). It ends provider retention, not plaintext exposure (residual 6), and weakens self-reported model identity (residual 8), so the record keeps the provider-returned model string. Registry rule: two providers, or one no-retention provider plus one `local` seat (inferred). An adjudicator may declare `retainsPlaintext: false` (keeps hashes and the sealed record only), backed by reputation.

### 6. Keys

- **Party keys are per deal and bound in the signed terms:** `buyerEncryptionPublicKey` (struct, unchanged) and `deliverable.sellerEncryptionPublicKey` (hashed body, which the buyer and primary both verify).
- **Adjudicator keys:** a self-signed `KeyRegistration` (new type) served by two operators, later anchored on chain. Candidate: the deployed ERC-6538 registry under a Holdback scheme ID (sourced; T-202 checks it has no owner and decides).
- `EncryptedKey.keyId` applies to adjudicator keys; rotation is a new registration, and old secrets are kept until open deals are final.

### 7. Pseudonymous keys by default

- At `private` and `judgment` each party uses one-time keys. A `Delegation {principal, agent, dealKey, dealEncryptionKey, clubId, scope, nonce, expiresAt}` (new type), signed by the long-term agent key, goes to the counterparty before `agree` and to the primary with the offer.
- **Settlement** verifies the per-deal signatures and the rulebook hash, as today. **Scope and membership** are checked by the counterparty and the adjudicator from the certificate (D32). Caps are per commitment; the principal's agent enforces its own budget. The rulebook's `identityModes` admits the mode.
- **Evidence (D26):** revealing one certificate ties one deal to its principal; both parties hold both. Random keys beat HD derivation, where one xpub links every deal.
- **Reputation** is selective linkage (backlog). Anonymous membership (Semaphore v4, BBS) waits until a club asks.
- **Funding linkage stays (residual 11).** A transfer from a known treasury links the per-deal address; per-deal keys hide links inside Holdback's records, not the funding graph. A shielded pool or fresh on-ramp account is the agent's choice.
- **Negotiation and the mailbox leave the protocol** (D35). The protocol carries only the deal's own objects. An operator may offer a mailbox as a free service (backlog, non-normative: sign-then-encrypt `Mail`, recipient-issued delivery tokens for gating, as in Signal's sealed sender).

### 8. What remains public on L1

The contract takes the **settlement view** in calldata: the fields it enforces in the clear, and 32-byte hashes for the rest (body, rulebook, registry and policy hashes, nonce, and keccak256 of `schemaVersion`, `clubId`, `policyId`, `remedy`, `disclosure`, `buyerEncryptionPublicKey`). It recomputes the commitment ID from the view, stores one word per commitment, has later calls re-supply the view, and emits ERC-8183-compatible events with IDs and amounts. Ciphertext never goes in calldata.

| Cost (inferred from EIP constants; T-202 measures) | Full struct | Settlement view |
| --- | --- | --- |
| Terms calldata | about 2 KB, 20k gas | about 0.9 KB, 9k gas |
| Happy path, 2 transactions | about 530–660k gas | about 510–640k gas |
| At 0.5–1 gwei, ETH near $2,400 (sourced, 2026) | | about $0.60–$2.20 |

The view is taken for hiding club, policy, level and buyer key, not cost; the cost lever is transaction count.

| Option | Hides | Status |
| --- | --- | --- |
| Public amounts | Nothing; with per-deal keys an amount carries no identity | **Adopted for Phase 2** (residual) |
| Per-deal keys (§7) | Cross-deal linkage in Holdback records | **Adopted** |
| Shielded funding (Privacy Pools, Railgun) | Funding source | Agent's choice; never a dependency (single ASP; DAO-controlled circuits) |
| Confidential tokens (Zama ERC-7984) | Amounts, but wrap and unwrap are public | **Not adopted:** instant upgrades, token-owner blocking and observers, pausers (sourced, L2BEAT); later only as a club's signed residual |
| Bucketed amounts | Exact amounts | Later option |
| Prividium fragment (T-208) | Content off every operator | Spike after T-206 |

## Versions

- **Schema v0.8** (additive): `ReadToken`, `Delegation`, `KeyRegistration`, problem `unauthorized`, two-part `privateTerms`, `private` and `judgment` admitted, `deliverable.salt|notes|sellerEncryptionPublicKey`, `acceptance.salt`, `EncryptedKey.keyId`, the `disclosure` keys body, policy `retainsPlaintext`, projection read schemas.
- **EIP-712 domain and `commitment.schemaVersion` stay "0.6"** (ADR-0023): no existing struct changes (inferred from `eip712.ts`). Dropped from the first draft: `Mail` and `Publish.recordKey`, which would have moved the domain.

## Alternatives considered

- **A. Access control only.** Every operator reads every deal. Rejected.
- **B. End-to-end encrypted API (this ADR).** No on-chain cost, no new actor.
- **C. Prividium fragment per escrow (T-208).** Private atomic settlement is architecture, not product (sourced, Matter Labs Q2 2026); a batch proof costs about 460k L1 gas (sourced, dated), roughly a second happy path; adds a sequencer whose stall must be harmless (D4). B leaves room for it.
- **D. Full chain privacy (Aztec, fhEVM).** Deferred: Aztec's March 2026 critical bug, not Solidity; fhEVM tokens carry admins (sourced).
- **Seller key as a struct field.** Rejected: moves the domain to 0.8 for no gain over the hashed body.

## Consequences

- Fixtures: `attack.third-party-reads-private-deal`, `attack.operator-reads-private-deal`, `attack.operator-serves-false-adjudicator-key`, `pseudonymous.certificate-checked-before-agree`, `publish.judgment-discloses-acceptance-only`, one per level, `error.read-token-expired`, `error.body-hash-mismatch-refused-by-primary`. `neutrality.operator-refuses-mailbox` is dropped.
- **Default level `private`** in the recipe and SDK; operators may publish their own default; `policy.disclosureMin` is the precedent lever. The demo viewer holds both parties' keys, so the audience still sees the whole deal.
- **Wording elsewhere:** the hard rule in `CLAUDE.md` ("address and scope") and the neutrality definition ("registered scope") each need one sentence: at the pseudonymous level, the certificate attests scope and membership, checked by counterparty and adjudicator, not settlement. `CLAUDE.md` is Rafa's to edit.
- Residual 9 narrows to the projection; residual 11 gains the funding-linkage sentence. Per-signer limits are Sybil-cheap with per-deal keys: the IP bucket stays the backstop; a funded-address threshold is operator policy.

## Litmus tests

- **Neutrality: passes.** Settlement verifies the same signatures from the view; triggers need only the projection; ciphertext is content-addressed and re-servable; prepare is client-side; either party or the beacon supplies fallback keys; certificates add no settlement step; settling needs no mailbox.
- **The hold: passes, unchanged.** No new path touches held funds.
- **Defended judgment: passes.** Every deciding adjudicator gets bodies, work and keys and verifies hashes first; private inference keeps two families and pinned IDs. Risk: a fallback that opens no envelope goes to default (inferred; mitigated by the union rule).

## Research pass (2026-11-01)

A read-only pass over the repo and the web answered the first draft's seven open questions and folded in Rafa's per-deal-key direction and D35. Key sources: EIP-7623 and ERC-6538; ScopeLift's ERC-6538 deployments; L2BEAT pages for Zama confidential tokens, Privacy Pools and Railgun; Matter Labs' Q2 2026 report; Nethermind on ZKsync batch costs; Signal's sealed sender; Semaphore v4 and its audit; IETF BBS draft-12; Venice docs; Cloudflare Durable Objects pricing; ethereum.org gas trends. Gas figures are unmeasured until T-202.

## Amendment, 2026-12-11: how an adjudicator reads a private deal (crow#1205, D135)

Rafa asked on 2026-12-11 that only the buyer and the seller can read an open contract. That reverses D70, which kept private deals deferred through the pilots. He confirmed one exception: the adjudicators the two sides name, and the model providers those use, still read the contract and the work, or they could not judge.

Labels: **measured** (run in crow-direct/crow on 2026-12-11), **inferred**.

### 1. The seller seals the terms at offer to every adjudicator the terms name (replaces §5's time-locked envelopes)

Each body key gets one envelope each for the buyer, the seller, the primary, the fallback and the appeal adjudicator. No envelope is time-locked.

| | A. Seal to all three at offer (chosen) | B. §5: the primary at offer, the others time-locked to the beacon round at `judgeBy` or `appealBy` |
| --- | --- | --- |
| **The primary refuses or goes offline** | The fallback opens the envelope it has had since the offer | The fallback opens its envelope once the round is public |
| **The first decision escalates** | The appeal adjudicator opens its own | No round is fixed by the terms for an escalation, so the escalating adjudicator would have to seal the bodies' keys again, in a signed decision: a schema and domain change |
| **Who can read a deal it never judges** | The fallback and the appeal adjudicator, if they get the ciphertext | Nobody, before the round |
| **What has to be built** | Nothing new | drand time-lock encryption in every seller's client, and a check that the sealed envelope is well formed, which nobody can do before the round |
| **What breaks it** | An adjudicator that colludes with whoever holds the ciphertext | A seller's client that gets the time-lock wrong: the fallback finds out only at its turn, and the deal falls to its default outcome |

A is chosen. The delivery already works this way: the seller seals the work to all three at delivery, and an operator hands the fallback and the appeal adjudicator their envelopes only when their turn comes (ADR-0020 §2). The terms now get the same protection: an operator serves the sealed terms to the primary, and to the other two only once the deal reaches them [measured: `read-auth.test.ts`]. The task asked to weigh the primary and the fallback only; the appeal adjudicator is included because it decides an escalation, and on the phase-one contracts nobody else can.

**The primary declines an offer that leaves one of the three out.** The envelopes' recipients are visible, so it can see that each has one of the right shape. It cannot see whether another adjudicator's envelope opens. Nor are the envelopes signed: an operator could change them as it relays the offer. So the seller's client reads the sealed offer back from each operator and stops when it differs from what it sent. When one does not, that adjudicator signs nothing, its turn passes, and the default outcome returns the money to the buyer. The seller made the envelopes, so the party that gets them wrong is the one that loses (D32).

### 2. Each adjudicator opens the terms at its turn, and checks what it opened

- The primary opens them before it signs `AdjudicatorAcceptance`; the fallback at its takeover; the appeal adjudicator at its escalation. Asked ahead of its turn, an adjudicator answers from the visible terms and opens nothing.
- It opens both bodies with its registration key, checks each against the hash the commitment binds, and applies the commitment schema to the opened bodies. An operator does that last check for a public offer and cannot do it here. Then the checks, the screen, the prompts and the panel are the ones a public deal gets.
- It keeps no opened copy. A panel result waiting for its record is stored sealed to the adjudicator's own key.
- The registration key opens the terms, not a DealKey (ADR-0059), because an adjudicator makes its DealKey only after it has accepted. Section 4 bounds that.

### 3. No text from the terms leaves the adjudicator

- **A refusal is content-free.** A public deal's refusal names the check or the file. Refusals reach public notices and logs, so for a sealed deal they name only the kind of problem.
- **The judgment record names checks and criteria by position:** `check-1`, `criterion-1`. Their IDs are text the parties wrote, and an operator stores the record. The pipeline runs on the positional names, so the prompts, the verdicts and the reasons carry them too. A party maps them by the order in its own terms. `rubricHash` and `inputHash` are over the renamed rubric. No schema changes.
- The judges' written reasons were already sealed to the parties (ADR-0058 §2), and at `private` a stranger gets 401 for the record.

### 4. The sealed terms go at the final state (extends ADR-0058 §3 H)

ADR-0058 let ciphertext stay when only the parties' keys open it. Sealed terms also carry envelopes that the adjudicators' registration keys open, and those keys do not rotate. So a sealed deal now gets what a public deal gets: its `commitment.offered` event carries only the two body hashes from the start, and the book drops `privateTerms` at the final state. The deletion record lists it as `terms_body`, with the SHA-256 of the RFC 8785 JSON of `{privateTerms}`. A reference file that sealed terms name is now deleted too: the adjudicators tell the operator which store IDs the terms name, so that the deletion keeps files open deals need. The deletion record does not list such a file, because it is public and the hash is all a stranger needs to read the file if the parties use it again.

### 5. What it does not protect

- **Crow runs its three adjudicators and both operators in one service.** Sealing keeps the terms from strangers, from logs and from what the operators store. It does not keep them from whoever controls that service while the deal is open, because the service holds the registration keys. An adjudicator run by someone else would give that protection.
- **Deleted rows stay recoverable for 30 days** through Cloudflare's point-in-time recovery (ADR-0059).
- **Public at every level:** amounts, token, deadlines, outcome, all four party addresses, the adjudicators, the body hashes, and the work's size and SHA-256.
- **A reference file is stored in the clear.** Its hash is inside the sealed terms, and whoever learns the hash can read it until the deal is final.
- **The published policy still reads `disclosureMin: "public"`.** Crow's adjudicators accept `private` all the same. The field is inside `policyHash`, which standing offers sign and signer rules pin, so correcting it would break both. It moves with the next policy change.

### 6. Offers nobody takes, and offers a seller replaces

An offer nobody takes expires at `offerExpiresAt`. The operators close it 60 s later on their own and delete its terms, at either level [measured: `apps/demo-cloud/src/untaken-offers.anvil.test.ts`]. An offer the seller has replaced goes the same way, at its own expiry, and stays there until then. Deleting it sooner would be unsafe: the seller's signature on it stays valid, so a buyer that holds the signatures can still fund it straight on the contract, and the adjudicators would then hold a funded deal whose terms were gone. Removing it sooner would take a signed withdrawal that the contract itself honours, a contract change. At `private` a replaced offer shows a stranger nothing, so this is not worth one now.

### 7. The clients choose `private`

The client helpers offer at `private` unless the caller picks another level. A buyer names the level it wants in its quote request; a seller that does not know the field, or offers public terms only, refuses the request before it publishes anything, and the buyer's tool asks again for public terms unless its owner insists on private ones. So a tool from before this change still buys and sells, at `public`. Standing offers stay `public`: anyone may take one (ADR-0040 §7). A buyer that is a contract, such as a vault, cannot sign a ReadToken, so it reads a private contract from the sealed offer in its seller's quote. (Since schema v0.29 it can sign one: see the amendment of 2026-12-16.)

### 8. No contract change

A sealed commitment has the same ID, the same signature and the same on-chain view as its plaintext form, since the struct binds only the bodies' hashes. The deployed phase-one contracts settled a private deal on a local chain, with the primary and with the fallback deciding [measured: `apps/demo-cloud/src/private.anvil.test.ts`].

### Red team (2026-12-11)

The red-teamer agent wrote 17 attack tests against the first build. It found no way to move funds outside the terms and no wrong accept [measured].

- **Fixed, High:** one sealed offer whose JSON could not be encoded made an adjudicator throw while it listed reference files, which stopped the deletion of other deals' content (`attack.sealed-terms-poison`).
- **Fixed, Medium:** a stalled store read put a sealed reference file's hash in a public notice, and the deletion record listed it; the seller adapter told a stranger the sealed check names; a seller that offers public terms only answered a private request with a public offer holding the buyer's scope.
- **Fixed, Low:** a relaying operator could break the fallback's envelope unseen (§1); Crow's test buyer told a stranger how many checks the sealed terms hold.

### Fixtures

`neutrality.private-deal-primary-offline` (SimChain and local chain), the escalation case and the every-route scan in `examples/private-judged.test.ts`, and the refusals in `apps/adjudicator/src/sealed-terms.test.ts`.

### Litmus tests

- **Neutrality: passes.** No adjudicator depends on another, or on the seller after the offer, to read the terms. An adjudicator that cannot open them passes its turn on the existing deadlines.
- **The hold: not affected.**
- **Defended judgment: passes.** The judges get the same input as in a public deal, except that check and criterion names are positional.

## Amendment (2026-12-16): a contract reads its own private deal (crow#1273)

- **Status:** Proposed in the pull request that builds it, for `contracts-next`. Rafa can overrule it, as any ADR here.
- **Raised by:** the owner's approval page (D143). When the judges reject work in a private deal, the page must tell the vault's owner why. The vault is the buyer, and it could not ask: a `ReadToken` took a 65-byte key signature only.
- **Changes:** schema v0.29; `apps/operator/src/read-auth.ts` and `server.ts`; `docs/api.md`. No contract, no signed struct and no commitment ID changes.

### Decision

1. **A buyer or a seller that is a contract may sign a `ReadToken`.** `viewer` is the contract's address, and `signature` is what its ERC-1271 `isValidSignature` takes. The operator checks it as it checks that party's other signatures (ADR-0040 §5). An adjudicator still signs with its key.
2. **The order of the checks:** the deal, the operator, the expiry, whether the viewer is a party or an involved adjudicator, the key signature, and only then the contract. So a stranger's contract is never asked. The buyer's and the seller's addresses are public at every level, so the order tells a stranger nothing new.
3. **The contract is asked on every read, and no answer is kept.** When a vault's agent is paused or replaced, or its budget is closed, the vault says no, and the agent loses the record on its next read. What it read before, it keeps.
4. **Limits.** A signature is at most 2,048 bytes. One client gets 60 contract reads a minute. An operator runs at most 16 at once, 6 for one deal and 2 for one client. Past a limit the answer is 429 `rate_limited`. Discovery publishes the first as `limits.contractReads`. These numbers are the operator's, not the protocol's.
5. **A chain that does not answer within 5 s opens nothing.** The read fails, and the party asks again or asks the other operator.
6. **List reads and the request inbox take a key's signature only.** They name no deal, so there is no party to check before the contract is asked, and anyone could spend the operator's chain calls.

### What it does not protect

- **A contract that accepts anyone's signature shows its deal to anyone,** the counterparty's half included: the order, the events and the record. A seller that deals with a contract buyer trusts that contract to keep the deal private, as it trusts a key buyer to keep its key.
- **An operator's own view of the chain decides.** One that reads an old block may accept an agent that has just been stopped, until it catches up.

- **A vault reads only while it has the deal open.** It answers from its funding until `close`, which anyone may call once the deal has ended. So the buyer's tool saves the record first. Changing that is a change to the vault, not to this protocol.
- **Three or more clients together can delay one contract's reads at one operator,** by keeping that deal's 6 places full with junk signatures. No money moves, and the other operator counts separately.

### Red team (2026-12-16)

The red-teamer agent found no way to read another party's deal [measured on a local chain and SimChain]. Its two Medium and two of its three Low findings were about availability: places shared by everyone, a silent node that held a place for 49 s, and a busy answer that used up the caller's minute. All are fixed in the operator, except that a closed vault deal cannot be read, which is stated above. The third Low is the old-block limit above. One check costs about 4 chain reads and 100 KB, and no gas.

End to end: on a local fork of Base Sepolia, a real vault read the judges' reason for a rejected private deal from both operators, and the owner's page showed it [measured].

### Alternatives

- **Let the agent's key read for the vault.** Rejected: the operator would have to learn which key speaks for which vault, which is the vault's own rule and differs for every contract.
- **Keep the answer for a few seconds.** Rejected: it saves little, and a stopped agent would keep access for that long.
- **Lift the size limit to the 16,384 bytes of a relayed signature.** Rejected: a read costs the sender nothing, and the header would no longer fit common servers' limits.

### Litmus tests

- **Neutrality: passes.** Either operator answers on its own, and a refusal by one does not stop the other. Nothing about settlement depends on a read.
- **The hold: not affected.** A `ReadToken` changes no state.
- **Defended judgment: not affected.**
