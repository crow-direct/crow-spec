# The Envelope Protocol: sealed work and who may open it

- **Version:** v0.10001
- **Status:** Draft, until section 1's rule for leaving draft is met.
- **Canonical copy:** this document, in https://github.com/crow-direct/crow-spec, at the tag `envelope-` followed by its version, such as `envelope-v0.10001`. Implementations pin a tag; they keep no copy.
- **Figure:** [`figures/envelope.svg`](figures/envelope.svg)

## Abstract

An envelope carries one piece of work, encrypted once, with its key sealed to each account that may open it. The sender signs what is inside before anyone opens it. A reviewer opens it to review the work. The recipient opens it on release. When the matter that the envelope belongs to is final, every reviewer erases the keys that let it open the work, and a store keeps the encrypted work for the retention period that the terms set.

The scope is one work, its readers and its lifetime: who may open the work, from when, until when, and how each of them knows it is the work the sender signed. Section 4 names the primitives a platform provides, and a binding maps them onto one platform (section 9).

This document stands alone. It depends only on the external standards in section 12. A deal under the Holdback protocol (`hold.md`) is one use of it, and there `hold.md` takes precedence (section 10).

## 1. Conventions

The key words "MUST", "MUST NOT", "REQUIRED", "SHALL", "SHALL NOT", "SHOULD", "SHOULD NOT", "RECOMMENDED", "NOT RECOMMENDED", "MAY", and "OPTIONAL" in this document are to be interpreted as described in BCP 14 [RFC2119] [RFC8174] when, and only when, they appear in all capitals, as shown here.

- **Precedence.** This document is the one definition of the Envelope protocol. A binding, a tool or a website that contradicts it has a defect.
- **Version.** This document's version is `v0.1` followed by a four-digit counter. Every published change adds one to the counter. The `v0.1` part moves only by the editor's decision.
- **Leaving draft.** This document leaves draft status when two implementations written independently of each other, for the same binding, each pass every test in section 11 and open an envelope the other made.

## 2. Terms and notation

- **Work:** the content an envelope carries, as one sequence of bytes.
- **Context:** the matter an envelope belongs to, such as a deal. Its terms name the readers and the retention period. It decides when the envelope is released and when it is final.
- **Sender:** the account that makes the envelope and signs its manifest.
- **Reader:** an account that a sealed key is made for: a reviewer or the recipient.
- **Reviewer:** a reader that opens the envelope to review the work, such as an adjudicator.
- **Recipient:** the reader the work is meant for, such as a buyer. It gets its sealed key on release.
- **Content key:** the secret that opens one work. [RFC5652] calls it the content-encryption key.
- **Receiving key:** a reader's public key, to which a content key is sealed.
- **Sealed key:** the content key encrypted to one reader's receiving key.
- **Manifest:** the sender's signed message that fixes what the envelope holds (5.2).
- **Envelope:** the encrypted work, its manifest and its sealed keys. [RFC5652] calls encrypted content with one recipient's encrypted key a digital envelope.
- **Store:** whoever serves the encrypted work by its hash.
- **Relay:** whoever carries messages and sealed keys for others.
- **Release:** the step in which the context gives the recipient its sealed key.
- **Final:** the point from which the context's outcome is permanent, even against a rewrite of its record.
- **Retention period:** how long after final a store keeps the encrypted work.
- **Erase:** delete every copy one controls, or every copy of the key that opens it. The second is cryptographic erase [SP800-88].

| Symbol | Meaning |
| --- | --- |
| *m* | The work (plaintext) |
| *k* | The content key |
| *c* = Enc<sub>*k*</sub>(*m*) | The encrypted work (ciphertext) |
| *pk*<sub>*X*</sub>, *sk*<sub>*X*</sub> | The public and the secret key of account *X* |
| {*k*}<sub>*pkX*</sub> | *k* encrypted to *pk*<sub>*X*</sub>: the sealed key of *X* |
| H(·) | The hash function |
| Sig<sub>*X*</sub>(·) | A message signed by *X* |
| *T*, *id* | The context's terms and its identifier |
| *D* | The manifest |
| *t*<sub>*f*</sub> | The time at which the context is final |
| Δ | The retention period |

## 3. The seed rules

