# The Vault Protocol: spend controls for agents

- **Version:** v0.10003
- **Status:** Draft, until section 1's rule for leaving draft is met.
- **Canonical copy:** this document, in https://github.com/crow-direct/crow-spec, at the tag `vault-` followed by its version, such as `vault-v0.10001`. Implementations pin a tag; they keep no copy.

## Abstract

This is the minimum an account needs to hold a principal's money and let agents commit it only within limits the principal set. It has three parts: a vault that holds one or more assets, a tree of grants that cap what each agent may commit in each asset, and venue modules through which a vault pays. Every payment is checked against every grant above the agent, in the same step that moves the money. Only the principal, by its own transaction, takes money out, adds an asset, enables a venue or raises a limit at the top.

The scope is commerce controls and approvals: who may commit how much, to whom, and how a change is approved. It assumes no particular virtual machine: section 4 names the primitives a platform must provide, and a binding maps them onto one (section 11). An implementation MAY add features. A feature MUST NOT break a rule in this document. Crow Vault is the product that runs on it.

This document stands alone. It depends on no other document except the external standards in section 13. It does not depend on the Holdback protocol (`protocol.md`); a Holdback deployment is one venue a vault may pay.

## 1. Conventions

The key words "MUST", "MUST NOT", "REQUIRED", "SHALL", "SHALL NOT", "SHOULD", "SHOULD NOT", "RECOMMENDED", "NOT RECOMMENDED", "MAY", and "OPTIONAL" in this document are to be interpreted as described in BCP 14 [RFC2119] [RFC8174] when, and only when, they appear in all capitals, as shown here.

- **Precedence.** This document is the one definition of the Vault protocol. Bindings, contracts, approval surfaces, APIs and websites derive from it. A part that contradicts it is a defect in that part.
- **VM-agnostic.** Sections 2 to 10 and 12 hold for any virtual machine. A binding (section 11) MUST define every primitive in section 4 and MUST keep every rule here.
- **Version.** This document's version is `v0.1` followed by a four-digit counter. Every published change adds one to the counter. The `v0.1` part moves only by the editor's decision. The version does not enter a signing domain. A binding MUST change its domain version or its message types whenever a signed message's fields change, so an old signature never verifies under a new encoding.
- **Proposed.** A rule marked "(proposed)" is not yet settled in this version.
- **References.** A reference such as 6.2.3 names section 6.2, item 3.
- **Leaving draft.** This document leaves draft status when two implementations written independently of each other, for the same binding, each pass every test in section 12.

## 2. Terms used

- **Asset:** anything the platform can hold and move in exact integer base units, named by an identifier the binding defines (section 11).
- **Account:** an identifier that signs, or authorizes by code, and holds assets. A **key account** signs with a private key. A **program account** authorizes by its own code.
- **Vault:** a program account that holds one or more assets for one principal and applies these rules.
- **Principal:** the account a vault answers to. The principal of a top vault is the **top principal**.
- **Top vault, child vault:** a top vault has no parent. A child vault (section 6.6) is created under a grant of a parent vault.
- **Grant:** a capped power to commit a vault's money, held by one **controller** account. Each grant but the root names a parent grant. The **root grant** belongs to the principal and has no parent.
- **Path:** a grant, its parent, and so on up to the root of its vault. For a child vault, the **ancestor path** is the parent grant's path in the parent vault, and so on through every ancestor vault.
- **Open, closed:** a grant is open until it is closed. A commitment is open from its charge until its module ends it.
- **Authority over a grant:** controlling it, or having authority strictly above it.
- **Authority strictly above a grant:** controlling an open grant higher on its path in its own vault; or, in a child vault, having authority strictly above the parent grant in the parent vault; or being the top principal. So a child vault's principal, who controls the parent grant, is never strictly above the child's root.
- **Standing:** an account has standing in a vault when it controls a grant there or is its top principal.
- **Caps:** a grant's limits (section 6.1): per asset, `perPayment`, `perPeriod`, `total` and `maxOpen`; once for all assets, `period`, `expiresAt`, `mayDelegate` and `list`.
- **List:** a program a grant names that says whether the grant may pay a counterparty.
- **Counterparty:** an identifier a module reports for a payment, standing for every account the venue can pay that money to.
- **Venue:** a program that receives a vault's payment and pays it on by its own rules, such as an escrow.
- **Module:** a program the top principal enabled to have the vault pay one venue. Each module has one **payee**, the account the vault pays.
- **Charge:** the step in which a module asks the vault to pay for a controller's grant (section 7).
- **Commitment:** one payment a module opened, named by the venue's own identifier, open until the module ends it.
- **Slip:** a grant signed off chain and submitted by anyone (section 8.3).
- **Approver:** an account that approves a change: the top principal, or a controller acting on grants below it.
- **Approval surface:** software that shows an approver a change before the approver signs it or sends it.
- **Live path:** a path on which every grant is open, unpaused and unexpired.
- **Stop:** a pause or a close of a grant.
- **Fill, return:** a fill moves money from a parent vault into a child vault; a return moves it back.
- **Handover:** the change of a top vault's principal (5.3).
- **Fee:** an amount a deployment may owe on each charge to a recipient fixed at creation (7.5).
- **Digest:** the hash a signer signs, as the binding computes it.
- **Buyer message:** a message a venue asks its buyer to sign, such as an agreement to a deal.
- **Relay:** anyone who submits a signed message or a transaction for someone else.

