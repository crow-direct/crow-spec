# ADR-0074: A signed verdict without a hold

- **Status:** Proposed, 2026-12-11 (D139), under the autonomy rule; Rafa may overrule any line. Rafa decided the same day to build it for the demo on the test network: "start building it now, will be part of the demo for the fundraising pitch".
- **Date:** 2026-12-11
- **Task:** T-730, crow-direct/crow#1223.
- **Builds on:** ADR-0006 (defended panel), ADR-0024 (private terms), ADR-0050 (coded verdicts), ADR-0058 (the rails keep no plaintext), ADR-0059 (a key per deal), ADR-0064 (parameters, not floors); D26, D28, D31, D32, D35.
- **Changes:** nothing in `hold.md`, `adjudication.md` or any contract. One new JSON schema and two new API routes in crow-direct/crow, additive, with a schema version bump.

Labels: **measured** (read in crow-direct/crow at `38d0c58e` on 2026-12-11), **inferred**.

## Context

Two companies that already have a contract and an invoice cannot ask Crow's judges for a decision: the judges run only inside a deal with a payment held. The judging code itself needs no chain. `runPipeline` takes the terms, the work and a panel, and returns a draft verdict [measured].

A signed verdict is **a service an adjudicator offers beside the protocol**. It moves no money and nothing is held.

## Decision

### 1. The exchange

Four signed messages, in this order. Each later one names the earlier ones by their digest.

| Message | Signed by | What it fixes |
| --- | --- | --- |
| `VerdictTerms` | the buyer and the seller | the work, the checks, what the judges score, the adjudicator, its policy and registry, the number of attempts, the last moment to send work, both sides' encryption keys |
| `VerdictAcceptance` | the adjudicator | a commitment to its panel seeds, how many judges and model families each panel seats, and a fresh encryption key for this work only |
| `VerdictWork` | the seller | the SHA-256 and format of one piece of work, and the acceptance it answers |
| `Verdict` | the adjudicator | the outcome, the attempt and how many are allowed, the seed it used, and the hash of the judgment record |

The seller signs the work after the acceptance, and its signature names the acceptance. So anyone who reads the four messages later can see that the adjudicator fixed its seeds before it saw the work. In a deal the chain's order proves this; here the signatures do.

**Outcomes** are `accept`, `reject` and `inconclusive`. A deal's `escalate` has nobody to go to here, so it becomes `inconclusive`: the judges did not settle it. An accept ends the terms. The adjudicator takes no more work under them.

