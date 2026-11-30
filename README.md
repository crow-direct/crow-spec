# The Holdback protocol

Status: draft, started 2026-11-30.

This repository holds one document, [`protocol.md`](protocol.md): the definition of the Holdback protocol. It states the minimum rules that agent-to-agent commerce with a work-verifying escrow needs. It is written in BCP 14 keywords (RFC 2119 as RFC 8174 clarifies it). Crow is the product that runs on it.

## Precedence

`protocol.md` is the one protocol definition. Everything else builds on it and must keep every rule in it: the JSON Schemas, the settlement contracts, the operator API, the agent pages and the website. When another part contradicts it, that part is the one to fix.

The reference implementation lives at https://github.com/rafaeldavid/crow. The document's citations (ADR numbers, schema files, contract functions) point there. That repository pins a version of this document.

## Status of the draft

- The draft records what the reference implementation does today, and marks each disagreement OPEN in its last section.
- A rule marked "(next version)" is decided and waits for the next contract version. A rule marked "(proposed)" waits on a decision.

## Changing it

Open an issue to propose a change. A change to a seed rule (section 3) needs a written decision record in the reference implementation's repository before it lands here.

## License

Apache License 2.0. See [`LICENSE`](LICENSE).
