# ADR-0070: Large deliveries and robot data: a signed manifest, checked in full, judged by a sample

- **Status:** Draft for Rafa, 2026-12-10. Reviewed by an engineering review, a red team and a council of two other model families (Google Gemini 4 Neon and DeepSeek V4 Pro), then simplified on Rafa's direction: where the protocol already has a rule, or the parties can choose, the design adds nothing. Design only; no code until Rafa decides. It folds in the judged-view draft (code parked in crow draft PR 1103).
- **Asked by:** Rafa, 2026-12-10: "the architecture needs to accommodate Robot Data Standards (including Robot AI training standards) (and very large files)."
- **Builds on:** ADR-0001 (neutrality), ADR-0006 (defended judgment), ADR-0032 (beacon rounds), ADR-0040 (standing offers), ADR-0050 (coded verdicts), ADR-0058 (no plaintext after settlement), ADR-0066 (cure notices), D26 (the law is the backstop), D28 and D32 (agreed terms bind; parties carry responsibility), D31 (parametrize, don't restrict), D35 (rails, not a record-keeper), D108 (one result on every host).
- **Would change:** a critical extension for manifest deals (`hold.md` 6.9), a sentence in `hold.md` 8.1, a sample-seed rule beside `hold.md` 7.3 rule 8, the binding's chunk encryption with test vectors (`hold.md` 8.2, 11.1), a new aggregation version and record fields (`adjudication.md` 4.2, 9, 10.1). No signed message, no settlement contract and no fault rule changes.
- **Research:** `ADR-0070-research.md` beside this file, each claim with a link and a date.

Labels: **measured** (read in crow's code or documents), **sourced** (a cited page says it), **inferred**.

## Summary in plain words

A buyer can order a robot dataset of any size. The seller encrypts it in pieces, stores them wherever the deal says, and delivers a small signed list of what is there. The adjudicator that decides reads every piece to prove it is all there and intact. Code checks what code can check, and AI judges read a random sample of the written parts. Whether a video shows what its label says stays the seller's signed promise, backed by the law. Crow stores only fingerprints and keys. Everything else (where the data lives, how long the deal allows, what the default outcome is, what the adjudicator charges) is the parties' choice, and the protocol's existing rules handle what goes wrong.

## Context

1. **The incident.** A pilot seller's report of 2,180,681 bytes with about 360 findings was refused before delivery [measured, 2026-12-10].
2. **What limits judgment today** [measured, crow `packages/judgment`]: a delivery is one ciphertext of at most 10,485,760 bytes (Crow's live operators store 1,048,576); checks read at most 1 MiB so every host judges alike (D108); one judge call reads at most 100,000 characters, and a longer input is sampled, which escalates and, with an appeal adjudicator named, ends in a refund (`aggregate.ts`; `adjudication.md` 9.4).
3. **Robot data** [sourced, research A and B]: GB to tens of TB (DROID 1.7 TB to 8.7 TB, about 92k episodes; AgiBot World Beta 48.1 TB); binary formats (Parquet, MP4, MCAP, HDF5, Zarr, TFRecord), each with a small text manifest; buyers check structure, coverage and things only a person or a vision model can judge; dataset buyers accept by sampling with a stated accept number (ISO 2859-1; ISA 530). A humanoid-dataset standard is in committee (ISO/CD 26264-1).

## Decision (proposed)

### 1. A large delivery is a signed manifest

- **Unchanged message.** The delivery message keeps its fields; the work it encrypts is a manifest, and the plaintext hash it signs is the manifest's hash. The three facts of `hold.md` 8.4, key release and the record apply to the manifest as they do to any work [measured: `packages/core/src/eip712.ts`; `hold.md` 13].
- **Marked by a critical extension** (`hold.md` 6.9), so a party or adjudicator that does not support manifest deals refuses before funding.
- **At most 1 MiB**, in exact RFC 8785 bytes, so every host reads it alike (D108).
- **Contents:** the chunk size and a fresh 32-byte key salt; the root of a committed **file list**, sorted by path, each file with its size, whole-file SHA-256 and the root of its encrypted chunks; the root of a committed **item index**, sorted and disjoint, where an item is a byte range, a row range, or a short tuple of slices across files (a LeRobot episode spans a table and a slice of each camera's video); the format's own small metadata files inline; and where the chunks can be fetched.
- **Bounds are terms:** the chunk size, the most files and the most items are numbers the parties sign (D31).

### 2. Chunks and keys

- Each chunk is encrypted with AES-256-GCM under a key derived from the content key, the manifest's salt, the file and the chunk index; the nonce binds the index and a last-chunk flag. The content key is sealed to recipients exactly as today.
- Each file has a Merkle root over its encrypted chunks (RFC 9162) and a whole-file hash, so anyone can check fetched ciphertext without a key, and a key holder can check the plaintext.
- The salt, not the commitment ID, goes into the keys, so one encrypted dataset can serve many buyers under a standing offer (ADR-0040). `hold.md` 8.1 gains a sentence saying so.
- The binding names the exact layout, with test vectors.

### 3. Storage is the parties' choice; the existing rules apply

- The chunks live wherever the terms say: the seller's bucket, a third party's, IPFS, Filecoin. Crow's rails store only the manifest's ciphertext.
- **No new fault rules.** A store that answers it holds nothing is a defect, cured before `deliverBy` or rejected after (`adjudication.md` 8.4); a store that does not answer passes the turn, and a deal no one can decide ends by the default outcome the parties signed (8.3, `hold.md` 10). Choosing a store is choosing its risk, like choosing an adjudicator.
- **The buyer protects itself** (D32): the manifest's roots and locations let it copy and verify the ciphertext during the deal, before it pays; it writes stronger protection, such as a default outcome in its favour, into the terms.

### 4. Every deciding adjudicator checks every piece

- The adjudicator that decides fetches every chunk, checks it against its file's root, decrypts it, and recomputes each file's hash, at fixed memory. Integrity is never sampled; a failing chunk is a defect (`adjudication.md` 8.4).
- **This is today's rule, unchanged:** each deciding adjudicator establishes the facts itself (8.1). A fallback or an appeal adjudicator reads the delivery again when it is its turn. That costs time and money on very large data, and the parties set for it: the decision windows they sign and the fee the adjudicator quotes. No adjudicator relies on another's word.

### 5. What is checked and judged

- **Checks on the manifest and its metadata:** the existing JSON checks (for example pinning LeRobot's `codebase_version`, `fps` and `features`), and that the file list and item index match their roots, are sorted and disjoint, and agree with the format's own records.
- **Format and robot-data checks, as new check kinds** on a sample of items: first LeRobot (Parquet and MP4) and MCAP, then RLDS, Zarr and HDF5; values such as no NaN, joints within limits, timestamps within 1/fps, video frame counts matching step counts, calibration present. These are reviewed parsers in the adjudicator, not code from a party (`hold.md` 9.1); which kinds an adjudicator runs is listed on its record, as check kinds are today. A candidate kind for robot episodes is a formal check against a task target written in the proof language Lean, from a reviewed library the adjudicator pins by hash (research D): the terms carry only the target's hash and numbers, since a party's own Lean file would be code and cannot run.
- **The panel reads text only:** the metadata, the checked counts and a judged view of each sampled item's text. It earns its fee on text-heavy items; for video it adds little, and Crow does not call video "judged".
- **What stays the seller's promise:** what a video shows, consent, redaction, provenance and licence rights. The buyer writes the promises it wants into the terms; the law backs them (D26). Crow may offer a template of such fields; the protocol does not define them.

### 6. One sample per attempt

- The sample of items is drawn with a public beacon round fixed after the delivery lands (`roundAt(t_Delivered + margin) + 1`, ADR-0032's rule), seeded by the commitment, the attempt and the manifest hash. One sample per attempt, for every role.
- **A cure never redraws it.** Without this, a seller who sees the sample could break its own delivery, cure it and draw again (the red team's critical finding).
- The sample size and the accept number are numbers in the terms; the sampling rule is pinned in the policy with the other read limits and sampling (`adjudication.md` 4.2 rule 2).

### 7. Results per item

Items are judged in batches that fit the call window. Each seat gives a result per item (ADR-0050's coded verdicts), and the deal accepts when the failed items stay within the accept number. A seat that gives no valid answer abstains, under the existing panel rules. This needs a new aggregation version (`adjudication.md` 9) and new record fields (10.1): the manifest hash, the round, the sampled items by index, and each seat's result per item.

### 8. What a deal does meanwhile

A re-buy of a large report is checked by code only, with no rubric, and trimmed to under 1 MiB, the size Crow's live operators store and judgment reads. Phases after a decision: A, the manifest, encryption and full check; B, the sample, per-item results and the first two formats; later, more formats and a vision panel.

## What the simplification removed, and the risk it leaves with the parties

Each item was added during review; each is now handled by an existing rule or the parties' choice.

| Removed | Now handled by | Risk the parties carry |
| --- | --- | --- |
| A neutral staging store as the default, and the adjudicator copying data to the buyer | Storage the parties name; the buyer copies from the roots and locations | A seller's store could go offline or delete after payment; the buyer copies first or picks a safer store |
| New fault rules for silent stores, in every role | The existing defect, pass-the-turn and default-outcome rules | A deal can end at the default outcome; the buyer chooses a default that protects it |
| The fallback and appeal relying on the first adjudicator's receipt | Every decider checks every piece, as today | Repeat reads of very large data cost time and fees; the parties size windows and fees |
| Splitting batches on judge refusals, fault ceilings | The existing abstain rules | One refusal can leave items undecided in a batch |
| Fee rules in the protocol (work fees, escrowed appeal fees) | The adjudicator's own quote | None to the protocol; adjudicators price their work |
| An attestation schema in the protocol | Terms the buyer writes; a Crow template | The buyer must ask for the promises it needs |
| A per-chunk key root for evidence | The content key, disclosed to a court if needed (D26) | Disclosing it reveals the whole delivery to the court |
| Previews and a challenge list | A seller's own preview; a later ADR if a deal needs challenges | None now |

## Review stages

1. **Technical review (2026-12-10):** 4 blocking, 9 major and 6 minor findings against `hold.md`, `adjudication.md` and the code. Kept: the adjudicator keeps the content key; a defined beacon round on `t_Delivered`; a 1 MiB manifest with committed lists; checked item boundaries; salt-based keys; a critical-extension marker; exact encodings and test vectors. Resolved by existing rules: storage availability, fetch failures, fees.
2. **Red team (2026-12-10):** 1 critical, 5 high, 6 medium and 3 low findings. Kept: no redraw through cure (critical); integrity checked in full rather than sampled; items sampled uniformly, sorted, disjoint and checked against the data; exact manifest bytes and a path grammar; fresh salts. Now a risk the parties carry by choice (table above): stores that go silent or serve the buyer differently, and slow stores.
3. **Council (2026-12-10),** Gemini 4 Neon (pinned `gemini-4-neon@2026-11-26`; re-run once after hitting its output cap) and DeepSeek V4 Pro (pinned `deepseek-v4-pro@2026-11-01`), after a check that the prompt and draft held none of Crow's private names. Kept: per-item results; deep checks on LeRobot and MCAP first; robot-value checks; typed multi-file items; no plaintext root; do not call video judged without a vision panel; defer challenges. Not kept: the staging store and the single-receipt scheme, both simplified away above.
4. **Simplification (Rafa, 2026-12-10):** "overfitting": the protocol already answers what happens when a store goes quiet, and when an adjudicator must check the work itself; the design now uses those answers.

## Residuals

- **Settlement cannot check the sample.** The decision carries no sample round, so a dishonest adjudicator could pick a convenient sample; the record binds the round, so it leaves evidence (D26). A later contract version may verify it.
- **Chain time** on an L2 is only as neutral as its sequencer.
- **Visual truth** is promised, not checked, until a vision panel exists.

## Open decisions for Rafa

1. **How item results add up:** count failed items against an agreed limit (recommended), or every batch must pass.
2. **Whether a seller's own labels can keep items out of the sample:** no, only checked facts may steer it (recommended).
3. **Vision:** launch with code checks and the seller's promise, and never call video judged (recommended); or add a vision panel first. A middle path from research D: physical claims the recorded motion supports (a grasp held, no impossible jumps) can be checked formally against a pinned Lean target without a vision model; claims only the pixels show cannot.
4. **The first formats:** LeRobot and MCAP, done thoroughly (recommended); or shallow checks on many.
5. **The sample gap:** accept for now that settlement cannot check the sample (recommended); or change the contract first.