## 3. The seed rules

These are the non-negotiable rules. Each section after this one says how a vault meets them.

1. **Money leaves only by its routes.** A vault's money, in every asset, leaves only by the top principal's withdrawal, a charge to an enabled module's payee, a fill of a child vault, a child's return to its parent, or a fee to the recipient fixed at creation (section 7.5).
2. **A grant never widens its parent, in any asset.** Every charge is checked against every grant on its path, and against its ancestor path, at the levels section 7.2 names, in the charge's asset. What a controller may commit in an asset is the tightest of those limits, and nothing if any of those grants has no caps for that asset.
3. **No one widens, resumes or reopens their own grant.** Only authority strictly above a grant raises its caps or lifts its pause. A closed grant stays closed.
4. **A stop by authority always lands.** No one below a grant can prevent its pause, its close or a narrowing of its caps, and the next charge sees it at the levels section 7.2 names.
5. **Checks and money move in one atomic step.** A charge checks every rule and authorizes exactly one payment of exactly the charged amount, in one indivisible step. Any refusal undoes the whole step and counts nothing.
6. **Every signed grant is bound and used once.** A slip names its vault, its network, its message type and its signer, expires, and lands at most once.
7. **A signature counts only for its signer.** A key's signature never counts for another account with standing in the vault, and a program account's answer counts only for that account.
8. **Root powers belong to the principal, by transaction.** Only the top principal withdraws, adds assets, enables modules, hands the vault over and changes the top vault's root grant, and it does these only by sending a transaction.
9. **No admin.** No account has power over a vault except its principal and those the principal's grants and enabled modules give power. No one can upgrade, pause or change a vault's code. Whoever creates or deploys a vault gets no role in it.
10. **Committed money is out of the vault's reach.** Once a venue holds a payment, the vault, its principal and its agents cannot move it. It comes back only by the venue's own rules.
11. **Money is exact.** Each amount is an integer in its asset's base units, and these rules never add or compare amounts in different assets. Rates are integers. No floating point.

## 4. Primitives a platform provides

1. **Account.** An identifier that signs or authorizes by code, and holds and receives assets.
2. **Program-account authorization.** A way to ask a program account whether it authorized a digest, and get a yes or a no.
3. **Domain-separated typed signature.** A signature over a typed message whose domain binds a protocol name, a domain version, the network's identifier and the vault's identifier. A signature under one domain MUST NOT verify under another.
4. **Atomic transaction.** A sequence of steps that lands whole or not at all.
5. **Exact-payment step.** A way for the vault to move, or to authorize its named recipient to move, exactly one payment of one asset, of an exact amount, to that recipient, inside one atomic transaction and usable in no other. On a platform where an asset pulls a payment and asks the payer, the authorization holds for one transaction only.
6. **Read-only call with a fixed budget.** A call to another program that cannot change state and runs with a fixed resource budget, such as gas. The vault fixes the budget for its lists (6.5) when it is created.
7. **Clock.** A platform time in whole units the binding names.
8. **Immutable programs.** Deployed code that no account can change, pause or upgrade.
9. **Public event log.** An append-only record of each step a vault takes, which anyone can read.
10. **An honest asset.** An asset, named by an identifier the binding defines, whose balances change only by transfers: no fee on transfer, no rebasing, no hooks that run the receiver's code, and a balance query that tells the truth.

## 5. The vault and its principal

1. **One or more assets, one principal.** A vault holds a set of assets and has exactly one principal at all times.
   - Creating a top vault MUST name at least one asset. A child vault's set is its top vault's (6.6.6). The set grows only when the top principal adds an asset (5.4), and an asset MUST NOT leave the set, so the vault never drops an asset that holds a balance or an open commitment.
   - A vault MUST refuse an asset the binding does not admit. Adding an asset already in the set changes nothing.
   - When an asset joins a top vault's set, at creation or later, the root grant of the top vault and of each of its child vaults gets no limits for it, and no other grant gets caps for it.
   - Adding an asset trusts it to keep 4.10. A principal SHOULD add only assets it has reviewed.
2. **Creation.** Anyone MAY create a vault for any principal. Creation and initialization MUST happen in one atomic step, and a vault MUST NOT be initialized twice. The creator and the deployer of the vault's code MUST get no role. At creation the root grant goes to the principal with no limits in each asset of the set, and the vault fixes its list budget (4.6), which never changes. A child vault's list budget is its top vault's.
3. **Handover.** The top principal MAY propose a new principal, and MAY replace or clear the proposal. A proposal MUST NOT name the current principal. The proposed account becomes principal only by accepting, by transaction. On acceptance:
   - the previous principal MUST lose every power in the vault, and MUST NOT later receive a slip there (8.3);
   - any grant the new principal held MUST close, so no agent can block a handover by giving the proposed account a grant first;
   - the new principal controls the root grant.
