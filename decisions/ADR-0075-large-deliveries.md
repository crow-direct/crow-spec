# ADR-0075: A large delivery is a signed list, checked in full and judged by a sample

- **Status:** Proposed, 2026-12-16 (D144). Rafa decided the same day to build it for the next partner deal, starting with the smaller first version below. The rest stays a design.
- **Task:** crow-direct/crow#1089. It replaces the draft in crow-direct/crow-spec#29 and the code parked in crow-direct/crow#1103.
- **Asked by:** Rafa, 2026-12-10: "Crow should be a generic foundation". Rules for one field of work live in a module on top ([`modules/`](../modules/)). This record names no field.
- **Builds on:** ADR-0001, ADR-0002, ADR-0006, ADR-0040, ADR-0058, ADR-0062, ADR-0067; D26, D28, D31, D32, D35, D132.
- **Changes in the spec today:** no rule in `hold.md` or `adjudication.md`, no signed message and no contract. "What moves when it is built" lists the later edits. Under D132 these rules then move into the schema, the code and its tests, and this record shrinks to its reasons.
- **Research:** [`ADR-0075-research.md`](ADR-0075-research.md): sampling, chunked storage, encryption.

Labels: **measured** (read or run on 2026-12-16), **inferred**. "P 8.4" means `hold.md` section 8, rule 4; "A 8.4" means `adjudication.md` section 8, rule 4.

## Summary

Today a delivery is one text file of at most 1 MiB. Under this design the seller encrypts files of any kind and size, stores them where the deal says, and delivers a small signed list of them. The adjudicator that decides fetches everything and proves it is whole. Code checks every file. Judges read a random sample of the items, and the deal accepts when no more than an agreed number fail. The sample comes from the adjudicator's committed seed, which stays secret until it decides. So the seller can fix a mistake without learning which items will be judged.

## The first version (crow-direct/crow#1285)

One delivery with a few dozen files needs no sample and no judges. So the first version builds only this:

- **A check kind, `files_present`.** The delivery stays one signed JSON document of at most 1 MiB, and a place in it holds the list: the data key, the hash of each piece, and each file's path, size and SHA-256. No signed message and no contract changes, so it works on the contracts that run today.
- **The adjudicator fetches every piece** from the stores the terms name and accepts only when every file is present and whole. Section 5's store rules apply. The seller cannot add stores in this version.
- **Terms with this check have no rubric and no optional check,** because judges could see the data key.
- **Fetching runs outside judging.** Each deal with files has a loop of its own, so it cannot delay another deal. A primary takes files only from sellers its host names, a few open deals from each, and only terms that leave the primary and the fallback enough time to fetch everything. It declines the rest before funding. Opening it to any seller needs a limit across all sellers, which is later work.
- **A refund for a missing piece** needs the store to say so twice after `deliverBy`, 60 s apart. A primary with no time for the second look passes its turn. Only the fallback, at the end of its turn, decides on one.

| Left for later | What the parties do meanwhile |
| --- | --- |
| The pick-up sheet, so the buyer can copy the pieces before payment (section 3) | Name a store the seller cannot delete from |
| Items, the sample and counting (sections 2, 6, 7, 8) | Code checks every file |
| Adding places to fetch from (section 5) | Name up to four stores in the terms |

## Decision

### 1. What the seller delivers

- **Pieces.** The seller joins its files into one stream, with the **file table** last, pads the end with zeros and cuts the stream into pieces of one size. It encrypts each piece with AES-256-GCM under a data key, with a fresh random nonce and the piece's number as associated data. Each deal gets a fresh data key, except under a standing offer. A fix may reuse every piece that did not change.
- **The file table** gives each file's path, size and SHA-256, in stream order.
- **The pick-up sheet** states the piece size, the total size, the SHA-256 of each encrypted piece in order, and one or more places to fetch them.
- **The list** is encrypted under the delivery's content key. It holds the data key and the table's length and SHA-256.
- **One object, no new message.** The sheet and the encrypted list are stored together as the delivery's ciphertext. The signed `ciphertextHash` covers both, and `plaintextHash` covers the list. The content key opens the list, and the list opens the pieces. The key release is unchanged.
- **One reading only.** The file sizes and the table length add up to the stream, the padding is zeros and shorter than a piece, and nothing follows the list. Paths are relative, use one plain character set, and stay unique when case is ignored. Anything else is a defect.

