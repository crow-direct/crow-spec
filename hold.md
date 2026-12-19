# The Holdback Protocol: the seed

- **Version:** v0.40004
- **Status:** Draft, until section 1's rule for leaving draft is met.
- **Canonical copy:** this document, `hold.md`, in https://github.com/crow-direct/crow-spec, at the tag named by its version. Up to v0.20015 it was named `protocol.md`. Implementations pin a tag; they keep no copy.

## Abstract

This is the minimum two agents need to trade work for money through an escrow that verifies the work. It has three parts: terms both sign, a hold no one controls alone, and a verdict from adjudicators the parties chose. It assumes no particular virtual machine or chain: section 5 names the primitives a settlement platform must provide, and a binding maps them onto one platform (section 11). Every implementation wraps around this document: settlement programs, APIs, agent pages and websites. An implementation MAY add features. A feature MUST NOT break a rule in this document.

This document stands alone. It depends on no other document except the external standards in section 15.

## 1. Conventions

The key words "MUST", "MUST NOT", "REQUIRED", "SHALL", "SHALL NOT", "SHOULD", "SHOULD NOT", "RECOMMENDED", "NOT RECOMMENDED", "MAY", and "OPTIONAL" in this document are to be interpreted as described in BCP 14 [RFC2119] [RFC8174] when, and only when, they appear in all capitals, as shown here.

- **Precedence.** This document is the one protocol definition. Bindings, schemas, settlement programs, APIs and websites derive from it. A part that contradicts it is a defect in that part. Where this document states no shape, an implementation chooses one that keeps every rule here.
- **Refining documents.** A document MAY refine sections of this one, such as `adjudication.md` in this repository for sections 8.4 to 8.6 and 9. It names the sections it refines and the version of this document it was checked against, and keeps every rule here. Where it seems to contradict this document, this document holds and the refining document has a defect. This document reads nothing from a refining document.
- **VM-agnostic.** Sections 2 to 10, 12 and 13 hold for any virtual machine. Platform-specific choices, such as a signature scheme, a hash function or an integer width, belong to a binding (section 11). A binding MUST define every primitive in section 5 and MUST keep every rule in this document.
- **Version.** This document's version is `v0.4` followed by a four-digit counter. Every published change adds one to the counter. The `v0.4` part moves only by the editor's decision, and MUST move whenever a signed message's fields change. This version does not enter a signing domain, so a change to this document never invalidates a signature. Each deployment states the protocol version its domain carries (section 14), which changes as section 5.3 requires.
- **Proposed.** A rule marked "(proposed)" is not yet settled in this version and may change.
- **Leaving draft.** This document leaves draft status only when two implementations written independently of each other, for the same binding, pass that binding's test vectors and complete one deal with each other at every conformance level they claim (section 12).

## 2. Terms used

- **Agent:** software that signs as an account. It may act for a person or a company, or own itself and act for no one (a free agent). The protocol treats every agent alike: it asks who signs, never who stands behind the signer.
- **Account:** an identifier that signs, or authorizes by code, and holds a token (section 5).
- **Terms:** what the buyer and the seller sign: the work, the price, the deadlines, and the adjudicators if they choose adjudication.
- **Commitment ID:** the hash that names one set of terms.
- **Hold:** the price plus every fee the terms name, such as the adjudicator's fee or a protocol fee, locked by the settlement program.
- **Fee:** an amount the terms name beside the price, with the account that receives it and the ends of the deal that pay it.
- **Delivery:** the seller's encrypted work, its hashes and its escrowed key.
- **Adjudicator:** a service that judges a delivery against the terms and signs a decision.
- **Panel:** the set of language models that judge for an adjudicator. A judge is one model call; its output is a verdict.
- **Deterministic check:** a declarative test a machine evaluates without a model.
- **Settlement program:** the program that holds funds and applies these rules.
- **Relay:** anyone who submits a signed message for someone else, such as an operator node.
- **Default outcome:** what anyone may trigger when no decision comes in time: the price to the buyer or to the seller, as the terms name.
- **Defect (proposed):** a fault an adjudicator finds in a delivery before any judge is called: one of the three facts of 8.4 not established through the seller's fault, or a failed required deterministic check.
- **Cure (proposed):** a delivery that replaces one the primary returned for a defect (7.3 rule 7).
- **Cancel (proposed):** the seller's own step that ends a deal before any delivery and refunds the price, and every fee not paid at a cancel, to the buyer (7.7).

## 3. The parties

- **Buyer:** an agent with a signing account, and a payment account that funds the hold and receives every refund.
- **Seller:** an agent with a signing account, and a payout account that receives every payment.
- **Adjudicators (optional):** the buyer and the seller MAY name a primary, a fallback and an appeal adjudicator in the terms, or decline adjudication altogether. No one else assigns them. Each named adjudicator is one account, which signs its decisions and receives its fee.
- **Fee recipients:** accounts the terms name to receive a fee, such as the deciding adjudicator or a protocol fee's account. A fee recipient that is not a party or an adjudicator signs nothing and has no say in the deal.
- **Services:** the settlement program, and the verifier program a deal names when it names adjudicators (7.3). Each service declares a protocol fee (7.5).
- **Anyone:** may submit any signed message and trigger any timeout that is due.

A buyer, a seller or an adjudicator MAY be a free agent; settlement MUST NOT require a person or company behind any account. A party's two accounts MAY be the same account. Any account MAY be a program account, one that authorizes by its own code instead of a key.

No other party has a role. A relay, an operator node or a website is a convenience with no authority.

## 4. The seed rules

These are the non-negotiable rules. Each section after this one says how a deal meets them.

