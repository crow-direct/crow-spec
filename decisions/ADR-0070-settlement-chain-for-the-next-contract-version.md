# ADR-0070: The next contract version settles on Base Sepolia

- **Status:** Accepted in part, 2026-12-10 (D130). Rafa, 2026-12-10: "let's go with Base now". Decision 1, Base Sepolia for the next contract version, is decided. The mainnet order is decided too: Rafa, 2026-12-10: "Base mainnet replaces Eth mainnet". Decision 2, Permit2 funding, is not adopted: Rafa, 2026-12-10: "skip Permit2 from next version". Nothing here deploys anything or changes a contract, a deploy script or a chain list.
- **Date:** 2026-12-10
- **Raised by:** crow-direct/crow#1097, after a research pass on 2026-12-10 that compared Ethereum Sepolia, Base Sepolia, ZKsync Atlas and Tempo. Rafa, the same day, of its recommendation: "ok go ahead and do the work recommended".
- **Builds on:** ADR-0001 (neutrality), ADR-0002 (the hold), ADR-0003 (the escrow base), ADR-0004 (chain-agnostic EVM), ADR-0026 (funding paths), ADR-0028 (the demo on Sepolia), ADR-0031 (the phase-one scope, which cut Permit2), ADR-0032 (the beacon margin), ADR-0034 (the mainnet gate, and Base as the L2 that follows); `hold.md` section 11.1.
- **Amends:** ADR-0034's order of main networks (decision 5). It brings forward ADR-0034's open point O-7 (a Base Sepolia deployment). ADR-0031's Permit2 cut stands.

Labels: **measured** (a call or a read made on 2026-12-10, by this record's author or by the research pass), **documented** (a published page or a file in these repositories says it; each page's link and the date it was read are given), **inferred** (reasoning from those), **guessed**, and **not confirmed** (the research looked and could not establish it).

## Context

**The goal is a deal that settles in seconds** (Rafa, 2026-11-06: settlement in seconds, "including finding an EVM blockchain that supports it").

