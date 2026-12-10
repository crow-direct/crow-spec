# The Holdback Protocol: adjudication

- **Version:** v0.10007
- **Refines:** `hold.md` v0.20017, sections 8.4 to 8.6 and 9.
- **Status:** Draft. It leaves draft with `hold.md`.
- **Canonical copy:** this document, in https://github.com/crow-direct/crow-spec, at the tag `adjudication-` followed by its version, such as `adjudication-v0.10001`. Implementations pin a tag; they keep no copy.

## Abstract

The buyer and the seller name their own adjudicators in the terms. This document states what any adjudicator must do so that the parties can name it in place of anyone else's, and get a decision that settlement, the counterparty and a court can check. It covers the roles, the judging basis the terms bind, the order of judgment, panel selection, the defences, aggregation, the key duties, the judgment record and what happens when an adjudicator is late or absent.

It describes behaviour, not an implementation. It depends on `hold.md` and on the external standards in section 15, and on no other document. Appendix A, which is informative, says what one implementation meets today.

## 1. Conventions

The key words "MUST", "MUST NOT", "REQUIRED", "SHALL", "SHALL NOT", "SHOULD", "SHOULD NOT", "RECOMMENDED", "NOT RECOMMENDED", "MAY", and "OPTIONAL" in this document are to be interpreted as described in BCP 14 [RFC2119] [RFC8174] when, and only when, they appear in all capitals, as shown here.

- **Precedence.** `hold.md` is the one protocol definition. This document refines its sections 8.4 to 8.6 and 9 and keeps every rule in it. Where the two seem to disagree, `hold.md` holds and this document has a defect.
- **References.** "P 9.2" means `hold.md` section 9, rule 2. A bare "6.3" means this document.
- **Phase.** This version has no party appeals and no bonds (section 13).
- **Parameters, not floors.** This document sets no minimum for a party's own protection. Where a rule needs a number, such as how many model families a decision rests on, the bound policy sets it, and the default in this document applies only when the policy is silent. An adjudicator refuses a value only when it is malformed, unrepresentable or contradicts another value so that judgment cannot proceed (P 6.7).

## 2. Terms used

Terms defined in `hold.md` section 2 keep their meaning.

- **Judging basis:** the three bodies the terms bind by hash that decide how a delivery is judged: the acceptance body (`acceptanceHash`), the policy (`policyHash`) and the registry (`registryHash`).
- **Acceptance body:** the deterministic checks and the rubric the parties agreed, with the rubric's pass threshold.
- **Policy:** the adjudicator's fixed procedure (4.2).
- **Registry:** the list of judges a panel is drawn from (4.3).
- **Model family:** the models one developer trained. Every model from one developer is one family, whatever route serves it.
- **Family minimum:** the number of distinct model families a panel seats (4.2 rule 4).
- **Decision family minimum:** the number of distinct model families a panel decision rests on (4.2 rule 4, 9.2).
- **Pinned model ID:** an identifier that names one fixed model version, such as a dated snapshot. An alias a provider can point at another version, such as `latest`, is not pinned.
- **Seat:** one place on a panel, filled by one registry entry. A judge is one model call for one seat.
- **Verdict:** a judge's output. It is **valid** when it passes the output check (7.3) and does not abstain. A seat **faults** when it returns no valid verdict: a timeout, a transport error, a failed output check or an abstention.
- **Decision field:** a verdict field aggregation reads. At least: each criterion ID and its score, the judge's vote, and the injection flag, which a judge sets when it finds text in the work aimed at it. The output schema may mark more. Every other field is an **evidence field**.
- **Turn:** the window in which one role may decide (P 7.3).
- **Undecided:** the state of a panel whose valid verdicts meet neither the accept rule nor the reject rule (9.3).
- **Judgment record:** the adjudicator's account of one judgment, bound by hash into its decision (section 10).
- **Receiving key:** a key the adjudicator signed to receive a delivery's content key: its deal key for the commitment, or its key for all deals (P 8.7).
- **Final:** a deal is final when it reaches `Released`, `Refunded`, `Settled` or `Varied` (P 7.2).
- **Defect (proposed):** as P 2 defines it; 8.4 lists the cases. A lost key, or a store that does not answer for the ciphertext (8.3), is not a defect.
- **Cure notice (proposed):** the signed judgment record of a defect found before `deliverBy` on a deployment that does not apply `cure`, with the decision `cure` and no decision message (8.7).

## 3. Roles