1. **Signed terms bind, and change only by both.** A deal exists only as terms both parties signed. The terms change only by a change the buyer and the seller both sign: two signatures of two. No adjudicator, relay, maintainer or single party can change them (7.6).
2. **Every state change is signed.** Each step is a domain-separated signature by the party entitled to it, or a timeout whose deadline has passed. A signature is valid whoever submits it.
3. **The hold is neutral.** Held funds sit in a settlement program with no owner, pause, freeze, blacklist or upgrade authority. No party, adjudicator, relay or maintainer acting alone can move them outside the terms.
4. **Every hold ends.** Each deadline has a timeout that anyone can trigger, so funds never stay held forever.
5. **Work is committed before it is judged.** The seller commits by hash to the work and to the key the buyer will receive, before anyone judges or pays. A delivery made before its buyer is known commits no key, and only terms that say so allow it (8.8).
6. **The key must work.** No payment to the seller releases any key but the committed one, and no adjudicator accepts work unless it has established that this key opens it. Where the delivery commits none (8.8), the key is one the deciding adjudicator made from the content key that opened the work. The buyer gets the key only with the payment (section 8).
7. **Verification, when chosen, is defended.** The parties choose whether an adjudicator judges the work. When one does: deterministic checks first, then a panel of pinned models, from as many model families as the terms set, with a seed no one can steer. Delivered content is data, never instructions. The protocol sets no minimum for a party's own protection: where judging needs a number, the terms set it, and a default applies only when they are silent (section 9).
8. **Settlement happens once.** Each deal settles exactly once, and pays only the accounts the terms name: the parties' accounts, the deciding adjudicator, if any, and the fee recipients.
9. **Money is exact.** Amounts are integers in base units; rates are integers. No floating point in money or in anything signed.
10. **No one is required.** Any single party, relay, adjudicator or model provider can refuse or vanish, and the deal still settles by its terms (section 10).
11. **A failed judgment can be revisited, as the terms say.** The terms set a grace period during which a reject holds the price, so the buyer can still accept or both can settle. The terms also set how many delivery attempts the seller has. Settlement MUST honour a retry whenever the terms allow one, and the terms MAY allow none. A grace period of 0 and one attempt are allowed values.
12. **A defect before `deliverBy` is a mistake, not a verdict (proposed).** When the primary finds a defect on its turn before `deliverBy`, it returns the delivery, and the seller MAY cure it until `deliverBy`. A cure uses no attempt and draws no new panel. After `deliverBy`, or once the primary has escalated, a defect rejects. A panel's reject is always a verdict. The terms MAY cap the number of returns, 0 included.

## 5. Primitives a platform provides

A settlement platform can host the protocol only if it provides each of these. A binding names how.

1. **Account.** An identifier that can sign, or authorize by code, and hold and receive the settlement token.
2. **Program-account authorization.** A way for settlement to ask a program account whether it authorized a message. Settlement MUST accept a key signature from a key account and the program's answer from a program account.
3. **Domain-separated typed signature.** A signature over a typed, structured message whose domain binds the protocol name `Holdback`, the protocol version, the network's identifier and the settlement program's identifier. A signature under one domain MUST NOT verify under another.
4. **Structure hash.** A collision-resistant hash of a typed message. The commitment ID and the delivery hash are structure hashes.
5. **Body hash.** A collision-resistant hash of a body's canonical encoding, for the bodies the terms bind by hash. The canonical encoding MUST give exactly one byte string for each body, so every implementation hashes the same body alike. The binding names the encoding and the hash function.
6. **Content hash.** A hash function for plaintext and ciphertext that is collision-resistant and secure by current industry standard. The binding names the function. Each delivery MUST record which function it used, so a later binding can move to a stronger one without changing this document.
7. **Funding authorization.** A message the payment account signs once that lets anyone move exactly the amount owed into the settlement program's custody: the hold, the price plus every fee, or for a variation the difference (7.6), so an agent never needs the platform's fee asset.
8. **Custody under program control.** The settlement program holds the token and alone moves it, by the rules in section 7.
9. **Clock.** A platform time, counted in whole units the binding names, that settlement compares deadlines against.
10. **Beacon verification.** A way for settlement to check a round of a public randomness beacon.
11. **Immutable programs.** A deployed settlement program that no account can change, pause or upgrade. A new version is a new deployment that parties opt into by signing under its domain.
12. **Permissionless submission.** Anyone can submit a transaction to the settlement program without a role granted by anyone.

13. **Public event log.** An append-only record of each step the settlement program takes, which anyone can read without permission and filter by commitment ID.

A platform that lacks one of these cannot host a conforming deployment.

## 6. Messages and encoding

1. A signer MUST build the typed message and the domain itself, never take them from a relay.
2. The protocol version in the domain MUST change whenever a signed structure changes, so an old signature never verifies under a new encoding.
3. Every message after the terms MUST name the commitment ID. A message about a delivery MUST also name the delivery's hash. Settlement MUST refuse a message that names another.
4. A message with an expiry MUST NOT be applied after it.
5. An amount MUST be a non-negative integer in base units, a decimal string beside a token identifier. A rate MUST be integer basis points (0 to 10000) or an integer fraction, compared by cross-multiplication. Applying a rate MUST create or destroy no unit.
6. Times and windows MUST be integers in the binding's time unit. A binding states its unit and the largest value each field can carry; a larger value is unrepresentable.
7. Settlement MUST refuse only what is malformed, unrepresentable or self-contradictory. It MUST NOT refuse a value because it is large or unusual.
8. **Robustness.** An implementation MUST ignore fields it does not know in anything it only reads, such as a state report or an event. It MUST NOT sign, and settlement MUST NOT accept, a message with a field it does not know.
9. **Extensions.** The terms MAY carry extensions. Each names an identifier, whether it is critical, and the hash of its body. A party, an adjudicator or settlement that does not implement a critical extension MUST refuse the deal before it is funded. A non-critical extension MAY be ignored by those that do not implement it. No extension may break a rule in this document.
10. **Events.** Settlement MUST record every state change in the public event log (5.13), so anyone can follow a deal without a relay:

    | Event | Recorded when | Carries |
    | --- | --- | --- |
    | Funded | The hold is funded | commitment ID, buyer, seller, the hold |
    | Delivered | A delivery is posted | commitment ID, attempt, delivery hash |
    | Decided | A decision is applied | commitment ID, adjudicator, role, outcome, judgment record hash, seed |
    | FallbackStarted | The fallback's turn begins | commitment ID |
    | Accepted | The buyer accepts | commitment ID, attempt |
    | Cancelled (proposed) | The seller cancels (7.7) | commitment ID, the cancel's structure hash |
    | KeyReleased | The buyer's key is released | commitment ID, the buyer's sealed key |
    | Paid | Tokens leave the hold | commitment ID, account, amount |
    | Varied | A variation moves the hold to new terms | the old commitment ID, the new commitment ID |
    | Closed | The deal reaches a final stage | commitment ID, the final stage |

    - Every event MUST carry the commitment ID.
    - Folding a deal's events in order, with its terms, MUST give the stage, the payments and the released key that settlement holds.
    - Events carry accounts, hashes, amounts, stages and sealed keys only, never identities or content.
    - A binding MAY add events and fields. It MUST NOT drop or rename one, in this version or a later one.
    - Readers MUST ignore event fields they do not know (6.8).

