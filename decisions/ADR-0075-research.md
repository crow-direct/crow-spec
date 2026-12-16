# ADR-0075 research: acceptance sampling, storage and encryption for large deliveries

Research passes of 2026-12-10, each by an agent with web access. Every link was accessed that day; the dates are the pages' own. Labels are each pass's own. Section letters match the first draft (crow-direct/crow-spec#29). The sections on one field of work moved to that field's module. ADR-0075 does not adopt every recommendation here: section C6 lists the researcher's, and the record says what was chosen.

## B. How acceptance is sampled (accessed 2026-12-10)

Labels: **measured** (read in the source), **inferred**, **unverified**.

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
