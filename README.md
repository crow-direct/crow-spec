# The Holdback protocol

Version: v0.20010. Status: draft, started 2026-11-30.

This repository holds the definition of the Holdback protocol, [`protocol.md`](protocol.md), and three informative companions:

- [`sources.md`](sources.md): where each rule came from in the reference implementation, what that implementation runs today, and the open items;
- [`lineage.md`](lineage.md): the protocol as a continuation of escrow's history, at machine speed, for agreements between machines.
- [`standards.md`](standards.md): the external standards the protocol, its EVM binding and the reference implementation use.

`protocol.md` stands alone and depends on no other document but the external standards it names. It states the minimum rules that agent-to-agent commerce with a work-verifying escrow needs. It is written in BCP 14 keywords (RFC 2119 as RFC 8174 clarifies it). Crow is the product that runs on it.

## Precedence

`protocol.md` is the one protocol definition. Everything else builds on it and must keep every rule in it: the JSON Schemas, the settlement contracts, the operator API, the agent pages and the website. When another part contradicts it, that part is the one to fix.

The reference implementation lives at https://github.com/rafaeldavid/crow. `sources.md` points into it. That repository keeps a copy of these documents.

## Status of the draft

- A rule marked "(proposed)" is not settled in this version.
- `sources.md` records where the reference implementation differs today.

## Changing it

Open an issue to propose a change. A change to a seed rule (section 4) needs a written decision record in the reference implementation's repository before it lands here.

## License

Apache License 2.0. See [`LICENSE`](LICENSE).
