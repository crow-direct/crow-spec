# Figures

Informative. These drawings add no rule. Where a figure and a document differ, the document holds.

| Figure | Shows | Draws on |
| --- | --- | --- |
| [`protocol`](protocol.svg) | The messages of a judged deal, and the stages a deal can be in | [`hold.md`](../hold.md) |
| [`hold-verdict-vault`](hold-verdict-vault.svg) | Hold, Verdict and Vault side by side | The three below |
| [`together`](together.svg) | How a payment moves from a vault into a hold, and how an adjudicator serves a hold or signs a verdict | The three below |
| [`hold`](hold.svg) | A judged deal | [`hold.md`](../hold.md) |
| [`verdict`](verdict.svg) | A signed verdict, with nothing held | [ADR-0074](../decisions/ADR-0074-signed-verdicts.md) |
| [`vault`](vault.svg) | A payment under a grant | [`vault.md`](../vault.md) |

Each figure is an SVG with a PNG of the same name. The SVGs name the font STIX Two Text and fall back to Times.

## What the figures leave out

- **Hold.** They show one common deal: three adjudicators, no grace period after a reject, one delivery attempt, and a default outcome that refunds the buyer. `hold.md` also allows deals with no adjudicator, a grace period, more attempts and a default that pays the seller, and it proposes a return for cure and a seller's cancel. The message panel shows only the adjudicator whose turn it is.
- **Verdict.** It is a service an adjudicator offers beside the protocol, and no step in a deal.
- **Vault.** They leave out child vaults, handover and fees.