4. **Root powers.** Only the top principal MAY, and only by transaction:
   - withdraw any amount of any balance the vault holds, in an asset of its set or not, to any account;
   - add an asset to the vault's set (5.1);
   - enable a module with its payee, change the payee, or disable the module;
   - propose a handover;
   - change the top vault's root grant's caps or lift its pause. A child vault's root grant is changed, like any other grant, by authority strictly above it (6.4).
5. **No signature for root powers.** A vault MUST NOT accept a signed message, from any signer, in place of the transactions in 5.4.
6. **No reach into a venue.** A vault MUST NOT offer any function that moves money a venue holds. It MAY call a venue's payer-only step that returns money to the vault, such as an escrow's reclaim after its expiry.
7. **A public record.** A vault MUST record every state change in the public event log (4.9). Every change an approver makes MUST be attributable from the log to the account that made it.

## 6. Grants

### 6.1 What a grant holds

| Field | Kept | Meaning |
| --- | --- | --- |
| `parent` | Once | The parent grant; none for the root |
| `controller` | Once | The one account that controls the grant |
| `perPayment` | Per asset | The most one payment in that asset, with its fee, may be |
| `perPeriod` | Per asset | The most the payments in that asset of one period may add up to |
| `total` | Per asset | The most the grant may ever commit in that asset, fees and child-vault fills included |
| `maxOpen` | Per asset | How many commitments in that asset may be open at once |
| `period` | Once | A period's length in clock units, more than 0. A period is `floor(now / period)` |
| `expiresAt` | Once | The first instant at which the grant pays nothing; empty for no expiry |
| `mayDelegate` | Once | Whether anyone at or below the grant may delegate (6.3) |
| `list` | Once | The list the grant names; empty for none |
| `paused`, `closed` | Once | The grant's state |
| `inPeriod`, `spent`, `open` | Per asset | Its counters: this period's sum, the sum ever committed, the open commitments |

- A grant's caps name each asset they cover, with its `perPayment`, `perPeriod`, `total` and `maxOpen`. A grant whose caps do not name an asset MUST NOT spend that asset, and does not let any grant below it spend it.
- Caps MUST name each asset at most once, and only assets in the vault's set. A vault MUST refuse other caps as malformed.
- For `perPayment`, `perPeriod`, `total` and `maxOpen`, the largest value the field can carry means no limit of that kind in that asset.
- A vault MUST refuse caps only when they are malformed or unrepresentable, such as a period of 0. It MUST NOT refuse a cap because it is large, or larger than its parent's.
- Caps valued across assets need a price source and are not part of this document; an implementation MAY add them as a feature that only refuses more.
- A grant's identifier MUST be unique in its vault and never reused, even after the grant closes.
- An account MUST control at most one open grant in a vault. Granting it a new one closes the old one, and only authority strictly above the old one MAY do that.

### 6.2 Granting

1. Authority over a parent grant MAY grant a child of it to any account with any caps.
2. A grant MUST be refused while any grant on the parent's path or its ancestor path is closed, paused or expired, or does not allow delegation. The one exception is the top principal, which needs only an open parent.
3. A vault MUST NOT compare a child's caps with its parent's when it grants. The parent binds the child at every charge (rule 2).
4. A vault MUST NOT grant to its principal or to its top principal.

### 6.3 The delegation switch

While any grant on a path or its ancestor path has `mayDelegate` off, a vault MUST NOT let anyone grant, land a slip, create a child vault or fill one at or below it. The one exception is the top principal granting, by transaction or by slip.

### 6.4 Changing a grant

1. **Caps.** Only authority strictly above a grant MAY change its caps, including giving it caps for an asset its caps did not name, or taking an asset's caps away. Taking an asset's caps away is a narrowing. That asset's counters stay, and caps given back resume them.
2. **Period.** A change of period length MUST NOT give a fresh window. For each asset, what was paid in the window current just before the change stays counted until the end of the window current just after it, under the new length; the next window starts at 0.
3. **Pause.** A grant's own controller, or authority strictly above it, MAY pause it. Only authority strictly above MAY resume it.
4. **Close.** A grant's own controller, or authority strictly above it, MAY close it. A close is permanent and frees the controller's account in that vault. Closing the root grant stops every charge in the vault; it frees no account, and the root stays closed after a handover.
5. **Stops land.** A pause, a close or a narrowing by authority MUST land whatever the grant's state, its open commitments or anything a controller below has done.

Anyone strictly above a paused grant can lift the pause, so an approver who means to stop a whole branch pauses or closes the highest grant of that branch.

### 6.5 Lists

1. A charge MUST ask the list of every grant on the path that names one, in this vault and every ancestor vault, and MUST pass only if each answers yes.
2. A vault MUST ask a list by a read-only call with a fixed budget. Only the exact yes answer is a yes. A failure, a running-out of budget, an account with no code or any other answer is a no.
3. A vault MUST refuse a charge that cannot give each list its whole budget, so the caller's resources never change a list's answer.
4. A slip fixes its list's identity, not the list's answers. Whoever controls a list decides whom the grant may pay, always within every limit and list above it.
5. A list a deployment provides as its default MUST accept an entry for a grant only from authority strictly above that grant.