### 2. Items, and what the terms must state

An **item** is one top-level folder of the table. It is what judges judge and the terms count. A file outside every folder is **shared**: code checks it, and judges never see it.

The seller makes the folders, so the terms fix their shape. They state:

1. what one folder holds, and its largest size and number of files;
2. how many items there are, or the fewest;
3. which shared files are allowed;
4. the largest total size, number of files and table;
5. the sample size `n` and the accept number `c`.

Code checks the paths, sizes and counts of 1 to 4; only the total and table sizes can be checked before the pieces are fetched. A breach is a defect. Fewer than `n` items is a defect unless the terms say otherwise. Terms with `c` not below `n` contradict themselves, and the adjudicator declines them. Without 1 and 2 a seller could hide every bad file in one folder, or deliver two items where 1,000 were meant. A minimum alone does not stop a seller from adding many good items to thin out the bad ones; an exact number or a maximum does.

### 3. What the buyer can check before it pays

The old draft said the buyer could copy and verify the data before paying, but its locations and fingerprints were inside the encrypted list. The pick-up sheet publishes them.

| The buyer can | The buyer cannot |
| --- | --- |
| Fetch every encrypted piece and match it to the signed sheet, from the moment of delivery | See what a piece holds, or that the key opens it. The adjudicator establishes both before it accepts |
| Keep its own copy, so a store that closes after payment takes nothing | Make the adjudicator wait. The copy races the decision |
| Agree to a store the seller cannot close or delete from | Stop an accept because a seller's store refuses the buyer. It would then pay and hold a key to nothing |

So a tool warns the buyer before it signs terms where the seller runs the only store.

**What the sheet reveals:**

- the total size, where the pieces are, which can name an account, and when they were delivered;
- which deals share pieces under a standing offer, and which pieces a fix changed;
- to the store: who fetches, and when.

It does not reveal file names, file sizes, or how many files or items there are.

**Who sees it:** whoever can read the deal's terms. In a public deal the sheet is in clear, and anyone can read the delivery's ciphertext [measured: crow `docs/privacy-baseline.md`]. Anyone can then copy the encrypted pieces, and keep them in case a key leaks later. In a private deal (D135) there is one sheet, encrypted once under a fresh sheet key of its own. The object carries that key sealed to the buyer and to each named adjudicator. The buyer's sealed copy follows P 8.3's deterministic rule, so the adjudicator recomputes it, and a mismatch is a defect. The buyer and the adjudicator therefore read the same sheet. A location that works as a password, such as a presigned link, belongs only in a sealed sheet. A standing offer cannot use a sealed sheet, because its buyer is not known yet.

### 4. The order of work

Each deciding adjudicator does these in order.

1. **The key facts** (P 8.4), applied to the list, and the sheet's sealed key in a private deal.
2. **Every piece.** It fetches all of them, matches each to the sheet, decrypts them, and matches the table and every file to their hashes. This is never sampled.
3. **Code checks on every item.** Today's check kinds read the file table and any file within their limits. A check may allow a stated number of items to fail. A failed required check is a defect.
4. **The sample.** Only now does it compute the sample. Judges judge it.

A defect the primary finds before `deliverBy` goes back to the seller to fix, as today (P 7.3 rule 7). After step 3 the only decisions are accept, reject and escalate.

### 5. The store

Today an adjudicator reads from a store it chose (A 8.3, ADR-0066). Here the parties choose, and one of them may run it. So these rules replace A 8.3 and A 8.4 for pieces:

- **Any matching copy will do.** A piece is known by its hash, so where it comes from does not matter. The seller may add places beyond those the terms name, up to a number the adjudicator states, and so protect itself from a store the buyer runs. The buyer's protection is the store it agrees to in the terms.
- **Silence passes the turn** only when no place supplies the piece and a place *the terms name* does not answer in time. A silent place that the seller added counts as a place without the piece. Otherwise a seller could hold back a piece, list a dead address, and skip every adjudicator.
- **Any other missing piece is a defect.**
- **Fetching is guarded.** The adjudicator follows no redirect, fetches no private network address, and stops after a total time it states.
- **What remains.** A party that runs the only store can stop any decision, or force a reject after `deliverBy` by answering that it holds nothing. A seller's store can also wait for the fallback's public seed and go quiet on a bad draw. Today's contracts then refund the buyer in every case, so this wins the seller no payment. Tools warn the seller before it signs terms where the buyer runs the only store, and warn the buyer where a default would pay the seller.

### 6. The sample

- **Drawn from the decision's seed.** It is the first `n` items of `shuffle` (A 6.3), under its own label, over the items in byte order of their folder names. Each item has the same chance. Nothing the seller writes about an item changes that chance.
- **The primary's seed is already committed and secret.** It commits to the seed when it accepts the deal and reveals it in its decision, and settlement checks it (P 7.3). So settlement needs no new check, and anyone who holds the file table can recompute the sample.
- **The fallback** uses its beacon seed, public only after `judgeBy`, when no delivery can change.
- **The appeal adjudicator judges the same items** as the adjudicator that escalated, whose decision revealed the seed. It seats its own panel from its own seed.
- **A deal that samples names a verifier that checks seeds.**
- **A stronger choice the terms may make.** The primary mixes its seed with a public random value: the first one after the later of `deliverBy` and the time of the delivery, plus the deployment's beacon margin (P 7.3 rule 8). A seed leaked before then does not show the sample, and the seller can still fix faults up to the deadline. The decision waits for that value. If it never comes, the turn passes. Anyone can recompute the draw, but settlement does not check the public part.

### 7. One rule keeps the sample unknown

**Until its decision, an adjudicator does nothing the seller can observe that depends on the sample.** In particular:

1. **It computes the sample only after step 3 passes.** Until then every piece is handled alike. If it knew the sample while fetching, its speed could show which pieces it kept.
2. **It fetches once.** It keeps all the encrypted pieces until it decides. A second fetch, even of everything, could show by its speed which pieces matter.
3. **A sampled item that fails is a result, never a defect.** It is counted and is not returned for a fix.

### 8. Counting

- A panel judges each sampled item alone, under the existing rules for seats, families and votes (A 9). An item passes, fails or is undecided. An item the judges cannot read whole fails.
- With `F` failed and `U` undecided items: accept when `F + U <= c`; reject when `F > c`; otherwise escalate. At the appeal, "otherwise" is no decision, and the default outcome follows (A 9.4).
- Judges see one item at a time, so they cannot see that two items are nearly the same or that a kind of item is missing. If that matters, the parties write a check for it (D32).

### 9. Plug-in points

No new kind of extension is needed. A module uses these:

| Point | Where it is named |
| --- | --- |
| A check kind: a fixed, reviewed function in the adjudicator, never code from a party (P 9.1) | The policy and the adjudicator's published list (A 4.2 rule 1) |
| The delivery layout, so software that does not know it refuses before funding | A critical extension (P 6.9). The 0.9 contracts' terms have no extensions field [measured], so there the hashed description of the work names the layout |
| The rubric, the checks, the numbers of section 2, the piece size, the stores | The acceptance body both sides sign |
| What the seller promises and nobody checks | The description of the work |

## The redraw attack, and why it fails

The old draft drew the sample from a public random number and the list's own hash. It also said a fix never redraws the sample. Both cannot hold, and each half alone is open to attack. The red team's one critical finding returns either way.

The test: 1,000 items, 150 of them bad, 50 sampled, accept at 2 bad or fewer. An honest draw should almost never accept this [measured: simulation, 5,000 runs a row; the exact figure is the hypergeometric sum].