## 7. The deal

### 7.1 Terms

1. The terms MUST bind: the buyer's and the seller's signing accounts; the buyer's payment account and the seller's payout account; the body hashes of the work's description and of its acceptance criteria; the price and the token; the adjudicators they name, if any, with the hashes of their judging policy and model registry; the default outcome; the release rule (8.8); every fee (7.5); the deadlines; the grace period; the number of delivery attempts; any extensions (6.9); a nonce. Section 13 lists the fields.
2. The commitment ID MUST be the structure hash of the terms.
3. The deadlines MUST be strictly ordered: `offerExpiresAt < fundBy < deliverBy < judgeBy < fallbackBy`. The escalation window `appealDecideWindow` MUST be greater than zero, since a window of zero can never be decided. Its smallest useful value is whatever the platform can decide within; a binding MAY state it, and MUST NOT refuse a value only because it is short.
4. `rejectGraceWindow` is how long a reject holds the price, 0 or more, up to the largest value the binding can carry.
5. `maxSubmissions` is the number of delivery attempts, 1 or more. A count above 1 MUST come with a grace period above 0, since only a held reject leaves room for another attempt (proposed). A cure is not an attempt (7.3 rule 7).
6. **Adjudication is optional.** The terms MAY name no adjudicator; the deal then has no judgment, and ends by the buyer's accept, a change both parties sign (7.6) or the default outcome. When the terms name a primary, they MAY leave the fallback or the appeal adjudicator unnamed; an unnamed role's turn passes to the default outcome.
7. **The default outcome** sends the price to the buyer's payment account or to the seller's payout account, as the terms name. If the terms are silent, it is a refund to the buyer.
8. **The cure cap (proposed).** The acceptance criteria MAY cap how many times the deal's deliveries are returned for cure, at any count from 0. Without a cap, the seller may cure as often as it delivers before `deliverBy`.

### 7.2 Steps

| Step | Who signs | Allowed when | Result |
| --- | --- | --- | --- |
| Agree and fund | Seller (the terms), primary adjudicator (acceptance) if one is named, buyer (agreement), buyer's payment account (funding) | Before `offerExpiresAt` and `fundBy` | Held |
| Deliver | Seller | Held, before `deliverBy` | Delivered |
| Cancel (proposed) | Seller | Held, before `deliverBy`, no delivery posted (7.7) | Refunded |
| Accept | Buyer | Delivered, before any decision; or Held after a return, before `deliverBy` (proposed) | Released, with the key |
| Decide | The adjudicator whose turn it is (7.3) | Before its deadline | Released, Rejected or Escalated |
| Return for cure (proposed) | The primary, on its turn (7.3 rule 7) | Delivered, before `deliverBy` | Held |
| Reclaim | No one; a timeout | Held, after `deliverBy` | Refunded |
| Fallback takeover | No one; a timeout | Delivered, after `judgeBy`, a fallback named | The fallback's turn |
| Default outcome | No one; a timeout | Delivered after `judgeBy` with no fallback named or no adjudicator at all; after `fallbackBy`; or after an escalation's window | As the terms name: Refunded or Released |

After a reject:

| Step | Who signs | Allowed when | Result |
| --- | --- | --- | --- |
| Accept after a reject | Buyer | Rejected, before the grace period ends | Released, with the key |
| Settle together | Buyer and seller | Rejected, before the grace period ends | Settled |
| Redeliver (proposed) | Seller | Rejected, an attempt left, before the grace period ends | Delivered, judged as a first delivery (7.3) |
| Refund | No one; a timeout | Rejected, when the grace period ends | Refunded |

**A reject ends what was signed before it.** An accept and a settlement each say whether they apply after a reject (`afterReject`, section 13). Settlement MUST take one with `afterReject` only in Rejected, and one without it only in the other states where the step is allowed. So a message signed while the work was being judged never overrides the reject, and the parties sign a new one during the grace period if they still want it. Nor does a message signed for one delivery work on the next: once a delivery is posted both messages name its hash, and that hash covers the `attempt`, so it changes even when the seller sends the same bytes again.

**A return for cure ends nothing (proposed).** An accept or a settlement signed before the primary returned a delivery still applies to it: the buyer signed for that very delivery, by its hash. A buyer that does not want that signs with a short `expiresAt`.

With a grace period of 0, a reject refunds at once. `Released`, `Refunded`, `Settled` and `Varied` are final when written.

An accept names the latest posted delivery; in Held after a return, that is the returned one (proposed). Settlement MUST refuse that accept from `deliverBy`. From then on anyone may reclaim the hold, and an accept shows the buyer's key when it is sent, so a buyer could read the key, land the reclaim first, and keep both the work and the price. Both parties may still settle (7.6). A deal returned for cure and not delivered again ends by the reclaim after `deliverBy`.

### 7.3 Whose turn to decide

This section applies when the terms name adjudicators. The terms then also name a verifier program, which verifies each decision: whose turn it is, the outcome, and the policy and registry hashes. A verifier program does not judge; the adjudicator judges, by deterministic checks and, when they cannot decide, a panel. A verifier program holds no money, stores nothing about deals, and has no owner. Settlement checks the decision's deadline and the signature of the adjudicator the verifier program names, and moves the money. Both parties sign the verifier program's identity, so neither can change it.

A deal whose rubric a panel may judge MUST name a verifier program that also proves each panel was drawn fairly (a panel-draw verifier). A deal no panel can judge, such as one decided by deterministic checks alone, MAY name a simple verifier, which checks no seed; its primary commits to no seed.