### 6.6 Child vaults (optional)

An implementation MAY offer child vaults. One that does MUST keep these rules:

1. Authority over a grant MAY create a child vault whose principal is that grant's controller, while the grant's path and ancestor path are live and allow delegation (6.3). A top vault's root grant creates no child.
2. Only authority over the grant that created a child MAY fill it or order a return from it. A fill MUST be refused unless that grant's path and ancestor path are live and allow delegation. A return MUST land whatever the state of that grant, its path or its ancestor path.
3. A fill names one asset. It MUST count against the period and total for that asset of every grant on the creating grant's path in the vault that fills, and is refused when it exceeds any of them, or when any grant on that path or its ancestor path has no caps for that asset.
4. Every charge in a child vault MUST also be checked against the state, expiry, per-payment cap for the charge's asset and list of every grant on its ancestor path, and refused when any of them has no caps for that asset. A narrowing of an ancestor grant's period, total or open limit does not reach money already filled; a pause or a close does.
5. A child vault's money leaves only by a charge to a payee pinned at the top vault (6.6.6), a fee (7.5), or a return to its parent. A return names one asset and MAY move any of the child's balance of it. Authority over its root, or its parent vault, MAY order that return.
6. A child vault pays only through modules enabled at the top vault, to the payees pinned there. Its set of assets is its top vault's. It cannot be handed over, adds no asset, enables no module and withdraws nothing.

## 7. The charge

### 7.1 Inputs

A charge comes from a module and names: the controller whose grant pays, the asset, the amount, the counterparty, the commitment's identifier, and whatever the binding's exact-payment step needs (4.5), such as a validity and a nonce.

### 7.2 What a vault checks

In one atomic step, a vault MUST refuse the charge, undo everything and count nothing, when any of these holds. Every cap, counter, fee and balance below is the one for the charge's asset; amounts in other assets play no part.

| Check | Refused when |
| --- | --- |
| Module | The caller is not a module enabled at the top vault |
| Standing | The named controller holds no grant in this vault |
| Asset | The asset is not in the vault's set, or any grant on the path or the ancestor path has no caps for it |
| Commitment | The commitment's identifier is already open |
| Amount | The amount, or the amount with its fee, cannot be represented |
| State | Any grant on the path or the ancestor path is closed, paused or expired |
| Per payment | The amount with its fee exceeds `perPayment` of any grant on the path or the ancestor path |
| List | Any list on the path or the ancestor path does not answer yes, or cannot be given its whole budget (6.5) |
| Open | `open + 1` exceeds `maxOpen` of any grant on the path in this vault |
| Period | This period's sum plus the amount with its fee exceeds `perPeriod` of any grant on the path in this vault |
| Total | `spent` plus the amount with its fee exceeds `total` of any grant on the path in this vault |
| Pending | With a fee rate above 0, another payment in the same asset this vault authorized in the same transaction has not yet been taken by the asset |
| Fee cover | With a fee rate above 0, the vault's balance would not cover the amount plus every fee it owes, this one included |

### 7.3 What a charge does

When every check passes, in the same atomic step, the vault MUST:

1. add the amount with its fee to `inPeriod` and `spent`, and 1 to `open`, for the charge's asset, of every grant on the path in this vault;
2. record the commitment: its grant, its asset, its amount and the module that opened it;
3. make exactly one payment by the exact-payment step (4.5): of the charge's asset, from the vault, to the module's payee, of exactly the amount, in this transaction only;
4. record the charge in the event log.

A vault MUST NOT make or authorize any other payment of its money. Where an asset asks whether the vault authorized a payment, the vault MUST answer yes only for the one payment of that asset a charge in the same transaction authorized. A key's own signature MUST NOT authorize a payment of the vault's money.

### 7.4 Ending a commitment

1. Only the module that opened a commitment MAY end it, and only once.
2. Ending it MUST subtract 1 from `open`, for the commitment's asset, at every level that counted it.
3. What was spent stays counted. Money that comes back gives no period or total back.

### 7.5 Fees (optional)

A deployment MAY charge a fee on charges. One that does MUST keep these rules:

1. The rate is integer basis points and the recipient is one account, both fixed when the vault is created and never changed. One rate and one recipient serve every asset. A child vault keeps its top vault's rate and recipient.
2. The fee is `floor(amount × rate / 10000)`, owed in the charge's asset. It counts with the payment against every limit for that asset on the path.
3. No fee is owed on a deposit, a withdrawal, a fill, a return or money coming back.
4. A vault MUST NOT let a withdrawal, a fill or a return leave its balance of an asset below the fee it owes in that asset plus any payment of that asset it authorized in the same transaction that the asset has not yet taken.
5. Anyone MAY have a vault pay the fees it owes. It MUST pay them, in the asset each is owed in, only to the fixed recipient.

## 8. Approvals

### 8.1 By transaction and by signature

An approver approves a change by sending a transaction to the vault, or, for the two acts below only, by signing:

- **A slip** (8.3), which creates a grant.
- **A buyer message** at a venue (8.5), which the vault answers for when a venue asks.