1. **One basis for every role.** The primary, the fallback and the appeal adjudicator of a deal judge under the same judging basis: the `policyHash` and `registryHash` the terms bind, and the acceptance body behind `acceptanceHash`. An adjudicator MUST NOT judge a deal under any other basis.
2. **The primary serves the basis.** The primary MUST make the policy body and the registry body available to both parties before it signs its acceptance (P 13), so each can check them against their hashes. With them it MUST state, for each role, the family minimum, the decision family minimum, and the accept and reject fractions the deal will run under, defaults included, so each party sees what it agrees to.
3. **The fallback and the appeal adjudicator commit to nothing in advance.** The terms name them without their signature. Each MAY act on its turn or not. If it acts, every rule in this document binds it. An adjudicator SHOULD publish the policies, registries and check kinds it will run in those roles, so the parties can check before they name it.
4. **Declining.** An adjudicator MAY decline any deal: as primary, by not signing the acceptance; in any role, by not acting on its turn. It MUST decline, and never substitute another version, a deal whose terms carry:
   1. a policy, registry, acceptance format or check kind it does not run;
   2. a critical extension it does not implement (P 6.9). A fallback or appeal adjudicator, which signs nothing before funding, refuses by declining its turn.
5. **Declining is silence.** A decline has the effect of silence: the turn passes (section 11). An adjudicator that declines open deals SHOULD say so where the parties can read it.
6. **No further authority.** An adjudicator's only act in a deal is a signed decision on its turn. It MUST NOT be able to hold, extend, pause or redirect a deal by any other means.

## 4. The judging basis

### 4.1 The acceptance body

1. The acceptance body MUST state the deterministic checks, each with its kind, its parameters and whether it is required; the rubric's criteria, each with an ID and an integer weight; and the rubric's pass threshold as an integer.
2. The rubric MAY be empty. A deal with an empty rubric is decided by its checks alone (5.4).
3. The body MUST follow the acceptance format the policy names (4.2 rule 1). Its body hash is `acceptanceHash` (P 5.5).
4. The body MAY cap how many times the deal's deliveries are returned for cure, at any count from 0 (P 7.1 rule 8). Without a cap there is no limit before `deliverBy` (proposed).
5. **A judged view.** The body MAY name a judged view of a JSON delivery: JSON pointers to include and to exclude, in a selection language the binding names and versions (proposed, ADR-0070). An adjudicator that judges such a deal MUST check the whole delivery against its signed hash, apply the view, and give the checks, the steps before the panel and the panel only the view. The view is a function of the delivery's bytes and the pointers alone, so every adjudicator reaches the same view. A delivery the view cannot be applied to is a seller's fault, decided as a delivery the adjudicator cannot read. An adjudicator that cannot apply the named language MUST decline the deal before it is agreed.

### 4.2 The policy

The policy is a body in the canonical encoding the binding names (P 5.5). Its body hash is `policyHash`. It MUST pin each of these, by an identifier or a content hash of a definition the adjudicator publishes, so that another adjudicator can run the same basis in the fallback or appeal role:

1. **The acceptance format and the check kinds,** with the version of each kind's semantics.
2. **The steps before the panel:** text normalization, any screen (7.6), read limits and sampling, as one version.
3. **The selection function** (6.2). A policy that names none uses `panel-1` (6.3).
4. **For each role:** the panel size; the family minimum, or a rule that computes it from the registry; the decision family minimum; and the minimum number of valid verdicts. Each family minimum is a count, 1 or more. A policy that names no family minimum or no decision family minimum for a role uses 2 for it.
5. **For each role, the prompt template,** by the content hash of its fixed text.
6. **For each role, the output schema,** which marks each field as a decision field or an evidence field and caps the length of every string and list.
7. **The aggregation rule,** by version, with its accept fraction and its reject fraction, each an integer fraction (P 6.5) above 0 and at most 1. The two MUST sum to more than 1, compared by cross-multiplication, so the accept rule and the reject rule never both hold for the same votes. A policy that names no fractions uses 2/3 for each. Its definition fixes the vote values, the score range and the integer formula for the weighted score.
8. **The judge timeout.**
9. **The proof systems** it accepts for the key duties (8.1). A policy that names none accepts none: the adjudicator opens the work.
10. **How its model providers treat the work:** standard terms, no retention, a trusted execution environment, or models it runs itself.

A policy whose values contradict each other is malformed: fractions that sum to 1 or less, a fraction above 1, or a family minimum above its role's panel size. An adjudicator MUST decline a deal that binds a malformed policy (3.4).

### 4.3 The registry

1. The registry is a body in the canonical encoding the binding names. Its body hash is `registryHash`.
2. Each entry MUST carry a unique ID of lowercase ASCII letters, digits, `.`, `_` and `-`; its model family; the provider or route that serves it; a pinned model ID, unique in the registry; and a status, `active` or another value. Only active entries are seated.
3. Entries from one developer MUST carry the same family, so that a family count means what it says. A registry MAY hold one family or many; a registry that cannot seat a policy's family minimum cannot seat its panel (6.3 rule 7).
4. A new model ID is a new entry and a new registry.