These are the non-negotiable rules. Each section after this one says how an envelope meets them.

1. **One work, one key.** A content key opens one work.
2. **Named readers.** Every sealed key belongs to a reader the context's terms name.
3. **Signed, then opened.** The sender signs the hashes of the encrypted work and of the work before anyone opens the envelope. A reader accepts the work that matches them.
4. **The recipient opens on release.** The manifest commits the recipient's sealed key by hash, and a release gives that key.
5. **A reviewer opens to review.** It uses the work and the content key for the review, and shares them only with those the terms or its published policy name.
6. **Kept sealed.** From final, the encrypted work stays for the retention period and the reviewers' keys are gone.
7. **Erased at final.** A reviewer keeps the means to open the envelope until it is final, because the outcome can still change, and erases them then.
8. **A store holds ciphertext.** It serves the encrypted work by hash, and a reader checks what it gets.
9. **The parties keep their own.** The sender and the recipient may keep the work, once they have it, for as long as they like.

## 4. Primitives a platform provides

1. **Account.** An identifier that signs, or authorizes by code.
2. **Domain-separated typed signature.** A signature over a typed message whose domain binds a protocol name and a version the binding names, so it verifies under that domain alone.
3. **Hash.** A collision-resistant hash function, secure by current industry standard.
4. **Authenticated encryption.** A cipher for the work, secure by current industry standard, that detects any change to the ciphertext.
5. **Key sealing.** Public-key encryption of a content key to one receiving key, secure by the same standard.
6. **Retrieval by hash.** A way to fetch the encrypted work and check it against its hash.
7. **Clock.** A time in whole units the binding names.

## 5. Making an envelope

### 5.1 Sealing the work

1. The sender MUST make a fresh content key from a secure random source for each envelope, and MUST encrypt the work with it under the binding's cipher.
2. The sender MUST seal the content key to the recipient and to every reviewer the terms name that has bound a receiving key.
3. A receiving key MUST be bound to its reader's account by that account's signature or by the signed terms. The sender MUST seal only to such a key.
4. A reviewer MUST make a receiving key for each context and use it in that context alone. Erasing that key at final (8.2) then closes the envelope to it for good.
5. **The recipient's sealed key** MUST be a deterministic function of the content key, the context's identifier and the recipient's receiving key, so that anyone who holds the content key can recompute it. The manifest carries its hash.
6. **One use for each derived key.** A binding that derives any value from the content key, such as the randomness of the recipient's sealed key, MUST derive the cipher key from it too, each under its own label. A key for GCM has one use [SP800-38D, 5.1].
7. **The recipient's sealed key waits for the release.** The sender gives it to the context, or to a relay the context uses. A sender that gives it to the recipient earlier has given the work.
8. **Work that could be guessed.** The hash of a short or predictable work lets a reader of the manifest test a guess. The sender SHOULD put a random value of fixed length inside such a work.

### 5.2 The manifest

The sender MUST sign a manifest that carries:

| Field | Meaning |
| --- | --- |
| `context` | The context's identifier |
| `ciphertextLocation` | Where a store serves the encrypted work |
| `ciphertextHash`, `ciphertextSize` | The hash and length of the encrypted work |
| `cipher` | The cipher |
| `workHash`, `workType` | The hash of the work and its media type |
| `reviewerKeys` | For each reviewer: its account, the sealing scheme and its sealed key |
| `recipientKeyHash` | The hash of the recipient's sealed key |
| `hashFunction` | The hash function used |
| `createdAt` | When the sender signed |

A change to the work, to its encryption or to a reader is a new envelope with a new manifest.

## 6. Opening

1. A reader MUST, in this order:
   1. check the manifest's signature and that it names this context;
   2. fetch the encrypted work and check its size and hash against the manifest;
   3. open its sealed key;
   4. decrypt the work, and stop if the cipher reports a failure;
   5. hash the work and compare it with `workHash`.