Every other change, including every root power (5.4), a change of caps, a resume, a close, a pause, a list entry in the default list, a fill and a cancel, MUST be by transaction. A program account acts by transaction as any other caller does.

### 8.2 One rule for every signature

A vault MUST treat a signature as a yes in exactly two cases:

1. it is a canonical key signature, as the binding defines one, that verifies for the named signer's key; or
2. the named signer is a program account, and its program-account authorization answers yes for the digest.

Everything else is a no: a non-canonical signature, a failure, a running-out of resources, a malformed answer, or an account with no code yet. The signer MUST be named in what is checked. A vault MUST NOT infer a program-account signer from a key signature.

### 8.3 Slips

A slip carries:

| Field | Type |
| --- | --- |
| `parent` | grant identifier |
| `controller` | account |
| `caps` | the caps of 6.1: each asset named beside its own `perPayment`, `perPeriod`, `total` and `maxOpen`, then `period`, `expiresAt`, `mayDelegate` and `list` |
| `salt` | bytes |
| `deadline` | time, the last instant it may be submitted |
| `note` | bytes, carried in the event as given |
| `signer` | account |

1. **Domain.** The signature MUST be a domain-separated typed signature (4.3) whose domain binds the protocol name, the domain version, the network's identifier and this vault.
2. **Same rule as granting.** The vault MUST check a slip, at submission, as 6.2 checks a grant by its signer.
3. **Anyone submits.** Anyone MAY submit a slip. The submitter gains nothing, and only the named controller can pay through the grant.
4. **Once.** The grant's identifier MUST follow from `parent`, `controller` and `salt`, and once taken it stays taken, so a slip lands at most once.
5. **Deadline.** A vault MUST refuse a slip after its deadline.
6. **A fresh controller only.** A vault MUST refuse a slip whose controller has ever held a grant in this vault or been its principal. Such an account is granted again by transaction.
7. **Cancel.** Authority over the parent MAY void an unused slip by taking its identifier, even while the parent is paused or cannot delegate.
8. **The signer is signed.** A slip MUST name its signer inside what is signed, so a signature one account made is never another account's slip.
9. **Assets are signed.** A slip MUST carry each asset's identifier beside that asset's caps inside what is signed, so a signed cap never applies to another asset. A vault MUST refuse a slip whose caps 6.1 refuses.

| Replay across | Prevented by |
| --- | --- |
| Networks | The network's identifier in the domain |
| Vaults | The vault's identifier in the domain |
| Message types and versions | The protocol name, the domain version and the message type |
| Uses | The grant's identifier stays taken |
| Time | The deadline |
| Signers | The signer field |
| Assets | Each asset's identifier signed beside its caps |

### 8.4 Program-account signers

1. A vault MUST accept program-account authorization for every signer: principals, controllers and approvers.
2. **A key's signature counts only for that key.** When a signature over a buyer message verifies, as a key signature, for an account with standing in the vault other than the named signer, the vault MUST answer no. So a key's own signature charges only that key's own grant.
3. A vault SHOULD check a signer's standing before it asks the signer's program, so it never asks an account without standing.
4. A service that admits principals or controllers for a deployment, such as an onboarding flow, MUST admit as program-account principals or controllers only accounts that bind their own address in what they verify.
5. A relay SHOULD simulate a call that asks a program account with the same resources it will send, since an answer may depend on them.

A vault passes the digest to a program account as it is. A digest names the vault but not the signer, so two program accounts that check a raw digest against one owner key accept each other's signatures; 8.4.4 is what bounds that. A program account's answer can also change over time; a slip's deadline and a cancel still end the slip.

### 8.5 The vault as the buyer

A venue MAY name a vault as the buyer of a deal, so that a stop reaches the agent's signature on deals already funded. The vault then answers the venue's buyer messages through a module.

1. The vault's buyer signature MUST name the module, the message, the signer and the signer's signature. A bare key signature is never the vault's signature.
2. The named module MUST be enabled at the top vault, and MUST rebuild from the message: its digest, the commitment, the buyer, whether it comes before funding, and, before funding, the payer, the asset, the amount and the counterparty. After funding, it MUST also rebuild whether the message changes the counterparty, the asset or the amount the venue holds, and if so the new ones, such as a variation that moves a deal to new terms.
3. The vault MUST answer yes only when the digest equals the one asked, the buyer is this vault, the signature passes 8.2 and 8.4.2, and:
   - **for a commitment this vault has open through that module:** the signer controls the grant that paid while its path is live, or controls a grant strictly above it whose own path is live, or is the top principal; and, when the message changes the counterparty, the asset or the amount, the signer's own grant passes the asset, state, per-payment and list checks of 7.2 on its path and ancestor path for the new asset, the new amount with its fee and the new counterparty;
   - **for a deal not yet paid:** the message comes before funding, names this vault as payer, and the signer's own grant passes the asset, state, per-payment and list checks of 7.2 on its path and ancestor path, for the asset, the amount with its fee and the counterparty.
4. A yes MUST NOT move money. Only a charge moves money, so a message that raises the amount the venue holds needs a charge for the difference.
5. So a stop on a grant, or anywhere above it, silences that grant's controller and everyone below it, and authority above the stop signs instead.