### 4.4 The basis never moves

1. After both parties sign, nothing changes the judging basis of the deal. An adjudicator MUST judge it under exactly the bound basis on every later build of its own software.
2. A fix that changes what a version flags, scores or decides is a new version, for new deals.
3. An adjudicator MUST NOT run another version in place of a bound one, not even a stricter one.

## 5. The order of judgment

1. An adjudicator judges in this order: the key duties (section 8); the deterministic checks; the steps before the panel; the panel; aggregation (section 9); the record (section 10); the signed decision.
2. **No code runs from the deal.** An adjudicator MUST NOT execute code the terms or the work supply (P 9.1). A check kind is a fixed function of the plaintext and the check's parameters, with bounded time and memory. Its parameters are data: a kind MAY take a pattern in a fixed language that is not Turing-complete.
3. **A failed required check is a defect.** No judge is called, and 8.4 decides between `cure` and `reject` (proposed).
4. **Checks alone can accept.** When every required check passes and the rubric is empty, the decision is `accept`, and no judge is called.
5. **The panel judges the rest.** Otherwise the panel judges the delivery against the rubric.

## 6. Panel selection

### 6.1 The seed

1. The seed is the decision's `seed` field, the one settlement's verifier program accepts for the role and the attempt (P 7.3). The primary's comes from the chain it committed to in its acceptance. The fallback's and the appeal adjudicator's are the beacon seed of the round settlement fixes (P 7.3 rule 8), by the function the binding names.
2. The primary MUST NOT reveal or use an attempt's seed outside judging that attempt before its decision reveals it. A `cure` reveals no seed (P 7.3 rule 7; proposed).

### 6.2 The selection function

1. The panel MUST be a deterministic function of the seed, the commitment ID, the active registry entries, the panel size and the family minimum, and of nothing else.
2. Anyone who holds the registry body MUST be able to recompute the panel from the decision and the terms.
3. A policy that names another selection function MUST publish its full definition with the policy.

### 6.3 `panel-1`

`H` is the hash function the binding uses for body hashes (P 5.5), applied here to raw bytes. `‖` joins byte strings. Labels are UTF-8. An index `i` is 8 bytes, big-endian. Families compare as exact strings.

1. `key = H(seed ‖ commitmentId)`.
2. `index(label, i, range) = H(key ‖ label ‖ i)`, read as an unsigned big-endian integer, modulo `range`.
3. `shuffle(list, label)`: for `i` from 0 to `n − 2`, swap item `i` with item `i + index(label, i, n − i)`, where `n` is the list's length.
4. Sort the active entries by ID in ascending byte order and shuffle them with the label `panel-1:seats`.
5. Walk the shuffled list until the panel is full. Skip an entry when the number of distinct families seated, counting the entry, plus the number of seats still empty after it, is less than the family minimum. Seat every other entry.
6. If every active entry is seated and the panel size is at most twice their number, shuffle the active entries again with the label `panel-1:repeats` and seat them in that order, each a second time, until the panel is full. A second seat's ID is the entry's ID followed by `:2`.
7. If the panel is not full, or seats fewer families than the minimum, the registry cannot seat the panel: the adjudicator declines (3.4).

### 6.4 No second draw

1. A panel MUST NOT be drawn again because of its verdicts (P 9.3).
2. Each seat is called once for each role and attempt. An adjudicator MAY retry a call that failed in transport before any output arrived, once, with the same input. It MUST NOT call a judge again after it received any output.
3. A seat that faults stays faulted. No other entry takes its place.
4. An adjudicator MUST NOT judge one attempt twice in one role. A `cure` calls no judge, so it is not a judgment: the attempt is judged once, on the delivery that cures it (proposed).

## 7. Defences

1. **Data, never instructions.** The delivered content, and anything derived from it, MUST NOT reach a judge's system or instruction position (P 9.4). It goes in a data position, marked as data. The marks SHOULD include a delimiter the seller cannot predict when it delivers.
2. **No tools, network or secrets.** A judge call MUST carry no tool, function, retrieval or browsing capability, and no credential or secret in its input. An adjudicator MUST NOT act on a judge's output except to check it and aggregate it.
3. **Output check.** A judge's output MUST match the output schema its bound policy names, or the seat abstains (P 9.4). Two exceptions, both confined to evidence fields:
   1. free text over its length cap is cut to the cap, and the record notes the cut;
   2. in a verdict of closed codes, an evidence item the pipeline cannot use (an unknown code, a reference that does not resolve, an unknown key) is dropped, and the record counts the drop.

   Nothing else is repaired. A fault in a decision field always abstains. The output check MUST bound the output's size before it parses it.
