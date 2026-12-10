# ADR-0011: Stack

- **Status:** Accepted, 2026-10-30.
- **Retired, 2026-12-10.** The stack is what the `package.json` files and `contracts/foundry.toml` of crow-direct/crow name. Five rows below no longer match the code: the operator serves HTTP with Node's own server and runs as Cloudflare Workers with Durable Object storage, D30 dropped the MCP wrapper, the judges are called over HTTP with no vendor SDK, and the formal model is TLA+. This text stays as history.
- **Date:** 2026-10-30

## Decision

| Area | Choice |
| --- | --- |
| Monorepo | TypeScript (strict, ESM), Node 22 LTS, pnpm workspaces |
| API | Fastify |
| Storage | SQLite via better-sqlite3 for the operator index and the SimChain store; Postgres later |
| Validation | Ajv (draft 2020-12) against `spec/schemas` |
| EVM | viem for EIP-712, signing and the contract client |
| Encryption | `tweetnacl` for NaCl box (`x25519-xsalsa20poly1305`) key envelopes; AES-256-GCM through Node's Web Crypto for content (ADR-0016) |
| Ciphertext store | Local content-addressed store (files named by SHA-256) in Phase 1, behind a store interface (ADR-0016) |
| Tests | Vitest, fast-check |
| Contracts | Foundry (Solidity) from Phase 2 |
| Judge providers | Anthropic SDK; an OpenAI-compatible client for a second family; recorded and fake providers |
| MCP wrapper | MCP TypeScript SDK, stable v1 line (`@modelcontextprotocol/sdk`). v2 was alpha in October 2026 and adds opt-in support for the 2026-07-28 spec revision |
| Demo agents | Claude Agent SDK (`@anthropic-ai/claude-agent-sdk`), optional, Phase 6 |
| Formal model | TLA+ or Quint |

Versions are resolved at install time, not pinned from memory.

## Consequences

One language covers the operator, adjudicator, SDK, testkit and demo. Contracts sit in a separate Foundry tree.
