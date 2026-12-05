# ADR-0065: A passkey vault gets a backup owner the principal holds

- **Status:** Proposed, 2026-12-05. Needs Rafa on open questions 1 and 2 (T-717).
- **Date:** 2026-12-05
- **Builds on:** ADR-0001 (neutrality), ADR-0041 (spend controls are their own protocol), ADR-0060 (`vault.md`); D32, D83.
- **Changes:** no protocol text and no contract. It changes how approve.crow.direct (crow-direct/crow `apps/test-ramp`) sets up a vault's owner, adds a recovery tool, and adds a row and a fixture to crow-direct/crow `docs/neutrality.md`.

Labels: **measured** (on Sepolia at block 12,276,106, or on a Sepolia fork at blocks 12,276,141 and 12,276,187, on 2026-12-05), **documented** (in a cited specification or source), **inferred**.

## Context

- **The gap.** approve.crow.direct creates a passkey with no `rp.id`, so the passkey signs only on approve.crow.direct [documented, WebAuthn Level 3 §5.1.4.1 step 7]. The passkey is the only owner of a Coinbase Smart Wallet, and that wallet owns the vault. Every pause, limit change or withdrawal is a user operation the site prepares and the passkey signs [measured, `apps/test-ramp/src/owner.ts`, `request-page.ts`].
- **What breaks.** With the site offline or refusing, the principal cannot pause an agent or withdraw. The agent can still spend its remaining budget within its limits. That fails litmus test 1 for the vault: Crow's own site is a single party that can stop the principal's control [inferred].
- **How wide.** Six of the seven newest vaults on the current factory have a one-owner passkey wallet as principal [measured]. Since T-716 (crow-direct/crow#968), "Start here" in crow.direct/llms.txt sends every new buyer to this setup.
- **The chain does not bind the site.** The wallet's `WebAuthn.sol` checks neither the origin nor the site hash; only browsers bind the passkey to approve.crow.direct [documented, the vendored wallet source at `1bc2d0aa`]. So the fix can live on chain, as a second owner.
- **The wallet already takes more owners.** An owner is a 32-byte address or a 64-byte passkey key; any address owner calls `execute` directly; each owner acts alone [documented, `MultiOwnable.sol:101`, `:109`; `CoinbaseSmartWallet.sol:80-86`, `:207`]. The live implementation holds `addOwnerAddress`, `addOwnerPublicKey`, `removeOwnerAtIndex` and `execute` [measured].

## Options

No option adds an approval to a purchase: purchases never use the passkey [measured, `agents.ts`].

| Option | Setup for the person | In an outage | Closes offline and refusing | Cost or risk |
| --- | --- | --- | --- | --- |
| **A. A key the principal holds as a second owner (recommended)** | Saves one backup the page makes in the browser, or names a wallet it holds; still one passkey approval | Opens the recovery tool from any host or from disk, loads the backup, pauses or withdraws | Yes [measured] | A second full-power credential; a copy the agent reads, or the page keeps, defeats the limits |
| B. A second passkey as a second owner | One more Face ID, on a site Crow does not control | Opens that site and confirms | Yes [inferred] | No such site exists today |
| C. Related origins (`/.well-known/webauthn`) | Nothing | The browser still fetches the list from approve.crow.direct at signing time [documented, §5.11.1] | No | Whoever controls the site controls the list |
| D. A static page or command with the same passkey | Nothing | Refused off approve.crow.direct [documented]; works only in a browser extension | Desktop experts only | None new |
| E. The vault's own roles: a held key is the vault's principal, the passkey holds a capped grant | Saves a root key | The root key pauses and withdraws [inferred, `CrestVault.sol:129`, `:194-200`] | Yes | Withdrawals need the root key, not Face ID; a lost root key strands the balance |
| F. A guardian or an emergency pause anyone can trigger | Nothing | Pause only, no withdrawal | Pause only | New vault code, a new factory and a deploy; a stranger could silence any agent |
| G. A pause signed in advance | A second Face ID at setup | Anyone submits the pause | Pause only | Two approvals at setup |

## Decision (proposed)

1. **Every new passkey wallet gets a second owner: an address whose key the principal holds** (option A). The same setup operation adds it, so setup stays one passkey approval. On the fork it cost 993,440 gas, against 928,553 with one owner [measured].
2. **A recovery tool ships with it,** as one static page and one command, served from Crow's signed GitHub release, not from approve.crow.direct. It reads the vault from any Sepolia RPC and pauses or withdraws with the backup key, either by calling the wallet directly (the backup address pays gas) or by signing a user operation anyone relays from the wallet's EntryPoint deposit [measured: pause a budget 49,961 gas; pause the vault 45,157 gas; withdraw 300.00 tUSDC 78,535 gas; a stranger's relay paid from the deposit].
3. **Rules the build keeps:**
   - The agent never chooses or reads the backup. The setup link comes from the agent, so the backup address comes from the person's browser or the person, never from a link parameter.
   - The passkey stays owner 0: the server wraps every signature with owner index 0 (`webauthn.ts:61`, `owner.ts:494`).
   - The page, the tool and the agent's lookup show every owner, so an owner the person did not add is visible.
4. **Existing one-owner wallets** get an `action=backup` link: one passkey approval adds the backup [measured: 435,532 gas on the fork].

## Litmus tests

- **Neutrality.** The approval site can refuse, delay or go offline. It cannot sign for the principal, stop the backup owner, or move vault money without an owner's signature. Funded deals settle by their own terms. Residual: a compromised page can still ask the passkey to sign a change it did not show (open question 3); the backup is the way out afterwards: pause, withdraw, remove the passkey [measured: the backup removed the passkey, 63,340 gas, and the passkey's next operation was refused].
- **The hold.** Unchanged: nothing the vault does touches money already in a hold.
- **Defended judgment.** Not touched.

## Fixture: `neutrality.approve-site-offline`

A named test in crow-direct/crow `apps/test-ramp/src/neutrality.anvil.test.ts`, listed in `ci/anvil-world.txt`, on a local anvil chain with no outside RPC.

1. **Setup, site up.** EntryPoint v0.6, the wallet factory and its implementation are placed at their Sepolia addresses from a fixture pinned by code hash; the vault factory and the test token come from the repository's builds. A P-256 key in Node plays the passkey. The principal sets up through `POST /r/prepare` and `POST /demo/submit` with a backup address; anyone mints 500.00 tUSDC to the vault.
2. **Outage.** The app's handler is swapped for one that throws; any request to a crow.direct host fails the test; the relayer's nonce is recorded.
3. **Recover, direct.** The tool, given an RPC, the vault and the backup key, pauses the root grant and withdraws 300.00 tUSDC to a named address.
4. **Recover, relayed.** The backup key signs an operation withdrawing the last 200.00 tUSDC; a stranger's key submits it.
5. **Return.** The app comes back; the passkey resumes the budget through the usual routes.

It asserts: two owners after setup (the passkey at index 0, the backup at index 1); the grant paused and `checkPath` reverting with `Paused`; the balance falling by exactly 300.00 then 200.00 tUSDC with two `Withdrawn` events; the relayer's nonce unchanged and no request to a Crow host; nobody sending the wallet ETH on the relayed path; and refusals for the agent's key, a stranger and a non-owner signature. Further rows: `neutrality.approve-site-refuses`, `neutrality.approve-site-offline-older-wallet`, `attack.approve-backup-removes-passkey`, and `todo.approve-site-offline-passkey-only`, which records today's gap.

## Open questions for Rafa

1. **Where does the backup come from, and may a person decline it?** Recommended: the page makes a key in the browser by default, offered as a file to save; a wallet the person already holds sits behind one tap; declining sits behind one tap, with one plain line on the status page. Risk: a page that makes the key could copy it, and a copy leaves no trace on chain.
2. **Do we narrow the backup before real money?** Recommended: full power on Sepolia now, as Coinbase's own recovery phrase has; before real money, choose between a small guard contract as the second owner (it can only pause and send money to a fixed address; new code, review, red team and a deploy) and option E.
3. **When do we close the false-signature case?** The built page takes the hash and the summary from the server. Recommended: its own task with an attack fixture, `attack.approve-page-signs-another-operation`, building on the static-page design of the 2026-12-02 passkey research.
4. **Who pays gas in an outage?** Recommended: the relayer leaves a stated reserve in each wallet's EntryPoint deposit at setup, and the tool offers both the direct and the relayed path.
5. **Live one-owner wallets.** Recommended: the `action=backup` link; leave old demo wallets alone.

## Consequences

- Setup gains one save step for the backup and about 65,000 gas; the approval count does not change.
- The principal now holds a second full-power credential to keep safe.
- The approve Worker, its setup page, the agent lookup and `agents.txt` change; the vault contracts do not.
- **Overrule by:** keeping one-owner wallets and recording the offline gap as a known limit in `docs/neutrality.md`.
