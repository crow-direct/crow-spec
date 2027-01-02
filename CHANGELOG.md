# Changelog

The version of `hold.md` is `v0.5` followed by a four-digit counter, and those of `envelope.md`, `adjudication.md`, `vault.md` and `proof.md` are `v0.2` followed by one; each published change to a document adds one to its counter. Up to 2026-12-31 the documents were long: `hold.md`, named `protocol.md` up to v0.20015, was `v0.4` followed by a counter (`v0.2` up to v0.20020, `v0.3` for v0.30001), and `vault.md` and `adjudication.md` were `v0.1` followed by one. `appeals-and-bonds.md` is `v0.1` followed by a counter.

## v0.50001, envelope v0.20001, adjudication v0.20001, vault v0.20001 and proof v0.20001, 2026-12-31

The five protocol documents become short statements of laws, and `formal/` tests the laws (D155). No tag moves, and no implementation's pin changes.

- `hold.md`, `adjudication.md` and `vault.md`: each is now one to two pages: what the protocol is, who acts, its laws, and the cannots that keep each law. The long texts, v0.40003, v0.10014 and v0.10004, stay in the history at commit `651ac57`.
- `envelope.md` and `proof.md`: new, in the same form.
- `formal/`: new. For each protocol, a TLA+ model with one deliberately broken version for each cannot, and Lean proofs of the laws about one step. `formal/check.sh` runs every check.
- `README.md`, `CONTRIBUTING.md` and `SECURITY.md`: the five documents, the test rule and the new version lines. A report of a flaw names a cannot, not a section.
- `decisions/`: D155. D156 to D183, the decisions of the reviews of 2026-12-27 to 2026-12-30, entered on 2027-01-02. D184, of 2027-01-02: a new decision is one entry in the decision log, and no new record file is written.
- `lineage.md`, `standards.md` and `appeals-and-bonds.md`: unchanged. They cite sections of the long form.

## v0.40003, adjudication v0.10014 and appeals-and-bonds v0.10007, 2026-12-12

Wording only. No rule and no signed message changes.

