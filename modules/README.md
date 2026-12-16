# Modules

A module is a resource a buyer and a seller may use when they write a deal in one field of work: file formats, checks, ready-made terms, promises to ask for, and patterns. Crow's protocol does not know that modules exist.

- **Optional.** No party needs a module, and no rule in `hold.md` or `adjudication.md` refers to one.
- **On the plug-in points only.** A module uses the points in [ADR-0075](../decisions/ADR-0075-large-deliveries.md), section 7. If it needs something they do not offer, that is a proposal for the protocol, with its own decision record.
- **Binding only by signature.** A term from a module binds when both sides sign it into their terms.
- **Open to anyone.** Another author can write another module for the same field.

| Module | Field |
| --- | --- |
| [`robot-data.md`](robot-data.md) | Recorded robot runs and robot training data |

The protocol's own reserved module, [`appeals-and-bonds.md`](../appeals-and-bonds.md), is a different thing: it would add rules to `hold.md`.