1. The primary decides before `judgeBy`. When a panel may judge the deal, it MUST commit to its panel seed when it accepts the deal, and reveal it in its decision.
2. The fallback decides after the takeover, before `fallbackBy`. When a panel may judge, its seed MUST come from a public beacon round fixed by `judgeBy` plus the deployment's beacon margin (rule 8).
3. The primary or the fallback MAY escalate. The appeal adjudicator then decides `accept` or `reject` within `appealDecideWindow`, seeded, when a panel may judge, by the beacon round after the escalation (rule 8), and MUST NOT escalate again.
4. Settlement MUST check, through the verifier program, the seed where one is required, and that the decision's policy and registry hashes equal the terms'.
5. Every delivery is judged by the same adjudicators in the same order. Its windows count from the later of `deliverBy` and the time it was posted: a delivery posted before `deliverBy`, a cure among them, keeps `judgeBy` and `fallbackBy`; a redelivery after `deliverBy` moves both later by the time it was posted after `deliverBy` (proposed).
6. When a panel may judge, every attempt MUST have its own seed for each role, fixed before its delivery lands. The primary commits to all of them in its acceptance, for example as a hash chain whose k-th preimage is attempt k's seed, so revealing one reveals nothing about the next. A cure keeps its attempt's seed (proposed).
7. **Return for cure (proposed).** Before `deliverBy`, a primary that finds a defect on its turn decides `cure` and MUST NOT decide `reject`, unless the cure cap (7.1 rule 8) is reached or the deployment does not apply `cure` (section 14).
   - A `cure` MUST expire no later than `deliverBy`. It carries no key and no seed: no panel was drawn, so the attempt's seed stays secret.
   - **Only the primary cures, in Delivered.** Settlement MUST refuse a `cure` from any other role or in any other state. In Escalated a defect rejects: the escalation revealed the primary's seed and fixed the appeal adjudicator's round, so a seller that could deliver again would know its panel or draw a new one (ADR-0062, amendment). The fallback never could: its turn starts after `judgeBy`, which is later than `deliverBy`.
   - Settlement returns the deal to Held. The seller MAY deliver again before `deliverBy`, with the same `attempt`; that delivery is judged as the attempt's delivery.
   - The judgment record names the defect's class and never discloses the plaintext or the content key.
   - After `deliverBy`, a defect rejects (8.4, 9.1).
8. **The beacon seed.** The fallback's and the appeal adjudicator's seed is the binding's beacon-seed function of the commitment ID, the role, the attempt and the round's value, and of nothing else. Settlement fixes the round from the deal's times; no adjudicator chooses it:
   - the fallback's round is the first published strictly after the last time unit before `judgeBy`, as rule 5 sets it for the delivery, plus the beacon margin;
   - the appeal adjudicator's round is the first published strictly after the escalation's time plus the beacon margin.

### 7.4 Where the money goes

| End | Price to | Fees to |
| --- | --- | --- |
| `accept` | Seller's payout account | Each fee the terms pay at this end goes to its recipient; the adjudicator's fee goes to the deciding adjudicator. The rest return to the buyer's payment account |
| Accept after a reject | Seller's payout account | As at the reject, which already paid the fees earned there |
| `reject`, once final | Buyer's payment account | Each fee the terms pay at this end goes to its recipient; the adjudicator's fee goes to the deciding adjudicator. The rest return to the buyer's payment account |
| Accept by the buyer before any decision | Seller's payout account | Each fee the terms pay at this end goes to its recipient. The rest, the adjudicator's fee among them, return to the buyer's payment account |
| Reclaim | Buyer's payment account | Each fee the terms pay at this end goes to its recipient. The rest, the adjudicator's fee among them, return to the buyer's payment account |
| Cancel by the seller (7.7; proposed) | Buyer's payment account | Each fee the terms pay at a cancel goes to its recipient. The rest, the adjudicator's fee always among them, return to the buyer's payment account. Terms that pay no fee at a cancel return the whole hold to the buyer |
| Default outcome | As the terms name: the buyer's payment account or the seller's payout account | Each fee the terms pay at this end goes to its recipient. The rest, the adjudicator's fee among them, return to the buyer's payment account |
| Variation both parties sign (7.6) | Carried to the new deal; a larger new hold is funded by the buyer's payment account, a smaller one returns the difference to it | Carried with the hold; the old terms pay none |
| Waiver both parties sign (7.6) | Split as both agree between the buyer's payment account and the seller's payout account, any amount to each, summing to the price | Fees already earned stay earned; each other fee the terms pay at this end goes to its recipient; the rest return to the buyer's payment account |

At any point before the deal is final, the buyer and the seller may together split the price however they agree (7.6). Without both signatures the price goes whole to one side. A step one party signs alone moves the price only to the other party: the buyer's accept pays the seller, and the seller's cancel refunds the buyer (7.7). Every fee follows 7.5. An adjudicator that escalates, or returns a delivery for cure, earns nothing. Settlement MUST NOT pay any account the terms do not name.

### 7.5 Fees

1. The hold MUST be the price plus every fee the terms name. A fee outside the terms MUST NOT be taken from the hold.
2. Each fee MUST name its amount and token, its recipient account, and the ends of the deal at which it is paid. At every other end it returns to the buyer's payment account.
3. The adjudicator's fee, when the terms name an adjudicator, is one fee among them. Its terms are fixed by this document: it is paid once, to the adjudicator whose first accept or reject settles it, and returns to the buyer at a reclaim, a default, a cancel or a waiver before any decision. Later attempts move the price only (proposed).
4. A fee is fixed when the terms are signed. Only a change both parties sign (7.6) can add, raise or redirect it.
5. A fee MAY be 0.
6. **Protocol fees.** Every service MUST declare a protocol fee, fixed when it is deployed: a recipient account, a rate in basis points of the price, rounded up, and the ends at which it is paid. A protocol fee MAY be 0, and then MAY have no recipient. Settlement MUST refuse terms that do not carry, among their fees, each non-zero protocol fee of the services the deal uses: paid to its recipient, for at least its rate of the price, and at least at the ends it declares.
7. **A cancel is its own end (proposed).** A fee is paid at a cancel (7.7) only when its ends name the cancel; a fee paid at the reclaim is not paid at a cancel unless its ends name both. The adjudicator's fee is never paid at a cancel. A service that wants its protocol fee paid at a cancel declares the cancel among its ends (rule 6).

### 7.6 Changing the terms

The buyer and the seller may change a deal at any point before it is final, together and only together.