| Rule | What the seller does | Accepted |
| --- | --- | --- |
| Public sample; a changed list draws again | Plants a fixable fault, reads the sample, and fixes the fault only when the draw is bad | 7.3% after 5 returns, 23% after 20, 72% after 100 |
| Public sample, kept; the list may change | Repairs only the sampled items | 100%, with about 142 bad items delivered |
| The adjudicator fetches only the sampled items | Goes quiet when it sees a bad draw, so the fallback draws again | 2.5%, double a single draw |
| **This design** | Uses any number of returns and changes anything, without seeing the sample | 1.3%, the same as one draw, after 0, 5 and 20 returns |
| This design, if the adjudicator leaks its seed | Makes only the sampled items good | 100%. The stronger choice in section 6 closes it |

**Step by step against this design.** The seller plants a fault and gets the delivery back. The return names a fault that anyone with the files could compute, and its decision carries no seed: the next contracts refuse one that does [measured: `_requireCure`, crow `contracts-next`]. The judgment record must leave the seed out too; A 10.1 does not say so yet (see "What moves"). The seller has learned nothing about the sample, so its next list is another blind guess. The first moment it learns the sample is the decision, or the fallback's public round. By then a new delivery is refused.

**What sampling itself misses.** With these numbers a delivery with 4% bad items is accepted 68% of the time, with 5% 54%, and with 10% 11% [measured, exact]. The parties choose `n` and `c` with that in view. If the terms allow more than one attempt, each rejected attempt brings one more draw, with its own seed (P 7.3 rule 6). Contracts with one seed for a deal allow one attempt only, as 0.9 does [measured].

## Against what is new since 10 December

| Decision | Result |
| --- | --- |
| D132, rules live in code | Kept: the rules move to schema, code and tests when built |
| D138, only the primary returns a delivery, before it escalates | The design needs it. After an escalation the sample is public, and a fault then rejects |
| D142, the buyer accepts returned work only until `deliverBy` | No conflict. A buyer that accepts early skips the adjudicator's check of the pieces, so its tool should check the sheet first |
| D135, private deals | One sheet, sealed to the buyer and the adjudicators (section 3). The record names files and items by position |
| D134, the seller's cancel | Works. Uploaded pieces are no delivery until the list is posted, so a seller that cannot finish cancels, and its data key stays secret |
| Key release in 0.9 | Unchanged: the delivery commits the buyer's sealed key, which opens the list |
| ADR-0074, judging without a hold | Fits later: the signed work is the list, the seed is fixed before the work, and unreadable work is refused before any judge. It has no fallback and no return, and ADR-0074 needs no change |
| ADR-0058, no readable content after settlement | Crow's services keep only the sheet and the encrypted list while the deal is open. The pieces stay encrypted in the parties' store. Deleting them is the parties' task |

## Litmus tests

- **Neutrality.** The store is a new actor, chosen by the parties. If it goes quiet, the turn passes and the deal ends by its timeouts. A second place to fetch from removes any one store's power over the outcome. The build adds fixtures for a store that is offline, one run by the seller and one run by the buyer.
- **The hold.** Unchanged. An adjudicator accepts only after the content key has opened the list and the list has opened every piece. A buyer that accepts early, and a waiver, skip that check, as today (P 8.6).
- **Defended judgment.** Checks run first. Judges see one item at a time as data and no shared file, so text planted in one item cannot sway the vote on another. No panel or sample is drawn twice because of its result.

## What it does not promise

- **An adjudicator that works with the seller.** It can tell the seller the seed, and the seller then makes only the sampled items good. The record looks clean, and the buyer's evidence is the bad items it finds outside the sample, not proof of the leak. It can also pass its turn after a bad draw, so the fallback draws again. The parties chose it. The stronger choice in section 6 stops the leak, not the passed turn.
- **A buyer that could not copy.** If the only store closes to the buyer, an accept leaves it a key to nothing (section 3).
- **Time and cost.** Each deciding adjudicator reads everything. One terabyte takes about 2.2 hours at 1 Gbit/s [computed], and as much disk, since it keeps the pieces until it decides. Judging 50 items with three seats takes 150 model calls, where a delivery today takes 3 [computed]. The adjudicator prices this, and the parties set the windows.
- **A very long sheet.** Crow's live services store 1 MiB for a delivery, about 15,000 piece hashes written as hexadecimal JSON [computed]. That is about 1 TB at 64 MiB a piece. Larger pieces or several deals go further.
- **Standing offers.** Buyers of one prepared dataset receive the same data key. A buyer that leaks it leaks the dataset, as it could by sharing the files.
- **Truth.** The design proves the files are whole, as listed and as the checks and judges found them. It does not prove they are true.

