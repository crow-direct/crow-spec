# The Hold, Envelope, Verdict, Vault and Proof protocols

Status: draft, started 2026-11-30.

This repository defines five protocols. Each has one short document: what the protocol is, who acts, and its laws. A law is written as cannots. A cannot names one actor and one thing that actor cannot do, so a test can check it. The tests are in [`formal/`](formal/).

| Document | The protocol | Version and tags |
| --- | --- | --- |
| [`hold.md`](hold.md) | **Hold.** A buyer and a seller exchange work for a payment that a program holds. | `v0.5nnnn` |
| [`envelope.md`](envelope.md) | **Envelope.** Only those the terms name open the work, each in its time. | `envelope-v0.2nnnn` |
| [`adjudication.md`](adjudication.md) | **Verdict.** An adjudicator decides whether the work meets the terms, and anyone can check how. | `adjudication-v0.2nnnn` |
| [`vault.md`](vault.md) | **Vault.** Agents spend a principal's assets only within the limits it set. | `vault-v0.2nnnn` |
| [`proof.md`](proof.md) | **Proof.** The sender shows one fact about encrypted work, and anyone checks it without opening the work. | `proof-v0.2nnnn` |

Each document stands alone. No law in one cites another, and each uses only its own words. Hold is the deal: it locks the work in an Envelope and reads a Verdict. A Vault can fund a deal, and a Proof can show a fact about the work before anyone opens it. Crow is the product that runs on them.

Envelope, Verdict and Proof say sender, recipient and reviewer, because they need no payment. In a Hold deal the sender is the seller, the recipient is the buyer, and the reviewer is the adjudicator. The setting is whatever applies the steps; in a Hold deal it is the program.

## Where the five meet

A rule that two protocols share is written in both, each in its own words. A test of one is a test of the other.

| The rule | Hold | Envelope | Verdict | Vault | Proof |
| --- | --- | --- | --- | --- | --- |
| No step without the signature of the one who may take it | 1a | 1a | 5a | 4a | |
| The way on is always there once a date has passed | 2a | 2a | 5c | | |
| The recipient opens the work only once the condition is met | 4a | 3b, 3c | | | |
| Nobody accepts work before the key check has passed | 4c | 4b | 1d | | 3d |
| Nobody opens the work but those the terms name | 4b | 3a | 5d | | |
| A reviewer keeps what opens the work only for its time | | 3d | 5d | | |
| One delivery gets one verdict, by the rules both signed, from a panel nobody picked | 5a, 5b | | 1a, 1c, 2a, 3a, 3b | | |
| A decision under other rules is refused | 5c | | 1b | | |
| A mistake is corrected, not rejected | | | 4a, 4b | | 4a, 4b |

## The tests

[`formal/`](formal/) holds two tests of every protocol, and one command runs them all: `formal/check.sh`.

- **A model**, in TLA+. A model checker takes every step in every order and finds every cannot true. For each cannot there is a version of the model with that one fault built in; the checker finds the fault, and finds no other cannot broken.
- **Proofs**, in Lean, of the laws about one step, for every input: every price, every limit, every date.

[`formal/README.md`](formal/README.md) says how to run them, how to read them, and what was last run.

## Up to 2026-12-31

Until this date `hold.md`, `adjudication.md` and `vault.md` were long documents of numbered rules, and `hold.md` was named `protocol.md` up to v0.20015. Their last versions, `hold.md` v0.40003, `adjudication.md` v0.10014 and `vault.md` v0.10004, are in this repository's history at commit `651ac57`, the last one before the change. D155 in the [decision log](decisions/decisions-today.md) records the change.

These documents were written for the long form and cite its sections. Read each beside the long text at that commit:

- [`lineage.md`](lineage.md) and [`standards.md`](standards.md), informative companions of `hold.md` v0.40003;
- [`appeals-and-bonds.md`](appeals-and-bonds.md), a reserved module tagged `appeals-and-bonds-v0.1nnnn`: the design of party appeals and adjudicator bonds (ADR-0072). No protocol here runs it.

[`modules/`](modules/) holds optional guides for buyers and sellers in one field of work. They are not part of a protocol, and no law refers to them.

## Decisions

[`decisions/`](decisions/) holds the decision log ([`decisions-today.md`](decisions/decisions-today.md), entries D1 onward) and the decision records written up to December 2026 (ADRs, `ADR-nnnn-*.md`), for the protocols and their reference implementation. Every new decision is one entry at the end of the log. No new record file is written, and the existing ones stay as written (D184). Both moved here from the reference implementation's repository on 2026-12-04, byte for byte from its commit `58de63ac`. Links inside them point to paths in that repository as they stood then; task files, research and reviews they cite are kept privately. A record that cites a section of a document means that document as it stood on the record's date.

A record's `Status` line is the day it was decided and stays as written. A line under it says where the record stands now (D132):

- **Retired:** the decision is carried out, and its rules live in code or in a standing page that the line names. Retired does not mean reversed. The text stays as history under the same file name.
- **Superseded in part:** a later record replaced the named part. The rest stands.
- **Since this record:** what later records changed, and what is built.

A file or test that a record names in a "measured" or "as built" line is evidence from the record's date. It does not oblige anyone to keep that file.

## Implementations

An implementation pins a tag or a commit of this repository and keeps no copy of these documents. It maps the cannots to its own code and its own tests in its own repository, where that map changes with the code. When an implementation and a document disagree, the implementation is the one to fix.

| Implementation | Pin | Where each rule comes from, what runs today, open items |
| --- | --- | --- |
| Crow, https://github.com/crow-direct/crow | `spec/protocol.pin.json` | `spec/protocol-sources.md` |

## Changing it

Comment by issue or Discussion; change by pull request. [`CONTRIBUTING.md`](CONTRIBUTING.md) has the wording rules, the test rule and the version rule. A change to a law or a cannot needs an entry in the decision log before it lands here.

## License

Apache License 2.0. See [`LICENSE`](LICENSE).
