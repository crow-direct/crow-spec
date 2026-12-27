# The Proof Protocol: facts about sealed work, shown with the envelope closed

- **Version:** v0.10001
- **Status:** Draft, until section 1's rule for leaving draft is met.
- **Canonical copy:** this document, in https://github.com/crow-direct/crow-spec, at the tag `proof-` followed by its version, such as `proof-v0.10001`. Implementations pin a tag; they keep no copy.
- **Figure:** [`figures/proof.svg`](figures/proof.svg)

## Abstract

A proof shows that a stated fact is true of the work inside an envelope, while the envelope stays closed. The sender, which has the work, makes the proof. Anyone who has the statement, the terms, the signed manifest and the sealed work can check it.

A statement is a fact that a program can compute, such as that the encrypted work opens to what the sender signed, or that it passes the checks both sides agreed. A proof settles such facts. A verdict settles whether the work meets the terms.

The scope is the statement, the proof and the check: how a fact is fixed before the work exists, how a proof is tied to one envelope, and what each result means. Section 4 names what a proof system provides, and a binding maps it onto one (section 9).

This document builds on the Envelope protocol (`envelope.md`) and on the external standards in section 12. In a deal under the Holdback protocol (`hold.md`), that document takes precedence (section 10).

## 1. Conventions

The key words "MUST", "MUST NOT", "REQUIRED", "SHALL", "SHALL NOT", "SHOULD", "SHOULD NOT", "RECOMMENDED", "NOT RECOMMENDED", "MAY", and "OPTIONAL" in this document are to be interpreted as described in BCP 14 [RFC2119] [RFC8174] when, and only when, they appear in all capitals, as shown here.

- **Precedence.** This document is the one definition of the Proof protocol. A binding, a tool or a website that contradicts it has a defect.
- **Version.** This document's version is `v0.1` followed by a four-digit counter. Every published change adds one to the counter. The `v0.1` part moves only by the editor's decision.
- **Leaving draft.** This document leaves draft status when two verifiers written independently of each other, for the same binding, pass every test in section 11 and give the same result on the same proofs.

## 2. Terms and notation

Work, envelope, manifest, context, sender, recipient, reviewer, content key, receiving key, sealed key and release mean what `envelope.md` says.

- **Statement:** a fact about a work that a program with the work and the content key can compute.
- **Statement body:** the public text that fixes a statement exactly (5.1). Its hash is the **statement's identifier**.
- **Relation:** the computation a statement is about, between public inputs and a witness.
- **Public inputs:** the values a proof is checked against, taken from the signed manifest and the signed terms.
- **Witness:** the private inputs: the work and the content key.
- **Prover:** whoever makes a proof. It holds the witness, so it is normally the sender.
- **Verifier:** whoever checks a proof, such as an adjudicator, the recipient or anyone else.
- **Proof system:** the cryptographic scheme that makes and checks proofs.
- **Proof:** a zero-knowledge proof, in a named proof system, that a statement is true of the work in one envelope.
- **Result:** what a verifier reports: `valid`, `invalid` or `unsupported`.

| Symbol | Meaning |
| --- | --- |
| *R* | The relation |
| *x* | The public inputs |
| *w* = (*m*, *k*) | The witness: the work and the content key |
| π | The proof: π ← Prove(*R*, *x*, *w*) |
| *b* | The result: *b* = Verify(*R*, *x*, π) |
| *P*, *V* | The prover and the verifier |

The other symbols are those of `envelope.md`.

## 3. The seed rules

These are the non-negotiable rules. Each section after this one says how a proof meets them.

1. **The envelope stays closed.** A proof shows that its statement is true, and a verifier checks it with the envelope closed.
2. **The statement comes first.** Both sides fix it in the context's terms before the work is made.
3. **One proof, one envelope.** A proof is tied to one encrypted work, one work hash and one context.
4. **Public inputs are signed inputs.** A verifier takes them from the signed manifest and the signed terms alone.
5. **Anyone can check.** Two verifiers that both check a proof reach the same result.
6. **Facts are proved, and work is judged.** Whether the work meets the terms is for a judge, who opens the envelope.
7. **The terms price a missing proof.** They say which statements are required, and what an invalid or missing proof costs.
8. **What a proof rests on is written down.** The statement body names the proof system and any trusted setup.