What the vault cannot bind: the module and signer fields of its buyer signature are not inside the venue's signed message, and whether a buyer message expires or lands once is the venue's rule. The bounds are the module's own check (9.3), the signer's standing, and 8.4.2 and 8.4.4.

### 8.6 What an approval surface shows

Before an approver signs or sends a change, an approval surface MUST:

1. build the typed message or the transaction itself, never take it from a relay, and show what it will sign or send, not a separate description of it;
2. show the vault, the network and the kind of change;
3. show every account a list entry stands for, each in full. An entry known only by an identifier whose accounts the surface cannot show MUST be shown as that identifier, in full, with a warning that the accounts are unknown;
4. show every asset the change names in full and unambiguously, by its whole identifier and never by a name or symbol alone, since anyone can give an asset any name;
5. show every cap of every grant the change creates or changes next to its asset, in that asset's base units exactly as signed, including each cap copied from another grant, with "no limit" in words for the largest value. A figure converted with decimals the asset reports MAY be shown beside it, never in its place;
6. show the controller in full, the parent grant, the list and, for a slip, its deadline.

It SHOULD show where a limit above the grant is tighter than the grant's own, and that the grant cannot spend any asset its caps do not name.

## 9. Venue modules

1. **Enabling.** Only the top principal MAY enable a module, by transaction, pinning one payee. A disabled module charges nothing.
2. **The payee.** A module's charges pay only its payee.
3. **What a module MUST do.** A module that charges a vault MUST:
   - name as controller the account whose authorization the venue will check for that payment, and, when the vault is the buyer, ask the vault in the same atomic step, after the charge, whether that account's buyer signature for the deal is valid, and refuse unless it is;
   - report as counterparty an identifier that binds every account the venue can pay that money to, other than back to the vault;
   - when it rebuilds buyer messages, return the venue's own digest for that message, the commitment it names, and the buyer, payer, asset, amount and counterparty the venue's terms carry, and for a message after funding, whether it changes the counterparty, the asset or the amount, with the new ones (8.5.2);
   - use the venue's own identifier for the payment as the commitment, unique per payment;
   - name as the charge's asset the asset the venue's terms carry, and have exactly the charged amount of it reach the payee in the same atomic step as the charge, with no other code moving the vault's money in between;
   - end the commitment only once the venue's payment has ended, or can no longer pay out;
   - hold no assets and have no owner.
4. **The vault as the buyer.** A module SHOULD refuse a deal whose buyer is not the paying vault. Otherwise the agent's key keeps its buyer powers on a funded deal after any stop.
5. **Trust.** Enabling a module trusts it to keep 9.3. A principal SHOULD enable only modules whose rules are reviewed.

## 10. No admin keys and invariants

### 10.1 Never in the protocol

The protocol does not contain these at any version:

1. an owner, admin, guardian or recovery account over a vault other than its principal;
2. an upgrade path, or code a vault runs on another's behalf in its own context;
3. a pause or freeze by a maintainer, factory or deployer;
4. a role for whoever creates or deploys a vault;
5. a fee rate or recipient that changes after creation;
6. a signature that moves money outside a charge;
7. a function that reaches money a venue holds;
8. floating point in money or signed data.

### 10.2 Invariants

An implementation MUST hold each of these in every reachable state.

| ID | Invariant | Rules |
| --- | --- | --- |
| I1 | No unit of any asset is created or lost, and money leaves only by the routes of rule 1, each moving only the asset it names | 3.1, 7.3 |
| I2 | No charge passes any cap, state or list of any grant on its path or ancestor path, at the levels 7.2 names, in its asset; no charge or fill spends an asset a grant on its path or ancestor path has no caps for | 3.2, 6.1, 7.2 |
| I3 | For each asset, each grant's `spent` equals the charges in that asset, with their fees, and the fills of that asset at or below it in its vault; its `open` equals the open commitments in that asset at or below it in its vault | 6.6.3, 7.3, 7.4 |
| I4 | No grant, slip, child vault or fill lands below a grant whose delegation is off, except the top principal granting | 6.3 |
| I5 | A closed grant never reopens; no one below a grant resumes it or widens it | 3.3, 6.4 |
| I6 | A slip lands once, only on its vault and network, never after its deadline, and only for its signer | 3.6, 8.3 |
| I7 | Nothing the vault, its principal or its agents do moves money a venue holds | 3.10, 5.6 |
| I8 | Only the top principal withdraws, adds assets, enables modules, hands over and changes the top vault's root grant; after a handover the previous principal holds no power | 3.8, 5.3, 5.4 |
| I9 | A vault holds at least one asset, and its set only grows | 5.1 |

## 11. Bindings

A binding maps section 4's primitives onto one platform and names the encodings. It MUST publish test vectors for its typed messages and signatures.

### 11.1 The EVM binding