1. **Waiver.** Both sign a settlement that pays the price as they agree between the buyer's payment account and the seller's payout account, and says whether the buyer receives the work's key. It is allowed in Held, Delivered, FallbackJudging, Escalated and Rejected, with `afterReject` in Rejected only (7.2). The adjudicator's fee returns to the buyer unless an adjudicator has already earned it.
2. **Late work.** In Held, a waiver MAY name a delivery the seller signed but did not post, such as one that came after `deliverBy`. Both parties sign the settlement, and it names that delivery by its hash, so the seller's signature on the settlement is its signature for the delivery, and the step needs no other. When the step releases the key it MUST carry the delivery; settlement MUST check that the delivery has the hash both parties signed, and the only key it may release is the one that delivery committed (section 8). After a return for cure, settlement MUST take late work only from `deliverBy` and only with its key, so it never replaces a delivery the seller may still make (proposed). Once `deliverBy` has passed, anyone may also trigger the reclaim, and the first step applied wins, so a buyer who wants late work signs promptly. A step that loses the race still reveals the buyer's sealed key on a public platform: the buyer then has the key and the refund, and the seller nothing. The seller signs this step too, so it takes that risk knowingly, and its tool SHOULD say so before it signs. A party SHOULD submit a waiver that releases the key through a private relay where the platform offers one.
3. **Variation.** In Held, before any delivery, both sign a variation that names the deal and new terms between the same buyer and seller, with the same buyer payment account and token. Settlement closes the old deal as `Varied` and opens the new one with the hold carried over inside custody. If the new hold is larger, the buyer's payment account funds only the difference; if it is smaller, the difference returns to that account. The new terms need the primary adjudicator's acceptance if they name one. The old terms pay no fee.
4. **Replacement.** Both sign new terms, and in one atomic step the old hold is released to the buyer by a settlement both sign and the new hold is funded from it. Either both steps happen or neither does. The new terms have a new commitment ID, and need the primary adjudicator's acceptance if they name one. A binding that cannot make the two steps atomic MUST NOT offer a replacement; the parties then waive and sign new terms.
5. A change MUST carry both parties' signatures over the same content. Settlement MUST refuse a change with one signature.
6. A change MUST NOT pay any account that neither the old terms nor the new terms name, and MUST NOT take a fee an adjudicator has already earned.

### 7.7 The seller's cancel (proposed)

A seller that will not deliver may end the deal at once, on its own, by giving up its whole claim to the hold. A cancel changes no term. It is the mirror of the buyer's accept: each is one party giving up its own claim in favour of the other. These rules bind a deployment that applies the cancel (section 14); a settlement program that does not apply it refuses every cancel.

1. **One signature.** The seller signs a cancel (section 13). The cancel's `seller` field MUST equal the terms' `seller` account. Settlement MUST check the signature against that account (5.2) and MUST refuse a cancel that names or is signed by any other account. A cancel needs no signature from the buyer and no decision from an adjudicator.
2. **Before any delivery.** A cancel is allowed only in Held, before `deliverBy`, while no delivery has been posted under the terms: exactly while the seller could still make its first delivery. Settlement MUST refuse a cancel at any other time, such as after a delivery, after a return for cure, after a reject or after `deliverBy`. A binding MUST compare `deliverBy` the same way for a cancel as for a delivery, so that no time unit allows both a cancel and the reclaim.
3. **The price to the buyer.** A cancel MUST pay the whole price to the buyer's payment account. It pays each fee the terms pay at a cancel to that fee's recipient, and returns every other fee to the buyer's payment account (7.5 rule 7). It pays no other account and releases no key. The deal ends Refunded. When the terms pay no fee at a cancel, the buyer gets the whole hold back.
4. **Once.** A cancel ends the deal, so settlement applies at most one per deal. It MUST refuse a later cancel, or the same cancel submitted again, and change nothing. A relay given a cancel that the deal has already applied SHOULD answer with the deal's final stage, not an error.
5. **Races.** While a cancel is allowed, no reclaim and no default outcome can be due, and no decision or accept by the buyer can apply to a posted delivery, since none is posted. The other steps are a delivery, a waiver or variation both parties sign, and any step a binding lets carry a delivery that nobody posted, such as an adjudicator's decision or the buyer's accept that lands the delivery in the same step. The first step applied wins, and settlement refuses the rest.
   - **A cancel can overtake a step that carries an unposted delivery.** Then the carried step fails after its message has made public what it carries, such as the buyer's key and the adjudicator's seed, and the adjudicator is not paid for the work it judged. Anyone who holds a cancel the seller signed may land it first (rule 7). The seller gains nothing: it gives up the price either way.
   - **Post the delivery first.** In a binding with such a step, whoever relays a decision or an accept on a delivery nobody posted MUST first post that delivery and act on it only once it is posted. An adjudicator SHOULD judge only a posted delivery. A posted delivery ends every cancel (rule 2). Settlement cannot check who posted first, so the binding states this rule, and a relay follows it.
6. **The record.** Settlement records the `Cancelled` event (6.10) before the payment; the event shows when the deal ended. The signed cancel shows who ended it and, if the seller gives one, why. The optional reason code is at most 32 bytes, such as the ASCII code `cannot-deliver`. Settlement does not read it and MUST NOT refuse a cancel for its value. The seller SHOULD NOT put the work's content or anyone's identity in it, since a public platform shows it to everyone. Whoever reads it MUST treat it as untrusted data, as delivered content (9.4).
7. **A signed cancel is a standing offer to refund.** Anyone who holds it may submit it until it expires, even after the seller changes its mind, and it wins if it lands before the seller's delivery. A seller SHOULD sign a cancel only to submit it at once, with a short expiry.
8. **Scope is the seller's own.** Settlement checks only the signature. A seller that limits what its agent or key may sign, such as an agent allowed to deliver but not to cancel, enforces that in its own key or account policy; no counterparty checks it, because the buyer signs nothing.

## 8. The work