- `hold.md`: the definition of the settlement program no longer says it is on chain. Where it runs is a binding's choice (section 11).
- `decisions/decisions-today.md`, D142: an accept can still race the default outcome (crow-direct/crow#1251).
- `adjudication.md` and `appeals-and-bonds.md`: only the lines that name the new versions. `README.md`, `lineage.md` and `standards.md` name v0.40003.

## v0.40002, adjudication v0.10013 and appeals-and-bonds v0.10006, 2026-12-12

After a return for cure, the buyer may accept the returned delivery only until `deliverBy` (D142, an amendment to ADR-0062). No signed message's fields change.

- `hold.md`: the step table and the rule after it in 7.2 set the deadline and say why. 7.2 also says a return for cure ends no earlier signature. 7.6 rule 2 no longer asks for a second signature of the seller over late work: its signature on the settlement names that delivery. It also says when late work is taken after a return, and that the seller's tool names the risk. 8.5 refuses an empty key.
- `adjudication.md` and `appeals-and-bonds.md`: only the lines that name the new versions. `README.md`, `lineage.md` and `standards.md` name v0.40002.

## v0.40001, adjudication v0.10012 and appeals-and-bonds v0.10005, 2026-12-12

A release needs the work to pass and the key the seller committed (D91, ADR-0046). The terms gain a signed field, `release`, so the first part of the version moves from `v0.3` to `v0.4` and the counter starts again, by Rafa's decision of 2026-12-12 ("Yes move to v0.4"). The document's version enters no signing domain: the next contracts carry the field in domain 0.9, and they are not deployed yet.

- `hold.md`: new rule 8.8 states the two release rules, the one case for `on_decision`, and what each step releases. Seed rules 5 and 6, 7.1 rule 1 and 8.3 to 8.6 point to it. Section 13 adds `release` to the terms, says when `buyerSealedKeyHash` is empty, and says settlement never reads `proofs`.
- `adjudication.md`: 8.1, 8.4 and 8.5 follow 8.8, and the record of a reject for a defect names the defect's class.
- `appeals-and-bonds.md`: only the lines that name the new versions. `README.md`, `lineage.md` and `standards.md` name v0.40001, and `CONTRIBUTING.md` the new first part.
- `decisions/`: D91 and ADR-0046 are decided. D141 defers the second fix of D85.

## v0.30001, adjudication v0.10011 and appeals-and-bonds v0.10004, 2026-12-12

A reject ends every accept and settlement signed before it (D140, an amendment to ADR-0048). Two signed messages gain a field, `afterReject`. A signed message's fields changed, so the first part of the version moves from `v0.2` to `v0.3` and the counter starts again, by Rafa's decision of 2026-12-12 ("Yes, v0.3"). The document's version enters no signing domain: the next contracts carry the field in domain 0.9, as planned, and they are not deployed yet.

- `hold.md`: section 1 names the new first part, 7.2 states the rule by the deal's state, 7.6 rule 1 names the field for a waiver, and section 13 adds `afterReject` to Accept and Settlement.
- `adjudication.md` and `appeals-and-bonds.md`: only the lines that name the new versions. `README.md`, `lineage.md` and `standards.md` name v0.30001, and `CONTRIBUTING.md` the new first part.

## v0.20020, adjudication v0.10010 and appeals-and-bonds v0.10003, 2026-12-11

Only the primary returns a delivery for cure, on its own turn in Delivered, before `deliverBy` (D138, the amendment to ADR-0062). It withdraws the cure from Escalated. No signed message's fields change, and the rules stay proposed until a deployment applies `cure`.

- `hold.md`: section 2, seed rule 12, the step table in 7.2, 7.3 rules 3 and 7, 8.4 and 9.1. Settlement refuses a `cure` from any other role or state, and a defect in Escalated rejects.
- `adjudication.md`: 8.4 rule 4 says what the appeal adjudicator does with a defect, and criterion C18 names the primary. The cure notice (8.7) does not change: settlement never sees it.
- `appeals-and-bonds.md`: the "Extends" line names the new versions. `README.md`, `lineage.md` and `standards.md` name v0.20020.

## v0.20019, adjudication v0.10009 and appeals-and-bonds v0.10002, 2026-12-11

The signing domain no longer carries this document's version (D137). It replaces the rule of one version number for both. No signed message's fields change, and the live deployment's domain version, 0.8, is now what the text allows.

- `hold.md`: section 1 says the document's version does not enter a signing domain, and each deployment states its own protocol version (section 14), which changes as section 5.3 requires. Section 13's `protocolVersion` points to section 14.
- `CONTRIBUTING.md`: the version rule says the same.
- `adjudication.md` and `appeals-and-bonds.md`: the "Refines" and "Extends" lines name the new versions. `README.md`, `lineage.md` and `standards.md` name v0.20019.

## appeals-and-bonds v0.10001 and adjudication v0.10008, 2026-12-10

A new reserved module holds the design of party appeals and adjudicator bonds (ADR-0072, D133). No rule of `hold.md` changes, no signed message's fields change, and the domain version stays `0.2`.

- `appeals-and-bonds.md` (new): who may appeal and when, the appeal message, the appeal bond and fee, the appeal adjudicator's decision, expiry and finality, the bond pool, the coverage gate, reservations, the overturn payout, the default compensation, backers, where the money goes, and the messages and events. It is written from the reference implementation's behaviour before ADR-0072 removed it, and lists twelve open points.
- `adjudication.md`: section 13 points to the module (rule 3).
- `README.md` and `CONTRIBUTING.md` name the module and its version rule.

## v0.20018 and adjudication v0.10007, 2026-12-10

The seller may cancel a deal before it delivers, and the buyer gets the price back at once (ADR-0073, D134; crow-direct/crow#1159). The rule is proposed: the phase-one contracts do not apply it, and a deployment says whether it does. A new message and a new fee end are added; no existing signed message's fields change, so the domain version stays `0.2`.

- `hold.md`: a new step, the seller's cancel: one seller signature, allowed only in Held before `deliverBy` and before any delivery, pays the price to the buyer's payment account, applied at most once (2, 7.2, 7.7).
- `hold.md`: the cancel's row in "Where the money goes". A cancel is its own fee end: a fee is paid there only when its ends name the cancel, and never the adjudicator's fee, so terms silent on it refund the whole hold (7.4, 7.5 rules 3 and 7).
- `hold.md`: a new `Cancelled` event, a new Cancel message, the EVM type and event, the cancel in L0, and a deployment parameter (6.10, 11.1, 12, 13, 14).
- `adjudication.md`: the "Refines" line names `hold.md` v0.20018. `README.md`, `lineage.md` and `standards.md` name v0.20018.

## v0.20017 and adjudication v0.10006, 2026-12-09

The adjudication follow-ups for `hold.md` and the EVM binding (crow-spec#18; ADR-0067, D126). No existing signed message's fields change; the domain version stays `0.2`.

- `hold.md`: an adjudicator's receiving key is bound by its own signature, a deal key for one commitment or a key for all its deals; never two deal keys for one commitment; a new Deal key message that settlement never reads (8.1, 8.7, 12, 13).
- `hold.md`: the beacon seed is a binding-named function of the commitment ID, the role, the attempt and the round's value; settlement fixes the round (7.3 rules 2, 3 and 8). The EVM binding names the encoding and adds `maxSubmissions` and `attempt` as `uint8` (11.1).
- `hold.md`: section 1 says how a document may refine this one; 8.4 binds an adjudicator that decides.
- `adjudication.md`: receiving keys in the key duties, the defects and the conformance list (2, 6.1, 8.3, 8.4, 8.5, 8.8, C12, C20); two Appendix A rows; the "Refines" line names `hold.md` v0.20017. `README.md`, `lineage.md` and `standards.md` name v0.20017.

## vault v0.10004, 2026-12-09

Fixes from a second review by another model family, Google's Gemini 4 Neon (crow-spec#17). No rule is renumbered; 7.5 gains item 5, and 4.5 is renamed.

- The EVM binding's Holdback counterparty also binds every fee recipient the terms name (11.1). A buyer message on an open commitment that changes the counterparty, the asset or the amount, such as a variation, passes the asset, state, per-payment and list checks for the new values; a raise needs a charge (8.5, 9.3, C16).
- The core names an exact-payment step, not a pull with a callback; ERC-3009 stays in the EVM binding. A key signature "verifies for" its signer (4.5, 7.1, 7.3, 8.2, 8.4.2, C10, C15, C36).
- The list budget is a parameter each vault fixes at creation, in place of 30,000 gas in the EVM binding; a child vault keeps its top vault's (4.6, 5.2, 11.1).
- Fees: a withdrawal, fill or return also leaves room for a payment authorized and not yet taken; anyone may have owed fees paid; a child vault keeps its top vault's rate and recipient (7.5, C21).
- A period change carries the old window's sum to the end of the new window current at the change, per asset (6.4.2, C23).
- The top principal's root power covers the top vault's root grant; a child vault's root is changed by authority strictly above it (seed rule 8, 5.4, I8, C17). A handover proposal cannot name the current principal (5.3, C18). No grant goes to the vault's own principal (6.2.4, C25).
- Child vaults: creation needs a live path; granting in a child vault checks the ancestor path; a fill is refused in an asset any ancestor grant has no caps for; a return lands whatever the creating grant's state; a child's money leaves by a charge, a fee or a return (6.2.2, 6.6, C20, C31).
- A slip lands at or before its deadline, never after (I6, C12).

## v0.20016, adjudication v0.10005 and vault v0.10003, 2026-12-09

- `protocol.md` is now `hold.md`, so the three documents are named by what they cover: `hold.md`, `adjudication.md` and `vault.md`. No rule and no signed message changes; the domain version stays `0.2` (crow-spec#15).
- `hold.md`: the "Canonical copy" line names this repository and the file's former name.
- `adjudication.md`: the "Refines" line and every citation name `hold.md` v0.20016.
- `vault.md`: section 1 names `hold.md`.
- The README presents the three documents together, with the scope and precedence of each. `CONTRIBUTING.md`, `SECURITY.md`, `lineage.md` and `standards.md` name `hold.md`. Decision records and changelog entries that cite `protocol.md` at a version up to v0.20015 keep that name: the file has it at those tags.

## adjudication v0.10004, 2026-12-09

- A cure notice (proposed): on a deployment that does not apply `cure`, a defect before `deliverBy` gets a signed judgment record with the decision `cure` and no decision message; nothing is paid or refunded on it, it reveals no seed, and the defect rejects after `deliverBy`. The adjudicator gives a notice only when its turn leaves its stated cure margin after `deliverBy` (2, 8.4, 8.7, 11.1, C19) (ADR-0066, D125).
- A store that answers it holds no ciphertext under the delivery's location is a defect (8.4 item 7); only a store that does not answer passes the turn (8.3 rule 2, C12). Closes crow-spec#16 on deployments without `cure` (ADR-0066, D125).
- An appeal adjudicator that cannot open the work with the key released to it signs nothing for that reason (8.3 case 3, C12): an escalating adjudicator may have wrapped that key (ADR-0066 decision 8).
- Appendix A: the 8.3 and 8.4 rows name the pending reference change.

## v0.20015 and adjudication v0.10003, 2026-12-05

- No safety floor (ADR-0064, D122). Seed rule 7 and section 9.2: the judging policy the terms bind sets how many model families the panel seats and a decision rests on, two each when it is silent; the judgment record states the numbers.
- Section 5.5: the body hash covers a canonical encoding the binding names. The EVM binding (11.1) keeps JSON canonicalised by RFC 8785, with keccak256.
- `adjudication.md`: the family minimum, a new decision family minimum and the accept and reject fractions are policy parameters, with defaults of 2, 2 and 2/3. The fractions sum to more than 1 in place of the one-half floor. The registry may hold one family. The primary states the parameters before it signs; the record carries them (10.1 item 7). The policy, registry, input hash and record use the binding's canonical encoding. Conformance C2, C3, C5, C14 and C16 and Appendix A updated.

## v0.20014 and adjudication v0.10002, 2026-12-05

- The seller's right to cure (proposed): a defect found before any judge is called, before `deliverBy`, gets the decision `cure`. The deal goes back to Held, and the seller may deliver again with the same attempt and seed until `deliverBy`. After `deliverBy`, a defect rejects. A panel's reject stays a verdict (seed rule 12; 7.2; 7.3 rule 7; `adjudication.md` 8.4) (ADR-0062, D120).
- The acceptance body may cap returns for cure, 0 included; without a cap there is none (7.1 rule 8; `adjudication.md` 4.1 rule 4).
- The buyer may accept a returned delivery in Held; a return earns no fee (7.2, 7.4).
- 7.3 rule 5 (proposed): a delivery's windows count from the later of `deliverBy` and the time it was posted.
- Section 14: a deployment states whether it applies `cure`. No signed field changes; the signing domain stays `0.2`.

## vault v0.10002, 2026-12-05

- A vault holds one or more assets, not one token: "asset" replaces "token" in the core, and the binding defines an asset's identifier. The top principal adds an asset by transaction; no asset leaves the set (5.1, 5.4, seed rules 1, 8 and 11).
- Caps, counters, refusals and fees are kept per asset; a charge names its asset, and a grant whose caps do not name an asset cannot spend it (6.1, 7, seed rule 2).
- Slips sign each asset beside its caps (8.3.9); the approval surface shows each asset by its whole identifier, with each cap beside it (8.6).
- EVM binding: assets are ERC-20 tokens with ERC-3009; the native coin is refused; the slip type's `Caps` carries an `AssetCaps[]` array. New invariant I9 and tests C32 to C36 (ADR-0063, D121).

## adjudication v0.10001, 2026-12-05

- New `adjudication.md`: what any adjudicator the parties name must do to interoperate, refining `protocol.md` sections 8.4 to 8.6 and 9. Its own version and tags (`adjudication-v0.1nnnn`). No change to `protocol.md` (ADR-0061, D119).

## vault v0.10001, 2026-12-05

- New `vault.md`: the Vault protocol, spend controls for agents, scoped to commerce controls and approvals. Its own version and tags (`vault-v0.1nnnn`). No change to `protocol.md` (ADR-0060, D118).

## v0.20013, 2026-12-04

- This repository holds the one canonical copy: the "Canonical copy" line names this document at the tag of its version, and implementations pin a tag instead of keeping a copy. No rule changes.
- Section 11.1 links to the published test vectors at a tag and states that the binding's structure-hash and signature vectors are not yet published.
- `sources.md` leaves this repository. Each implementation keeps its own map of where each rule comes from, beside its code; the README lists them.
- New `CONTRIBUTING.md`: comments by issue or Discussion, changes by pull request, BCP 14 wording, the version rule.

## v0.20012, 2026-11-30

- Judge programs become verifier programs, and the terms field `judge` becomes `verifier`: they verify decisions; adjudicators judge.
- Two kinds (7.3): a simple verifier for deals no panel can judge, whose primary commits to no seed, and a panel-draw verifier, which also proves each panel was drawn fairly, required when a panel may judge.

## v0.20011, 2026-11-30

- Protocol fees (7.5.6): every service, the settlement program and any judge program, declares a protocol fee fixed at deploy; it may be 0 with no recipient. Settlement refuses terms that omit a non-zero one.
- Judge programs (7.3): when the terms name adjudicators they also name a judge program that checks decisions; it holds no money and has no owner. Adds a `judge` field to the terms.
- Conformance levels reordered: L0 settle, L1 revisit, L2 judge.

## v0.20010, 2026-11-30

- EVM binding: funding by ERC-3009 or Permit2 through a funding adapter, each bound to one deal by the commitment ID. Permit2 lets any ERC-20 fund a deal. Authorizations anyone could submit to the token directly are refused.
- EVM binding: custody may be the settlement program itself. Parameters add the funding adapter and an optional Permit2 contract.
- `standards.md` adds Permit2; `sources.md` adds OPEN-23.

## v0.20009, 2026-11-30

- Late work (7.6.2): in Held, a waiver may name a delivery the seller signed but never posted, and release its committed key with the payment. A losing step reveals the key, so it goes through a private relay.
- Variation (7.6.3): in Held, new terms with the hold carried over; only a difference is funded or refunded. Adds a `Variation` message, a `Varied` event and a `Varied` final stage.
- The EVM binding drops the 9999 calendar limit: deadlines are `uint64` seconds.

## v0.20008, 2026-11-30

- Events: a public event log becomes primitive 13, and rule 6.10 lists one event per state change, replayable with the terms, append-only, carrying only accounts, hashes, amounts, stages and sealed keys.
- Field names avoid reserved words: `primaryAdjudicator`, `fallbackAdjudicator`, `appealAdjudicator`. The EVM binding uses section 13's names unchanged.
- `standards.md` adds off-chain event standards and a mapping from ERC-8183's job events.

## v0.20007, 2026-11-30

- Section 13 lists every signed message's fields, independent of any platform.
- Section 12 adds conformance levels: L0 settle, L1 judge, L2 revisit.
- Section 6 adds a robustness rule (ignore unknown fields when reading, refuse them when signing) and an extension rule (critical extensions are refused when unknown).
- One version number: the signing domain carries `v0.2`'s number, `0.2`.
- The document leaves draft only when two independent implementations interoperate.
- `sources.md` adds a note on interoperation with x402.
- Section 8.2: the work's encryption must be authenticated encryption secure by current industry standard, and each key's sealing scheme likewise; the binding names both and each delivery records them. The EVM binding names AES-256-GCM and the NaCl box.
- New `standards.md`: the external standards the core names, those the EVM binding names, and the reference implementation's choices.

- Seed rule 5 splits in two: rule 5, work is committed before it is judged; rule 6, the key must work. Later rules move up by one, to eleven.
- Section 8: the key must work. The buyer's sealed key is a deterministic function of the content key, committed in the signed delivery; before it accepts, the deciding adjudicator establishes, by opening the work or by a proof its policy accepts, that the key opens the work and matches the commitment; settlement releases only the committed key.
- Section 7.4: the buyer and the seller may together split the price as they agree; the fee column covers every fee, with the adjudicator's as one case.
- Adjudication is optional: the terms may name no adjudicator, or leave the fallback or appeal adjudicator unnamed. The default outcome becomes a term: the price to the buyer or to the seller, a refund if the terms are silent. The buyer may accept a delivery before any decision.
- Time is counted in the binding's unit: the escalation window must be above zero, and its smallest useful length is the platform's to state. Window fields get neutral names, `appealDecideWindow` and `rejectGraceWindow`.
- The content hash is any function secure by current industry standard, named by the binding and recorded in each delivery; the EVM binding uses SHA-256.
- Free agents: an agent may own itself and act for no one; settlement requires no person or company behind any account.
- Seed rule 11 (formerly 10): settlement honours a retry whenever the terms allow one, and the terms may allow none.

## v0.20006, 2026-11-30

- Seed rule 1: the terms change only by a change the buyer and the seller both sign (two of two). New section 7.6: a waiver, or an atomic replacement.
- Seller retries (proposed): a count above 1 needs a grace period; a redelivery is judged as a first delivery, under a seed fixed per attempt; the adjudicator's fee is paid once.

## v0.20005, 2026-11-30

- The hold is the price plus every fee the terms name, not only the adjudicator's. New section 7.5: each fee names its amount, recipient and the ends that pay it, and returns to the buyer otherwise. Fee recipients join the parties.

## v0.20004, 2026-11-30

- `protocol.md` stands alone: it cites only external standards and defines its own terms.
- New `sources.md`: each rule's source in the reference implementation, what that implementation runs today, and the open items.
- New `lineage.md`: each seed rule placed in the history of escrow, and what changes at machine speed.
- The terms list the grace period and the number of delivery attempts; the state after a reject is named `Rejected`.

## v0.20003, 2026-11-30

- The document carries its version at the top, and section 1 states the numbering rule.

## v0.20002, 2026-11-30

- VM-agnostic: section 4 names twelve primitives a settlement platform must provide; the EVM becomes binding 11.1, the reference.
- Seed rule 10: the terms set a grace period after a reject and a number of seller attempts.
- Precedence: this document takes precedence over every other part of the project.
- Two open items added: VM-neutral field lists for the signed structures (OPEN-7), and the adjudicator's single account (OPEN-8).

## v0.20001, 2026-11-30

- First draft of `protocol.md`: ten seed rules, messages and encoding, the deal's terms and steps, the work's key, verification, neutrality, exclusions, parameters and open items.
- Describes the reference implementation at EIP-712 domain version 0.8, checked against schema v0.15.
