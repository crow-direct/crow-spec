# Robot data module: research

Research passes of 2026-12-10, each by an agent with web access. Every link was accessed that day; the dates are the pages' own. Labels are each pass's own. Section letters match the first draft (crow-direct/crow-spec#29). Sampling, storage and encryption are in [`../decisions/ADR-0075-research.md`](../decisions/ADR-0075-research.md) (sections B3, B4 and C).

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

### B5. Sorting the checks
- **Deterministic:** manifest hash; every file present and decodable (else a failure); schema conformance (names, types, shapes, no NaN); strictly increasing timestamps within tolerance; frame counts match step counts; dropped or frozen frames under a count; calibration present (a residual bound only if the metric is numeric); per-episode label, instruction, metadata; length bounds; exact-hash duplicates; coverage counts from metadata; licence field equals the agreed licence; a signed consent and de-identification attestation present.
- **Needs judgment:** whether a success label matches the video; instruction matches behaviour; gripper actions match contact; the teleoperator in frame; faces or personal data left unblurred; demonstration quality; whether coverage is real or relabelled; plausibility of provenance documents.
- **Contract parameters:** lot definition and strata; inspection level and AQL per defect class (zero acceptance for critical defects such as personal data or licence problems); sample size and accept number stated outright; seed source and timing; a key-item rule; unexaminable items are failures; replacements for non-applicable checks; switching state across deliveries; tolerances.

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
