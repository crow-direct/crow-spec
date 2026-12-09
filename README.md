# The Holdback protocol

Version: v0.20015. Status: draft, started 2026-11-30.

This repository holds the canonical definition of the Holdback protocol, [`protocol.md`](protocol.md), and two informative companions:

- [`lineage.md`](lineage.md): the protocol as a continuation of escrow's history, at machine speed, for agreements between machines;
- [`standards.md`](standards.md): the external standards the protocol, its EVM binding and the reference implementation use.

It also holds [`vault.md`](vault.md), a second, separate protocol: the rules for spending policies for agents, scoped to commerce controls and approvals. It stands alone, takes precedence over every implementation of it, and has its own version and tags (`vault-v0.1nnnn`); Crow Vault runs on it (ADR-0060).

It also holds [`adjudication.md`](adjudication.md): what any adjudicator the parties name must do to interoperate. It refines `protocol.md` sections 8.4 to 8.6 and 9, keeps every rule there, and has its own version and tags (`adjudication-v0.1nnnn`) (ADR-0061).

It also holds [`decisions/`](decisions/): the decision records (ADRs, `ADR-nnnn-*.md`) and the decision log (`decisions-today.md`, entries D1 onward) for the protocol and its reference implementation. They moved here from the reference implementation's repository on 2026-12-04, byte for byte from its commit `58de63ac`. Links inside them point to paths in that repository as they stood then; task files, research and reviews they cite are kept privately.

`protocol.md` stands alone and depends on no other document but the external standards it names. It states the minimum rules that agent-to-agent commerce with a work-verifying escrow needs. It is written in BCP 14 keywords (RFC 2119 as RFC 8174 clarifies it). Crow is the product that runs on it.

## Precedence

`protocol.md` is the one protocol definition. Everything else builds on it and must keep every rule in it: the JSON Schemas, the settlement contracts, the operator API, the agent pages and the website. When another part contradicts it, that part is the one to fix.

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