**Both sides sign** (the plan's recommendation; Rafa can overrule it). A seller alone could write easy terms.

Terms with the same address on two sides are refused, because they contradict themselves. Both sides sign with ordinary keys (ECDSA). A contract's signature (ERC-1271) needs a chain to check, and this verdict must be checkable offline.

### 2. Signatures cannot cross over

- **Own signing domain:** `{name: "Signed Verdict", version: "1"}`, with no chain ID and no contract address. Every settlement contract's domain has four fields, so the domain type itself differs and no contract can compute this one.
- **Own message types.** None shares a name or a field list with a message of `hold.md`.
- **The record is signed only through `Verdict`.** A deal's judgment record also carries a plain signature over its hash. A verdict has no such signature, so its record cannot pass as a deal's.
- **Tests** send each verdict signature to the phase-one contracts as a decision, an offer, an agreement, a funding and a delivery, and each must be refused. The reverse tests offer a deal's signatures to the verdict checker.

*Alternatives.* (a) New message types in the deals' domain: the type hash already separates them, but one mistake in one type would reach a contract that holds money. (b) The deals' domain with a zero contract address: one field from a valid one. Rejected for the same reason.

### 3. The same work always returns the first verdict

- **The rule.** The adjudicator keys each verdict by the terms and the SHA-256 of the work. The same work returns the stored verdict and runs no judge, however it is encrypted or signed the second time. This includes a reject and an `inconclusive`.
- **New work is a new attempt.** One changed byte is new work. It counts against the number in the terms, and the verdict shows both numbers: "attempt 2 of 3".
- **One panel per attempt.** A panel that ran is final, even if a judge timed out. The adjudicator releases a verdict only after it is stored, so a restart cannot produce a second one.
- **Work the adjudicator cannot open** (a wrong hash, a wrong key, another format) is refused, runs no judge and uses no attempt.

**What stops someone starting over with near-identical terms:** both sides must sign again, so neither can do it alone, and the service's daily limits bound how often anyone can.

**What does not stop it:** two sides that both want an accept can sign new terms until a panel gives one. One company can also hold both keys. The file proves that two keys signed, never that two companies did. A third party must know who holds the buyer's key before it gives the verdict any weight. The docs and the offline check say this.

*Alternatives.* (a) Refuse terms whose text matches earlier terms between the same addresses: rejected, because a monthly order repeats its terms honestly, and fresh addresses cost nothing. (b) Show how often the same work was judged before: rejected, because anyone could then test whether a file they guess had been judged.

### 4. The panel's draw

- **One seed per attempt, all fixed in the acceptance.** The seeds are a hash chain, as `hold.md` 7.3 rule 6 describes: the acceptance carries the end of the chain, and attempt k reveals the value whose k-th hash is that end. A revealed seed says nothing about the next one. A deal today has one seed for all attempts [measured], which would show the seller the second panel after the first verdict.
- **The draw mixes in the seller's work message.** The panel is drawn from the seed and the digest of `VerdictWork`. So the seller cannot know the panel, and the adjudicator cannot know it either until the work arrives.
- **Never a deal's seed.** The chain starts from the adjudicator's seed secret under a label of its own, and the terms' digest.

**Limit today:** the live registry has three active judges and a panel seats three [measured]. So every live panel seats the same three, and the draw decides only the order of the criteria, the prompt markers and which parts of a long file are sampled. The draw starts to choose judges when the registry has a fourth.

*Alternatives.* (a) A public randomness beacon (drand) round after the work arrives: nobody knows it early, and the judge cannot leak it. It needs an outside service and a wait of seconds, and mixing in the work gives the same protection against the seller. It stays open for a later version. (b) The same seed for every attempt, as in a deal: rejected above.

### 5. What it does not promise

- **Nothing is held, and nobody is made to pay.** The buyer can refuse to pay after an accept. The seller then has a signed verdict to show, and no more.
- **The neutrality and hold tests do not apply,** because nothing settles. If the named adjudicator goes offline, no verdict comes: there is no fallback. Both sides can sign new terms with another adjudicator.
- **Any adjudicator can offer the same service.** It needs the schema, this record and a signing key. It needs no chain, no contract and nothing from Crow. The terms name the adjudicator, and the signed acceptance and verdict are checked against that address alone.
- **A verdict is not a statement about the world.** It says what was checked, by which models and against which terms. Judges see only the terms and the file.

### 6. What is kept

- **Encrypted on the way in.** The terms' text is encrypted to both sides and the adjudicator. The work is encrypted to the key in the acceptance, which serves these terms only.
- **Never the adjudicator's long-term key for work.** That key also opens sealed deliveries in deals, and those are public ciphertext. If the service accepted it, a stranger could submit someone else's delivery as their own work and learn about it from the scores.
- **Nothing readable is written to storage.** The seller sends the encrypted terms again with each attempt. The service opens both in memory, judges, and drops them. If it restarts while judging, the seller sends the work again, and no attempt is used.
- **What stays:** the terms as hashes, the signatures, the scores and reason codes, and the check details sealed to the two sides. Checks and criteria are named by position, because their names are the parties' text (D135). The work key's secret is erased when the terms end: an accept, the last attempt, or the last moment to send work.
- **A stranger gets the same refusal** for a verdict that exists and one that does not. Only the two sides can read, with a signed read request.

*Alternative.* Keep the encrypted terms and work in the operators' store, as deals do: rejected, because that store is public and has no deletion for this case.

### 7. Limits and permissions

- **A daily limit of its own.** Live judge calls for signed verdicts have their own counter, so they never use the calls funded deals need. The adjudicator sets aside a panel's worst case before it starts, and refuses the work when that does not fit. A refusal uses no attempt.
- **No mandate check.** Operators check a mandate's amounts and roles before they relay a message in a deal (ADR-0038). These messages spend nothing, and a mandate has no field for them. The signatures are checked; the limits per client bound the use.
- **Files the checks would compare against are not supported yet.** The operators keep such files readable by anyone.

## Litmus tests

- **Neutrality and the hold:** not applicable, as section 5 says. No deal's path changes: the service shares no state with the judging of deals, and no contract accepts its signatures.
- **Defended judgment:** the same checks, screen, prompts, pinned models and rules as a deal. The seed is fixed before the work, and no panel is run twice.

## To revisit

- Whether one side may ask alone, a price, and appeals: out of scope in crow#1223.
- Selling it to a customer waits for the test of how often the judges are right, due 2026-12-18 (Rafa).

## Red team (2026-12-11)

A red-teamer agent wrote 30 tests against the first build. All of it was fixed before the code was proposed [measured: the `*.redteam.test.ts` files beside the code in crow-direct/crow].

- **High:** a repost of the same work that arrived as a panel finished could run a second panel and replace the first verdict. A verdict is now stored under the same lock that a post takes.
- **Medium:** one client could use the whole day's judge calls; each client now has a smaller limit across both nodes. The work key could outlive `workBy` on an idle service; the service now wakes to erase it. The check trusted hashes shown beside false text; it now checks the file's form first. More work could be judged at once than the service allows; a place is now taken at once.
- **Low:** the adjudicator could drop a judge from its record unseen. The acceptance now fixes the panel size, which is why the table above names it. Five smaller faults are fixed in the code.
- **Held:** no message stands in for another, and no other party's delivery or work can be submitted.
