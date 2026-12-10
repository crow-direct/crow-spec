# ADR-0070: Large deliveries and robot data: a manifest, a staging store, and a judgment-scope clause

- **Status:** Draft for Rafa, 2026-12-10, after a technical review, a red team and a council of two other model families (Google Gemini 4 Neon and DeepSeek V4 Pro). Design only; no code until Rafa decides. One track: it folds in the judged-view draft (code parked in crow draft PR 1103) and the judgment-scope draft of the same day.
- **Asked by:** Rafa, 2026-12-10: "the architecture needs to accommodate Robot Data Standards (including Robot AI training standards) (and very large files)."
- **Builds on:** ADR-0001 (neutrality), ADR-0006 (defended judgment), ADR-0018 and ADR-0032 (beacon seeds), ADR-0029 (decisions name the delivery), ADR-0040 (standing offers), ADR-0050 (coded verdicts), ADR-0058 (no plaintext after settlement), ADR-0059 (per-deal adjudicator keys), ADR-0062 and ADR-0066 (cure), D26, D28, D31, D32, D35, D108.
- **Would change:** `hold.md` 6, 7.1, 8, 9, 10 and 13; `adjudication.md` 4, 5, 8.3, 8.4, 9 and 10; the acceptance body (`spec/schemas`, a version bump); `packages/judgment`, the adjudicator, the seller adapter and a buyer tool. No existing EIP-712 struct and no change to the settlement contract (decision 1).
- **Research:** `ADR-0070-research.md` beside this file: robot data formats (A), buyer checks and acceptance sampling (B), large-file delivery (C), each claim with a link and a date.