2. A reader MUST use, show or judge the work only after step 5 has passed. Step 5 fixes one work for every reader under any cipher, one without key commitment [RFC9771, 4.3.3] such as AES-GCM [DGRW] included.
3. A reviewer that opens the envelope MUST recompute the recipient's sealed key from the content key and compare its hash with `recipientKeyHash` before it reports that the envelope is sound.
4. **A defect has a name.** A reader that cannot open an envelope MUST report which of these it met, and only that:

   | Defect | What failed |
   | --- | --- |
   | `wrong-manifest` | Its signature, or its context |
   | `unavailable` | Fetching the encrypted work from every store |
   | `wrong-ciphertext` | Its size or hash |
   | `key-does-not-open` | Opening the reader's sealed key with its receiving keys |
   | `does-not-decrypt` | The cipher |
   | `wrong-work` | The work's hash |
   | `wrong-recipient-key` | The recomputed sealed key's hash |

5. The context's rules say what a defect costs. The signature on a receiving key shows whose fault `key-does-not-open` is: the sender's, if it sealed to a key the reader never signed; the reader's, if it lost the secret of a key it signed.

## 7. The review and the release

1. A reviewer MUST use the work and the content key to review. It MAY give the work to a helper, such as a model provider, that its published policy names.
2. A reviewer that hands the review to another reviewer MUST seal the content key to that reviewer's receiving key.
3. The release MUST give the recipient the sealed key whose hash is `recipientKeyHash`. The context MUST refuse any other.
4. When a context ends without a release, whoever holds the recipient's sealed key for it MUST erase that key at final.
5. After the release the recipient SHOULD open the envelope as section 6 says and keep its own copy of the work.

## 8. Final, erased and retained

### 8.1 When an envelope is final

An envelope is final when its context is, at time *t*<sub>*f*</sub>. A context recorded on a ledger that can take back its latest blocks is final when those blocks have become permanent.

### 8.2 What a reviewer erases

1. At final, a reviewer MUST erase the work in every form it holds, and every key it holds that opens the work or a sealed key of this envelope, the secret of its receiving key included.
2. It MUST keep the secret of its receiving key until final. It MAY erase the work and the content key earlier, since that secret opens the envelope again.
3. It MAY keep what its signed record needs, such as hashes, outcomes and scores.
4. It SHOULD sign a statement of what it erased and when, and give it to the sender and the recipient.

### 8.3 What a store keeps

1. The context's terms MUST state the retention period Δ, in the clock's units. Both sides sign the number.
2. A store MUST serve the encrypted work from the time it is posted until *t*<sub>*f*</sub> + Δ.
3. At *t*<sub>*f*</sub> + Δ the store MUST erase its copy, unless the sender and the recipient both signed a longer period before then.
4. The retention period SHOULD give the recipient time to fetch the work after a release.
5. The retention period is the same whether the context ended with a release or without one.

### 8.4 After final

1. The encrypted work opens for whoever holds the content key: the sender, and the recipient after a release.
2. A party that wants the work looked at again, such as by a court, opens the envelope and shows the work. The manifest's signature and `workHash` show that it is the same work.

### 8.5 Invariants

An implementation MUST hold each of these in every reachable state.

| ID | Invariant | Rules |
| --- | --- | --- |
| I1 | Each content key belongs to one envelope | 3.1, 5.1.1 |
| I2 | Every sealed key belongs to a reader the terms name | 3.2, 5.1.2 |
| I3 | What a reader treats as the work hashes to `workHash` | 3.3, 6.1, 6.2 |
| I4 | Every sealed key the context gives the recipient is the committed one, given in a release | 3.4, 7.3 |
| I5 | Each reviewer erases its receiving key's secret at final, and only then | 3.6, 3.7, 8.2 |
| I6 | A store erases the encrypted work when the retention period ends, and only then | 8.3 |

### 8.6 What the protocol rests on

- **The cipher, the hash and the sealing scheme** stay secure for as long as the work matters.
- **A reviewer's honesty while it may read the work.** It could copy what it reads, and its signed statement makes it answerable for what it erased. A receiving key for one context keeps the reach of any copy to that context.
- **Public facts.** The size of the encrypted work, the times and the readers' accounts are visible to whoever sees the manifest.

## 9. Bindings

A binding maps section 4 onto one platform. It MUST name the cipher, the sealing scheme, the hash function, the function of 5.1.5, the encoding of the manifest and the clock. It MUST publish test vectors for the manifest's signature, for a sealed key of each kind and for one envelope that opens.

## 10. Use in a deal under `hold.md`