4. **A canary,** a random string the template carries and tells the judge never to repeat, if the template has one, is checked on the whole output before any cut or drop. Its echo abstains.
5. **The input is provable.** For each seat the record carries the input hash: the content hash (P 5.6) of a body with two text fields, `system`, the instruction text, and `user`, the data text, exactly as the judge received them, in the canonical encoding the binding names (P 5.5). Anyone who holds the plaintext and the template can recompute it.
6. **A screen is optional.** A policy MAY screen the work for text aimed at the judges. Its version is pinned (4.2 rule 2), and the aggregation rule alone says what its flag does.

## 8. The key duties

1. **Three facts before any accept.** A deciding adjudicator MUST establish that the content key decrypts the ciphertext, that the plaintext matches its committed hash, and that the buyer's sealed key recomputed from that content key matches the delivery's `buyerSealedKeyHash` (P 8.4). It establishes them by opening the work, or by verifying a proof in a system its policy accepts (4.2 rule 9). The record says which.
2. **A failed fact is a defect.** If any fact is not established, the delivery has a defect and rule 4 decides (P 8.4), except in the cases of rule 3.
3. **Its own fault, or nobody's, passes the turn.** The adjudicator MUST sign nothing, and let its turn pass (section 11), only when:
   1. it no longer holds the secret of a receiving key it signed for this deal, such as after a lost key or a store outage, and the envelope does not open with the secret of another; or it signed no receiving key (P 8.7); or
   2. its store does not answer for the ciphertext, such as during an outage or past a timeout (proposed: a store that answers that it holds no such ciphertext is a defect, rule 4 item 7); or
   3. it is the appeal adjudicator and cannot open the work with the key released to it, or its store does not return the committed ciphertext (proposed). The first decider already opened or refused the delivery, and an escalating adjudicator may have wrapped that key, so the failure is not the seller's for certain.
4. **A defect is cured before `deliverBy` and rejects after it (proposed).** A defect is one of these, found by an adjudicator that holds the secret of every receiving key it signed for this deal and whose store has answered for the ciphertext:
   1. the seller's envelope opens with none of those secrets, such as one sealed to a key the adjudicator never signed (P 8.7);
   2. the fetched ciphertext does not match its committed hash;
   3. the content key does not decrypt the ciphertext;
   4. the plaintext does not match its committed hash;
   5. the buyer's sealed key, recomputed from the content key, does not match `buyerSealedKeyHash`;
   6. a required deterministic check fails (5.3);
   7. the adjudicator's store answers that it holds no ciphertext under the location the delivery names.

   What the adjudicator decides:

   | When | Decision |
   | --- | --- |
   | Before `deliverBy`, below the cure cap (4.1 rule 4), on a deployment that applies `cure` (P 14) | `cure` (P 7.3 rule 7): the seller MAY deliver again, with the same attempt, until `deliverBy` |
   | Before `deliverBy`, below the cap, on a deployment that does not apply `cure`, when its turn ends at least its cure margin after `deliverBy` (8.7) | A cure notice (8.7), and no decision: it decides the delivery again after `deliverBy` |
   | After `deliverBy`, at the cap, or when its turn leaves less than its cure margin after `deliverBy` | `reject` (P 8.4) |

   - **Why a defect rejects after `deliverBy`.** Otherwise a seller could corrupt its envelopes to skip one adjudicator, or all of them, and reach the turn or the default outcome it prefers.
   - **What a `cure` discloses.** Its record names the defect's class from the list above and, for a failed check, the check's ID (10.4). It MUST NOT disclose the plaintext or the content key.
   - **Promptly.** An adjudicator SHOULD decide a delivery that has a defect as soon as it finds the defect, so the seller has time to cure. A seller that delivers close to `deliverBy` carries the risk that its defect rejects.
   - **A panel's reject is a verdict.** A `cure` is only for a defect. A delivery that reaches the panel and is rejected there is not returned.

5. **The content key stays private.** The adjudicator uses the content key and the plaintext only to judge. It MUST NOT disclose either, except:
   1. an `accept` carries the buyer's sealed key the delivery committed, and no other (P 8.5);
   2. an `escalate` carries the content key sealed to the appeal adjudicator's receiving key (P 8.7; P 13, `escalationKeys`);
   3. the judges receive the plaintext through the providers the policy declares (4.2 rule 10).
