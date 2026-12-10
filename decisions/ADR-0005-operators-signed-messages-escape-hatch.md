# ADR-0005: Permissionless operators, EIP-712 messages, escape hatch

- **Status:** Accepted, 2026-10-30.
- **Since this record (reviewed 2026-12-10):** amended by ADR-0026 and ADR-0031 section 3 (phase one funds by one ERC-3009 signature), ADR-0023 (the relaying operator recovers gas through its fee), D30 (agents call the HTTP API; the SDK is an internal library) and ADR-0038 (operators and the counterparty check an agent's permission before they relay or sign).
- **Date:** 2026-10-30

## Context

Agents need direct API calls at machine speed. A single API provider would be a control point (ADR-0001).

## Decision

- Every state change is an EIP-712 message signed by the party entitled to make it. A message is valid no matter who submits it.
- Operator nodes serve the REST API, verify messages, relay them, sponsor gas, index events and sign receipts. Anyone can run one.
- The SDK fails over across operators, then submits directly to the settlement layer.
- Funding is gasless for agents. The buyer signs a token transfer authorization (ERC-3009 or Permit2), and any relayer can submit it.
- No API keys. Operators may rate-limit by signer address.

## Consequences

- Signatures are secp256k1 (EVM-native) rather than Ed25519 JWS. Contracts can verify them on-chain.
- Machine speed comes from operators responding before inclusion: `202` pending, then an event on inclusion. On SimChain, responses are synchronous.
