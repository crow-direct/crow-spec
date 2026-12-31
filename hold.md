# The Hold Protocol

- **Version:** v0.50001
- **Status:** Draft.
- **Canonical copy:** this document, `hold.md`, in https://github.com/crow-direct/crow-spec, at the tag named by its version. Implementations pin a tag; they keep no copy.

## What it is

A deal in which a buyer and a seller exchange work for a payment, with nobody stepping in. Both sign terms. A program that no one controls holds the buyer's payment, and the seller's work stays locked. When the buyer or an adjudicator accepts the work, the program releases the payment to the seller and the key to the buyer in one step. The two can also sign a split. Otherwise the program refunds the buyer.

## Who acts

The buyer, the seller, the adjudicator they name, and the program.

## Words

- **Terms:** what both parties sign: the work's description, the criteria, the payment, the fees, the deadlines, and the adjudicators if they choose any.
- **Program:** the immutable code that holds the payment and the fees and applies the rules.
- **Fee:** an amount the terms name beside the payment, such as the deciding adjudicator's. It is never part of the payment.
- **Verdict:** what the checks and the panel's votes show about the work: accept or reject. A *decision* is what an adjudicator signs; it carries the verdict to the program.
- **Panel:** the judges an adjudicator calls for one decision. A judge is one AI model.

## The five laws

A law holds whatever the buyer and the seller sign, and however the program is built.

1. Only the buyer and the seller set the deal.
2. Nobody can stall the deal.
3. The program pays out once: to the seller with the key, to both as they split it, or back to the buyer.
4. Nobody opens the work early.
5. Nobody picks the verdict.

## The sixteen cannots

Each law is kept by cannots. A cannot names one actor and one thing that actor cannot do, so a test can check it.

|  | The cannot | Tested on |
| --- | --- | --- |
| 1a | The program cannot take a step, or change the terms, without the signature of the one the terms name for it. | the program |
| 1b | The program cannot take anyone's step after the date the two signed for it. | the program |
| 2a | The program cannot keep a deal open once its date has passed: it cannot refuse the buyer or the seller who ends it. | the program |
| 2b | The program cannot refuse a step that the terms give someone, in its time, and cannot take it and leave it undone. | the program |
| 3a | The program cannot lose, keep or create any of the payment or the fee, or pay any of it to someone the terms do not name for it. | the program |
| 3b | The program cannot move the payment or the fee a second time, or change a deal that has ended. | the program |
| 3c | The program cannot pay the seller except for work that the buyer or the adjudicator accepted, and only at the moment it gives the buyer the seller's key to that work. It cannot give that key at any other moment, unless both signed a split that releases it. | the program |
| 3d | The program cannot divide the payment except as both signed. | the program |
| 3e | The program cannot refund the buyer before a date the two signed has passed, unless the one the terms name ends the deal. | the program |
| 4a | The buyer cannot open the work unless it was accepted, or both signed that the buyer may. The buyer can never have the work and the refund. | the seller's tool, the adjudicator's software and the program, together |
| 4b | Nobody outside the deal can open the work. | the tool that locks and opens the work |
| 4c | The adjudicator cannot accept work that the buyer's key does not open. | the adjudicator's software |
| 4d | The seller cannot take the locked work away while the terms let the buyer fetch it. | the seller's store |
| 5a | The adjudicator cannot give a second verdict on a delivery, change its verdict, or sign a decision that does not carry it. | the adjudicator's software |
| 5b | The adjudicator cannot reach a verdict from anything but the delivery and the rules both signed, and nobody can pick the panel. | the adjudicator's software |
| 5c | The program cannot apply a decision given for other rules than the two signed. | the program |

## Every deal ends

The payment goes to the seller, back to the buyer, or to both as they signed. A program moves only when someone sends it a step. So the sixteen hold this law as 2a, with 1b and 3b: the way out is always there, and every deal ends once someone sends the step that ends it.

## How the laws are tested

[`formal/hold/`](formal/hold/) holds two tests, and `formal/check.sh hold` runs them.

- **`Hold.tla`** is a model of one deal. A model checker takes every step in every order (1,802 states) and finds every cannot true. A version of the model for each cannot has that one fault built in: the checker finds each fault, and finds no other cannot broken.
- **`Hold.lean`** proves the laws about one step for every price, every split, every set of dates the two can sign, and every moment (21 theorems).

The tests check the laws, not a build. A build keeps this protocol when its own tests find every cannot true of it.