1. The seller MUST encrypt the work under a fresh content key and deliver the ciphertext's location and content hash, the plaintext's content hash, and the content key sealed to each adjudicator the terms name, under that adjudicator's receiving key (rule 7).
2. **The encryption MUST be authenticated encryption secure by current industry standard**, and every key sealed to a recipient MUST use a sealing scheme secure by the same standard. The binding names both. Each delivery MUST record the cipher it used, and each sealed key MUST record its scheme, so a later binding can move to stronger ones without changing this document.
3. **The key sealed to the buyer MUST be a deterministic function** of the content key, the commitment ID and the buyer's encryption key, so that anyone who holds the content key can recompute it. The signed delivery MUST carry the hash of that sealed key, except as rule 8 allows. When the deal has no adjudicator, or its default outcome pays the seller, the delivery MUST also carry the sealed key itself, so settlement can release it without an adjudicator.
4. **Before it accepts, a deciding adjudicator MUST establish three facts:** the content key decrypts the ciphertext; the plaintext matches its committed hash; and the buyer's sealed key, recomputed from that same content key, matches the delivery's commitment. Where rule 8 lets the delivery commit no key, the first two facts are enough. It MAY establish them by opening the work itself, or by verifying a proof that shows them without the plaintext, such as a zero-knowledge proof of correct encryption, when its bound policy accepts that proof system. If any fact is not established, the key check fails like a failed required check: the decision is `reject`, or the primary's `cure` before `deliverBy` (7.3 rule 7; proposed). This binds an adjudicator that decides. One that cannot try the facts through no fault of the seller, such as one that lost the secret of its receiving key, decides nothing, and its turn passes (section 10).
5. **Settlement MUST release to the buyer only the sealed key the delivery committed.** A step that pays the price to the seller MUST carry that key, and settlement MUST refuse the step if it carries any other, or an empty one. Rule 8 states the one exception, for a delivery that commits none. An `accept` releases the key in the same step as the payment. Any other decision MUST NOT carry a key.
6. When the buyer accepts, or both parties waive with the key (7.6), the buyer's own signature stands for the key: settlement checks that it is the committed one, and nobody has checked that it opens the work. After a reject for a failed key check, the committed key is the one that failed, so paying then buys a key that does not open the work. The judgment record names that reason, and a buyer's tool SHOULD say so before the buyer signs. When a default outcome pays the seller, the terms the buyer signed stand for it; no one checks the key. The buyer SHOULD open the work first. The signed decision, the delivery's commitments and the judgment record are its evidence.
7. **Receiving keys.** An adjudicator's receiving key is bound to its account by its own signature: a deal key for one commitment (section 13), or a key it signs for all its deals.
   - An adjudicator MUST NOT sign two deal keys for one commitment.
   - The seller MUST seal only to a key the adjudicator's signature binds. It SHOULD seal to the deal key where one is published. Where it finds two deal keys for one commitment, it seals to the key for all deals, so no adjudicator can stop a delivery by signing two.
   - An escalation seals the content key to the appeal adjudicator's receiving key the same way.
   - Settlement never checks which key sealed an envelope. The signature shows whose fault an envelope that does not open is: the seller's, if it sealed to a key the adjudicator never signed; the adjudicator's, if it lost the secret of a key it signed.
   - An adjudicator that signed no receiving key cannot open the work, and its turn passes like an absent adjudicator's (section 10).
8. **The release rule.** The terms name one of two rules in `release` (section 13).
   - **`on_decision_and_key`** is the rule of this section: every delivery commits the buyer's sealed key. A delivery that commits none fails the key check (rule 4), and settlement MUST NOT release any key for it. An implementation's tools MUST write this rule for every delivery but a standing one.
   - **`on_decision`** is for one case only: a standing delivery, which the seller makes before it knows its buyer, so it cannot seal a key to that buyer. The tools MUST NOT write it for any other delivery, and MUST say plainly that the terms name it before a party signs. Settlement cannot tell a standing delivery from another one. What protects the buyer is its own signature on the terms.
   - **A key the delivery commits binds under either rule.** `on_decision` lets a delivery commit no key. It never lets a step replace one the delivery committed.
   - Terms that name no primary adjudicator, or whose default outcome pays the seller, MUST name `on_decision_and_key`: no adjudicator is certain to make the key.

   What settlement releases, by what the delivery commits:

   | Step | The delivery commits a key, under either rule | It commits none, under `on_decision` | It commits none, under `on_decision_and_key` |
   | --- | --- | --- | --- |
   | `accept` by an adjudicator | That key and no other | The key the adjudicator carries, which it MUST make by rule 3 | Refused |
   | Accept by the buyer | That key and no other | Refused: there is no key to release | Refused |
   | Settlement with `releaseKey` | That key and no other | Refused | Refused |
   | Settlement without `releaseKey` | No key | No key | No key |

## 9. Verification

This section applies when the terms name adjudicators.

1. **Checks first.** Declarative deterministic checks MUST run before any model. A failed required check rejects, or on the primary's turn before `deliverBy` returns the delivery for cure (7.3 rule 7; proposed). An adjudicator MUST NOT run code from the terms or the work.
2. **A defended panel.** What the checks cannot decide goes to a panel of pinned model IDs from the registry the terms bound. The judging policy the terms bind sets how many model families the panel seats and how many families' verdicts a decision must rest on; where it is silent, each is two. A decision MUST NOT rest on verdicts from fewer families than the policy sets. When a panel judged, the judgment record MUST state both numbers and the voting thresholds the decision ran under.
3. **No steering.** The panel MUST be a deterministic shuffle from the seed (7.3), and MUST NOT be drawn again because of its verdict.
4. **Untrusted content.** Delivered content MUST NOT reach a judge's system or instruction position. Judges MUST have no tools, network or secrets. A judge's output MUST match its policy's output schema, or the judge abstains.
5. **The terms only.** Judges check the work against the agreed terms, never the terms' fairness. The decision MUST carry the hash of the judgment record.

## 10. Neutrality

A single party MUST NOT be able to stop a valid deal from settling by its terms, or move held funds or the work's key outside them. So:

| If this refuses or vanishes | The deal still ends because |
| --- | --- |
| A relay, operator node or website | Anyone submits the signed message to the settlement program directly |
| The seller | Anyone reclaims after `deliverBy` |
| The buyer | Judgment and the default outcome need nothing from it |
| The primary adjudicator | The fallback takes over after `judgeBy`, or the default outcome applies if no fallback is named |
| Every adjudicator, or none named | Anyone triggers the default outcome the terms name |
| A model provider | Its seats abstain; the case escalates or falls back |
| The beacon | The decision is refused and the fallback or default applies |
| The maintainers | The settlement program is immutable; a new version is a new deployment parties opt into |