Labels: **measured** (read in crow's code or documents), **sourced** (a cited page says it), **inferred**.

## Summary in plain words

A buyer can order a robot dataset of any size. The seller encrypts it in pieces, puts it in a storage place both sides agreed, and delivers a small signed list of what is there. One adjudicator reads every piece once to prove it is all there and intact, and hands the buyer a verified copy before anyone is paid. Checks then test what code can test (formats, counts, timing, joint values, frame counts), and a panel of AI judges reads a seeded sample of the text parts. Whether a video shows what its label says stays the seller's signed promise, backed by the law, until a vision panel exists. Crow stores only hashes and keys, never the data.

## Context

1. **The incident.** A pilot seller's review of two repositories answered 2,180,681 bytes with about 360 findings, and Crow's hosted seller refused it before delivery [measured, 2026-12-10].
2. **What limits judgment today** [measured, crow `packages/judgment`]:
   - A delivery is one AES-256-GCM ciphertext of at most 10,485,760 bytes; Crow's live operators store 1,048,576.
   - Checks and the screen read at most 1 MiB, so a 128 MB host and a large one judge alike (D108).
   - One judge call reads at most 100,000 characters (`DEFAULT_MAX_DATA_CHARS`). A longer input is sampled: the first instance escalates. With an appeal adjudicator named, the escalated appeal counts sampling against an accept, so it rejects and the buyer is refunded; with none, the default outcome applies (`aggregate.ts`; `adjudication.md` 9.4).
3. **Robot data is a different size and kind** [sourced, research A and B]:
   - GB to tens of TB: DROID 1.7 TB in RLDS form and 8.7 TB raw, about 92k episodes; AgiBot World Beta 48.1 TB.
   - Binary: Parquet, MP4, MCAP, HDF5, Zarr, TFRecord. Each format has a small text manifest (LeRobot `meta/info.json`, rosbag2 `metadata.yaml`, Zarr `zarr.json`, TFDS `dataset_info.json`, Croissant); most carry no content hash of their own.
   - Buyers check structure (schema, counts, timestamps within 1/fps, frames present, calibration present, licence), coverage (tasks, scenes, embodiments, operators), and things only a person or a vision model can judge (a success label against the video, an unblurred face, the teleoperator in frame).
   - Dataset buyers accept by sampling: a gold set, an audit of 5 to 10% of each batch, a stated error rate that rejects (B2). Acceptance sampling fixes a sample size and an accept number before inspection (ISO 2859-1, through MIL-STD-105D). Audit sampling examines key items in full, samples the rest, and counts an item it cannot examine as a deviation (ISA 530 para 11).
   - A standard for humanoid robot datasets is in committee: ISO/CD 26264-1 (https://www.iso.org/standard/93011.html, started 2026-01).

So Crow cannot hold, move or read a robot dataset, and should not: the protocol is rails, not a record-keeper (D35). It can make sure that what the buyer pays for is all there, intact and as described, and that what a model can judge is judged by terms both parties signed.

## Decision (proposed)

### 1. A large delivery is a signed manifest

The delivery message keeps its fields. For a large delivery the work it encrypts is a **manifest**, and the plaintext hash it signs is the manifest's hash. The EIP-712 `Delivery` struct, the decision and the settlement contract do not change [measured: `packages/core/src/eip712.ts`; `hold.md` 13], and the three facts of `hold.md` 8.4, key release and the record apply to the manifest.

- **A marked deal, both ways.** A new acceptance-format version and a manifest media type (`application/vnd.holdback.manifest+json`) mark a manifest deal. The adjudicator refuses a manifest on a deal not marked for one, and anything else on a deal marked for one (`hold.md` 6.9).
- **Exact bytes, at most 1 MiB.** Its bytes must equal the RFC 8785 encoding of their own parse, and it fits the judged limit (D108).
- **Bounds in the signed terms, as integers:** the chunk size (a power of two from 256 KiB to 8 MiB; a streaming buffer, distinct from the 1 MiB judged unit), the most files, the most items, and the minimum object size, so a dataset of millions of tiny files is packed into larger objects rather than millions of requests.
- **Contents:**
  - `version`, `hashFunction` (SHA-256), `chunkSize`, `keySalt` (32 random bytes, fresh for every manifest);
  - `fileList`: the root, count and total size of a committed file list, **sorted by case-folded NFC path**, so uniqueness is checked in one pass at fixed memory. Each entry: `path` (relative, no `..`, NFC), `mediaType`, `size`, `sha256` (the whole file's plaintext), `chunkCount`, `ciphertextRoot`, `keyRoot`;
  - `itemIndex`: the root and count of a committed item index, **sorted and disjoint**. An item is typed: a byte range, a row range in a table file, or a bounded tuple of slices across files (a LeRobot episode spans a Parquet row range and a time slice of each camera's MP4);
  - `metadata[]`: the format's own small text files (`meta/info.json`, `metadata.yaml`, `dataset_info.json`, a dataset card, Croissant), inline within the 1 MiB, each also in the file list;
  - `attestations`: the seller's signed, schema-checked statements (decision 6);
  - `profile`: the URI and hash of the versioned metadata profile the deal uses (a LeRobot, RLDS or MCAP profile; later ISO 26264-1), so standards are bound by hash, not hard-coded;
  - `storage`: the root of a committed storage list (address templates), not a cleartext list of every file.
- A small delivery stays as today: the work itself, at most the delivery limit.

### 2. Chunks, keys and roots

- **Keys.** Adjudicators keep the content key, sealed exactly as today (`hold.md` 8.4 fact 3). Each chunk's key is HKDF-SHA-256 of the content key, with the manifest's `keySalt` and an info string of a protocol version label, the file path's hash and the chunk index. The content key is shared across buyers only for the same delivery under a standing offer, as ADR-0040 allows; the per-deal binding stays in the buyer's sealed key (`hold.md` 8.3). `hold.md` 8.1 is amended to say so.
- **Encryption.** AES-256-GCM per chunk; the nonce binds the chunk index and a last-chunk flag, and the associated data binds the version, salt, path hash and index (research C3). A stored chunk is its ciphertext plus its 16-byte tag at fixed offsets.
- **Two roots and a hash per file.** RFC 9162 Merkle tree hashes (unbalanced split, leaf prefix 0x00, inner prefix 0x01; the empty file hashes the empty string): the **ciphertext root**, checkable with no key; the **key root**, over the hash of each chunk key; and the whole-file plaintext **sha256**. With the key committed, a ciphertext fixes its plaintext, so a buyer proves one bad chunk by revealing that chunk's key and both proofs, without revealing the content key every buyer of a standing delivery shares (D26). No plaintext root is needed (council).
- **Specified before code:** the exact HKDF inputs, nonce, associated data and chunk layout, with test vectors in the binding (`hold.md` 11).

### 3. Custody: a staging store

- **A neutral staging store by default.** The terms name a staging store both parties accept: an adjudicator-run drop, or a third party's write-once bucket. The seller uploads the ciphertext there before it delivers; the store keeps it for a retention window funded up front and serves the buyer read-only through it. The adjudicator verifies from this copy, so the buyer holds a verified copy before payment, a seller cannot serve the buyer differently or delete after payment, and a buyer cannot flood the seller's own stores to force a refund (council).
- **Without a staging store,** the terms name the seller's stores; the primary's verification stream also writes what it verified to a store the buyer names, best effort, with egress prepaid in the fee. A failing buyer store is the buyer's risk: it is logged, the copy stops, and judging goes on.
- **Silence.** On the staging copy, missing or mismatched bytes are the seller's defect in every role, the appeal included. On seller stores without staging, all-store silence is the seller's. A transfer counts as stalled after a pinned period with no progress across retries; there is no throughput floor, which would depend on the adjudicator's own network (council; D108). Requester-pays stores are not allowed. This amends `adjudication.md` 8.3 rules 2 and 3 for manifest deals.
- `hold.md` 10 gains a row for storage: one store going offline, or serving one requester differently, cannot stop a deal ending by its terms.

### 4. What the protocol stores

Hashes, sizes, roots, keys sealed to recipients, the judgment record, the verification receipt and the manifest's ciphertext. Never chunk content, and never a plaintext manifest after settlement (ADR-0058). Adjudicators decrypt chunks only in memory while verifying. When they erase their deal keys at the final state, Crow's rails can no longer read the data; that erasure is a SHOULD (`adjudication.md` 8.6), an appeal adjudicator may seal to a key for all its deals (ADR-0059), and the buyer's sealed key stays on chain in `KeyReleased`. So the claim is no readable copy on Crow's rails, not erasure everywhere.

### 5. Verification and checks

All declarative, with budgets pinned by hash (decision 8), at fixed memory, no parser holding more than 1 MiB of data at a time, so D108's one result on every host holds.

1. **One full keyed stream, by the primary.** The primary fetches every chunk from the staging copy, checks it against its ciphertext root, decrypts it (every GCM tag), checks its key against the key root, and recomputes each file's whole-file `sha256`. It signs a **verification receipt**, per file, bound in the record. Integrity is never sampled: a failing chunk is a defect under `hold.md` 8.4 (cure before `deliverBy`, else reject).
2. **The fallback and the appeal** check the receipt and re-verify a beacon-sampled share of chunks, not the whole delivery; a party that wants a full re-run pays for it. The fallback streams in full only if the primary misses its signed progress checkpoints, and `judgeBy` is sized for that.
3. **Structure checks in the stream:** the file list and item index match their roots, are sorted, unique and disjoint; every item is non-empty and lies in its files; items agree with the format's own records (LeRobot `episode_index`, `dataset_from_index`, `dataset_to_index`; RLDS `is_first` and `is_last`); counts are recomputed from checked data and meet the terms' coverage rule (for example, items match the format's own episode count); inline metadata equals its file; the Croissant `FileObject` hashes equal the file list's.
4. **Robot data checks on sampled items** (research B5, council): declarative checks over decoded numeric columns and container indexes, with bounds in the terms:
   - kinematics: no NaN or infinity, no joint stuck beyond a window, velocity and acceleration within bounds, joints within the embodiment's declared limits;
   - timing and sync: timestamps strictly increasing within 1/fps and a tolerance, a frame-drop bound, cross-camera and camera-to-state skew within a bound, MP4 frame counts (from `stts` and `stsz`, no decoding) equal to the step counts;
   - calibration: intrinsics and extrinsics present and valid (positive focal lengths, rotation determinant 1), a complete ROS TF chain where the profile asks;
   - duplicates: no repeated episodes, by a fingerprint of quantized state deltas;
   - containers: video codec and pixel format as pinned; normalization stats not degenerate; no audio track and scrubbed container metadata when the terms ask.
5. **Format checks, deep before wide.** First LeRobot (Parquet and MP4) and MCAP (including native zstd or lz4 chunks, decompressed under an output cap), then RLDS on TFRecord (framing and CRC32C, `dataset_info.json`, `features.json`), Zarr v2 and v3, and HDF5 dataset paths, shapes and types within a bounded walk. Each check is a reviewed, fuzz-tested parser in the adjudicator with determinism vectors, not code from a party (`hold.md` 9.1). The format sample is stratified by media type, so many small files cannot drown a few large ones.
6. **Defect classes:** an accept number per class, and zero for integrity, licence and personal-data faults.
7. **What stays attested:** whether a video shows what its label says, and whether faces are blurred, are the seller's signed attestations (decision 6), and the record says "attested, not checked".

### 6. Attestations and what the panel reads

- **Attestations** are schema-checked fields the seller signs inside the manifest, not free text: robot and sensor hardware and its URDF hash; collection mode (teleoperated, autonomous, simulated); pseudonymous operator and site IDs, so a buyer can keep train and validation apart; consent of operators and bystanders and the right to film the site; redaction of faces, voices and plates; the licence, with explicit rights to train, to deploy trained models commercially, and exclusivity. A check confirms each required field is present and well formed; the law backs its truth (D26).
- **The panel reads text only,** within the call window, exactly as normalized (tag and bidi characters stripped): the metadata, the checked counts, the attestations, and a **judged view** of each sampled or key item (its text fields; for JSON items a pointer selection, the parked view of crow PR 1103). For binary items it adds little; it earns its fee on text-heavy items (findings, annotations, instructions). A pinned vision panel for keyframes is parked (open decision 7); until then Crow does not call robot video "judged".

### 7. The item sample and its seed

- **What is sampled:** items, uniformly, for quality; strata only on fields a check verifies. Integrity is verified in full (5.1).
- **Round:** `roundAt(t_Delivered + BEACON_MARGIN) + 1`, ADR-0032's rule, where `t_Delivered` is when settlement recorded the delivery; a manifest delivery must land through `deliver` before it is judged. `submittedAt` is the seller's and is never used.
- **Seed:** `H(label ‖ commitmentId ‖ attempt ‖ manifestHash ‖ roundValue)`, under a label distinct from the panel seed; one sample for every role, never drawn again.
- **No re-roll.** Once the round is public, a cure may fix only storage (the same manifest hash and the same sample); any other defect found after then rejects. A new manifest is a new attempt after a reject, and a manifest deal allows one attempt by default. This amends `hold.md` 7.1 rule 8 and `adjudication.md` 8.4 for manifest deals.
- **Rule:** published and pinned by hash: sample size and accept number stated outright (no ISO tables in the protocol).
- **Neutrality:** the primary now depends on the beacon too; `hold.md` 10 gains that row.

### 8. The judgment-scope clause (phase C)

An optional clause in the acceptance body. Terms without one keep today's rules.

1. **Judged items:** a declarative selector over the item index (a pointer with `*`, at most one filter on one check-verified field, equals or not-one-of, and fields to leave out): the key items, judged in full, plus the seeded sample. A seller-set status never excludes an item from the sample.
2. **Per-item results:** items are judged in batches that fit the window, by the same seats, under a batch rule pinned by hash. Each seat gives a coded result per item (ADR-0050); an item passes or fails by the panel rule, and the deal accepts when the failed items stay within the accept number. A batched run is not a sampled run, so it does not trip the sampling path in `aggregate.ts`. Screening by batch needs a new screen version.
3. **Faults.** An undecided batch is split in halves and re-run, down to single items, within a pinned split cap, so only an item the panel cannot judge fails, never its neighbours (council). Infrastructure faults (timeouts, 5xx, rate limits) are retried and never count against the seller; above a pinned fault ceiling the adjudicator stops and its turn passes. An item the panel still cannot judge on its content fails (ISA 530 para 11).
4. **Pinned:** the judged bound, the window, the batch, split and sampling rules, timeouts, retries and the stall period, in the policy or the acceptance body by hash, so the fallback and the appeal judge alike.
5. **Fees, in two parts** quoted at signing: a work fee scaled by bytes (the stream and its egress), earned even if the deal ends in a cure or a waiver, and a judging fee scaled by the bound. An appeal's fee is escrowed apart and refunded when no appeal comes.
6. **Over the bound** is the seller-fault "too large" reject, which the seller's preflight catches. No undeclared sampling.

### 9. Previews instead of review samples; challenges deferred

A seller may publish a **preview shard**, committed by hash in the offer, so a buyer looks before it signs. Review samples released after delivery and the buyer's challenge list are deferred to a separate ADR: a cap per content key across deals needs state no adjudicator shares, and text-only review samples help a robot-data buyer little (council). The red team's requirements for a challenge list stay on record for that ADR: one signed message per attempt, nonce-bound, its hash anchored with chain time, the earliest anchored list winning.

### 10. The record

The manifest hash and roots; the verification receipt; the beacon round and the sampled items, by index (an item's ID is seller text and stays out of the public part); each batch's item range and hash; each seat's coded result per item; each check's outcome; the attestations' presence; and, for visual properties, "attested, not checked". No content in the public part (ADR-0058, `adjudication.md` 10.3).

### 11. Fit with the design principles

- **Rails, not a record-keeper:** the rails hold hashes, keys and a receipt; the parties choose the staging store; the buyer holds a verified copy.
- **No plaintext after settlement:** decision 4.
- **Neutrality:** the manifest, roots, clause, rules, budgets and bound are signed by hash; every adjudicator applies the same functions to the same bytes; the seed binds the manifest and is fixed after delivery; a cure cannot re-roll it; the staging copy is the judged copy, so neither party's own store decides.
- **Parametrize, don't restrict:** chunk size, counts, sample size, accept numbers, defect classes, check bounds and the batch rule are the parties' parameters. The protocol refuses only a judged unit over 1 MiB, which no host could judge alike, and what is malformed.
- **Buyer burden:** the buyer chooses what is judged and how hard, and holds a verified copy (D28, D32).

### 12. Phases, and what a deal does meanwhile

- **Now (interim):** a re-buy is checks only, no rubric, trimmed under 1 MiB, the size Crow's live operators store and judgment reads.
- **Phase A, the manifest and custody:** the manifest format, the encryption specification with test vectors, the staging store, the primary's full stream and receipt, the structure checks, and a buyer tool that verifies and decrypts.
- **Phase B, robot checks and the sample:** the LeRobot and MCAP profiles, the robot data checks, attestations, the seed and cure rules, sample sizes and accept numbers.
- **Phase C, batches:** the judgment-scope clause with per-item results and bisection.
- **Later:** more formats (RLDS, Zarr, HDF5); a vision panel; challenges and review samples (a separate ADR); a sample-aware verifier in a future contract version.

## Residuals

- **Settlement cannot check the sample.** The `Decision` struct carries no sample round, so a dishonest primary could grind a sample from another published round. The record binds the round, so the parties, the fallback and a court can see it (D26); a sample-aware verifier is for a later contract version (OPEN-24).
- **Chain time.** On an L2 whose sequencer can shift timestamps, `t_Delivered` is only as neutral as the sequencer.
- **The staging store is a party both sides trust.** It holds only ciphertext, but it can go offline; the terms say who replaces it.
- **Stream time and cost.** At 1 Gbit/s a TB takes over two hours, and 48 TB about four days: `judgeBy` and the work fee must allow it.
- **Visual truth.** Until a vision panel exists, labels, faces and success are attested, not checked.

## Alternatives

- **A judged view on a delivery up to 10 MiB** (the first draft, crow PR 1103): parked; a view larger than one call is still sampled, and robot datasets are far beyond 10 MiB.
- **Raise the judged limit:** rejected by D108's measurements; it would not change what one call reads.
- **Store the data on Crow's rails:** rejected: rails, not a record-keeper.
- **Sampling chunks for integrity:** replaced by the full stream (red team).
- **Every adjudicator streams everything:** replaced by one stream and a receipt (council): 48 TB three times is days and thousands of dollars of egress.
- **A plaintext Merkle root:** dropped as redundant once the key is committed (council).
- **Content-defined chunking or IPFS CIDs as the commitment:** the same bytes can give different roots (research C1). A seller may still keep chunks there.
- **Data availability sampling, proofs of retrievability:** they prove publication or storage, not quality (research C2).
- **Zero-knowledge proofs of the whole check:** suit small checks, not TB datasets (research C5).

## Litmus tests

- **Neutrality:** the seed binds the manifest and is fixed after delivery; a cure cannot re-roll it; items are sorted, disjoint and checked against the data; filters use checked fields; the staging copy is the judged copy; infrastructure faults never count against the seller; one adjudicator's receipt is re-checked by the next. Residual: settlement cannot check the sample.
- **The hold:** settlement releases the content key only with payment; the full stream proves the data complete and intact first; the buyer holds a verified copy on the staging store.
- **Defended judgment:** each batch is judged by the same pinned seats under the existing defences; the judges get exactly the normalized text; nothing is sampled silently; bisection keeps one refusal from failing its neighbours; visual properties are marked attested.

## Review stages

### 1. Technical review (2026-12-10)

An independent engineering review against `hold.md`, `adjudication.md`, the cited ADRs and crow's code: 4 blocking, 9 major and 6 minor findings.

| # | Finding | Answer |
| --- | --- | --- |
| 1 (blocking) | Per-chunk keys for adjudicators contradict sealing the content key, and break fact 3 | Adjudicators keep the content key (2) |
| 2 (blocking) | Nothing keeps data fetchable; sampling misses deletion | A full stream and a staging copy the buyer reads (3, 5.1) |
| 3 (blocking) | The challenge list has no signed message and no shared place | Deferred to its own ADR, with the requirements on record (9) |
| 4 (blocking) | "After the delivery lands" is undefined; `submittedAt` is the seller's | ADR-0032's round rule on `t_Delivered`; delivery must land first; distinct label; one sample (7) |
| 5 | A 10 MiB manifest breaks D108; the item index cannot fit | Manifest within 1 MiB; file list and item index are committed files (1) |
| 6 | The seller draws item boundaries | Sorted, disjoint items checked against the data; filters on checked fields (1, 5.3, 7) |
| 7 | Fetch failures and buyer-hosted stores | The staging copy is the judged copy; silence on it is the seller's in every role (3) |
| 8 | Footers at the end; MP4 missing; HDF5 B-trees | Deep checks for LeRobot and MCAP first; HDF5 by bounded walk (5.5) |
| 9 | Judging rules not pinned | Pinned by hash (8.4) |
| 10 | Batch aggregation undefined | Per-item results against an accept number (8.2) |
| 11 | Older adjudicators would read a manifest as JSON | A marked deal, refused both ways (1) |
| 12 | Commitment-ID keys force re-encryption per sale | Keys from a fresh manifest salt (2) |
| 13 | Phase order | A: manifest and custody; B: robot checks and sample; C: batches (12) |
| 14–19 (minor) | Encodings; time and fee; item IDs in public; robot needs; refund only with an appeal; erasure claim | Encodings and test vectors (2); fees (8.5); items by index (10); robot checks and attestations (5.4, 6); context corrected; erasure claim narrowed (4) |

### 2. Red team (2026-12-10)

An adversarial pass as a dishonest seller, buyer, colluding pair, store and adjudicator: 1 critical, 5 high, 6 medium and 3 low findings. Proposed fixtures are named for the build.

| # | Attack | Answer |
| --- | --- | --- |
| C1 (critical) | The seller sees the sample, induces a cure, and redelivers for a fresh draw | Seed binds the manifest; after the round is public a cure fixes only storage; one attempt by default (7). Fixture `attack.seller-induces-cure-to-redraw-sample` |
| H1 | The buyer cannot copy; stores serve per requester | The staging store is the judged copy and the buyer's (3). Fixture `attack.store-serves-adjudicator-not-buyer` |
| H2 | A silent store, or silence at the appeal, picks the outcome | Silence on the staging copy is the seller's in every role; a storage row in `hold.md` 10 (3). Fixture `neutrality.judged-store-goes-offline` |
| H3 | Zero-filled bodies with valid headers; inline metadata lies; borrowed file hashes | The full stream checks every tag, key and file hash; metadata equality; robot data checks on decoded values (5). Fixture `attack.zero-filled-video-valid-headers` |
| H4 | Bad items made small evade a byte-weighted sample; shared chunks; a tiny chunk size | Items sampled uniformly; integrity in full; sorted, disjoint, typed items; chunk size bounded in the terms (1, 5, 7). Fixture `attack.bad-items-made-small-evade-chunk-sample` |
| H5 | Review samples leak whole chunks; sybil buyers add up samples | Review samples deferred; previews committed in the offer instead (9). Fixture `attack.sybil-buyers-union-review-samples` for the later ADR |
| M1 | Challenge backdating, equivocation, censorship | Deferred with the requirements on record (9) |
| M2 | Faults push large deals to the default outcome; a poison item | Per-item results, bisection, infrastructure faults never the seller's (8.2, 8.3). Fixture `attack.poison-item-forces-default-outcome` |
| M3 | Settlement cannot check the sample round | A residual; the record binds the round |
| M4 | Unpaid streams; slow stores; requester-pays; YAML alias bombs; the fallback's short window | A work fee earned at cure or waiver; a stall period; no requester-pays; a safe JSON and YAML subset; the fallback checks a receipt (3, 5.2, 8.5). Fixtures `attack.slowloris-store-blows-judgeBy`, `attack.pair-waives-after-stream` |
| M5 | Media-type downgrade; non-canonical manifest bytes; path tricks | Refused both ways; exact RFC 8785 bytes; a path grammar and sorted file list (1) |
| M6 | Key reuse across versions; "fresh content key"; evidence exposes every buyer | Fresh salt, versioned info binding the path; key root for one-chunk evidence; `hold.md` 8.1 amended (2) |
| L1–L3 | Repeat submissions; hidden characters in batches; huge file lists tarred | One attempt by default; judges get exactly the normalized text (6); minimum object size and a committed file list (1) |

### 3. Council of other model families (2026-12-10)

Two other model families reviewed the post–red-team draft independently: Google **Gemini 4 Neon** (pinned `gemini-4-neon@2026-11-26`; its first answer hit its output cap, so it was run again with a larger cap and the complete answer is the one recorded) and **DeepSeek V4 Pro** (pinned `deepseek-v4-pro@2026-11-01`). Before sending, the prompt and the draft were checked against Crow's private list of names that must not leave it; neither held any.

| Finding | Who | Answer |
| --- | --- | --- |
| Both buyer-copy options fail: a buyer store can stall settlement; "serve anyone alike" cannot be verified; a buyer can flood seller stores to force a refund | Both | A neutral staging store by default; without one, a best-effort, non-blocking copy to the buyer with prepaid egress (3) |
| A throughput floor depends on the adjudicator's own network, against D108 | Gemini | A stall period with no progress, no throughput floor (3) |
| Every adjudicator streaming every TB is unbuildable (48 TB three times) | Both | The primary streams once and signs a receipt; the fallback and the appeal re-check a sample; a full re-run is paid by the party that asks (5.1, 5.2) |
| One refusal fails a whole batch; infrastructure faults are not the seller's | Both | Bisection down to single items; infrastructure faults retried, a fault ceiling (8.3) |
| The item index allows dilution by duplicate entries, cannot express a robot episode, and unsorted lists break fixed memory | Gemini | Sorted, disjoint, typed items with multi-file tuples; a coverage rule; a sorted file list; a committed storage list (1, 5.3) |
| Binary quality "attested" leaves most value unchecked: kinematics, timing, frame sync, calibration, duplicates need no vision | Both | Robot data checks on sampled items (5.4) |
| Format gaps: TFRecord missing; MCAP's native compression is not an archive; HDF5 superblock is too little; Zarr v2; Croissant; ISO 26264-1 is still moving | Both | Deep LeRobot and MCAP first, then RLDS, Zarr v2 and v3, HDF5; Croissant cross-check; profiles bound by hash (1, 5.5) |
| A licence field is not enough: provenance, consent, redaction, commercial training rights | Both | Schema-checked, signed attestations (6) |
| The plaintext root is redundant | Gemini | Dropped (2) |
| Defer review samples and the challenge note contract | Both | Deferred to a separate ADR; preview shards instead (9) |
| Do not call robot video judged without a vision panel | Both | Stated (6); vision is open decision 7 |
| Chunk size bounds, a version label in HKDF, associated data, file-count limits | Both | Bounds in the terms; versioned info and associated data (1, 2) |

## Open decisions for Rafa

Each with the council's recommendation (G: Gemini, D: DeepSeek) and this draft's.

1. **How items combine.** G, D and the draft: per-item results against an accept number, zero tolerance for integrity, licence and privacy faults.
2. **Which items are judged.** G, D and the draft: a seller-set status never excludes an item; strata only on checked fields.
3. **Faults across seats and batches.** G: bisect undecided batches, halt on high infrastructure-fault rates. D: a quorum per item, or the item fails; retry transient faults once. Draft: G's rule, with D's per-item quorum.
4. **Fees.** G and D: two parts, a byte-scaled work fee earned even at cure or waiver and a bound-scaled judging fee; appeal fees escrowed apart. Draft: the same; the numbers are open.
5. **Custody.** G: a neutral staging store, or a best-effort buyer copy. D: an adjudicator tee to a buyer store, or an independent mirror. Draft: a staging store by default; who runs it (an adjudicator-run drop or a third party) is open.
6. **Previews, review samples and challenges.** G: defer; use preview shards. D: a 7-day window, at most 20 items or 0.1%, and a note contract. Draft: defer to a separate ADR, previews now.
7. **Vision.** G: defer a vision panel, add deterministic checks now. D: add a vision-language panel before calling robot video judged. Draft: deterministic checks now; never call video judged without one; decide on a vision panel after phase B.
8. **The format list.** G and D: start with LeRobot (Parquet and MP4) and MCAP, then RLDS/TFRecord and Zarr; each parser with a named maintainer, fuzz corpus and determinism vectors. Draft: the same; who maintains them is open.
9. **The sample residual.** G and D: accept for phase one; add sample verification in a later contract version. Draft: the same.