| Primitive | EVM |
| --- | --- |
| Account | A 20-byte address |
| Key signature | ECDSA over secp256k1, 65 bytes, with `s` at most `n / 2`; the recovered address equals the named signer, whether or not the address has code |
| Program-account authorization | [ERC-1271] `isValidSignature`, asked by a static call with all remaining gas; only exactly 32 bytes holding `0x1626ba7e` are a yes |
| Typed signature and domain | [EIP-712], domain `{name: "Crest", version: "1", chainId, verifyingContract}`, where `verifyingContract` is the vault |
| Slip type | `SignedGrant(uint256 parent,address controller,Caps caps,bytes32 salt,uint40 deadline,bytes note,address signer)AssetCaps(address asset,uint128 perSpend,uint128 perPeriod,uint128 lifetime,uint32 maxOpen)Caps(AssetCaps[] assets,uint32 period,uint40 expiresAt,bool mayDelegate,address list)`; `perSpend` is `perPayment` and `lifetime` is `total`. `assets` MUST be in strictly ascending order of `asset`, compared as unsigned 160-bit integers, and a vault MUST refuse any other order, so each set of caps has one encoding |
| Grant identifier | `keccak256(abi.encode(parent, controller, salt))`; the root is 1 |
| Exact-payment step | [ERC-3009] `ReceiveWithAuthorization` on the charge's asset, from the vault to the payee, `value` the amount, `validAfter` 0, with the charge's `validBefore` and `nonce`; the asset asks the vault by ERC-1271, and the vault answers yes only when the caller is that asset and the digest is the one it authorized under that asset's domain |
| Transaction scope | The approval is kept in transient storage ([EIP-1153]) at a slot derived from a fixed tag and the digest, so no other transient slot answers an asset |
| Read-only call with a budget | A static call, with the gas the vault fixed as its list budget at creation (5.2), to `allows(address vault, uint256 grant, bytes32 counterparty)`, reading 32 bytes; only the function's selector is a yes. A call with less than the budget plus the 63/64 reserve is refused |
| Clock and widths | Block time in seconds. Assets `address`. `perPayment`, `perPeriod`, `total` and amounts `uint128`; `maxOpen` and `period` `uint32`; `expiresAt` `uint40`, 0 for none |
| The vault's buyer signature | `abi.encode(module, message, signer, signature)`, longer than 65 bytes; `message` is the calldata of one of the module's message views |
| Immutability | Minimal clones ([ERC-1167]) of one implementation; no upgrade proxy, `delegatecall` or `selfdestruct` |
| Asset | The address of an [ERC-20] token contract with ERC-3009: no fee on transfer, no rebasing, no transfer hooks, an honest balance. The native coin is not an asset in this binding: it offers no pull authorization for this binding's exact-payment step (4.5), and sending it runs the receiver's code (4.10). A vault MUST refuse as an asset the zero address, the address [ERC-7528] reserves for the native coin, and any address with no code |

For a Holdback venue, the module's commitment is the deal's commitment ID, its payee is the escrow's ERC-3009 collector, the charge's asset is the token the deal's terms name, and its counterparty is `keccak256(abi.encode(payout, adjudicator, fallbackAdjudicator, appealAdjudicator, feeRecipients))`, where `feeRecipients` is the `address[]` of each fee's recipient in the order the terms list the fees, so an approved seller is the payout address together with the three adjudicators and every fee recipient the principal accepts. A fee paid to the deciding adjudicator is bound by the adjudicators already in the hash; the binding's test vectors fix how its entry is encoded. A variation's counterparty is computed the same way from its new terms (8.5.2).

Test vectors: not yet published. Until they are, this binding does not meet section 11.

### 11.2 Other platforms

A binding for another virtual machine is written as its own document, maps every primitive and ships test vectors. It changes nothing in sections 2 to 10 and 12.

## 12. Conformance

An implementation conforms when it passes each test below. Each test names the rule it checks; an implementation that does not offer an optional section skips its tests.