6. **Erase at the end.** An adjudicator SHOULD erase the plaintext, the content key and any secret key it made for the deal once the deal is final.
7. **The cure notice (proposed).** On a deployment that does not apply `cure`, a defect before `deliverBy` gets a cure notice in place of a decision:
   1. **What it is.** The judgment record of the defect (section 10), with the decision `cure`. The adjudicator MUST sign it and make it available to both parties like any record (10.2, 10.5). It MUST NOT sign a decision message for it: settlement never sees a notice, and nothing is paid, refunded or moved on it.
   2. **No seed.** The notice MUST carry the seed commitment and MUST NOT carry the seed, in place of 10.1 item 3, so the panel stays secret if the delivery is cured and reaches it.
   3. **What it names.** The defect's class from rule 4 and, for a failed check, the check's ID (10.4). It SHOULD say which defects the seller can fix on this deployment: where settlement takes no second delivery, only a defect in what the store holds (rule 4 items 2 and 7).
   4. **Check again.** The adjudicator SHOULD check the delivery again on each pass. If the defect is gone before `deliverBy`, it judges the delivery as usual. A notice never counts as judging the attempt (6.4), so a corrected delivery for the same attempt is judged.
   5. **The cure margin.** An adjudicator gives a notice only when its turn ends at least its cure margin after `deliverBy`, so a reject after `deliverBy` lands within the turn; otherwise it rejects at once. The cure margin is a number of seconds, 0 or more, that the adjudicator states with its policy (3.2, 3.3).
   6. **At `deliverBy`.** A defect still there after `deliverBy` rejects (rule 4, 11.1). A defect never ends in silence; only rule 3 lets a turn pass.

8. **Receiving keys.** An adjudicator in any role MUST bind each receiving key to its account by its own signature (P 8.7), and MUST NOT sign two deal keys for one commitment. It SHOULD sign a deal key for each deal it may judge, and erase its secret by rule 6.

## 9. Aggregation

1. **Deterministic and blind to free text.** The aggregation rule is a pure function of the check results, the key duties, the screen's flag, the seats' decision fields and their families, and the policy's numbers. It reads no evidence field.
2. **The decision family minimum behind every panel decision.** Let `D` be the decision family minimum the bound policy sets for the role (4.2 rule 4), or 2 when it is silent.
   1. When the valid verdicts come from fewer than `D` families, the panel is undecided. A decision rests on all the valid verdicts it counts, so this rule keeps every panel decision on `D` families (P 9.2).
   2. An `accept` needs pass votes from `D` families or more.
   3. When any seat faulted, a panel `reject` needs fail votes from `D` families or more.
3. **Exact thresholds.** With fewer valid verdicts than the policy's minimum, the panel is undecided. Otherwise it accepts when the pass votes meet the accept fraction of the valid verdicts, the rubric's weighted score meets the pass threshold, and rule 2 holds; it rejects when the fail votes meet the reject fraction and rule 2 holds. Fractions are compared by cross-multiplication. Anything else, a tie included, is undecided.
4. **When the terms are silent, an undecided panel:**

   | Role | Default |
   | --- | --- |
   | Primary or fallback, an appeal adjudicator named | `escalate` |
   | Primary or fallback, no appeal adjudicator named | `escalate`; the default outcome follows (P 7.1 rule 6) |
   | Appeal adjudicator | No decision. It MUST NOT escalate (P 7.3). The default outcome applies when its window ends |


## 10. The judgment record

1. **Required fields.** The record MUST carry:
   1. its format version;
   2. the commitment ID, the attempt, the delivery hash, the adjudicator's account and the role;
   3. the seed;
   4. how the three facts were established (8.1), and whether each held, and when the terms name a judged view, the view's hash and size (4.1 rule 5);
   5. for each check, its ID, whether it is required and whether it passed;
   6. the screen's version and flag, if the policy screens;
   7. when a panel judged, the family minimum, the decision family minimum, the minimum number of valid verdicts and the accept and reject fractions it ran under, defaults included;
   8. for each seat, the entry ID, the family, the pinned model ID, the template hash, the input hash (7.5), whether it gave a valid verdict or why it faulted, its decision fields, and any cut or drop (7.3);
   9. the decision, the counts of pass, fail and valid verdicts, the families of the pass votes, the weighted score, and the reasons;
   10. the time of the decision.
2. **Canonical encoding.** The record is a body in the canonical encoding the binding names. Its hash is its body hash (P 5.5). A signature, a location or the hash itself travels beside the object, never inside it. The decision's `judgmentRecordHash` MUST equal the hash (P 9.5).
3. **No content in public.** The public part of the record MUST NOT carry delivered content or text a judge wrote. A check's detail, a screen signal's detail and any free text a judge wrote go into a sealed part, its key sealed to the buyer's encryption key (P 13) with the binding's key-sealing scheme (P 8.2), and MAY also be sealed to a key the seller names. The sealed part, or its hash, is in the record, so the record's hash covers it. No adjudicator holds a key to the sealed part.
4. **Reasons are structural.** The reasons in the public part name check IDs, seat IDs, counts and fault classes, never content.
5. **Who sees it.** The adjudicator MUST make the record available to both parties. It MAY publish the public part. A party MAY disclose the sealed part to anyone, such as a court; its hash proves it.

