# The Proof Protocol

- **Version:** v0.20001
- **Status:** Draft.
- **Canonical copy:** this document, `proof.md`, in https://github.com/crow-direct/crow-spec, at the tag `proof-` followed by its version. Implementations pin a tag; they keep no copy.

## What it is

A way for the sender to show one fact about encrypted work, so that anyone can check the fact without opening the work. The terms name the fact before the work is made. One such fact: the key sealed for the recipient opens the work. The sender makes a proof beside its delivery. A verifier states one of three results: valid, invalid, or not checked. Proof settles facts. Verdict settles whether the work meets the terms.

## Who acts

The sender, a verifier (a reviewer, the recipient or anyone else), and the proof system the terms name.

## Words

- **Statement:** what names one fact about the work, and fixes exactly how the fact is computed and how its proof is verified.
- **Proof:** data that shows a fact about the work without the work.
- **Result:** what a verifier states about a proof: valid, invalid or not checked.
- **Missing:** about a proof: required, and not there.

## The four laws

A law holds whatever the sender and the recipient sign, and however the verifier is built.

1. A proof is for one fact and one delivery, and both are signed.
2. Anyone can verify a proof without opening the work, and every verifier finds the same.
3. A valid proof shows its one fact, and nothing more.
4. A reviewer treats a failed proof as a mistake to correct.

## The eleven cannots

Each law is kept by cannots. A cannot names one actor and one thing that actor cannot do, so a test can check it.

|  | The cannot | Tested on |
| --- | --- | --- |
| 1a | A verifier cannot call a proof valid for a statement that the signed terms do not name. | the verifier's software |
| 1b | A verifier cannot call a proof valid for other terms, other encrypted work or another work hash than the ones it was made for. | the verifier's software |
| 2a | A verifier cannot need the work, or its key. With the proof, the statement, the signed delivery, the terms and the encrypted work, it reaches a result. | the verifier's software |
| 2b | A verifier cannot call a proof invalid when every check of it passes. | the verifier's software |
| 2c | A verifier cannot call a proof valid or invalid when it could not check it. It then says that it did not check. | the verifier's software |
| 3a | Nobody can make a proof that verifies as valid when its fact is false. | the proof system |
| 3b | Nobody can learn the work from a proof. | the proof system |
| 3c | A reviewer cannot take a fact as shown unless a proof of it verified as valid, or the opened work shows it. | the reviewer's software |
| 3d | A reviewer that has no work key cannot rely on a proof about the work unless a valid proof also shows that the recipient's key opens that same work. | the reviewer's software |
| 4a | A reviewer cannot count a proof as a defect unless the terms require it and a verifier found it invalid or missing. A proof that nobody could check is no defect. | the reviewer's software |
| 4b | A reviewer that can open the work cannot count a bad or missing proof as a defect before it has opened the work, or when the opened work shows the fact. | the reviewer's software |

## Two verifiers find the same

This follows from the eleven. Two verifiers that both check one proof cannot call it valid and invalid.

## How the laws are tested

[`formal/proof/`](formal/proof/) holds two tests, and `formal/check.sh proof` runs them.

- **`Proof.tla`** is a model of one delivery with its proof. A model checker takes every step in every order (729 states) and finds every cannot true. A version of the model for each cannot has that one fault built in: the checker finds each fault, and finds no other cannot broken.
- **`Proof.lean`** proves the laws about one step for every statement, every delivery and every proof (14 theorems).

The tests check the laws, not a build. A build keeps this protocol when its own tests find every cannot true of it.