| ID | Test | Rule |
| --- | --- | --- |
| C1 | Every route out other than rule 1's moves nothing, for any caller, including a controller, a stranger and the creator; each route moves only the asset it names | 3.1, 10.1 |
| C2 | A child granted wider caps than its parent cannot pay past the parent's per-payment, period, total or open limit | 3.2, 6.2.3 |
| C3 | Each refusal row of 7.2 refuses the charge and counts nothing at any level; the cap rows on every grant of the path in its vault | 7.2 |
| C4 | A charge one unit under each cap lands; at the cap with its fee it lands only when the fee fits | 7.2, 7.5 |
| C5 | A charge on a path with a paused, closed or expired grant, here or in an ancestor vault, is refused | 7.2 |
| C6 | A list that answers no, reverts, runs out of budget, has no code or answers anything but the exact yes refuses the charge; too little budget is refused | 6.5 |
| C7 | A controller cannot raise its own caps, resume its own grant or reopen it; authority strictly above can do the first two | 3.3, 6.4 |
| C8 | A pause, a close and a narrowing by authority land whatever a controller below did first, and refuse the next charge | 3.4, 6.4.5 |
| C9 | With delegation off on a path, no grant, slip, child vault or fill lands below it, except the top principal granting | 6.3 |
| C10 | A charge makes or authorizes exactly one payment, to the payee, for exactly the amount, for that transaction only; where the asset asks the vault, it gets a no for every other digest | 7.3 |
| C11 | Ending a commitment by another module, or twice, is refused; ending it frees one open slot at every level and gives no spend back | 7.4 |
| C12 | A slip lands exactly where its signer's grant would, once, at or before its deadline and never after, on its own vault and network only | 8.3 |
| C13 | A slip for a controller that held a grant or was principal is refused; a cancel voids an unused slip even below a paused parent | 8.3 |
| C14 | A non-canonical key signature, a program account's failure, short or long answer, or an undeployed signer is a no | 8.2 |
| C15 | A buyer signature whose key signature verifies for another account with standing in the vault is a no | 8.4.2 |
| C16 | After a stop on a grant or above it, the grant's controller cannot sign as the vault's buyer, and authority above the stop can; a buyer message on an open commitment that changes its counterparty, asset or amount gets a yes only when the signer's grant passes 8.5.3 for the new values | 8.5 |
| C17 | Withdrawal, module changes, handover and changes to the top vault's root grant by anyone but the top principal, or by signature, are refused | 3.8, 5.4, 5.5 |
| C18 | After a handover the previous principal holds no power and cannot receive a slip; a grant the new principal held is closed; a proposal naming the current principal is refused | 5.3 |
| C19 | Nothing the vault or its principal does moves money a venue holds; the venue's own rules return it to the vault | 3.10, 5.6 |
| C20 | A child vault's charge is refused by the parent path's state, expiry, per-payment cap or list; its money leaves only by a charge, a fee or a return to its parent; a return moves an asset the child holds whether or not it was filled | 6.6 |
| C21 | With a fee, no withdrawal, fill or return leaves the balance of an asset below the fee owed in that asset plus any payment authorized in that transaction and not yet taken; anyone can have the fees paid, only to the fixed recipient, each in the asset of its charge; a child vault charges its top vault's rate | 7.5 |
| C22 | An approval surface shows every account of each list entry in full, an unknown entry with a warning, every asset by its whole identifier, and every cap, copied ones included, next to its asset | 8.6 |
| C23 | A shorter or longer period after spend gives no fresh window: the old window's sum counts until the end of the new window current at the change, then resets; taking an asset's caps away and giving them back restarts no counter, and ending a commitment opened before still frees its slot | 6.4.1, 6.4.2 |
| C24 | Grant identifiers are never reused; an account holds one open grant; only authority strictly above its old grant re-grants it; caps at the largest values and wider than the parent's are accepted | 6.1 |
| C25 | A grant under a closed, paused, expired or non-delegating path is refused, except the top principal's under an open parent, including a stopped grant on the ancestor path; no grant goes to the vault's principal or the top principal | 6.2 |
| C26 | A vault cannot be initialized twice, nor a top vault with no asset; its creator holds no grant | 5.1, 5.2 |
| C27 | Only authority strictly above a grant writes its entries in a default list | 6.5.5 |
| C28 | A slip whose signer field differs from the account that signed is refused; a program account's yes lands a slip | 8.3.8, 8.4.1 |
| C29 | Before funding, the vault says yes only for a message naming it as payer whose signer's grant passes 8.5.3, and the yes moves no money | 8.5.3, 8.5.4 |
| C30 | A disabled module's charge is refused; a child vault uses only the top vault's modules | 9.1, 6.6.6 |
| C31 | Only a live, delegating path creates or fills a child; only authority over the creating grant fills or takes back from a child; a return lands even when that grant is paused or closed; a fill counts in the filling vault | 6.6.1 to 6.6.3 |
| C32 | A charge or fill in an asset outside the vault's set, or one that any grant on the path or ancestor path has no caps for, is refused and counts nothing | 6.1, 6.6.3, 7.2 |
| C33 | A charge in one asset changes no cap, counter or balance of another; a grant capped in two assets pays up to each asset's caps and never more in either | 3.2, 6.1, 7.3 |
| C34 | Only the top principal adds an asset, and only by transaction; only the roots get no limits for it, and no other grant, in the top vault or a child vault, can spend it until caps name it; adding an asset already in the set changes no cap; no step removes an asset; an asset the binding does not admit is refused | 5.1, 5.4 |
| C35 | A slip whose caps name an asset twice or an asset outside the set is refused; a landed slip's caps apply only to the asset signed beside each | 8.3.9 |
| C36 | Where an asset asks the vault, an asset that asks about a payment authorized in another asset gets a no | 7.3 |

## 13. References

- [RFC2119] Bradner, S., "Key words for use in RFCs to Indicate Requirement Levels", BCP 14, RFC 2119, March 1997.
- [RFC8174] Leiba, B., "Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words", BCP 14, RFC 8174, May 2017, https://www.rfc-editor.org/info/rfc8174/.
- [EIP-712] "Typed structured data hashing and signing".
- [EIP-1153] "Transient storage opcodes".
- [ERC-20] "Token Standard".
- [ERC-1167] "Minimal Proxy Contract".
- [ERC-1271] "Standard Signature Validation Method for Contracts".
- [ERC-3009] "Transfer With Authorization".
- [ERC-7528] "ETH (Native Asset) Address Convention".
