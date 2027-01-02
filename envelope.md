# The Envelope Protocol

- **Version:** v0.20001
- **Status:** Draft.
- **Canonical copy:** this document, `envelope.md`, in https://github.com/crow-direct/crow-spec, at the tag `envelope-` followed by its version. Implementations pin a tag; they keep no copy.

## What it is

A way to hand over work so that only those the terms name can open it, each in its time. The sender encrypts the work one time and seals its key to each account that may open it. A reviewer can open the work to decide. The recipient can open it once the condition in the terms is met: a reviewer's approval, a date, both signatures or a payment. A store keeps the encrypted work for the window the terms state.

## Who acts

The sender, the recipient, a reviewer if the terms name one, the store, and the setting.

## Words

- **Setting:** whatever applies the steps: a program, or the two parties' own tools.
- **Condition:** what the terms require before the recipient gets its sealed key.
- **Reader:** an account a sealed key is for: the recipient, or a reviewer that gets one.
- **Commit:** to fix something in advance by signing its hash.
- **Key check:** the check of three facts about a delivery: the work key opens the encrypted work, the work is the work the sender committed, and the recipient's sealed key is the one the sender committed.
- **Retention window:** how long a store keeps the encrypted work after the terms end.

## The five laws

A law holds whatever the sender and the recipient sign, and however the setting is built.

1. Only the sender and the recipient set the terms.
2. Nobody can stall the terms, or cut them short.
3. Only those the terms name open the work, each in its time.
4. Every reader opens the same work.
5. The store keeps the encrypted work for the window, and no longer.

## The fourteen cannots

Each law is kept by cannots. A cannot names one actor and one thing that actor cannot do, so a test can check it.

|  | The cannot | Tested on |
| --- | --- | --- |
| 1a | The setting cannot apply a step, or change the terms, without the signature of the one the terms name for it. | the setting |
| 1b | The setting cannot apply anyone's step after the time the terms give for it, or after the terms have ended. | the setting |
| 2a | The setting cannot keep terms open once their time has passed: it cannot refuse the sender or the recipient who ends them. | the setting |
| 2b | The setting cannot refuse a step that the terms give someone, in its time, and cannot apply it and leave it undone. | the setting |
| 2c | The setting cannot end terms without a release before their time has passed, unless the one the terms name ends them. | the setting |
| 3a | Nobody can open the work unless the terms say that one may. | the sender's tool and the reviewer's software |
| 3b | The recipient cannot open the work unless the condition in the terms was met. The recipient can never open it when the terms end without a release. | the sender's tool, the reviewer's software and the setting, together |
| 3c | The setting cannot release the recipient's key before the condition in the terms is met. | the setting |
| 3d | A reviewer cannot keep the work, or a key that opens it, after the time the terms give it. | the reviewer's software |
| 4a | A reader cannot use work that does not match what the sender committed. | the reader's tool |
| 4b | A reviewer cannot approve work before its key check has passed. | the reviewer's software |
| 4c | The setting cannot give the recipient any key but the one the sender committed. | the setting |
| 5a | The store cannot withhold the encrypted work from anyone who asks, until the retention window ends. | the store |
| 5b | The store cannot keep the encrypted work after the retention window ends, unless both signed a longer one. | the store |

## Every set of terms ends

The terms end with a release, or without one. The fourteen hold this law as 2a, with 1b: the way out is always there, and the terms end once someone sends the step that ends them.

## How the laws are tested

[`formal/envelope/`](formal/envelope/) holds two tests, and `formal/check.sh envelope` runs them.

- **`Envelope.tla`** is a model of one envelope. A model checker takes every step in every order (286 states) and finds every cannot true. A version of the model for each cannot has that one fault built in: the checker finds each fault, and finds no other cannot broken.
- **`Envelope.lean`** proves the laws about one step for every set of times the two can sign, and every moment (21 theorems).

The tests check the laws, not a build. A build keeps this protocol when its own tests find every cannot true of it.
