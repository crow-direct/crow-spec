# ADR-0070 research: robot data, acceptance sampling and large deliveries

Three research passes on 2026-12-10, each by an agent with web access. Every link was accessed 2026-12-10; the dates are the pages' own. Labels are each pass's own.

## A. Robot dataset formats (accessed 2026-12-10)

Labels: **[measured]** the researcher fetched or ran it; **[unverified]** not confirmed from a primary source.

### A1. LeRobot (v2.1, v3.0)
- **v3.0 layout:** `meta/info.json` (schema, fps, codebase version, path templates), `meta/stats.json` (mean, std, min, max per feature), `meta/tasks.parquet`, `meta/episodes/` (per-episode records as chunked Parquet), `data/` Parquet shards and `videos/` MP4 shards per camera. Many episodes share one file; episode boundaries come from metadata. Source: https://huggingface.co/docs/lerobot/lerobot-dataset-v3 (last committed 2026-12-09).
- **info.json keys [measured]:** `codebase_version`, `robot_type`, `total_episodes`, `total_frames`, `total_tasks`, `chunks_size`, `fps`, `splits`, `data_path`, `video_path`, `features` (each with `dtype`, `shape`, `names`; video adds codec, fps, height, width), `data_files_size_in_mb`, `video_files_size_in_mb`. Source: https://huggingface.co/datasets/lerobot/svla_so101_pickplace/raw/main/meta/info.json (modified 2025-09-27).
- **Episode columns (v3) [measured]:** `episode_index`, `tasks`, `length`, `dataset_from_index`, `dataset_to_index`, data and video chunk and file indexes, per-camera `from_timestamp` and `to_timestamp`. Source: https://github.com/huggingface/lerobot/tree/main/src/lerobot/datasets.
- **v2.1:** one Parquet and one MP4 per episode, `meta/episodes.jsonl`, `episodes_stats.jsonl`, `tasks.jsonl`; a converter to v3 exists (secondary source: https://deepwiki.com/huggingface/lerobot/2.1-dataset-format-and-structure, no date).
- **Integrity:** the format carries no checksums [measured]. The Hub's tree API returns each file's git `oid`, `size`, `lfs.oid` (SHA-256) and `xetHash` [measured: https://huggingface.co/api/datasets/lerobot/svla_so101_pickplace/tree/main/meta]; LFS pointers hold the content's SHA-256 (https://huggingface.co/docs/hub/xet/overview, no date). So a pinned commit pins every file [inferred].

### A2. RLDS and Open X-Embodiment
- **RLDS:** an episode is a dataset of steps plus metadata (`episode_id`, `agent_id`, `environment_config`, `experiment_id`, `invalid` suggested). Steps: `is_first`, `is_last` mandatory; `observation`, `action`, `reward`, `discount`, `is_terminal` optional; all steps share fields. Source: https://github.com/google-research/rlds (archived 2025-11-29, read-only).
- **TFDS on disk:** shards `{DATASET}-{SPLIT}.{FORMAT}-{X}-of-{Y}`; `dataset_info.json` and `features.json` beside them; split info has `shard_lengths` and `num_bytes`. Source: https://www.tensorflow.org/datasets/external_tfrecord (no date). Per-file checksums in `dataset_info.json`: [unverified].
- **Open X-Embodiment:** every dataset is RLDS, loaded with `tfds.load` from `gs://gdm-robotics-open-x-embodiment/{name}`; software Apache-2.0, other materials CC-BY 4.0. Source: https://raw.githubusercontent.com/google-deepmind/open_x_embodiment/main/README.md (2023). Actions coarsely aligned to 7 values; frames not aligned across datasets; absolute or delta values (https://arxiv.org/abs/2310.08864).
- **DROID:** RLDS 1.7 TB (plus a 2 GB sample), three cameras at 180×320, three instruction variants; raw 8.7 TB with per-episode metadata JSON, `trajectory.h5`, MP4 and SVO; about 20% of raw episodes were missing at the time. Source: https://droid-dataset.github.io/droid/the-droid-dataset (no date); licence CC-BY 4.0 (https://arxiv.org/abs/2403.12945).

### A3. ROS 2 bags and MCAP
- **MCAP:** magic at both ends; Header, Data, optional Summary, Summary Offset, Footer; records are opcode + uint64 length; types include Schema, Channel, Message, Chunk (zstd, lz4, none), MessageIndex, ChunkIndex, Attachment, Statistics, Metadata, DataEnd. CRC32 fields: chunk `uncompressed_crc`, attachment `crc`, `data_section_crc`, footer `summary_crc` (0 = not computed). A cheap read starts at the Footer and reads the Summary for counts and the time range. Source: https://mcap.dev/spec (no version date).
- **rosbag2:** a directory with `metadata.yaml` plus `.mcap` (default) or `.db3`; optional zstd per file or message (not indexable); split by size or duration; no checksums of its own. Source: https://github.com/ros2/rosbag2 (no date). `metadata.yaml` fields: `version` (9 in Jazzy), `storage_identifier`, `relative_file_paths`, `files`, `duration`, `starting_time`, `message_count`, `topics_with_message_count`, `ros_distro`. Source: https://docs.ros.org/en/jazzy/p/rosbag2_storage/generated/program_listing_file_include_rosbag2_storage_bag_metadata.hpp.html [partly unverified].

### A4. HDF5, Zarr, Parquet
- **robomimic:** one HDF5 per dataset; `data/demo_N` with `states`, `actions` (−1..1), `rewards`, `dones`, `obs/<key>`; attributes `total`, `num_samples`. Source: https://robomimic.github.io/docs/datasets/overview.html (2023).
- **ALOHA/ACT:** `episode_{idx}.hdf5`; `/observations/qpos`, `/qvel`, `/action` (T,14); images (T,480,640,3) uint8, one frame per chunk, uncompressed. Source: https://raw.githubusercontent.com/tonyzhaozh/act/main/record_sim_episodes.py.
- **HDF5 integrity:** optional Fletcher32 covers chunked raw data only (https://gamma.hdfgroup.org/RFC/RFCs/HDF5/ARCHIVE/H5checksum/checksum_prog_model.htm, archived); superblock v2/v3 checksums metadata (https://support.hdfgroup.org/documentation/hdf5/latest/_f_m_t3.html).
- **Zarr v3 (core 3.1):** a `zarr.json` per node (`shape`, `data_type`, `chunk_grid`, `codecs`, …), chunks at keys like `c/1/0` (https://zarr-specs.readthedocs.io/en/latest/v3/core/index.html); `crc32c` codec accepted 2023-11-01 (https://zarr-specs.readthedocs.io/en/latest/v3/codecs/crc32c/index.html); sharding index of (offset, nbytes) per inner chunk (https://zarr-specs.readthedocs.io/en/latest/v3/codecs/sharding-indexed/index.html).
- **Parquet:** `PAR1` at both ends, footer length before the trailing magic (https://parquet.apache.org/docs/file-format/); per-page CRC32 optional (https://parquet.apache.org/docs/file-format/data-pages/checksumming/, modified 2026-11-07).

### A5. Documentation, licences, standards
- **Hugging Face dataset card:** YAML front matter (`license`, `language`, `pretty_name`, `tags`, `task_categories`, `configs`). Source: https://huggingface.co/docs/hub/datasets-cards (no date). Licence identifiers include `cc-by-4.0`, `cc-by-nc-4.0`, `apache-2.0`, `odc-by`; `other` requires a LICENSE file (https://huggingface.co/docs/hub/repositories-licenses).
- **Croissant:** 1.0 (2024-03-01), 1.1 (2026-01-29). Required: `@context`, `@type`, `dct:conformsTo`, `name`, `description`, `license`, `url`, `creator`, `datePublished`, `distribution`. FileObjects carry `contentUrl`, `contentSize`, `encodingFormat`, `sha256`; FileSets carry globs and no checksum; checksums "strongly recommended". Sources: https://docs.mlcommons.org/croissant/docs/croissant-spec.html, …/croissant-spec-1.1.html. The Hub serves it at `/api/datasets/{id}/croissant` [measured].
- **Croissant RAI 1.0** (2024-03-06): `rai:dataCollection`, `rai:dataLimitations`, `rai:dataBiases`, `rai:personalSensitiveInformation`, `rai:dataUseCases`, and others (https://docs.mlcommons.org/croissant/docs/croissant-rai-spec.html).
- **Datasheets for Datasets:** Gebru et al., https://arxiv.org/abs/1803.09010 (v8, 2021-12-01).
- **Licences in use [measured]:** OXE data CC-BY 4.0; DROID CC-BY 4.0, though its Hub mirror is tagged apache-2.0 (a conflict); LeRobot's own datasets apache-2.0; AgiBot World Beta CC BY-NC-SA 4.0 plus a gated agreement, 48.1 TB (https://huggingface.co/datasets/agibot-world/AgiBotWorld-Beta).
- **Standards bodies:** ISO/CD 26264-1, "Humanoid robot datasets — Part 1: General requirements", ISO/TC 299/WG 16 (https://www.iso.org/standard/93011.html; stage unclear, started 2026-01); WG authors' preprint https://arxiv.org/abs/2606.19769 (2026-06-18); announcement https://english.pudong.gov.cn/chinashftz/2026-04/29/c_1179774.htm (2026-04-29). ARIO, an academic unified format: https://arxiv.org/abs/2408.10899 (2024-08). No IEEE robot-learning data standard found [unverified absence].

### A6. What a deterministic checker can verify cheaply
- **LeRobot:** `info.json` parses; `codebase_version`, `features`, `fps` match the terms; path templates expand to present files; episode lengths sum to `total_frames`; Parquet magic and footer schema; MP4 durations cover the episode timestamps; file `lfs.oid` and size match the manifest.
- **RLDS/TFDS:** shard names complete; counts match `shard_lengths`; `features.json` declares `is_first`, `is_last`.
- **MCAP:** magic, footer, `summary_crc`, counts and topics from Statistics; chunk CRCs on a sample.
- **rosbag2:** `metadata.yaml` parses; files present; storage allowed; per-topic counts and duration meet the terms.
- **HDF5:** superblock signature and checksum; required paths, shapes, dtypes; attribute counts agree.
- **Zarr v3:** `zarr.json` validates; dtype, shape, chunk grid match; `crc32c` present.
- **Croissant:** required properties present; each FileObject's SHA-256 and size match.
- Every manifest named above is small text that fits the panel's 100,000-character window; the integrity checks are for the deterministic checker.

## B. What buyers of robot data check, and how acceptance is sampled (accessed 2026-12-10)

Labels: **measured** (read in the source), **inferred**, **unverified**.

### B1. What buyers check
- **Success labels and curation:** DROID labels every episode success or failure; 76k successful, about 16k unsuccessful shipped but not counted or trained on; each episode has three synchronized stereo RGB streams (1280×720, 15 Hz), joint and end-effector state and actions, depth, camera extrinsics, 1 to 3 language instructions, building, collector and scene (measured). Named collection mistakes: the camera not seeing the robot, the teleoperator in view. Source: https://arxiv.org/html/2403.12945v2 (v2, 2025-04-22). A later paper filtered about 22% of 95k episodes as failures and the 1% with the worst extrinsics drift: https://arxiv.org/pdf/2606.22836.
- **Calibration:** DROID's checkerboard calibrations were noisy; post-hoc extrinsics with quality metrics and "keep ranges" dropping idle frames were published later: https://huggingface.co/KarlP/droid (no date).
- **Timestamps:** LeRobot checks timestamps against fps with a default tolerance of 1e-4 s (measured from tests and a docs summary): https://deepwiki.com/huggingface/lerobot/2.5-temporal-queries-and-delta-timestamps. A replay checklist asks for no black, corrupted or frozen frames, both views present, gripper actions matching visible contact, a standard start pose and a met end condition; it inspects the first, a middle and the last episode: https://wiki.seeedstudio.com/robotics/hands_on_dataset_quality/ (updated 2026-10-22).
- **Diversity and consistency:** DROID reports coverage as counts (564 scenes, 52 buildings, 86 verbs, 1,417 viewpoints, 50 collectors). Belkhale, Cui and Sadigh name action divergence and transition diversity as what sets quality: https://arxiv.org/abs/2306.02437 (2023-06-04). Influence-based curation (CUPID https://arxiv.org/pdf/2506.19121; DemInf https://arxiv.org/abs/2502.08623) is model-dependent, not a checkable property.
- **Vendors:** sensor calibration and validation (https://scale.com/robotics, © 2026, marketing); expert criteria, a reviewed sample, AI judges tested against hidden expert references (https://thenextweb.com/news/robotics-training-data-quality-ai-judges-sapien, 2026-12-02, vendor claims).
- **Privacy and consent:** Ego4D de-identified video by human review and blurring, consented participants unblurred: https://arxiv.org/abs/2110.07058 (2021). Datasheets for Datasets asks about identifiability, confidentiality, consent and its revocation, licences and export controls: https://arxiv.org/abs/1803.09010 (v8, 2021-12-01).
- **Licensing:** an audit of over 1,800 datasets found licence omission above 70% and error rates above 50% on hosting sites: https://arxiv.org/abs/2310.16787 (Nature Machine Intelligence 6, 2024).

### B2. How labelling purchases are accepted
- A gold set of 50 to 100 items before production; audit 5 to 10% of each batch against it; fix the agreement metric in advance; free rework below the accuracy floor; audit the second half of a pilot more closely; name the floor, metric and audit rate in the contract: https://labelstud.io/learningcenter/how-to-run-a-pilot-before-committing-to-an-annotation-vendor (2026-06-10, vendor guidance).
- Keep a blind gold set the vendor never sees; never accept the vendor's own score; name the error rate at which a batch is rejected: https://www.beri.net/article/scale-ai-alternatives-data-labeling-vendors-second-source-gold-set-2026 (blog).
- No published sample contract or dispute clause found (unverified gap).

### B3. Statistical acceptance sampling
- **ISO 2859-1:** third edition 2026 replaces 1999 and Amd 1:2011 and adds skip-lot inspection: https://www.qualitymag.com/articles/99511-third-revision-of-iso-2859-1 (2026-04-10). The ISO text was not readable (403); the rules were read from its public-domain ancestor MIL-STD-105D (1963-04-29): https://law.resource.org/pub/us/cfr/ibr/003/fedspec/MIL-STD-105D.PDF. Random draw "without regard to their quality" (7.1), proportional across sublots (7.2), drawn after the lot is complete (7.3), level II by default (9.2), lot size → code letter → sample size (Table I: for example 281–500 → 50; 1,201–3,200 → 125; 500,001 and over → 1,250), accept and reject numbers per AQL (Table II-A, read from a low-resolution scan: confirm against a licensed copy before encoding), switching rules (2 of 5 lots rejected → tightened; 5 accepted → normal; 10 on tightened → discontinue).
- **ISO 3951-1:2022:** variables sampling of one roughly normal continuous characteristic: https://www.iso.org/standard/74706.html. Fits measures such as timestamp jitter only [inferred].
- **ISA 530** (UK and Ireland, Oct 2009), https://www.frc.org.uk/docs/1322/html: every unit has a chance of selection (para 8); an item the procedure does not apply to is replaced (10); an item that cannot be examined counts as a deviation (11); an anomaly is excluded only in extremely rare circumstances (13); misstatements are projected (14); stratification allowed (Appendix 1).
- **ISA 500 A63–A66** (Ireland, Oct 2022), https://iaasa.ie/wp-content/uploads/2022/11/ISA-500_Oct_2022.pdf: all items, specific (key) items, or a sample; results on key items cannot be projected to the rest.

### B4. Gaming and countermeasures
- **Predicting the sample:** publish a deterministic selection rule first, then seed it from a future beacon pulse; sampling quality-control lots is a listed use: https://csrc.nist.gov/projects/interoperable-randomness-beacons/apps (NISTIR 8213 draft).
- **Public seeds:** risk-limiting election audits seed a public SHA-256 sampler from public dice rolls over a published manifest: https://ocvote.gov/results/risk-limiting-audit/risk-limiting-audit-random-seed; https://www.stat.berkeley.edu/~stark/Seminars/auditGLaw20.slides.pdf. The seed must follow the commitment [inferred].
- **Cherry-picking and front-loading:** random, proportional, after-completion draws and tightened inspection after rejections (MIL-STD-105D 7.1–7.3, 8.3.1); audit later batches more closely (Label Studio).
- **Unopenable items** count as failures (ISA 530 para 11).

### B5. Sorting the checks
- **Deterministic:** manifest hash; every file present and decodable (else a failure); schema conformance (names, types, shapes, no NaN); strictly increasing timestamps within tolerance; frame counts match step counts; dropped or frozen frames under a count; calibration present (a residual bound only if the metric is numeric); per-episode label, instruction, metadata; length bounds; exact-hash duplicates; coverage counts from metadata; licence field equals the agreed licence; a signed consent and de-identification attestation present.
- **Needs judgment:** whether a success label matches the video; instruction matches behaviour; gripper actions match contact; the teleoperator in frame; faces or personal data left unblurred; demonstration quality; whether coverage is real or relabelled; plausibility of provenance documents.
- **Contract parameters:** lot definition and strata; inspection level and AQL per defect class (zero acceptance for critical defects such as personal data or licence problems); sample size and accept number stated outright; seed source and timing; a key-item rule; unexaminable items are failures; replacements for non-applicable checks; switching state across deliveries; tolerances.

## C. Moving, storing and verifying GB to TB deliveries (accessed 2026-12-10)

Labels: **[sourced]** a primary page says it; **[inferred]** the researcher's reasoning; **[unverified]** not confirmed. "n.d." means the page shows no date.

### C1. Content addressing and chunked hashing
- **BLAKE3** has an internal Merkle tree (parallel hashing, verified streaming, keyed and key-derivation modes) [sourced: https://github.com/BLAKE3-team/BLAKE3, n.d.]. **Bao** keeps the tree combined or as an "outboard" file and extracts verified slices of any range; its root equals the BLAKE3 hash [sourced: https://github.com/oconnor663/bao/blob/master/docs/spec.md, n.d.]. Chunk groups shrink the outboard [sourced: https://iroh.computer/blog/blob-store-design-challenges; https://docs.rs/crate/bao-tree/latest, n.d.]: about 4 GiB (0.4%) for 1 TB at 16 KiB groups [inferred].
- **IPFS UnixFS** (Draft, 2026-09-17): 256 KiB or 1 MiB blocks; chunk size and DAG shape change the CID, so the same bytes can give different CIDs [sourced: https://specs.ipfs.tech/unixfs/]. **CARv1** has no index [sourced: https://ipld.io/specs/transport/car/carv1/].
- **Git LFS pointers:** `version`, `oid sha256:`, `size`; a whole-file hash [sourced: https://github.com/git-lfs/git-lfs/blob/main/docs/spec.md, n.d.].
- **OCI manifests:** descriptors `{mediaType, digest, size}`, `annotations`, `artifactType`, `subject` [sourced: https://github.com/opencontainers/image-spec/blob/main/manifest.md, n.d.]; a good manifest template, whole-blob digests [inferred].
- **BitTorrent v2 (BEP 52**, modified 2017-08-31): a SHA-256 Merkle tree per file over 16 KiB blocks; pieces verifiable against the file root with sibling hashes [sourced: https://bittorrent.org/beps/bep_0052.html]. The closest existing match to "per-file root plus verifiable pieces" [inferred].
- **Hugging Face Xet** (v1.1.0): content-defined chunks of about 64 KiB, keyed BLAKE3, a Merkle tree over chunk hashes, "xorbs" up to 64 MiB [sourced: https://huggingface.co/docs/xet/chunking, https://huggingface.co/docs/xet/hashing, n.d.]; TB-scale files on the Hub [sourced: https://huggingface.co/docs/hub/xet/index]. Variable boundaries make index sampling harder [inferred].
- **S3 checksums:** composite checksums depend on the part split; full-object checksums only for CRCs [sourced: https://docs.aws.amazon.com/AmazonS3/latest/userguide/checking-object-integrity-upload.html, n.d.]. Transport integrity only [inferred].
- **C2PA 2.2** BMFF Merkle hashing [unverified: https://opensource.contentauthenticity.org/docs/rust-sdk/docs/embeddable-api/].

### C2. Proving a sampled piece belongs to the delivery
- **Merkle inclusion proofs:** RFC 6962 leaf prefix 0x00, inner prefix 0x01; proof of log₂(n) hashes [sourced: https://www.rfc-editor.org/rfc/rfc6962#section-2.1; replaced by RFC 9162]. 1 TB in 1 MiB chunks: 2²⁰ leaves, a 640-byte proof [inferred].
- **PoR and PDP:** sentinels plus error correction (https://eprint.iacr.org/2007/243, 2007); random-block possession (https://web.njit.edu/~crix/publications/acm-tissec11a.pdf). Both prove storage, not quality [inferred].
- **Filecoin PDP:** SHA-2, no sealing, 160 bytes per challenge [sourced: https://www.filecoin.io/blog/introducing-proof-of-data-possession-pdp-verifiable-hot-storage-on-filecoin, 2025-05-01]; drand challenges, Merkle proofs over 32-byte leaves [sourced, secondary mirror: https://1a614307-synapse-dev.filoz.workers.dev/core-concepts/pdp-overview, 2025-11-17]. PoRep and WindowPoSt [sourced: https://docs.filecoin.io/basics/the-blockchain/proofs, n.d.].
- **Data availability sampling:** EIP-4844 128 KiB blobs, about 18 days [sourced: https://eips.ethereum.org/EIPS/eip-4844]; PeerDAS [sourced: https://ethereum.org/en/roadmap/fusaka/peerdas/]; Celestia [sourced: https://docs.celestia.org/learn/how-celestia-works/data-availability-layer, n.d.]. Public, short-lived, megabytes per block: unsuited to private TB deliveries [inferred].
- **What sampling catches [inferred]:** the chance of missing every bad chunk is (1−f)^k. Catching 1% bad chunks with 99% confidence takes about 460 samples; 0.1% takes about 4,600. Sampling catches widespread faults, not one bad chunk. Indices must be fixed only after the seller signs the root.

### C3. Encrypting very large data for later key release
- **age STREAM:** 64 KiB ChaCha20-Poly1305 chunks; counter plus last-chunk flag in the nonce; seekable; truncation detected [sourced: https://github.com/C2SP/C2SP/blob/main/age.md, n.d.]; after Hoang–Reyhanitabar–Rogaway–Vizár, https://eprint.iacr.org/2015/189 (revised 2018-11-29).
- **Tink AES-GCM-HKDF streaming:** per-segment IV from a nonce prefix, a 4-byte index and a last flag; each segment decrypts alone; 16 bytes per segment [sourced: https://developers.google.com/tink/streaming-aead/aes_gcm_hkdf_streaming, n.d.]; claims nOAE, not OAE2 [sourced: https://developers.google.com/tink/streaming-aead, n.d.].
- **Per-chunk keys [inferred]:** with one key per file, checking one chunk reveals all. Derive kᵢ = HKDF(contentKey, dealId ‖ i) and bind the index and last flag, so an adjudicator gets only sampled chunks' keys. Commit to a ciphertext root (fetch-checkable) and a keyed plaintext root (unkeyed hashes of guessable chunks leak content).
- **FairSwap** (CCS 2018): Merkle commitments, key revealed to a judge contract, a buyer disputes one wrong step with Merkle proofs; about USD 1.73 a deal then [sourced: https://eprint.iacr.org/2018/740, revised 2018-09-05].

### C4. Storage the parties choose
- **S3 presigned URLs:** at most 7 days; bearer tokens [sourced: https://docs.aws.amazon.com/AmazonS3/latest/userguide/using-presigned-url.html, n.d.].
- **Cloudflare R2:** presigned GET, HEAD, PUT, DELETE, at most 7 days, no revocation described [sourced: https://developers.cloudflare.com/r2/api/s3/presigned-urls/, modified 2026-11-12]; free egress, $0.015/GB-month, $0.0185 from 2027-01-01 [sourced: https://developers.cloudflare.com/r2/pricing/, modified 2026-12-08].
- **IPFS** pinning guarantees nothing beyond one node [sourced: https://docs.ipfs.tech/concepts/persistence/, n.d.]. **Walrus** deletion does not remove other copies [sourced: https://docs.wal.app/docs/walrus-client/managing-blobs, n.d.]. **Arweave** is permanent [unverified: https://www.fool.com/terms/a/arweave/].
- **Crypto-shredding:** NIST SP 800-88r2 (September 2025) keeps cryptographic erase as valid, with every key copy zeroized [sourced: https://csrc.nist.gov/files/pubs/sp/800/88/r2/final/docs/sp800-88r2-faq.pdf, FAQ July 2026]. So "no readable content after settlement" can hold on any store once operator-held keys are gone; wrapped keys on permanent storage are a harvest-now-decrypt-later risk [inferred].

### C5. Marketplace and data-escrow precedents
- **Ocean Compute-to-Data:** the publisher runs jobs in its own cluster; the consumer trusts it [sourced: https://docs.oceanprotocol.com/developers/compute-to-data/compute-to-data-architecture, n.d.].
- **Zero-knowledge contingent payments:** https://bitcoincore.org/en/2016/02/26/zero-knowledge-contingent-payments-announcement/ (2016); setup flaw https://eprint.iacr.org/2017/566 (2017). Suits small checks, not whole TB datasets [inferred].
- **Filecoin Pay** pays on PDP results [sourced: https://docs.filecoin.io/build-on-filecoin/filecoin-onchain-cloud, n.d.]: possession, not quality.
- **Lesson [inferred]:** settle optimistically with commitments up front and small proofs only in a dispute.

### C6. Building blocks the researcher recommends [inferred]
1. **Manifest:** canonical JSON on OCI's descriptor model: `version`, `chunkSize`, `files[{path, mediaType, size, chunkCount, plaintextRoot, ciphertextRoot}]`, `deliveryRoot`, `encryption{alg, kdf}`, non-binding `locations[]`.
2. **Chunk hash and root:** fixed 1 MiB chunks (a power of two the parties may change); SHA-256 binary Merkle tree with RFC 9162 domain separation (matches BEP 52, S3, Filecoin PDP, EVM). BLAKE3 with bao-tree as a terms option. No content-defined chunking.
3. **Chunked encryption:** AES-256-GCM per chunk with HKDF per-chunk keys and index plus last flag in the nonce; commit to both roots. Fallback: stock Tink streaming, where a sample check reveals the whole key, as adjudicators hold the content key today.
4. **Sampled verification:** indices from H(deliveryRoot ‖ randomness drawn after signing), such as drand; range-fetch k chunks, check the ciphertext proof, decrypt, check the plaintext proof, judge. Terms set k and the tolerated failure fraction.

## D. Formal task specifications as checks: Lean-as-Policy (accessed 2026-12-10)

Added at Rafa's pointer, 2026-12-10. Sources: the project page https://lean-as-policy.github.io/ (no page date shown; its benchmark tables cite leaderboards of 2026-11-03 and 2026-11-16), the preprint arXiv 2611.36564 (November 2026, from its identifier; not opened), and the code https://github.com/WeichenFan/LEAP (not opened). Labels: **sourced** (the project page says it), **inferred**.

### D1. What it is
- **LEAP** (Lean as Policy) writes the set of all valid actions for a robot task as a Lean 4 "action family" over a shared library of physical laws, then picks one action and checks it against the same rules before the robot moves [sourced].
- The rules come in three kinds: **goal** rows taken from the instruction (the mug ends up lifted), **physics** rows from the library (a pinch grip holds the load when 2μN ≥ mg), and **embodiment** rows (joint ranges, rates, static moments). Uncertain quantities, such as an object's mass or position, enter as intervals, and a plan is certified only if it holds for every value in them [sourced].
- The library (LeapLib) has 26 laws in the harness, 19 Lean files, 112 theorems and 0 declared axioms on Lean 4.19.0. Every law is a decidable check with a soundness theorem; laws carry no numbers, and a row that mixes units is rejected [sourced].
- Checking uses exact interval arithmetic and, optionally, the Lean kernel. "The check covers only what the family states", and the authors note that a wrong law or a wrong belief still yields a wrong plan: the language makes what was written checked and consistent, not true [sourced].

### D2. What it says about robot data
- **Recorded episodes become checkable targets by rule.** A recorded episode is turned into a Lean target with no learned model: record fields become bindings, annotated sub-tasks still open become goals, and unrecorded values stay unknown [sourced].
- **It catches corrupt recordings.** On six AgiBot tasks the targets accepted 66.7% to 100% of unseen episodes of their own task. Of the 58 rejections, 15 were corrupt recordings, such as a recorded wrist rising 20.4 cm between two frames while the camera image did not change [sourced]. So a rejection points at a record to inspect, and a check built this way needs an accept number, not zero tolerance [inferred].
- **It judges other policies' trajectories before they run.** On three real tabletop tasks it judged 30 of 30 recorded teleoperation trajectories correctly against the task's Lean family; a frontier model given the same input judged 2 of 30 [sourced; self-reported, small sample].

### D3. Where a proof checker would and would not fit Crow's rules
- **A party's Lean file is code, so it cannot run.** Lean is a full programming language, and elaborating a file can run arbitrary computation. Running a family the seller or buyer wrote would break the rule that no code from the terms or the work is executed (`hold.md` 9.1, `adjudication.md` 5.2) [inferred].
- **A fixed, reviewed library with data parameters would fit,** the way check kinds fit today. The adjudicator runs its own pinned checker and library, listed by hash like its model registry; the terms name a target from that library and supply only numbers (intervals, tolerances, accept numbers); the record names the library hash. This is a parameterized check kind, not party code [inferred].
- **Checking a supplied proof is closer to the spec's existing proof systems.** `adjudication.md` 4.2 rule 9 already lets a policy accept named proof systems for the key duties. A proof term for a statement fixed by the pinned library could be kernel-checked within a time and memory budget. Kernel checking is bounded checking, not running the party's program, but it still needs budgets so every host decides alike (D108) [inferred].
- **Where it does not help:** visual truth that the record does not hold (an unblurred face, whether the video matches the recorded joints), provenance, consent and licence. The check covers only what is recorded and what the target states [inferred].

### D4. What it suggests for the design
- **It belongs in a robot module, not the core.** The core already has the plug-in point: check kinds an adjudicator lists, pinned by version (`adjudication.md` 4.2 rule 1) [inferred].
- **It strengthens per-item results:** each episode passes or fails its target, counted against an accept number [inferred].
- **It adds a middle path on video judgment:** physical claims that the recorded motion supports (the grasp held, the arm stayed in range, no impossible jumps) can be checked formally without a vision model. Claims only the pixels show cannot [inferred].
- **It is research-stage:** a November 2026 preprint with self-reported benchmarks, baselines taken from leaderboards and not rerun. Treat it as a candidate for the module, to try on real deliveries, not a dependency [inferred].
