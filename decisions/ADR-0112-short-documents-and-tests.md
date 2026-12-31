# ADR-0112: The protocol documents state laws, and tests carry the detail

- **Status:** Accepted, 2026-12-31 (D155). Rafa asked for it.
- **Date:** 2026-12-31
- **Changes:** `hold.md`, `adjudication.md` and `vault.md` become short documents; `envelope.md` and `proof.md` are added in the same form; `formal/` is added; `README.md`, `CONTRIBUTING.md` and `SECURITY.md` follow. No implementation changes: each pins a tag, and no tag moves.
- **Record numbers:** 28 records numbered between 0078 and 0111 are not in this repository yet. 0078 is in pull request 60. This record takes the next number.

## Context

- **Three long documents.** Up to this record the repository held `hold.md` v0.40003 (428 lines), `adjudication.md` v0.10014 (333 lines) and `vault.md` v0.10004 (449 lines), each a list of numbered rules. Envelope and Proof were proposed as two more (pull request 60).
- **Five reviews.** Between 2026-12-27 and 2026-12-30 each of the five was reviewed and redrafted, and its rules were reduced to laws: 24 laws in all, kept by 74 cannots. Those redrafts are not published.
- **Each list was tested.** A small model of each protocol was explored in every order of steps, and every single change to the model was tried against the cannots. The first run found a fault in each of the five draft lists, and each was corrected.

## Decision

1. **Each protocol has one short document,** one to two pages: what the protocol is, who acts, its laws, the cannots that keep each law, and how they are tested.
2. **A law is kept by cannots.** A cannot names one real actor and one thing that actor cannot do. It states no default and no detail of a build. What two parties can agree between themselves is in their terms, not in a law.
3. **Each document stands alone.** No cannot in one cites another document. A rule that two protocols share is written in both; `README.md` lists where they meet.
4. **`formal/` tests every cannot,** in two ways. A TLA+ model of each protocol, which a model checker explores in every order of steps, with one deliberately broken version for each cannot. Lean proofs of the laws about one step, for every input.
5. **A change to a cannot changes its tests in the same pull request,** and `formal/check.sh` must pass.
6. **New version lines.** `hold.md` starts at v0.50001. The other four start at v0.20001, each tagged with its document's name. The long texts stay in the history at commit `651ac57`, the last one before this record. Of the three, only `vault.md` v0.10004 has a tag today (`vault-v0.10004`); the newest tags of the other two are `v0.20017` and `adjudication-v0.10008`.

## What it changes for a reader

- **The laws follow the redrafts, not the long texts on `main`.** Where a cannot differs from a rule of v0.40003, the decision behind it is in one of those 28 records. Until those records are in this repository, such a cannot rests on a decision that a reader cannot see here.
- **Message formats, signed types and platform bindings are not in the short documents.** An implementation that needs them today reads the long text at the tag or commit it pins.
- **`lineage.md`, `standards.md` and `appeals-and-bonds.md` cite sections of the long form.** They are unchanged; `README.md` says which commit to read each beside.
- **Pull requests 52, 53, 59 and 60** were written against the long documents.

## What the tests show, and what they do not

- **Shown:** on each model, every cannot is true in every reachable state and step; each cannot's broken version is caught, and breaks no other cannot; the Lean proofs are accepted by Lean 4.33.0. The numbers are in `formal/README.md`.
- **Not shown:** that an implementation keeps the laws. No implementation has been run against these tests. The models are small on purpose: one deal, one envelope, one delivery, one vault with two grants and a signed grant.

## Alternatives

- **Keep the long documents and add the laws as a section.** Each rule is then stated twice in one file, and the two statements are kept in step by hand.
- **Keep a long and a short document for each protocol.** The same, across two files.
