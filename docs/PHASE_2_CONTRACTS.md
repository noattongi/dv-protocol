# Phase 2: DV Token Contracts

This phase implements the ownership layer for Apollo DVs.

## Decisions

- `fileSetId` is the Arweave release manifest transaction ID.
- `tokenURI` is the Arweave metadata JSON URI.
- One edition/release maps to one canonical `fileSetId`.
- Multiple DVs in the same edition share the same `fileSetId` and metadata URI.
- Apollo infrastructure handles upload, encryption, Arweave persistence, validation, and mint submission.
- Artists do not call the contract directly in v1.
- Royalty config is canonical per file set and stored via ERC-2981.
- Royalty enforcement, keeper logic, PRE, payments, playback, storage upload, and encryption are later phases.

## Contract Scope

`DVToken` is an ERC-721 ownership token with:

- edition numbering
- immutable file-set configuration
- owner-managed authorized minters
- per-token ERC-2981 royalty metadata
- Arweave metadata URI storage

The contract does not enforce royalties or access.
