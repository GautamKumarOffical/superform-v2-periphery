# GATE-006: Permissionless SuperVault Creation

**Verdict:** False positive / intended permissionless factory design.

## Verified behavior

`SuperVaultAggregator.createVault()` is externally callable without a creator role. A caller may choose the asset, name, symbol, managers, timing parameters, and fee configuration for the newly created vault trio.

The implementation explicitly states that only basic input validation is performed and that the creator is responsible for choosing valid parameters.

Each creation deploys an isolated vault, strategy, and escrow clone, initializes them, and registers the new trio in the aggregator.

## Why this is not an authority bypass

- The caller only controls the newly created vault trio.
- They do not gain manager rights over an existing vault.
- They cannot replace another vault's strategy or escrow.
- They cannot recreate an existing vault at the same address because the deterministic salt includes the creator address and the monotonically increasing creation nonce.
- Reusing an ERC-20 name or symbol does not create address-level identity or authority.

## Registry meaning

The aggregator interface describes it as a registry for all SuperVaults. Registration therefore establishes that a vault was created through the canonical factory; it does not represent governance endorsement, curation, or a safety guarantee.

## Impact gate

The only identified concern is off-chain branding or phishing through duplicate names and symbols. Exploitation would require a frontend, integrator, or user to trust display metadata instead of contract addresses and manager information.

The bounty excludes phishing and social-engineering attacks. No theft, PPS-validation bypass, access-control bypass, collision with an existing vault, or user-fund freeze follows merely from permissionless creation.

## Result

Killed. Permissionless vault creation is part of the protocol's stated model that anyone may build onchain financial products. A distinct report would need to prove that an attacker-created vault is automatically treated as governance-approved, can collide with an existing deployment, or can obtain authority over another vault.
