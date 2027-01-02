# The Vault Protocol

- **Version:** v0.20001
- **Status:** Draft.
- **Canonical copy:** this document, `vault.md`, in https://github.com/crow-direct/crow-spec, at the tag `vault-` followed by its version. Implementations pin a tag; they keep no copy.

## What it is

An account that stores a principal's assets and lets agents spend them only within limits the principal set. The principal gives each agent a grant: how much it may spend, and with whom. The vault checks every charge against the agent's grant and every grant above it, in the same step that moves the asset. The principal can stop an agent at any time, and only the principal can take assets out.

## Who acts

The principal, its agents, the vault, a module that asks the vault for charges, and the venue the charges go to, such as a Hold program.

## Words

- **Top principal:** the principal of a top vault, and of every child vault below it.
- **Grant:** a limited power to spend a vault's assets, given to one account, the *grantee*. Every grant but the principal's own names a parent grant.
- **Live:** a grant is live when it is not revoked, not paused, and its deadline has not come.
- **Delegate:** to create a grant or a child vault below a grant, or to fill that child vault. A *fill* is a transfer from a vault to its child vault.
- **Signed grant:** a signed message that creates a grant when anyone submits it.
- **Module:** a program that asks a vault for charges at one venue, once the top principal has enabled it. Its *recipient* is the account its charges go to.
- **Counterparty list:** a program that says which counterparties a grant may spend with.

## The four laws

A law holds whatever limits the principal sets, and however the vault is built.

1. Assets leave a vault only by the principal's withdrawal or an agent's charge.
2. An agent spends only within its own limits and every limit above it.
3. Whoever is above an agent can always stop it, and the agent cannot undo that.
4. Nobody else has a hand on the vault.

## The fifteen cannots

Each law is kept by cannots. A cannot names one actor and one thing that actor cannot do, so a test can check it. Each is tested on the vault.

|  | The cannot |
| --- | --- |
| 1a | The vault cannot create or lose a unit of an asset. It cannot let one leave except by the top principal's withdrawal, a charge to an enabled module's recipient, a transfer to or from its child vault, or the vault fee fixed when the vault was created. |
| 1b | Nobody but the top principal can withdraw an asset, add one, enable a module or hand the vault over. The vault cannot take a signed message in place of the principal's own transaction. |
| 1c | The vault cannot refuse the top principal who withdraws what the vault stores beyond a fee it owes, or who takes assets back from a child vault. |
| 1d | The vault cannot move what a venue holds. A charge comes back only by the venue's own rules. |
| 2a | The vault cannot let an agent spend more than a limit of its own grant, or of any grant above it, allows. Every charge at or below a grant counts against it for good, also a charge from a child vault. |
| 2b | The vault cannot spend, or sign as the buyer, for an agent while its grant or any grant above it is paused, revoked or past its deadline. |
| 2c | The vault cannot apply a charge with a counterparty that a list above it does not allow, or in an asset that a grant above it does not name. |
| 2d | The vault cannot create a grant or a child vault, or fill one, below a grant that is not live or that may not delegate, unless the top principal creates the grant. |
| 2e | The vault cannot refuse an agent what every grant above it allows: a charge within every limit, a grant below its own, a fill. |
| 3a | A grantee cannot widen the limits of its own grant, or resume it. Only an account above the grant can. |
| 3b | Nobody can bring a revoked grant back. |
| 3c | The vault cannot refuse an account above a grant that pauses it, resumes it, revokes it, alters its limits, or voids a signed grant below it, whatever was done below. |
| 4a | The vault cannot take a step from anyone the principal gave no power for it: by a grant, or by enabling a module. Whoever created the vault has none. |
| 4b | The vault cannot apply a signed grant a second time, after it expires, or after it was voided. |
| 4c | The vault cannot count a signature for anyone but its signer, or in any vault but the one it names. |

## The way out stays open

A vault has no end, so no law says that it ends. Two cannots keep the way out open at every moment: 1c for the principal's assets, and 3c for stopping an agent.

## How the laws are tested

[`formal/vault/`](formal/vault/) holds two tests, and `formal/check.sh vault` runs them.

- **`Vault.tla`** is a model of one vault, its child vault, two grants and a signed grant. A model checker takes every step in every order (1,500 states) and finds every cannot true. A version of the model for each cannot has that one fault built in: the checker finds each fault, and finds no other cannot broken.
- **`Vault.lean`** proves the laws about one step for every amount, every limit, every deadline and every chain of grants (19 theorems).

The tests check the laws, not a build. A build keeps this protocol when its own tests find every cannot true of it.
