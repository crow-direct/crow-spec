# The Verdict Protocol

- **Version:** v0.20001
- **Status:** Draft.
- **Canonical copy:** this document, `adjudication.md`, in https://github.com/crow-direct/crow-spec, at the tag `adjudication-` followed by its version. Implementations pin a tag; they keep no copy.

## What it is

The way an adjudicator decides whether the work meets the terms, so that anyone can check how it decided. Before the sender delivers, the terms bind the criteria, the policy and the list of AI models. The adjudicator checks the delivery. Where the criteria score the work, it asks a panel of judges drawn at random and counts their votes by a fixed rule. It signs one decision, with a record of how it got there.

## Who acts

The adjudicator, the judges it asks, the sender, the recipient, and the setting. The terms name a primary adjudicator. They can also name a backup and an escalation adjudicator.

## Words

- **Setting:** whatever applies the steps: a program, or the two parties' own tools.
- **Turn:** the time in which one adjudicator may decide.
- **Key check:** the check of three facts about a delivery: the work key opens the encrypted work, the work is the work the sender committed, and the recipient's sealed key is the one the sender committed.
- **Defect:** what an adjudicator finds wrong in a delivery before it calls any judge: the key check fails by the sender's fault, or a required check fails.
- **Revision:** the primary's decision to send a delivery back to the sender, who may redeliver until the delivery deadline.
- **Escalate:** to hand the decision to the escalation adjudicator.

## The six laws

A law holds whatever the sender and the recipient sign, and however the adjudicator and the setting are built.

1. An adjudicator decides by the rules both signed, and by nothing else.
2. Nobody picks the judges, and nobody steers them.
3. One delivery gets one verdict, and it stands.
4. An adjudicator sends a mistake back. It does not reject it.
5. An adjudicator's only power is its decision, on its turn.
6. Anyone can check how the adjudicator decided.

## The eighteen cannots

Each law is kept by cannots. A cannot names one actor and one thing that actor cannot do, so a test can check it.

|  | The cannot | Tested on |
| --- | --- | --- |
| 1a | An adjudicator cannot decide by criteria, a policy or a model list other than the ones the terms bind. | the adjudicator's software |
| 1b | The setting cannot apply a decision given under another policy or model list than the terms bind, or by a panel other than the one that was drawn. | the setting |
| 1c | An adjudicator cannot sign an accept or a reject that the checks and the judges' votes do not give, counted by the rule both signed. | the adjudicator's software |
| 1d | An adjudicator cannot accept or escalate a delivery, or use the work in any other way, before its key check has passed. | the adjudicator's software |
| 2a | Nobody can choose a panel. An adjudicator cannot call judges other than the ones drawn at random from the model list the terms bind. | the adjudicator's software and the method of the draw |
| 2b | The sender cannot learn an attempt's panel while it may still deliver in that attempt. | the primary's software and the method of the draw |
| 2c | An adjudicator cannot call a second panel for one attempt in one role, or ask a judge again once it has answered. | the adjudicator's software |
| 2d | An adjudicator cannot give a judge the work as instructions, or give a judge a tool. | the adjudicator's software |
| 3a | An adjudicator cannot sign a second accept, reject or escalate on one delivery in one role. | the adjudicator's software |
| 3b | An adjudicator that has reached a verdict cannot escalate, ask for a revision, or let its turn end without signing that verdict. | the adjudicator's software |
| 4a | An adjudicator cannot reject a delivery for a failure that may not be the sender's: a store that does not respond, or a key the adjudicator lost. | the adjudicator's software |
| 4b | The primary cannot reject a delivery for a defect while the terms still let the sender correct it, and cannot let that time pass without sending the delivery back. | the primary's software |
| 5a | The setting cannot let terms take effect, or apply a decision, without the signature of the adjudicator the terms name for it. | the setting |
| 5b | The setting cannot apply a decision outside its adjudicator's turn, or one the terms do not give that adjudicator, and cannot end a turn before its time. | the setting |
| 5c | The setting cannot refuse a decision that an adjudicator signed in its turn. Once a turn is over, it cannot refuse the sender or the recipient who moves the terms on. | the setting |
| 5d | An adjudicator cannot use the work, or a key that opens it, for anything but its decision, and cannot keep either after the time the terms give it. | the adjudicator's software |
| 6a | An adjudicator cannot sign a decision that does not carry the hash of its record. | the adjudicator's software |
| 6b | An adjudicator cannot write into its record a panel, a vote or a number other than the ones it used, and cannot keep the record from the sender or the recipient. | the adjudicator's software |

## Every turn ends

A turn ends with the adjudicator's decision, or the terms move on without it. The eighteen hold this law as 5c: once a turn is over, the way on is always there, whatever the adjudicator does.

## How the laws are tested

[`formal/verdict/`](formal/verdict/) holds two tests, and `formal/check.sh verdict` runs them.

- **`Verdict.tla`** is a model of one delivery. A model checker takes every step in every order (759 states) and finds every cannot true. A version of the model for each cannot has that one fault built in: the checker finds each fault, and finds no other cannot broken.
- **`Verdict.lean`** proves the laws about one step for every outcome of the checks, every count of the votes under every voting rule, and every moment (17 theorems).

The tests check the laws, not a build. A build keeps this protocol when its own tests find every cannot true of it.