## 11. Deadlines and the default outcome

1. **A decision counts only on time.** An adjudicator MUST sign each decision with an expiry no later than its turn's deadline: `judgeBy` for the primary, `fallbackBy` for the fallback, the end of `appealDecideWindow` for the appeal adjudicator. A `cure` MUST also expire no later than `deliverBy`; if it is not applied by then, the adjudicator decides the delivery again, and the defect rejects (8.4; proposed). A cure notice is not a decision and has no expiry: after `deliverBy` the adjudicator decides the delivery again, and the defect rejects (8.7; proposed). It SHOULD sign early enough that settlement applies it before then.
2. **Silence passes the turn.** An adjudicator that is late, offline, or declines has no decision, and the deal moves on without it:

   | Absent | What follows |
   | --- | --- |
   | The primary | The fallback's turn after `judgeBy`, or the default outcome if no fallback is named |
   | The fallback | The default outcome after `fallbackBy` |
   | The appeal adjudicator | The default outcome when its window ends |
   | The seller, after a `cure` | The reclaim refunds the buyer after `deliverBy` (P 7.2) |
   | A model provider | Its seats fault; the panel decides on the rest or is undecided (9.4) |
   | The beacon | No seed for the fallback or the appeal adjudicator; their turn passes |

3. **No adjudicator can stop settlement.** Settlement makes each row hold (P 10). An adjudicator keeps it so by having no act but its signed decision (3.6) and signing none that expires after its turn (rule 1). An implementation SHOULD show each row with a test in which that actor refuses or vanishes and the deal still ends on its terms.

## 12. Private inference

1. An adjudicator MAY run its judges through a provider that keeps no prompts or outputs, in a trusted execution environment, or on models it runs itself.
2. Private inference changes no rule here. The judges stay pinned models, drawn from the bound registry, seated and counted under the bound policy's family minimums, under every defence in section 7.
3. A route that serves another developer's model, such as a gateway, MUST serve the pinned model ID itself, and the registry entry names the route.

## 13. Appeals and bonds (reserved)

1. This version has no party appeals and no adjudicator bonds. No party can appeal a decision; only an `escalate` reaches the appeal adjudicator.
2. A later version MAY add party appeals, bonds and negotiated dispute clauses. Terms that use them MUST carry them as a critical extension (P 6.9), so a party, the primary or settlement that does not run them refuses the deal before it is funded, and a fallback or appeal adjudicator declines its turn (3.4).

## 14. Conformance

An adjudicator conforms to this version when it meets every requirement below. It then meets the adjudicator's part of `hold.md` level L2 (P 12).

| # | Requirement | Rules |
| --- | --- | --- |
| C1 | Judges every role of a deal under the bound basis and no other; never substitutes a version | 3.1, 3.4, 4.4 |
| C2 | As primary, serves the policy and registry bodies, and states each role's family minimums and fractions, before it signs | 3.2 |
| C3 | Declines a deal it cannot run or whose policy is malformed, never substituting a version | 3.4, 3.5, 4.2 |
| C4 | Its policy pins every item in 4.2, and its hashes recompute | 4.2, 4.3 |
| C5 | Its registry has pinned IDs only, and one family for each developer | 4.3 |
| C6 | Runs no code from the deal; decides a failed required check without a judge | 5.2, 5.3 |
| C7 | Seats the panel by its selection function from the inputs 6.2 names, so anyone can recompute it | 6.2, 6.3 |
| C8 | Never draws again, calls a seat once, replaces no faulted seat, judges an attempt once per role | 6.4 |
| C9 | Keeps delivered content out of instruction positions, and gives judges no tools, network or secrets | 7.1, 7.2 |
| C10 | Abstains on output that fails the schema, with only the two evidence-field exceptions | 7.3, 7.4 |
| C11 | Records each seat's input hash | 7.5 |
| C12 | Establishes the three facts before any accept; treats a failed fact, an envelope that opens with none of its receiving keys, a ciphertext that fails its hash, or a ciphertext its store answers it does not hold as a defect; signs nothing only when it lost its key, its store does not answer, or, as the appeal adjudicator, it cannot open the work it was released | 8.1 to 8.4 |
| C13 | Discloses the content key only as 8.5 allows | 8.5 |
| C14 | Makes no panel decision on verdicts from fewer families than the bound decision family minimum, 2 when the policy is silent | 9.2 |
| C15 | Applies the defaults for an undecided panel; the appeal adjudicator never escalates | 9.4 |
| C16 | Writes every required record field, the parameters the panel ran under among them, hashes it in the binding's canonical encoding, keeps content out of the public part | 10.1 to 10.4 |
| C17 | Signs no decision that expires after its turn, and has no other act in a deal | 3.6, 11.1 |
| C18 | Decides `cure`, not `reject`, for a defect before `deliverBy` and within the cap; rejects a defect after; a `cure` expires by `deliverBy`, reveals no seed and names only the defect's class (proposed) | 6.1, 8.4, 11.1 |
| C19 | On a deployment that does not apply `cure`, signs a cure notice and no decision for a defect before `deliverBy` when its turn leaves its cure margin; the notice reveals no seed; rejects the defect after `deliverBy` (proposed) | 8.4, 8.7, 11.1 |
| C20 | Binds each receiving key to its account by its own signature, and signs no two deal keys for one commitment | 8.8 |

