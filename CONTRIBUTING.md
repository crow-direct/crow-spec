# Contributing to the Holdback protocol

This repository holds the Holdback protocol's definition, `hold.md` and `adjudication.md`, the separate Vault, Envelope and Proof protocols, `vault.md`, `envelope.md` and `proof.md`, and the informative companions of `hold.md`. Anyone may comment on them or propose a change.

## Comments

- **A question, an objection or an idea:** open a Discussion.
- **A defect in the text:** open an issue. A defect is a rule that contradicts another rule, a rule two readers would implement differently, a term used but not defined, or a broken reference. Name the section and quote the sentence.

## Changes

- **Every change lands by pull request** to `main`. No one pushes to `main` directly.
- **One change per pull request.** A pull request that changes a rule changes only that rule and what must move with it.
- **A change to a seed rule** (section 4) needs a decision record in `decisions/` that states the rule, the reason and the alternatives, before the change lands.
- **A rule describes behaviour, not an implementation.** No rule in `hold.md` points to a product or its code; the document depends on nothing but the external standards in its section 15 and the bindings' published test vectors. Platform-specific choices belong to a binding (section 11).
- **Informative companions** (`lineage.md`, `standards.md`) may cite implementations. They never add a rule.
- **`adjudication.md` is normative.** It refines `hold.md` sections 8.4 to 8.6 and 9 and never contradicts them; where it seems to, `hold.md` holds. Its Appendix A is informative and may cite implementations.

## Wording

- Requirements use the BCP 14 keywords ([RFC 2119] as clarified by [RFC 8174]): MUST, MUST NOT, SHOULD, SHOULD NOT and MAY, in capitals, and only when a requirement is meant. In lower case they carry their ordinary English meaning.
- A rule that is not settled carries "(proposed)".
- Write in active voice and plain words. Define a term in section 2 before a rule uses it.

## The version rule

`hold.md` section 1 sets the rule; this is how a pull request follows it.

- The version is `v0.4` followed by a four-digit counter, such as `v0.40001`.
- **Every published change to `hold.md` adds one to the counter,** including a change that alters no rule, such as the "Canonical copy" line. A change to `lineage.md`, `standards.md` or this file alone does not.
- **The `v0.4` part moves only by the editor's decision,** and must move whenever a signed message's fields change (section 13). The document's version never enters a signing domain; each deployment publishes its own (section 14).
- **A pull request that bumps the counter** updates the version in `hold.md`, in the "For" line of each companion and in `README.md`, and adds a `CHANGELOG.md` entry with the new version, the date and one line per change.
- **After the merge,** the editor tags the merge commit with the new version, such as `v0.40001`. Implementations pin that tag.
- **`vault.md` keeps its own version,** `v0.1` followed by a four-digit counter, under the same rules: every published change to it adds one, it updates only its own version line and a `CHANGELOG.md` entry, and the editor tags the merge commit `vault-` followed by the version, such as `vault-v0.10001`. A change to `vault.md` alone does not move `hold.md`'s counter, and the reverse.
- **`envelope.md` and `proof.md` each keep their own version** in the same way, `v0.1` followed by a four-digit counter, tagged `envelope-` or `proof-` followed by the version, such as `envelope-v0.10001`.
- **`appeals-and-bonds.md` keeps its own version** in the same way, `v0.1` followed by a four-digit counter, tagged `appeals-and-bonds-` followed by the version. It is a reserved module: a rule in it applies only once a version of `hold.md` adopts it, and a point that must be decided first carries "(open)".
- **`adjudication.md` keeps its own version** in the same way, `v0.1` followed by a four-digit counter, tagged `adjudication-` followed by the version, such as `adjudication-v0.10001`. Its "Refines" line names the `hold.md` version it was checked against; a pull request that bumps `hold.md`'s counter updates that line too.

[RFC 2119]: https://www.rfc-editor.org/rfc/rfc2119
[RFC 8174]: https://www.rfc-editor.org/rfc/rfc8174