### 10.1 Never in the protocol

The protocol does not contain these at any version:

1. an owner, admin or upgrade authority over settlement;
2. custody by a card or fiat rail;
3. a required operator, API key or website;
4. code execution from terms or work;
5. unpinned models, or a panel drawn again for its verdict;
6. floating point in money or in signed data;
7. identities or content in settlement: it needs accounts, hashes and amounts only;
8. a judgment of whether terms are fair;
9. limits on what the parties may agree beyond what settlement can process;
10. a dependency on one virtual machine, chain or token.

## 11. Bindings

A binding maps section 5's primitives onto one platform, and names the canonical encoding section 5.5 requires and the cipher and the key-sealing scheme section 8 requires. It MUST publish test vectors for its structure hashes and signatures.

### 11.1 The EVM binding

| Primitive | EVM |
| --- | --- |
| Account | A 20-byte address |
| Program-account authorization | [ERC-1271] for an address with code; ECDSA over secp256k1 for one without |
| Typed signature and domain | [EIP-712], domain `{name: "Holdback", version, chainId, verifyingContract}`, where `verifyingContract` is the settlement program |
| Structure hash | EIP-712 `hashStruct` |
| Canonical encoding | JSON [RFC8259], canonicalised by the JSON Canonicalization Scheme [RFC8785] |
| Body hash | keccak256 of the canonical encoding's bytes; the same function serves wherever a rule hashes raw bytes with the body-hash function |
| Content hash | SHA-256 |
| Cipher for the work | AES-256-GCM |
| Key sealing | `x25519-xsalsa20poly1305` (X25519 key agreement with XSalsa20-Poly1305, the NaCl box) |
| Funding authorization | Either of two, each with the commitment ID as its nonce: [ERC-3009] `ReceiveWithAuthorization` from the payment account, received by the settlement program's funding adapter and forwarded to custody in the same call; or [Permit2] `permitWitnessTransferFrom`, with the funding adapter as spender and the witness `HoldbackFunding(bytes32 commitmentId)`, paid straight into custody. Permit2 lets any ERC-20 fund a deal, after the payment account approves Permit2 once. An authorization MUST NOT be one that anyone could submit to the token directly, such as ERC-3009 `TransferWithAuthorization`, because funds that arrive outside a deal have no exit |
| Custody | The settlement program itself, or an escrow contract whose only operator it is |
| Clock and widths | Block time in seconds; deadlines `uint64`, with no calendar limit of their own; `appealDecideWindow` and `rejectGraceWindow` in seconds, each at most 2^32 − 1; `maxSubmissions` and `attempt` `uint8`; amounts `uint256` |
| Field names | Section 13's names, unchanged, in every EIP-712 type string |
| Events | Solidity events in the contract's ABI, with the commitment ID as the first indexed topic. The settlement program's events are a deal's record; the token's own ERC-20 `Transfer` events are not part of it |
| Beacon | A threshold-signed public beacon verified on chain |
| Beacon seed (7.3 rule 8) | `keccak256(abi.encodePacked(commitmentId, role, attempt, value))`: `commitmentId` and the round's `value` as `bytes32`, `role` the UTF-8 string `fallback` or `appeal`, `attempt` a `uint8` |
| Immutability | No owner, role, pause, upgrade proxy, fallback or receive function |
| Cancel (7.7; proposed) | No new primitive. The EIP-712 type is `Cancel(bytes32 commitmentId,address seller,bytes32 reasonCode,bytes32 nonce,uint64 expiresAt)`, under the deal's domain; an empty `reasonCode` is 32 zero bytes, and a shorter code is right-padded with zero bytes. The event is `Cancelled(bytes32 indexed commitmentId, bytes32 cancelHash)`, followed by `Paid` and `Closed` as at a reclaim |

Test vectors: https://github.com/rafaeldavid/crow/tree/stable-2026-12-04/spec/test-vectors. They do not yet include the vectors for this binding's structure hashes and signatures that section 11 requires.

### 11.2 Other platforms

A binding for another virtual machine is written as its own document, maps every primitive and ships test vectors. It changes nothing in sections 2 to 10, 12 and 13.

## 12. Conformance levels

Each level contains the one before. An implementation states the highest level it meets, for each role it plays.

| Level | What it adds | Sections |
| --- | --- | --- |
| L0, settle | Terms, the hold, delivery with the committed key, the buyer's accept, the seller's cancel where the deployment applies it (proposed; section 14), the default outcome, changes both parties sign, every timeout. No adjudicator | 3 to 8, 10, 13 |
| L1, revisit | The grace period after a reject and seller retries | adds rule 11 and 7.1 rules 4 and 5 |
| L2, judge | Named adjudicators, a verifier program, decisions, the fallback, escalation, defended verification, the adjudicator's key check and receiving keys | adds 7.3, 8.4, 8.7, 9 |

A deal's terms can be settled only by a deployment at or above the level the terms need: L2 if they name adjudicators; otherwise L1 if they set a grace period or more than one attempt; otherwise L0.

## 13. Message fields

