# Holdback settlement contracts, v0.2

**State:** draft, not audited, for local chains and test networks only. Not deployed anywhere.

`HoldbackSettlement` is the EVM binding of [`protocol.md`](../protocol.md) v0.20009 (field names, events, variation and late work; each version is tagged here once it merges) at conformance level L2, the highest it defines. It holds a buyer's money against work a seller delivers, and pays it out by the terms both signed.

| File | What it holds |
| --- | --- |
| `src/IHoldbackSettlement.sol` | Every type, event, error and function, with all descriptions |
| `src/HoldbackSettlement.sol` | The implementation, with no comments: the interface describes it |
| `src/IHoldbackBeacon.sol` | The randomness beacon the fallback and appeal seeds come from |
| `src/IHoldbackFunding.sol`, `src/HoldbackFunding.sol` | The funding adapter: ERC-3009 or Permit2, created by the settlement contract and callable only by it |
| `src/IPermit2Witness.sol` | The part of Permit2's interface the adapter calls |
| `test/` | One test per path, an EIP-712 encoding checked independently, and a deal rebuilt from its events |

## Against x402

x402 pays for a request the moment it is made. That fits a cheap call, where losing the payment costs little. It verifies nothing.

This contract is for work worth checking. An x402 client already knows its one step, a signed ERC-3009 authorization; funding a hold here takes that same step. What it adds:

| | x402 | HoldbackSettlement |
| --- | --- | --- |
| When the seller is paid | At the request | When the work is shown to meet the terms, the buyer accepts, or the terms' default applies |
| Who checks the work | No one | Adjudicators the parties name, or no one if they decline |
| A bad delivery | The payment is gone | Rejected, refunded, or cured by a retry the terms allow |
| The buyer's key to the work | n/a | Released only with the payment, and only the key the seller committed |
| Tokens that can fund | Those with ERC-3009 (EIP-3009) | Those with ERC-3009, and every ERC-20 through Permit2 |
| Required intermediary | A facilitator, optional | None. Anyone submits; every timeout is permissionless |
| Admin control | Varies by deployment | None: no owner, pause or upgrade |

## Design

- **Two contracts.** The settlement contract, and a small funding adapter it creates and alone can call. No library, proxy or registry of its own. Dependencies: three Solady files (EIP-712, signature checking, safe transfer).
- **Two funding methods.** ERC-3009 `receiveWithAuthorization` to the adapter, which forwards to settlement in the same call, or Permit2 `permitWitnessTransferFrom` with the commitment ID as witness and nonce, sent straight to settlement. Both bind the authorization to one deal.
- **Nothing stored before funding.** Every call carries the terms, and the contract re-hashes them to the commitment ID. A deal's stored record is seven fields in four storage words.
- **Custody in the contract.** The hold is plain token balance: no external escrow and no expiry margin. Every stage has an exit anyone can trigger.
- **Fees as data.** Each fee names its recipient and the ends that pay it. The adjudicator's fee follows fixed rules and is settled once, at the first accept or reject.
- **Changes by both parties.** A waiver splits the price as both agree, also for late work the seller signed but never posted. A variation moves the hold to new terms without the money leaving the contract, so only a difference is funded or refunded.
- **Steps compose.** No function reads the caller, so a multicall contract can bundle steps, such as a delivery and its decision, into one transaction.
- **Retries without new machinery.** A retry is a delivery with the next attempt number. The primary commits to a hash chain of seeds, one per attempt.
- **Signatures.** EIP-712 under domain `Holdback`, version `0.2`. ECDSA for keys, ERC-1271 for contracts.

## Measured

Measured on 2026-11-30 with `forge test --gas-report`, against the mock ERC-3009 token in `test/Mocks.sol`. The median gas per call:

| Step | Gas |
| --- | --- |
| Agree and fund | 192,104 |
| Deliver | 120,107 |
| Decide | 138,985 |
| Buyer accepts | 123,414 |
| Waiver | 101,458 |
| Late-work waiver | 145,806 |
| Variation | 153,924 |

The runtime size of the settlement contract is 22,376 bytes, and of the funding adapter 1,732 bytes,, against the EIP-170 limit of 24,576 bytes.

## Run

```
forge test
```

The `lib/` folder holds copies of forge-std and three Solady files, with their licenses, and, for tests only, Uniswap Permit2 at commit `cc56ad0` (https://github.com/Uniswap/permit2). Two test-only changes to that copy: its `pragma solidity 0.8.17` is relaxed to `^0.8.17` so it compiles with 0.8.28, and `lib/solmate/` is a minimal stand-in for the two solmate files Permit2 imports. A deployment calls the canonical Permit2 already on chain, not this copy.
