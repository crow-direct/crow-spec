# Figures

Informative. Each figure has a legend for its lines and its symbols. Where a figure and a document differ, the document holds.

| Figure | Shows | Draws on |
| --- | --- | --- |
| [`system`](system.svg) | Vault, Hold, Envelope, Proof and Verdict in one system | All the documents below |
| [`protocol`](protocol.svg) | The messages of a judged deal, and the stages of a deal | [`hold.md`](../hold.md) |
| [`hold`](hold.svg) | A judged deal | [`hold.md`](../hold.md) |
| [`vault`](vault.svg) | A payment under a grant | [`vault.md`](../vault.md) |
| [`envelope`](envelope.svg) | The life of an envelope, from sealing to the end of the retention period | [`envelope.md`](../envelope.md) |
| [`proof`](proof.svg) | A proof, from its statement to its result | [`proof.md`](../proof.md) |
| [`verdict`](verdict.svg) | A signed verdict | [ADR-0074](../decisions/ADR-0074-signed-verdicts.md) |
| [`hold-verdict-vault`](hold-verdict-vault.svg) | Hold, Verdict and Vault side by side | The three above |
| [`together`](together.svg) | Vault, Hold and Verdict in one system | The three above |

The figures of a hold show one common deal: three adjudicators, one delivery attempt, a refund at once on a reject, and a default that refunds the buyer.

The terms in them carry a retention period, Δ. Its field in `hold.md` is still to be added.

Each figure is an SVG with a PNG of the same name, and carries the time it was generated. The SVGs name the font STIX Two Text and fall back to Times.
