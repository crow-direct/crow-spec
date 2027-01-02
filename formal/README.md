# The tests of the laws

Each protocol document lists its laws as cannots. This folder tests every cannot, in two ways.

| Folder | Protocol | The model | The laws about one step |
| --- | --- | --- | --- |
| [`hold/`](hold/) | Hold | `Hold.tla`: one deal | `Hold.lean` |
| [`envelope/`](envelope/) | Envelope | `Envelope.tla`: one envelope | `Envelope.lean` |
| [`verdict/`](verdict/) | Verdict | `Verdict.tla`: one delivery | `Verdict.lean` |
| [`vault/`](vault/) | Vault | `Vault.tla`: one vault, its child vault, two grants and a signed grant | `Vault.lean` |
| [`proof/`](proof/) | Proof | `Proof.tla`: one delivery with its proof | `Proof.lean` |

## Run them

```
formal/check.sh            # everything
formal/check.sh vault/     # one protocol
formal/check.sh broken/    # every broken version
formal/check.sh lean       # the Lean files alone
```

The argument is a filter on a check's name. The script prints one line for each check and exits 0 only when every check met its expectation.

- **The models** need Java 11 or later and `tla2tools.jar`. The script fetches the pinned TLA+ tools release, and a pinned Eclipse Temurin JRE when no `java` works, into `formal/.tools/`. It checks each file's SHA-256 and installs nothing system-wide.
- **The proofs** need Lean. The script uses `lean` when it is on `PATH` and reports the Lean files as skipped when it is not. [`lean-toolchain`](lean-toolchain) pins the version; `elan` reads it. Each Lean file imports nothing, so `lean formal/vault/Vault.lean` checks one file by itself.

## What each file is

- **`<Name>.tla`** is a TLA+ model of the protocol at its smallest. Its constants are the terms that the parties sign. With `Bug = "none"` it is the protocol as written. Every cannot is one named formula, `L1a`, `L1b` and so on, under a comment that repeats the cannot's sentence.
- **`<name>/*.cfg`** is the protocol under one set of terms. TLC, the model checker, takes every step in every order and must find every formula true.
- **`<name>/broken/<law>.cfg`** sets `Bug` so that one fault is built in. TLC runs to the end and must report exactly the formulas that the file's `\* expect:` line names. So each test is shown to catch its fault, and each fault is shown to break one cannot and no other.
- **`<name>/reach/*.cfg`** claims that something never happens, for a thing that must be able to happen: a payment, a refund, a revision. TLC must report the claim false. So no cannot holds only because nothing happens.
- **`<Name>.lean`** states the laws about one step as theorems and proves them for every input. The file ends with examples: one of each step, in its time and out of it.

## How to read a formula

| Written | Means | A test looks at |
| --- | --- | --- |
| `L == P`, listed under `INVARIANTS` | `P` is true at every moment | one snapshot |
| `L == [][A => P]_vars`, under `PROPERTIES` | whenever a step `A` is taken, `P` holds of it | one step, before and after |
| `ENABLED A` | a step that satisfies `A` can be taken now: nobody can refuse it | whether the step goes through |
| `P ~> Q`, with `WF_vars(A)` in the specification | once `P` is true, `Q` follows, given that a step `A` that stays possible is taken in the end | every order of steps, for ever |
| `x'` | the value of `x` after the step | |

A law with `~>` rests on someone taking a step. Its file names that step in the specification, and a broken version without it shows the law failing. Nobody is made to take the step by the protocol: the cannot beside it says only that the step cannot be refused.

## Last run

2026-12-31, with TLC 2.19 (TLA+ tools v1.7.4) and Lean 4.33.0. Every check met its expectation.

| Protocol | States of the model | Set-ups that pass | Broken versions caught | Things shown to happen | Lean theorems |
| --- | --- | --- | --- | --- | --- |
| Hold | 1,802 | 10 | 17 | 9 | 21 |
| Envelope | 286 | 10 | 15 | 7 | 21 |
| Verdict | 759 | 9 | 23 | 8 | 17 |
| Vault | 1,500 | 6 | 15 | 8 | 19 |
| Proof | 729 | 5 | 11 | 6 | 14 |
| **All** | | 40 | 81 | 38 | 92 |

- **The models** ran with `formal/check.sh`: 159 checks.
- **The proofs** were checked in Lean's web editor, one file at a time. `formal/check.sh` has not yet been run on a machine with `lean` installed.
- **A second model.** Each TLA+ model was written beside an independent model of the same protocol. Under every set of terms the two reach the same number of states.

## What each model covers

The models are small on purpose, so that a checker can take every step in every order.

| Model | It has | It leaves to a larger model |
| --- | --- | --- |
| `Hold.tla` | One deal, one delivery, one adjudicator, a payment of two units, a fee, the dates, a split with and without the key, new terms | A second delivery, a backup or escalation adjudicator, a program that accepts, gives the key and pays in one step |
| `Envelope.tla` | One envelope, one delivery, a reviewer that decides, a reviewer by proofs alone, the store, a retention window that both can lengthen once | More than one deciding reviewer |
| `Verdict.tla` | One set of terms, a primary and an escalation adjudicator, a first delivery and the redeliveries the revision cap allows, one panel | A backup adjudicator, the draw itself: a panel is drawn or chosen |
| `Vault.tla` | One vault, its child vault, two grants, one signed grant, two units of one asset, one module and one venue | A fee, a second asset, enabling a module, a handover, a grant's deadline |
| `Proof.tla` | One delivery, one statement and a second one about the checks, two verifiers of the same proof | The proof system: the model takes it as sound and as telling nothing about the work |

## What the tests show

- **Shown.** On each model every cannot is true in every state and every step that can be reached. Each broken version is caught, and breaks no cannot but its own. Lean accepts every proof.
- **Three cannots have two formulas,** because each says two things: Hold 3c (`L3c`, `L3cKey`) and 5a (`L5a`, `L5aSigned`), Verdict 3b (`L3b`, `L3bTurn`). Their broken versions name the formula they break.
- **Three laws end something:** every deal, every set of terms, every turn. Each is checked twice. With someone who sends the step that ends it, it holds. With nobody who does, the checker shows a run that stays open for ever. The cannot beside each law says only that the step cannot be refused.
- **The Lean proofs cover what the size leaves out** for the laws about one step: every amount, every limit, every date.
- **A build is tested by its own tests.** These files test the laws. A test of a build asks the same questions of the build, and each broken version here names a fault that such a test must catch.