## 4. What a proof system provides

1. **Soundness.** Making a proof of a false statement that verifies is infeasible by current industry standard.
2. **Knowledge.** A prover that makes a verifying proof has the witness.
3. **Zero knowledge.** The proof reveals that the statement is true, and that alone.
4. **One message.** A proof is one message that anyone can check later.
5. **A bounded check.** The verifier's work has a limit that is known before it starts.

A proof system MUST provide all five.

## 5. The statement

### 5.1 The statement body

A statement body MUST state:

| Field | Meaning |
| --- | --- |
| `kind` | One of the kinds of 5.2 |
| `relation` | The exact computation: the hash of its public source, and the compiler and its version |
| `publicInputs` | Each public input, by its name in the manifest or the terms, in order |
| `system` | The proof system and its version |
| `verifyingKey` | The hash of the key or parameters the verifier uses |
| `setup` | `none`, or how the trusted setup was made and where its record is |
| `maxWorkSize` | The largest work the relation covers |
| `maxProofSize`, `maxCheckTime` | The limits of 4.5 |

1. The statement body MUST be public, and MUST be available to both sides before either signs the terms.
2. The terms, or a policy they bind by hash, MUST name each statement by its identifier and say whether it is required.
3. A verifier MUST recompute `verifyingKey` from `relation` and the setup's record, or name who did.

### 5.2 Kinds of statement

Every statement has three public inputs from the manifest: `context`, `ciphertextHash` and `workHash`. The relation MUST constrain all three, so a proof verifies for those values alone.

| Kind | What a valid proof shows | Further public inputs |
| --- | --- | --- |
| `opens` | One content key opens the encrypted work to the work with the signed hash, and the recipient's sealed key seals that same content key to the recipient's receiving key | `recipientKeyHash`, the receiving key |
| `checks` | The work with the signed hash passes a named set of checks | The hash of the checks |
| `run` | A named program, given the work with the signed hash, gives the output the terms name | The program's hash, its other inputs, the output |

1. A valid `opens` proof shows that the released key will open the encrypted work to the signed work.
2. A check in a `checks` statement MUST be a fixed function of the work and its parameters, with bounded time and memory.
3. A `run` statement may name a language model by its hash. It shows that this model gave this output on this work.

## 6. Making a proof

1. The prover MUST make a proof for one envelope, with the public inputs of 5.2.
2. The prover MUST use fresh randomness from a secure source.
3. A proof travels beside the envelope or in a field its binding names. It MAY be public.
4. The recipient's sealed key MAY be given, apart from the proof, to an account that decides and holds no content key, so that this account can pass it on at the release.

## 7. Checking a proof

1. A verifier MUST, in this order:
   1. check that the terms or their bound policy name the statement's identifier, and that the statement body hashes to it;
   2. check the manifest's signature, and that its `context` is that of the terms;
   3. fetch the encrypted work, still sealed, and check its size and hash against the manifest;
   4. build the public inputs from the manifest and the terms;
   5. check the proof's size against `maxProofSize`;
   6. run the proof system's check, within `maxCheckTime`.
2. The result is:

   | Result | When |
   | --- | --- |
   | `valid` | Every step passed |
   | `invalid` | A check in steps 1 to 5 failed, or the proof system's check refused the proof |
   | `unsupported` | The verifier does not run this proof system or this relation, could not fetch the encrypted work, or ran out of time |

3. A verifier MUST record the statement's identifier, the manifest's hash, the result and, for a proof it checked, the proof's hash, so that anyone can check again.
4. A verifier MUST run only proof systems and relations it chose in advance.

## 8. What a result decides

1. **A valid proof settles its statement.** A verifier SHOULD rely on it in place of opening the envelope for the same fact.
2. **An invalid or missing proof** has the effect the terms give it.
3. **An unsupported proof** leaves its statement open. A verifier that is a reviewer opens the envelope.
4. An account that decides and is not a reviewer holds no key to the work, and decides on proofs.
5. A tool that shows a result MUST show the statement's kind beside it.

### 8.1 Invariants

An implementation MUST hold each of these in every reachable state.