## What moves when it is built

- **`hold.md`:** the layout as an extension to section 8, with the encryption's byte layout and test vectors in section 11.1. It shares one new delivery format with crow-direct/crow#1191, so integrators change once.
- **`adjudication.md`:** A 5, A 8.3 and A 8.4 gain the pieces and the parties' stores; A 6.1 the sample; A 6.4 rule 2 becomes one call for each seat and item; A 9 the count; A 10.1 the sample, each item's result, each seat's fields for it and the shared files nobody judged. One fix is due whatever happens to this design: A 10.1 item 3 asks for the seed in every record, while a return must not reveal it (P 7.3 rule 7).

## Alternatives

- **A public random number right after delivery, with the list frozen once it appears.** It stops a leaked seed. It also ends an honest seller's right to fix a fault seconds after delivery. The stronger choice in section 6 gives the same protection and keeps the right to fix.
- **Drop the buyer's early check and publish nothing.** Simpler and more private. A seller could then delete the store the moment it is paid and leave the buyer a key to nothing.
- **A Merkle tree for each file, and items made of byte ranges.** It allows any item shape and proofs of a single piece. It adds rules for overlap and coverage that whole files do not need.

## Review

One red-team reviewer read the first version on 2026-12-16 with the threat model and the litmus tests, and without the earlier drafts. It recomputed the exact figures above and could not redraw the sample when the adjudicator computes it only after step 3. Its findings:

| Finding | Answer |
| --- | --- |
| High: the seller's own grouping can hide bad files or shrink the delivery | Fixed: section 2 |
| High: rules for the adjudicator's own store do not fit a store a party runs | Fixed: section 5 |
| High: a leaked seed leaves a clean record, so "the buyer can show it" was false | Corrected, and a stronger choice added: section 6 |
| High: keeping sampled items during the fetch shows which they are | Fixed: section 7, rules 1 and 2 |
| High: in a private deal the buyer and the adjudicator could hold different sheets | Fixed: section 3, one sheet and one checked key |
| Medium: unlisted bytes and unsafe paths | Fixed: section 1 |
| Medium: no size limits, and fetch addresses chosen by the seller | Fixed: sections 2 and 5 |
| Medium: shared files escape judgment or reach every judge | Fixed: judges never see them, the terms list them, the record names them |
| Medium: the spec asks for the seed in every judgment record, a return's included | Noted in "What moves" as a fix that is due anyway |
| Medium: the buyer's early check and what the sheet reveals were overstated | Corrected: section 3 |
| Medium: use a fresh data key for every fix | Declined: one missing file would mean uploading everything again. The leak, which pieces changed, is stated |
| Low: four wording and arithmetic points | Fixed |

The same reviewer then read the answers and attacked the new text. It closed the two-sheets finding and five of the medium ones, and raised these:

| Finding | Answer |
| --- | --- |
| High: a dead address added by the seller turned a defect into a passed turn | Fixed: section 5, only a place the terms name can pass a turn by silence |
| Medium: the stronger choice used a value that a late delivery could already know | Fixed: section 6, the later of two times plus the margin |
| Medium: fetching everything a second time can also show the sample | Removed: section 7, rule 2 |
| Medium: a minimum number of items does not stop thinning | Stated: section 2 |
| Medium: an early fetch by the fallback does not hold | Removed. The limit is stated in section 5 |
| Low: seven smaller points | Fixed |

Nobody has reviewed the text since these last edits.