**Today a deal takes about 50 s on Ethereum Sepolia.** A deal sends three transactions, fund, deliver and decide, and each waits for a 12 s block. Smoke deals after each deploy ended paid in 41 to 112 s, most in 45 to 57 s [measured, the maintainers' private deploy records up to 2026-12-09]. ADR-0034 section 3.1 found that no shipped or scheduled Ethereum fork shortens the slot [documented there, 2026-11-11]. On Ethereum, the chain's slot is the whole gap.

**The next contract version is the cheapest moment to move.** A deployed contract cannot change. The next version already bundles rules the live contracts lack, and it needs a new deployment, new deployment files, new pins in every agent and an outside review whatever chain it lands on [inferred]. Choosing the chain now adds a chain's facts to work that happens anyway. Choosing it after the deployment means a second cutover.

**The protocol already allows the move.**

- ADR-0004: the contracts target the EVM with no chain-specific opcode, and chain details stay inside `packages/settlement/evm`, so the agent-facing API does not change when the chain does.
- `hold.md` section 11.1, the EVM binding, names two funding authorizations: ERC-3009 `ReceiveWithAuthorization`, or Permit2 `permitWitnessTransferFrom` with the witness `HoldbackFunding(bytes32 commitmentId)`. The live contracts take ERC-3009 only, because ADR-0031 section 3 cut Permit2 for phase one [documented; `contracts/script/deploy-sepolia.sh` line 49 says so, measured].

**What the contracts need from a chain** (ADR-0031, ADR-0034 section 1): the BLS12-381 precompiles (EIP-2537) for the drand beacon check; a stablecoin with ERC-3009, for today's funding path; Coinbase's `AuthCaptureEscrow` and its ERC-3009 collector; Multicall3. The approve page of Crow Vault also needs its passkey wallet deployed.

## Decision

Points 1 and 5 are decided, and point 2 is not adopted (Rafa, 2026-12-10). Points 3 and 4 are proposed with them.

1. **The next contract version deploys on Base Sepolia, on the path to Base mainnet.** Of the four chains this record compares, Base Sepolia is the only fast one that runs today's contracts unchanged (the comparison below).
2. **Not adopted: the Permit2 funding route stays out of the next version** (Rafa, 2026-12-10: "skip Permit2 from next version"). Funding stays ERC-3009 only. The proposal was to build in the route that `hold.md` section 11.1 allows, so a chain without an ERC-3009 stablecoin, Tempo first, could follow as a second deployment of the same code. Why it is out is under "What Rafa decided", below.
3. **Ethereum Sepolia keeps running until its open deals finish.** No new deal starts there once the Base Sepolia deployment takes deals; the operators keep serving and closing the deals already open.
4. **Before any deal on Base Sepolia, the chain adapter changes in the two places a fast chain makes the limit** (Consequences, "The chain adapter"), and the sequencer becomes a named control point in `docs/neutrality.md` with its fixtures (ADR-0034 line MG-34).

5. **Base mainnet takes Ethereum mainnet's place as the first main network** (Rafa, 2026-12-10: "Base mainnet replaces Eth mainnet"). ADR-0034 recorded his order of 2026-11-11, Ethereum mainnet first and an L2 after; this replaces that order. ADR-0034's gate still stands before any real-money deal, with its Base lines (section 9) now the ones that apply, and hard rule 1 stands until Rafa changes it. Whether Ethereum mainnet follows later is not decided.

## The comparison

All chain facts were gathered on 2026-12-10, from the research note `chain-research-2026-12-10.md` (kept with the maintainers' session notes), which gives each finding with its source and date. Block times and finality were measured twice that day by calling each network's public RPC: Ethereum Sepolia 100 blocks in 1,272 s; Base Sepolia 1,000 blocks in 200 s, twice; Tempo 1,000 blocks in 535 s and, on its test network, in 540 s [measured].

| | Ethereum Sepolia (today) | Base Sepolia | ZKsync Atlas | Tempo |
| --- | --- | --- | --- | --- |
| Block time | About 12 s [measured] | 200 ms since the Denim upgrade: Base Sepolia 2026-10-21, Base mainnet 2026-11-05. `block.timestamp` stays in whole seconds, so about five blocks share one [measured; documented, (b)] | Claims 1 s finality by proof [documented, (c)] | About 0.5 s [measured; documented, (d)] |
| Hard finality | About 16 to 19 minutes: the finalized block ran 984 s and, in the other measurement, 1,128 s behind the newest [measured; documented as about 15 minutes, (a)] | About 17 to 18 minutes, on Ethereum: 1,046 s and 1,108 s behind; the batch reaches Ethereum after about 2 minutes [measured; documented, (b)] | On the developer-preview test network, about 36 minutes behind [measured by the research pass; (c)] | At once: the finalized block equals the newest [measured; documented, (d)] |
| BLS12-381 precompiles, for the beacon check | Yes: Crow's beacon check runs there today [measured by the research pass; ADR-0034 section 3.3] | Yes [documented, (f)] | No on ZKsync Era [documented, (g)] | Yes [measured by the research pass] |
| Stablecoin with ERC-3009 | Circle's USDC [documented, (k)] | Circle's native USDC, on the test and the main network [documented, (k)] | USDC on Era; the test network that holds it shuts down on 2026-12-11 [documented, (g)]. Circle USDC on the replacement test network: not confirmed | No. Its TIP-20 tokens have permit only; its USDC is bridged, not issued there by Circle [documented, (l)] |
| The passkey wallet the approve page uses | Deployed [documented, (i)] | Deployed; passkey signature check built in since 2024 [documented, (f)] | Missing on the preview network, with the entry contract [documented, (c)] | Passkey signatures and paid-for fees are a native transaction type [documented, (j)]; the approve page's wallet factory (Coinbase Smart Wallet 1.1) has code on Tempo's main network only, not on its test network [measured by the research pass]. An official statement that Tempo supports that wallet: not confirmed |
| Fit with Crow's Solidity and Foundry | Full [documented, (e)] | Full: same bytecode, standard Foundry [documented, (f)] | Poor: Era's virtual machine is being retired [documented, (g)]. A date for that: not confirmed | Good: standard Foundry with one setting. No native coin, and new storage costs far more gas [documented, (h)] |
| Coinbase's escrow | Crow's own build, deployed for the demo (`contracts/deployments/`) | Coinbase's deployment, listed for Base and Base Sepolia [documented, ADR-0034 section 3.4, read 2026-11-11] | Not checked | Not checked. Permit2 and Multicall3 are predeployed [documented, (o)] |
| RPC | Many providers [documented, (m)] | Public endpoint "rate limited, and best effort"; use a keyed provider [documented, (n)] | Test networks in transition [documented, (g)] | Ten providers listed [documented, (o)] |
| Main network | Live; too slow for the goal | Live since 2023-07-13. Stage 1. One sequencer, upgrades with no delay and no exit window. The page reports that Base's state updates to Ethereum stopped for 2 days 5 hours, 2026-12-05 to 2026-12-07 [documented, (p)] | No public main network for Atlas: its FAQ says none [documented, (c)] | Live since 2026-03-18. Permissioned validators, frequent upgrades [documented, (q)]. Hard-fork dates and test-network reset policy: not confirmed |

## Alternatives considered

**Stay on Ethereum Sepolia.**
- For it: no switch. The operators, the deployment files, the docs and Crow Vault stay as they are. No sequencer: any block proposer can include a step (ADR-0034 section 3.6).
- Against it: a deal stays near 50 s [measured], and no scheduled fork shortens the 12 s slot [documented in ADR-0034]. Sepolia also runs Ethereum's next fork ahead of mainnet, so its gas no longer matches mainnet's [documented, (e)]. It cannot meet the goal.

**Tempo.** The closest alternative, and the better long-term fit for speed and passkeys.
- For it: about 0.5 s blocks with immediate finality [measured], so a step is final as soon as it is included; native passkey transactions and paid-for fees [documented, (j)]; Permit2 already deployed [documented, (o)].
- Against it, now: it has no ERC-3009 stablecoin [documented, (l)], so today's contracts cannot fund a hold there. Its USDC is bridged, not Circle's. The approve page's passkey wallet is on its main network only [measured by the research pass]. Its validators are permissioned and it upgrades often [documented, (q)].
- What this record does for it: nothing. Decision 2 would have built the Permit2 route, which removes the funding block; it is not adopted. Tempo needs a contract version with that route, a deployment and its own chain facts recorded (MG-34) [inferred].

**ZKsync Atlas.**
- For it: it claims 1 s finality by proof [documented, (c)], which would remove the sequencer's word as the first confirmation.
- Against it: no public main network for Atlas [documented, (c)]; ZKsync Era lacks the BLS12-381 precompiles, so the beacon check cannot run there [documented, (g)]; Era's virtual machine is being retired, its test network with USDC shuts down on 2026-12-11, and the preview network lacks the approve page's wallet [documented, (c), (g)]. Revisit when Atlas has a public main network.

ADR-0034 section 9 also compared Arbitrum One and OP Mainnet as the L2 after Ethereum, and named Arbitrum One the runner-up to Base. This record does not reopen that comparison.

## Consequences

### What Base does not give

- **Hard finality still waits for Ethereum: about 17 to 18 minutes** [measured: the finalized block 1,046 s and 1,108 s behind the newest]. A deal would show as paid within about a second and become irreversible later [inferred]. Before then, inclusion is one sequencer's statement (ADR-0034 section 9.2). A key released in such a block is public even if the block never reaches Ethereum (ADR-0034 section 9.2).
- **One sequencer.** One company orders every transaction. It cannot move funds or forge a signature. It can leave a step out or stop [documented, (p)].

**What an outage means for a deal.** While the sequencer is down, no step lands: no funding, no delivery, no decision [inferred]. The deal's deadlines are in chain time, and the chain's clock does not follow real time during and after a halt. After Base's halt of 2026-06-25 its block times ran about two hours behind real time [documented and inferred in ADR-0034 section 9.2]. Base's derivation rules also let the sequencer stamp blocks up to 1,800 s ahead of the Ethereum block they follow, so deadlines can pass early; whether the Denim upgrade removed that freedom is not confirmed (ADR-0034 section 9.2). So a party can find a deadline passed, or about to pass, with no chance to send its step in time [inferred].

**What that means for the neutrality test** (`docs/neutrality.md`). The test says no single party can stop a valid commitment from settling according to its terms. When a step misses its deadline, the timeout rule the terms name settles the deal, so it still settles by its terms. But the sequencer chooses, by delay, which outcome the terms produce: a held accept becomes the default refund [inferred]. The protection is forced inclusion through Ethereum. A forced step meets a deadline if it reaches Ethereum about half an hour before that deadline, and its result can stay unknown for up to 12 hours in real time (ADR-0034 section 9.2, inferred there from Base's specification and not rehearsed). So:

- Base passes the neutrality test only with residual 2 of `docs/neutrality.md` ("L2 sequencer censorship") accepted for the deployment, and only for deals whose windows leave room for a forced step, about 30 minutes or more [inferred].
- A deal that wants seconds sets short windows and accepts the sequencer as a party that can delay it. That is the parties' choice (D31); the operator may warn, never refuse (ADR-0034 section 9.4).
- The sequencer joins the control-point table of `docs/neutrality.md`, with fixtures for a sequencer that refuses a step and a chain clock that runs ahead of and behind real time, and the forced-inclusion path is rehearsed on Base Sepolia, before any deal there (ADR-0034 line MG-34).

ETHBEAT also reports that Base's state updates to Ethereum stopped for 2 days 5 hours, from 2026-12-05 to 2026-12-07 [documented, (p), read 2026-12-10]. Whether blocks kept coming in that time was not checked [not confirmed]. Base had two halts in June 2026, of about 116 and 20 minutes, and upgrades with no delay by a 2-of-2 of Coinbase's multisig and a Security Council [documented in ADR-0034 section 9.2, from ETHBEAT, read 2026-11-11]. The research of 2026-12-10 saw `l2beat.com` redirect to `ethbeat.org` with no explanation; the Base risk facts cite that page, (p).

### What the switch costs

Sizes are this record's estimates: S is days, M is a week or two [guessed].

| Part | The work |
| --- | --- |
| Contracts (M, inside the next version) | Allow Base Sepolia in the deploy script and in `packages/core/src/chains.ts`. The Permit2 route stays out (decision 2). Choose between Circle's test USDC and Crow's own test token. Use Coinbase's escrow deployment if the version keeps that escrow, and check its code. Derive the beacon margin and the expiry margin for Base (ADR-0034 section 9.4, BR-7). Re-measure gas; point the fork tests at the new network |
| Operator nodes (M) | Add Base Sepolia's chain ID to `LIVE_CHAIN_IDS` in `packages/settlement/evm/live.ts`, which holds Sepolia and the local chain only today [measured]. A new `SETTLEMENT` value and world, keyed RPC secrets, relayer accounts funded on the new network, and the two adapter changes below. Take time from the chain, not the node's own clock (ADR-0034 section 9.4) |
| Crow Vault and the approve page (M) | Redeploy the factory and the payment module, and write a new deployments file. The passkey wallet is deployed on Base Sepolia [documented, (f)], so it carries over [inferred]. The test ramp mints Crow's own token, so it keeps that token or changes how it pays out |
| Docs and agents (S to M) | Every agent pins the chain and the contract it signs for. Update `llms.txt`, the certified set, the reference pages, the heartbeat's addresses and Crow Control. Open deals finish on Sepolia |

On 2026-12-10 Base's gas price was 0.005 to 0.006 gwei, so 500,000 gas costs about USD 0.004 before the data fee [inferred from basescan.org/gastracker, read 2026-12-10]. Base's data fee was not confirmed by the 2026-12-10 research. ADR-0034 measured about USD 0.006 a deal on Base mainnet with the data fee included, on 2026-11-11.

### The chain adapter: two changes a fast chain needs

Both were checked against `main` of crow-direct/crow on 2026-12-10 [measured].

1. **The receipt poll.** `packages/settlement/evm/live.ts` sets `pollMs` to 2,000 ms unless the caller passes another value (line 199). After it sends a transaction, the adapter asks for the receipt, then sleeps `pollMs` before it asks again (line 542). A step that lands in a 200 ms block is then seen up to 2 s later, so the poll, not the chain, sets the pace: at least about 6 s across a deal's three steps if the first check misses each time [inferred]. The default should follow the chain's block time.
2. **The log read from the deployment block.** `packages/settlement/evm/sync.ts`, `commitmentTxs` (line 228), reads one commitment's logs from the deployment's first block (`deployment.fromBlock`) to the newest block, every time a node catches up a deal, in chunks of `LOG_RANGE`, 50,000 blocks. The sync pass itself keeps a cursor and starts there; only its first run starts at the deployment block (line 254). A 200 ms chain makes 432,000 blocks a day against Sepolia's 7,200, 60 times more [inferred from the block times], so each catch-up grows by about 9 log calls for every day since the deployment [inferred]. It should start at the deal's own first block or a stored cursor.

Base's public RPC is rate-limited [documented, (n)], so the operators read through a keyed provider, with a second behind it (ADR-0034 line MG-31).

### What does not change

- No signed type and no file in crow `spec/schemas/` changes. `FundingAuthorization.scheme` already keeps `permit2` in its enum (ADR-0031 section 3) [documented].
- The EIP-712 domain names Base Sepolia's chain ID and the new rules contract, so no signature crosses from Sepolia [inferred from `hold.md` section 11.1].
- `hold.md`, `adjudication.md` and `vault.md` do not change. The EVM binding already covers both funding routes.
- Hard rule 1 stands: Base Sepolia is a test network.

## Which litmus tests it affects, and how

1. **Neutrality (ADR-0001).** It adds one actor, the sequencer, which can delay or reorder a step but cannot move funds or forge a signature. With forced inclusion through Ethereum and windows sized for it, no single party stops a deal from settling by its terms; with windows shorter than about 30 minutes, the sequencer can pick a timeout outcome by delay [inferred]. The sequencer becomes a named control point with fixtures before any deal (MG-34). Permit2 is not adopted, so no outside contract joins the funding path.
2. **The hold (ADR-0002).** Custody stays in an escrow with no admin keys on a neutral settlement layer. Finality changes shape: about 17 to 18 minutes to hard finality on Ethereum against about 16 to 19 minutes on Ethereum Sepolia [measured], with inclusion in about a second as the sequencer's word before it. Funding stays ERC-3009 only, as today.
3. **Defended judgment (ADR-0006).** Base has the BLS12-381 precompiles, so the beacon check stays on chain [documented, (f)]. The beacon margin is derived again for Base; it does not bind the sequencer, and binds nobody while block times lag real time after a halt (ADR-0034 section 9.2; ADR-0032 residual 3).

## What Rafa decided, and what is still open

**Decided, 2026-12-10:** Base Sepolia for the next contract version. Rafa first answered "Not yet" and asked whether Base's security model keeps Crow's neutrality claims valid. He had these facts in front of him when he chose (ETHBEAT's Base page, source (p), read 2026-12-10):

- one sequencer, and a step forced through Ethereum can take "up to a 12h delay";
- upgrades with no delay, which need both a Coinbase multisig (3 of 6) and a security council (8 of 11);
- data on Ethereum, proposals open to anyone, and fraud proofs with a 5-day challenge period.

Two alternatives were checked the same day and set aside:

- **A ZKsync Prividium.** One operator runs its sequencer and prover and keeps its data off Ethereum, so that operator can stop, filter or withhold. It is less neutral than Base [documented in the maintainers' research of 2026-11-02; not re-verified beyond one search on 2026-12-10].
- **Monad.** It runs today's contracts unchanged: 0.3 s blocks, the BLS12-381 precompiles, Circle's USDC with ERC-3009, EntryPoint v0.6 and the passkey wallet factory, with no sequencer and no contract upgrade keys [measured by RPC, 2026-12-10]. Its test network lacks the wallet factory [measured]. How concentrated its stake is, and who decides its forks, were not confirmed.

**Other chains later.** ADR-0004 keeps the contracts chain-agnostic, so another EVM chain that meets the needs in Context can follow as a further deployment of the same code.

**Decided, 2026-12-10, later the same day:** Base mainnet replaces Ethereum mainnet as the first main network (decision 5). Rafa: "Base mainnet replaces Eth mainnet".

**Decided, 2026-12-10: Permit2 stays out of the next version** (decision 2). Rafa: "skip Permit2 from next version". Three reasons:

- **It adds a transaction.** A buyer with a plain key must first approve the Permit2 contract, once per token and wallet, in a transaction that needs gas. ERC-3009 funding is a signature only, and the buyer sends no transaction [measured in crow `contracts/src/HoldbackTypes.sol` and `vault/src/ICrestVault.sol`, 2026-12-10]. Rafa, of that approval: "this would not work because now we need to sign an extra transaction".
- **Base does not need it.** Circle's USDC there has ERC-3009 [documented, (f)].
- **A later chain gets its own deployment anyway** (ADR-0004), so the route can join the version built for a chain that lacks an ERC-3009 stablecoin. That version then differs from Base's and needs its own review [inferred].

Revisit when a requested chain has no ERC-3009 stablecoin. No point of this record waits for Rafa.

## Sources

Each page was opened on 2026-12-10 by the research pass. A date in brackets is the page's own date. Facts marked "documented in ADR-0034" come from that record's sources, read on 2026-11-11.

- (a) Ethereum finality: https://ethereum.org/roadmap/single-slot-finality/ [2026-11-20]
- (b) Base block time and finality: https://docs.base.org/upgrades/denim/200ms-blocks ; https://docs.base.org/base-chain/network-information/transaction-finality
- (c) ZKsync Atlas: https://docs.zksync.io/zksync-network/zksync-os/faqs ; https://docs.zksync.io/zksync-protocol/upgrades-and-migrations
- (d) Tempo blocks and finality: https://tempo.com/developers/docs/quickstart/evm-compatibility
- (e) Sepolia ahead of mainnet: https://ethereum.org/roadmap/glamsterdam/ [2026-12-02]
- (f) Base precompiles and passkeys: https://docs.base.org/upgrades/isthmus ; https://docs.base.org/specifications/base-protocol/execution/precompiles
- (g) ZKsync Era: https://docs.zksync.io/zksync-protocol/era-vm/evm-interpreter/overview ; https://www.zksync.io/blog/eravm-security-update [2026-09-04] ; https://docs.zksync.io/zksync-network/zksync-era/network-details
- (h) Tempo and Foundry: https://tempo.com/developers/docs/sdk/foundry
- (i) Ethereum passkey check and precompiles: https://blog.ethereum.org/2025/11/06/fusaka-mainnet-announcement [2025-11-06] ; https://eips.ethereum.org/EIPS/eip-7951
- (j) Tempo transactions: https://tempo.com/developers/docs/protocol/transactions/spec-tempo-transaction
- (k) Circle USDC addresses: https://developers.circle.com/stablecoins/usdc-contract-addresses
- (l) Tempo tokens and bridged USDC: https://tempo.com/developers/docs/protocol/tip20/spec ; https://tempo.com/developers/docs/guide/bridge-layerzero
- (m) Ethereum networks: https://ethereum.org/developers/docs/networks/ [2026-09-23]
- (n) Base RPC: https://docs.base.org/base-chain/quickstart/connecting-to-base
- (o) Tempo predeployed contracts and RPC providers: https://tempo.com/developers/docs/quickstart/predeployed-contracts ; https://tempo.com/developers/docs/ecosystem/node-infrastructure
- (p) Base risk: https://ethbeat.org/layer2s/projects/base
- (q) Tempo main network: https://www.theblock.co/news/ecosystems/2026-03-18-tempo-mainnet-goes-live-with-machine-payments-protocol-for-agents-394131 [2026-03-18]

Not confirmed by the research: a date and path for ZKsync Era leaving its old virtual machine; whether any public Atlas main network exists (its FAQ says none but looks out of date); Circle USDC and a faucet on ZKsync's replacement test network; EIP-7702 on ZKsync Era and on Ethereum (not re-checked); numeric rate limits for any public RPC; Tempo's official statement on Coinbase Smart Wallet support, its hard-fork dates and its test network's reset policy; Base's data fee; explorer and Sourcify coverage per chain; why `l2beat.com` redirects to `ethbeat.org`, the page the Base and ZKsync risk facts cite.
