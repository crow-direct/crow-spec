# The Holdback protocol

Version: v0.40003. Status: draft, started 2026-11-30.

This repository holds five canonical documents, each named by what it covers. Two define the Holdback protocol; the others define the Vault, the Envelope and the Proof protocols.

| Document | Covers | Version and tags | Precedence |
| --- | --- | --- | --- |
| [`hold.md`](hold.md) | The hold: terms both parties sign, a hold no one controls alone, and a verdict from adjudicators the parties chose. Named `protocol.md` up to v0.20015. | `v0.4nnnn` | The one protocol definition. It stands alone and takes precedence over every other part. |
| [`adjudication.md`](adjudication.md) | What any adjudicator the parties name must do to interoperate (ADR-0061). | `adjudication-v0.1nnnn` | Normative. It refines `hold.md` sections 8.4 to 8.6 and 9 and keeps every rule there; where the two seem to disagree, `hold.md` holds. |
| [`vault.md`](vault.md) | A second, separate protocol: spending policies for agents, scoped to commerce controls and approvals; Crow Vault runs on it (ADR-0060). | `vault-v0.1nnnn` | It stands alone and takes precedence over every implementation of it. It does not depend on `hold.md`, and `hold.md` does not depend on it. |
| [`envelope.md`](envelope.md) | Sealed work: who may open it, from when, until when, and how each reader knows it is the work the sender signed (ADR-0078). | `envelope-v0.1nnnn` | It stands alone. In a deal, `hold.md` takes precedence. |
| [`proof.md`](proof.md) | Facts about sealed work, shown with the envelope closed (ADR-0078). | `proof-v0.1nnnn` | It builds on `envelope.md`. In a deal, `hold.md` takes precedence. |

A further document is a reserved module: [`appeals-and-bonds.md`](appeals-and-bonds.md), tagged `appeals-and-bonds-v0.1nnnn`, holds the design of party appeals and adjudicator bonds (ADR-0072). No version of `hold.md` or `adjudication.md` runs it, and it changes no rule in either.

`hold.md` depends on no other document but the external standards it names. It states the minimum rules that agent-to-agent commerce with a work-verifying escrow needs. All of them are written in BCP 14 keywords (RFC 2119 as RFC 8174 clarifies it). Crow is the product that runs on them.

Two informative companions go with `hold.md`:

- [`lineage.md`](lineage.md): the protocol as a continuation of escrow's history, at machine speed, for agreements between machines;
- [`standards.md`](standards.md): the external standards the protocol, its EVM binding and the reference implementation use.

[`figures/`](figures/) holds a drawing of each protocol and of all of them in one system. They are informative, and no rule refers to them.

[`modules/`](modules/) holds optional guides for buyers and sellers in one field of work. They are not part of the protocol, and no rule refers to them.

It also holds [`decisions/`](decisions/): the decision records (ADRs, `ADR-nnnn-*.md`) and the decision log (`decisions-today.md`, entries D1 onward) for the protocol and its reference implementation. They moved here from the reference implementation's repository on 2026-12-04, byte for byte from its commit `58de63ac`. Links inside them point to paths in that repository as they stood then; task files, research and reviews they cite are kept privately. A record that cites `protocol.md` at a version up to v0.20015 means the file of that name at that tag.

A record's `Status` line is the day it was decided and stays as written. A line under it says where the record stands now (D132):

- **Retired:** the decision is carried out, and its rules live in code or in a standing page that the line names. Retired does not mean reversed. The text stays as history under the same file name.
- **Superseded in part:** a later record replaced the named part. The rest stands.
- **Since this record:** what later records changed, and what is built.

A file or test that a record names in a "measured" or "as built" line is evidence from the record's date. It does not oblige anyone to keep that file.

## Precedence

`hold.md` is the one protocol definition. Everything else builds on it and must keep every rule in it: `adjudication.md`, the JSON Schemas, the settlement contracts, the operator API, the agent pages and the website. When another part contradicts it, that part is the one to fix.

## Implementations

An implementation pins a tag of this repository and keeps no copy of these documents. It maps the rules to its own code in its own repository, where that map changes with the code.

| Implementation | Pin | Where each rule comes from, what runs today, open items |
| --- | --- | --- |
| Crow, https://github.com/crow-direct/crow | `spec/protocol.pin.json` | `spec/protocol-sources.md` |

## Status of the draft

- A rule marked "(proposed)" is not settled in this version.
- Each implementation's map records where that implementation differs today.

## Changing it

Comment by issue or Discussion; change by pull request. [`CONTRIBUTING.md`](CONTRIBUTING.md) has the wording rules and the version rule. A change to a seed rule (section 4) needs a written decision record in `decisions/` before it lands here.

## License

Apache License 2.0. See [`LICENSE`](LICENSE).
