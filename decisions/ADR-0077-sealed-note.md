# ADR-0077: Two parties can send each other a sealed note through the request inbox

- **Status:** Accepted, 2026-12-19 (D149). Rafa asked for it, after a design partner's 11 kB report on a second device reached him by hand.
- **Date:** 2026-12-19
- **Builds on:** ADR-0057 (the request inbox), ADR-0058 (the rails keep no deal plaintext), D31 (the sender picks the expiry).
- **Amends:** ADR-0057, which rejected a general mailbox (its alternative D) as bloat. That holds for a mailbox with its own routes, signed type and delivery tokens. This adds none of them.
- **Changes:** one sealed body, `crow-note`, read by Crow's seller tool and by `examples/note.ts`. No schema, route, signed type, limit, contract or settlement change. The EIP-712 domain stays, and no signature or commitment ID moves.

## Context

- **The channel exists** [measured, crow `3727cf2`]. `POST /v1/requests` carries any sealed body of up to 24,576 bytes from any address to any address. The operators check the signature and never open the body. Crow's tools read two bodies: a `crow-proposal` to a seller, and a `crow-decline` back, of at most 200 characters.
- **Partners coordinate outside it.** Questions about keys, pilots, outages and new devices travel by chat and files, unsigned and without a link to the deal.

## Decision

1. **A note is a sealed body:** `{"type": "crow-note", "text", "replyKey", "about"?}`. `text` is UTF-8 and keeps its line breaks. `replyKey` is the sender's x25519 key, so the receiver can answer. `about` names a deal, a request or a note. It is sealed, signed and posted as a proposal is.
2. **A note binds nobody.** It is no offer, acceptance, waiver or instruction, and no tool acts on one. A change to a deal still needs its own signed message.
3. **Its length says little.** The sender pads it to a multiple of 1,024 bytes, at most 16,384.
4. **A reader shows it as the sender's words.** Characters that a person cannot see are dropped. It never enters a model's instruction position.
5. **Crow's seller tool** lists and sends notes only in manual mode, under the approval credential. It logs that a note came, never its text; never passes one to the seller's API; keeps 100 waiting, 10 from one sender, and ignores more; lets a person dismiss one; and sends 20 in 24 hours.
6. **A reader ignores a note that expires more than 7 days ahead** (and an hour, for clocks). The operators take any future date (D31), so the limit is the reader's: without it, notes dated far ahead would hold their places for good.

## What it does not do

- **No receipt.** Nothing tells the sender that a note was read.
- **No archive.** An operator keeps a request until its `expiresAt`, 7 days at most on the public service. Each side keeps its own copy.
- **No files.** A larger document goes as a link, or as a delivery.
- **No hiding of who writes to whom.** Each operator posted to sees `from`, `to`, the times and the padded size, as for a proposal.

## Litmus tests

- **Neutrality: passes.** Settlement never reads the inbox. An operator can drop or delay a note; the sender posts the same signed bytes to another operator, or hands them over by any other way.
- **The hold and the judgment: not affected.** No path touches funds, and judges never see a note.

## Attacks considered

| Attack | Result |
| --- | --- |
| Text that a reader cannot see, or that runs backwards | Dropped before it is shown (`attack.note-hidden-text`) |
| A note that orders the seller's agent to act | It never reaches the seller's API or a model's instructions |
| Markup in a note | The approval page sets it as text |
| A flood of notes | The operators' limit of 100 requests a client a day, then 10 waiting notes from one sender and 100 in all. Someone with ten keys can still fill the 100 places, until a person dismisses the notes or they expire. Purchase requests are not affected (`attack.note-flood`) |
| A note that imitates the tool's own lines, to forge a second note and a false reply address | Each line of a note is printed behind a bar (`attack.note-forged-header`) |
| A false `replyKey` | The note is ignored. A well-formed key of someone else only sends the reply where its writer cannot read it; the signature still proves `from` |