| This document | `hold.md` |
| --- | --- |
| Context, and its identifier | The deal, and its commitment ID |
| Sender, recipient, reviewers | Seller, buyer, the adjudicators the terms name |
| Manifest | The signed delivery (13) |
| `workHash`, `reviewerKeys`, `recipientKeyHash` | `plaintextHash`, `adjudicatorKeys`, `buyerSealedKeyHash` |
| Release | The step that pays the seller, or a settlement both sign that says so (8.5, 7.6) |
| `does-not-decrypt`, `wrong-work`, `wrong-recipient-key` | The three facts of 8.4 |
| `unavailable` when no store answers, or a key the adjudicator lost | The adjudicator's turn passes (8.4; `adjudication.md` 8.3) |
| `wrong-ciphertext`, `key-does-not-open`, or `unavailable` when the store answers that it holds no such work | A defect in the delivery (`adjudication.md` 8.4) |
| Final | A final stage (7.2), once it is permanent |
| Retention period | A number in the deal's terms |

A deal follows `hold.md` where that document has a rule of its own: the delivery itself carries the buyer's sealed key when no adjudicator acts or the default pays the seller (8.3), a standing delivery leaves that key to the adjudicator (8.8), an adjudicator may bind one receiving key for all its deals (8.7), and the deal's binding names the cipher and the sealing scheme (11).

`hold.md` and `adjudication.md` sometimes call one sealed key an envelope. In this document the envelope is the whole.

## 11. Conformance

An implementation conforms when it passes each test below, for each role it plays.

| ID | Test | Rule |
| --- | --- | --- |
| C1 | Two envelopes of the same work, from the same sender to the same readers, have different content keys and ciphertexts | 3.1, 5.1.1 |
| C2 | A reviewer publishes a different receiving key for each context, and a sender seals only to keys that a signature or the signed terms bind | 5.1.3, 5.1.4 |
| C3 | A reviewer that holds the content key recomputes the recipient's sealed key byte for byte | 5.1.5, 6.3 |
| C4 | A reader refuses a manifest with any field changed, and one that names another context | 6.1 |
| C5 | Each defect of 6.4 is met by one case built to cause it, and is reported by its name | 6.1, 6.4 |
| C6 | A ciphertext built to open to a second work under a second key is reported as `wrong-work` | 6.2 |
| C7 | A release gives the committed sealed key, and the context refuses every other | 7.3 |
| C8 | A reviewer that restarts before final opens the envelope again | 3.7, 8.2 |
| C9 | After final, a reviewer given the encrypted work, the manifest and its old sealed key fails to open the envelope | 8.2 |
| C10 | An outcome taken back before final leaves the envelope open to its reviewers | 8.1 |
| C11 | A store serves the encrypted work one clock unit before *t*<sub>*f*</sub> + Δ and refuses it at *t*<sub>*f*</sub> + Δ; a period both parties extended in time is kept | 8.3 |
| C12 | Before the retention period ends, the recipient of a released envelope opens it with its own secret, its sealed key and the store's copy | 7.5, 8.4 |

## 12. References

- [RFC2119] Bradner, S., "Key words for use in RFCs to Indicate Requirement Levels", BCP 14, RFC 2119, March 1997.
- [RFC8174] Leiba, B., "Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words", BCP 14, RFC 8174, May 2017.
- [RFC5652] Housley, R., "Cryptographic Message Syntax (CMS)", RFC 5652, section 6, September 2009.
- [RFC9771] Bozhko, A., Ed., "Properties of Authenticated Encryption with Associated Data (AEAD) Algorithms", RFC 9771, section 4.3.3, May 2025.
- [SP800-38D] Dworkin, M., "Recommendation for Block Cipher Modes of Operation: Galois/Counter Mode (GCM) and GMAC", NIST SP 800-38D, November 2007.
- [SP800-88] Chandramouli, R., and Hibbard, E., "Guidelines for Media Sanitization", NIST SP 800-88 Rev. 2, section 3.2, September 2025.
- [DGRW] Dodis, Y., Grubbs, P., Ristenpart, T., and Woodage, J., "Fast Message Franking: From Invisible Salamanders to Encryptment", Cryptology ePrint Archive, Paper 2019/016.
