# Contributing to the protocols

This repository holds five protocol documents, `hold.md`, `envelope.md`, `adjudication.md`, `vault.md` and `proof.md`, and the tests of their laws in `formal/`. Anyone may comment on them or propose a change.

## Comments

- **A question, an objection or an idea:** open a Discussion.
- **A defect in the text:** open an issue. A defect is a cannot that contradicts another, a cannot two readers would test differently, a word used but not explained, or a broken reference. Name the document, its version and the cannot, and quote the sentence.
- **A defect in a test:** open an issue. A defect is a formula that says something else than its cannot, a broken version that breaks another cannot than its own, or a fault that no test catches.

## Changes

- **Every change lands by pull request** to `main`. No one pushes to `main` directly.
- **One change per pull request.** A pull request that changes a cannot changes only that cannot and what must move with it.
- **A change to a law or a cannot** needs an entry in the decision log, `decisions/decisions-today.md`, before the change lands. The entry states the rule, the reason and what was turned down. No new record file (`ADR-nnnn-*.md`) is written, and the existing ones stay as written.
- **A change to a cannot changes its tests in the same pull request:** its formula in `formal/<name>/<Name>.tla`, its broken version in `formal/<name>/broken/`, and its theorem in `formal/<name>/<Name>.lean` when it is a law about one step. `formal/check.sh` must end with every check met.
- **A law describes behaviour, not an implementation.** No cannot points to a product or its code, and none states a default. What two parties can agree between themselves belongs in their terms, not in a law.
- **Each document stands alone.** No cannot in one document cites another document. A rule that two protocols share is written in both, each in its own words; `README.md` lists where they meet.
- **Informative companions** (`lineage.md`, `standards.md`) may cite implementations. They never add a rule.

## Wording

- **A law is one plain sentence.** Each cannot under it starts with a real actor, says "cannot", and names one thing that actor cannot do: "The program cannot refund the buyer before a date the two signed has passed". No "will", no "should".
- **A cannot names who is tested:** the program, the setting, a tool, an adjudicator's software, a store.
- Write in active voice and plain words. A word has one meaning in a document, and a thing has one word.

## The version rule

- **`hold.md`'s version** is `v0.5` followed by a four-digit counter, such as `v0.50001`. The editor tags the merge commit of each published change with the version. Implementations pin that tag.
- **The other four documents keep their own versions** in the same way, `v0.2` followed by a four-digit counter, tagged with the document's name: `envelope-v0.20001`, `adjudication-v0.20001`, `vault-v0.20001`, `proof-v0.20001`. A change to one document does not move another's counter.
- **Every published change to a document adds one to its counter,** including a change that alters no cannot.
- **The part before the counter moves only by the editor's decision.**
- **A pull request that bumps a counter** updates the version in that document and adds a `CHANGELOG.md` entry with the new version, the date and one line per change.
- **A change to `formal/` alone** moves no counter. It gets a `CHANGELOG.md` line under the date.
- **`lineage.md`, `standards.md` and `appeals-and-bonds.md`** name the version of the document they were written for. `appeals-and-bonds.md` keeps its own version, `v0.1` followed by a four-digit counter, tagged `appeals-and-bonds-` followed by the version. It is a reserved module: a rule in it applies only once a protocol here adopts it.
- **Versions up to 2027-01-02** followed the earlier rule: `v0.4nnnn` for `hold.md` (`v0.2` and `v0.3` before that, under the name `protocol.md` up to v0.20015), and `v0.1nnnn` for `adjudication.md` and `vault.md`. Those tags stay.