## 15. References

- [RFC2119] Bradner, S., "Key words for use in RFCs to Indicate Requirement Levels", BCP 14, RFC 2119, March 1997.
- [RFC8174] Leiba, B., "Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words", BCP 14, RFC 8174, May 2017.

## Appendix A. Crow's adjudicator today (informative)

This appendix is not part of the rules. It records what the reference adjudicator (https://github.com/crow-direct/crow) meets, read at commit `7eb06267` on 2026-12-05. **Measured** means read in that source; **inferred** means taken from its documents or decision records, not from running it. The implementation's own map of rules to code is the place this belongs once it settles.

**Meets:**

| Rule | How | Label |
| --- | --- | --- |
| 3.1, 4.4 | Every role reads the bound policy and registry by hash; a build keeps every released version and refuses one it does not carry (`apps/adjudicator/src/kept-policies.json`; ADR-0036) | Measured for the kept list, inferred for every refusal path |
| 4.2 rules 4, 5, 7, 8, 10 | The policy carries panel sizes, family and valid minimums per role, template hashes, `aggregationVersion`, integer fractions, `judgeTimeoutSec` and `providerPrivacy` (`spec/schemas/adjudicator.schema.json`) | Measured |
| 4.1 rule 5 | Pending crow branch `crow-1089-judged-view`: `select-1` views of JSON deliveries; intake checks the whole delivery's hash, then the checks, the screen and the panel read only the view, and the record's `intake.view` states its hash and size (`packages/judgment/src/view.ts`, `intake.ts`); the primary declines a view it cannot apply (`apps/adjudicator/src/service.ts`, `#viewProblem`) | Measured on that branch |
| 4.3 | The registry loader refuses an unpinned model ID, a duplicate ID or model, and hashes the canonical body (`packages/judgment/src/providers/registry.ts`) | Measured |
| 5.3, 5.4 | A failed required check rejects without a panel; an empty rubric with passing checks accepts (`docs/judgment-and-defenses.md`) | Inferred |
| 6.3 | `panel-1` above is a transcription of `selectPanel` (`packages/judgment/src/panel.ts`, `seededIndex` in `sample.ts`) | Measured |
| 6.1, P 7.3 rule 8 | Read at commit `5ea20dce` on 2026-12-09: the EVM binding's beacon seed is a transcription of `panelSeed` (`packages/core/src/state.ts`; `contracts/src/HoldbackTypes.sol`), and the round of `_fallbackRound` and `_escalationRound` (`contracts/src/HoldbackRules.sol`) | Measured |
| 8.8, P 8.7 | Read at commit `5ea20dce`: each adjudicator signs a `DealKey(commitmentId, adjudicator, encryptionPublicKey, issuedAt)` per deal (`packages/core/src/eip712.ts`); a seller that finds two seals to the registration key, its key for all deals (ADR-0059) | Measured for the type; inferred for the seller's choice |
| 6.4 | An attempt is never judged twice in one role (`apps/adjudicator/src/service.ts`, the held-draft check in `#judge`) | Measured |
| 7.1 | The template sits in the system message and the delivery in the user message (`packages/judgment/src/prompt.ts`; `apps/adjudicator/src/providers/live.ts`) | Measured |
| 7.2 | The live provider calls carry no tool definitions (`live.ts`) | Measured |
| 7.3, 7.4 | The two exceptions are ADR-0049 (`agg-5`) and ADR-0050 (`agg-6` and later); the canary is scanned first | Inferred |
| 7.5 | Each seat's `inputHash` covers the rendered system and user text (`prompt.ts`) | Measured |
| 8.3 | A lost deal key, a key store it cannot read, or a ciphertext the store cannot return: not judged, nothing signed (`service.ts`, `#lostDealKey`, `#judge`; `unreadable-delivery.test.ts`). Pending crow branch `t-981-cure-notice`: a store that answers it holds no such ciphertext becomes a defect (8.4 item 7), and only a store that does not answer passes the turn | Measured |
| 8.1, second fact | A plaintext that does not match its committed hash rejects (`mapIntakeError`, the default branch) | Measured |
| 9.2, with the default `D` of 2 | `agg-4` and later escalate when valid verdicts span one family and need two families' fails for a reject after a fault (ADR-0043). No released policy names a decision family minimum, so the default 2 applies, and the code's fixed 2 matches it | Inferred for the behaviour; measured for the constants (`packages/judgment/src/aggregate.ts`, `MIN_PASS_FAMILIES` and `MIN_DECISION_FAMILIES`) |
| 10.2, 10.3 | `sealJudgment` seals the details and free text to the parties' keys, then `recordHashOf` hashes the canonical record. It carries `recordHash`, `signature` and `recordUri` inside the object and drops them before hashing: the same hash as a wrapper, in another shape (`service.ts`; ADR-0058) | Measured |
| 11.1 | Each decision's `expiresAt` is the turn's deadline (`service.ts`, the decision builder) | Measured |
| 12 | `providerPrivacy` names the provider class; every released policy uses `standard` (`kept-policies.json`) | Measured |

**Does not meet yet:**

| Rule | Gap | Label |
| --- | --- | --- |
| 4.2 rule 1 | The deterministic check kinds sit beside the policy, outside `policyHash` (`adjudicator.schema.json`, `checkKinds`; ADR-0036 section 1) | Measured |
| 4.2 rule 6 | The policy names no output schema; the template pair and the aggregation version imply it (ADR-0050 section 4) | Measured |
| 8.4, after `deliverBy` | When it holds the matching key and the envelope still does not open, `mapIntakeError` maps `key_unwrap_failed` to `adjudicator_unavailable` and signs nothing. A fetched ciphertext that fails its hash maps to `invalid_state` and is retried (`service.ts`, `mapIntakeError`; `unreadable-delivery.test.ts`, the test of a store that returns other bytes). Both should reject after `deliverBy`. Pending crow branch `t-981-cure-notice`, which rejects both, and a missing envelope and a missing ciphertext, after `deliverBy` | Measured |
| 8.4, before `deliverBy`; 8.7 | No cure. The phase-one contract accepts only `accept`, `reject` and `escalate` (`contracts/src/HoldbackTypes.sol`, `isValidOutcome`) and takes one delivery, in Held only (`_acceptDelivery`). Pending crow branch `t-981-cure-notice`: a cure notice (8.7) for the defects of 8.4 items 1 to 4 and 7, with a cure margin of 60 seconds unless configured, not yet stated with its policy. A failed required check still rejects at any time, and the acceptance format has no cure cap | Measured |
| 8.1, third fact | At an accept the adjudicator seals the content key to the buyer afresh with a random ephemeral key (`service.ts` line 1048; `packages/core/src/crypto/envelope.ts`, `wrapKey`), and no code reads a `buyerSealedKeyHash` | Measured |
| 9.2 at the appeal | Under D27a, a dispute rule this version reserves (13.2) and Crow runs as a default, a flagged case at the appeal after an escalation rejects unless every seat passes; a timeout there can sign a reject that rests on one family's verdicts, or none (ADR-0043 section 4) | Inferred |
| 10.1 items 4, 6 | The record carries `plaintextHashVerified` and no result for the other two facts, and no screen version (`spec/schemas/judgment.schema.json`) | Measured |
| 4.2 rule 4, 9.2 | The decision family minimum is not a policy field. Aggregation fixes it at 2 in code (`packages/judgment/src/aggregate.ts` lines 6 and 7; the frozen copies in `kept/agg-3.ts` and `kept/agg-4.ts`), so a policy cannot set another value | Measured |
| 4.2 rule 4 | The policy schema refuses a family minimum below 2 for either role (`spec/schemas/adjudicator.schema.json`, `minFamilies` and `minFamiliesAppeal`, `minimum: 2`). It also sets floors this document does not: `panelSize` 3, `appealPanelSize` 5, `minValid` 2, `minValidAppeal` 3. The judgment package itself accepts a family minimum of 1 (`packages/judgment/src/terms.ts`, `validatePolicy`) | Measured |
| 4.2 rule 7 | `validateFraction` refuses an accept or reject fraction of one half or less as "not a strict majority" (`packages/judgment/src/terms.ts`), and does not check that the two sum to more than 1. Aggregation also requires more pass votes than fail votes to accept, and the reverse to reject (`aggregate.ts`, `acceptShare` and `rejectShare`), a tie rule the policy cannot set | Measured |
| 3.2, 10.1 item 7 | The policy body carries the family minimums and fractions, but no step states the defaults to the parties, and the record carries none of them (`spec/schemas/judgment.schema.json`) | Measured for the record; inferred for the serving step |
| 6.1 | One seed per deal; per-attempt seeds wait for the next contract version (`HoldbackRules.sol`; P 7.3 rule 6, proposed) | Inferred, from the implementation's map |