| ID | Invariant | Rules |
| --- | --- | --- |
| I1 | Every reported result names one statement and one manifest | 3.3, 7.3 |
| I2 | For one proof, manifest and terms, all verifiers that report `valid` or `invalid` report the same | 3.5, 7.2 |
| I3 | A verifier checks with the proof, the statement body, the manifest, the terms and the sealed work | 3.1, 7.1 |
| I4 | Every public input comes from the signed manifest or the signed terms | 3.4, 7.1 |

### 8.2 What the protocol rests on

- **The relation says what its readers think it says.** Its source is public, so that both sides can read it before they sign.
- **The proof system is sound and zero knowledge,** as the statement body names it.
- **A trusted setup was honest.** Its record is named, and a system with `setup: none` needs none.

## 9. Bindings

A binding names one or more proof systems, the encoding of the statement body, the hash function and where a proof travels. For each kind it supports it MUST publish the relation's source, the verifying key and how it follows from the source, the record of any setup, and test vectors: a valid proof, an altered proof, and a valid proof beside a manifest that differs only in `context`.

An `opens` relation repeats the envelope's cipher and hash inside a proof, so the cost of making one grows with the size of the work. A binding MUST state the largest work it was measured with, and the time that took.

## 10. Use in a deal under `hold.md`

- **`opens` in a deal.** An adjudicator may establish the three facts before an accept by verifying a proof, in a system its policy accepts (`hold.md` 8.4; `adjudication.md` 4.2 rule 9 and 8.1). An `opens` proof shows all three. The policy also names the statement's identifier.
- **Where the proof travels.** The delivery carries it in `proofs` (`hold.md` 13).
- **`checks` and `run` in a deal.** They enter a deal when `hold.md` 8.1 and 13 and `adjudication.md` 5 admit them. A deal whose acceptance is checks alone, with an empty rubric, could then be decided with the envelope closed throughout, because no judge is called (`adjudication.md` 5.4).
- **Judged work.** Where a panel judges, the adjudicator opens the envelope.
- **Trusted hardware.** A judge in a trusted execution environment (`adjudication.md` 12) opens the work inside it, and its evidence is an attestation.

## 11. Conformance

A verifier, with its binding, conforms when it passes each test below, for each kind it supports.

| ID | Test | Rule |
| --- | --- | --- |
| C1 | A valid proof gives `valid` from the proof, the statement body, the manifest, the terms and the sealed work | 3.5, 7.1 |
| C2 | A proof whose statement neither the terms nor their bound policy name gives `invalid` | 3.2, 7.1 |
| C3 | A valid proof beside a manifest with another `context`, `ciphertextHash` or `workHash` gives `invalid`, each changed alone | 3.3, 5.2 |
| C4 | A proof made for public inputs that differ from the manifest or the terms gives `invalid` | 3.4, 7.1 |
| C5 | A proof with any byte changed gives `invalid` | 4.1 |
| C6 | A proof beside an encrypted work whose hash differs from the manifest gives `invalid` | 7.1 |
| C7 | A `checks` proof for one set of checks gives `invalid` for another | 5.2 |
| C8 | A proof larger than its limit gives `invalid`, and a check that runs out of time gives `unsupported` | 7.1, 7.2 |
| C9 | A proof in a system the verifier does not run gives `unsupported` | 7.2 |
| C10 | The verifying key recomputes from the published relation, its compiler and the setup's record | 5.1.3 |

## 12. References

- [RFC2119] Bradner, S., "Key words for use in RFCs to Indicate Requirement Levels", BCP 14, RFC 2119, March 1997.
- [RFC8174] Leiba, B., "Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words", BCP 14, RFC 8174, May 2017.

Informative:

- [CS] Camenisch, J., and Shoup, V., "Practical Verifiable Encryption and Decryption of Discrete Logarithms", Cryptology ePrint Archive, Paper 2002/161. Verifiable encryption, with fair exchange among its applications.
- [ZKCP] Maxwell, G., "The first successful zero-knowledge contingent payment", Bitcoin Core, February 2016. A seller proves that encrypted data satisfies the buyer's program.
- [zkLLM] Sun, H., Li, J., and Zhang, H., "zkLLM: Zero Knowledge Proofs for Large Language Models", arXiv:2404.16109, 2024. Proofs of a language model's output.
