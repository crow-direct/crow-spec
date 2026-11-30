# Changelog

The version is `v0.2` followed by a four-digit counter; each published change adds one.

## v0.20006, 2026-11-30

- Seed rule 1: the terms change only by a change the buyer and the seller both sign (two of two). New section 7.6: a waiver, or an atomic replacement.
- Seller retries (proposed): a count above 1 needs a grace period; a redelivery is judged as a first delivery, under a seed fixed per attempt; the adjudicator's fee is paid once.

## v0.20005, 2026-11-30

- The hold is the price plus every fee the terms name, not only the adjudicator's. New section 7.5: each fee names its amount, recipient and the ends that pay it, and returns to the buyer otherwise. Fee recipients join the parties.

## v0.20004, 2026-11-30

- `protocol.md` stands alone: it cites only external standards and defines its own terms.
- New `sources.md`: each rule's source in the reference implementation, what that implementation runs today, and the open items.
- New `lineage.md`: each seed rule placed in the history of escrow, and what changes at machine speed.
- The terms list the grace period and the number of delivery attempts; the state after a reject is named `Rejected`.

## v0.20003, 2026-11-30

- The document carries its version at the top, and section 1 states the numbering rule.

## v0.20002, 2026-11-30

- VM-agnostic: section 4 names twelve primitives a settlement platform must provide; the EVM becomes binding 11.1, the reference.
- Seed rule 10: the terms set a grace period after a reject and a number of seller attempts.
- Precedence: this document takes precedence over every other part of the project.
- Two open items added: VM-neutral field lists for the signed structures (OPEN-7), and the adjudicator's single account (OPEN-8).

## v0.20001, 2026-11-30

- First draft of `protocol.md`: ten seed rules, messages and encoding, the deal's terms and steps, the work's key, verification, neutrality, exclusions, parameters and open items.
- Describes the reference implementation at EIP-712 domain version 0.8, checked against schema v0.15.