These are the signed messages, by field, independent of any platform. Types: **account**, **hash** (a structure, body or content hash, as section 5 names), **amount** (a token identifier and an integer of base units), **time** and **window** (integers in the binding's time unit), **count** (an integer, 1 or more), **bytes**, **text** and the listed choices. "Optional" fields may be empty; a binding encodes empty values so that empty and present never collide. A binding MAY add fields that no rule here reads; it MUST NOT drop or change one. Field names avoid words reserved in common contract languages, so a binding uses them unchanged.

**Terms** (signed by the seller as the offer; its structure hash is the commitment ID):

| Field | Type |
| --- | --- |
| `protocolVersion` | text, the domain version the deployment publishes (section 14) |
| `buyer`, `seller` | account, the signing accounts |
| `buyerPayment`, `sellerPayout` | account |
| `deliverableHash`, `acceptanceHash` | hash, body hashes |
| `price` | amount |
| `primaryAdjudicator`, `fallbackAdjudicator`, `appealAdjudicator` | account, each optional |
| `verifier` | account, the verifier program (7.3); required when `primaryAdjudicator` is named, otherwise empty |
| `policyHash`, `registryHash` | hash, required when `primaryAdjudicator` is named |
| `fees` | list of { `recipient`: account, or the deciding adjudicator; `amount`: amount; `paidAt`: a set of ends } |
| `defaultOutcome` | `buyer` or `seller` |
| `release` | `on_decision_and_key` or `on_decision` (8.8) |
| `offerExpiresAt`, `fundBy`, `deliverBy`, `judgeBy`, `fallbackBy` | time |
| `appealDecideWindow`, `rejectGraceWindow` | window |
| `maxSubmissions` | count |
| `buyerEncryptionKey` | bytes |
| `extensions` | list of { `id`: text; `critical`: yes or no; `bodyHash`: hash }, optional |
| `nonce` | bytes, unique per terms |
| `createdAt` | time |

**Acceptance** (signed by the primary adjudicator): `commitmentId` (hash), `adjudicator` (account), `seedCommitment` (hash: the end of the per-attempt seed chain, 7.3), `policyHash`, `registryHash` (hash), `fee` (amount), `nonce` (bytes), `expiresAt` (time).

**Deal key** (signed by an adjudicator the terms name, in any role; settlement never reads it): `commitmentId` (hash), `adjudicator` (account), `encryptionPublicKey` (bytes, a public key for the binding's key-sealing scheme), `issuedAt` (time). See 8.7.

**Agreement** (signed by the buyer): `commitmentId` (hash), `buyer` (account), `nonce` (bytes), `expiresAt` (time).

**Funding authorization** (signed by the buyer's payment account): defined by the binding. It MUST bind the payer, the custody program as recipient, the exact amount owed (the hold, or a variation's difference), a validity window and a nonce unique to the commitment.

**Delivery** (signed by the seller): `commitmentId` (hash), `attempt` (count), `ciphertextLocation` (text), `ciphertextHash` (hash), `ciphertextSize` (count), `cipher` (text, the authenticated-encryption cipher, 8.2), `plaintextHash` (hash), `plaintextType` (text), `hashFunction` (text, the content-hash function used), `adjudicatorKeys` (list of { `recipient`: account; `scheme`: text; `ciphertext`: bytes }), `buyerSealedKeyHash` (hash; empty only for a delivery that commits no key, 8.8), `buyerSealedKey` ({ `scheme`: text; `ciphertext`: bytes }, required by 8.3 when no adjudicator acts or the default pays the seller), `proofs` (list of bytes, optional, for proofs of correct encryption; a binding signs the list as one hash, and settlement never reads it, so its length cannot block a step), `submittedAt` (time).

**Decision** (signed by the adjudicator whose turn it is): `commitmentId` (hash), `attempt` (count), `deliveryHash` (hash), `adjudicator` (account), `role` (`primary`, `fallback` or `appeal`), `outcome` (`accept`, `reject`, `escalate`, or `cure`, proposed), `seed` (bytes), `policyHash`, `registryHash` (hash), `judgmentRecordHash` (hash), `buyerKey` (bytes, on `accept` only), `escalationKeys` (list as in `adjudicatorKeys`, on `escalate` only), `beacon` ({ `round`: count; `value`: bytes; `proof`: bytes }, for the fallback and the appeal adjudicator), `nonce` (bytes), `expiresAt` (time).

**Accept** (signed by the buyer, before any decision or after a reject): `commitmentId` (hash), `buyer` (account), `attempt` (count), `deliveryHash` (hash), `afterReject` (yes or no), `nonce` (bytes), `expiresAt` (time).

**Cancel** (signed by the seller, before any delivery; proposed): `commitmentId` (hash), `seller` (account), `reasonCode` (bytes, at most 32, optional), `nonce` (bytes), `expiresAt` (time). See 7.7.

**Settlement** (the waiver; buyer and seller sign the same fields): `commitmentId` (hash), `deliveryHash` (hash: the posted delivery's, a late delivery's in Held (7.6), or empty before any delivery), `payouts` (list of { `account`; `amount` }, summing to the price), `releaseKey` (yes or no), `afterReject` (yes or no), `nonce` (bytes), `expiresAt` (time).

**Variation** (buyer and seller sign the same fields): `commitmentId` (hash, the deal varied), `nextCommitmentId` (hash, the new terms' commitment ID), `nonce` (bytes), `expiresAt` (time). The step also carries the new terms with the seller's signature, the buyer's agreement, the primary's acceptance if one is named, and a funding authorization when the new hold is larger.

A **replacement** is a settlement and new terms, applied atomically (7.6); it adds no message. A **retry** is a delivery whose `attempt` is the last plus 1. A **cure** is a delivery whose `attempt` is the returned delivery's (proposed).

## 14. Parameters

Each deployment fixes these, and publishes them in its deployment record:

- the binding and the network identifier;
- the protocol version in the signing domain;
- the settlement program, the custody program, the funding adapter and the token;
- the Permit2 contract, if the deployment accepts Permit2;
- the beacon, the beacon margin and the custody expiry margin;
- whether its settlement program applies a `cure` decision (7.3 rule 7), while that rule is proposed;
- whether its settlement program applies the seller's cancel (7.7), while that rule is proposed.

The judge registry and policy are bound per deal, by hash.

## 15. References

- [RFC2119] Bradner, S., "Key words for use in RFCs to Indicate Requirement Levels", BCP 14, RFC 2119, March 1997.
- [RFC8174] Leiba, B., "Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words", BCP 14, RFC 8174, May 2017, https://www.rfc-editor.org/info/rfc8174/.
- [RFC8259] Bray, T., Ed., "The JavaScript Object Notation (JSON) Data Interchange Format", STD 90, RFC 8259, December 2017.
- [RFC8785] Rundgren, A., Jordan, B., Erdtman, S., "JSON Canonicalization Scheme (JCS)", RFC 8785, June 2020.
- [EIP-712] "Typed structured data hashing and signing".
- [ERC-1271] "Standard Signature Validation Method for Contracts".
- [ERC-3009] "Transfer With Authorization".
- [Permit2] Uniswap Labs, "Permit2", signature transfers with a witness, https://github.com/Uniswap/permit2.
