# Krait Recon Report

## Protocol Overview
- Name: Superform v2 Periphery
- Type: Hybrid DeFi periphery: ERC7540/4626 vaults, validator-attested PPS oracle, Merkle-authorized hook execution, governance/registry, oracle wrappers, validator bonding.
- Dependencies: OpenZeppelin, LayerZero OFT, Morpho interfaces/math, Superform v2 core hooks/accounting, Chainlink-style AggregatorV3 feeds.
- Compiler: Solidity 0.8.30 via `v2-periphery/foundry.toml`.
- Scope size: 26 non-vendor `src` Solidity files, about 7,795 LOC. Interfaces/vendor excluded from deep scope.
- Bounty focus mapped: PPS quorum/signature checks, dual Merkle hook validation, aggregator timelocks, banned global hook leaves, PPS monotonicity/rate/deviation/dispersion controls, upkeep/oracle-subsidy flows.

## File Risk Table
| Rank | File | RISK_SCORE | Tier | LOC | Ext Calls | State Writers | Notes |
|------|------|------------|------|-----|-----------|---------------|-------|
| 1 | `v2-periphery/src/SuperVault/SuperVaultAggregator.sol` | 184 | DEEP | 1413 | High | High | PPS forwarding, upkeep accounting, manager/timelock/root validation |
| 2 | `v2-periphery/src/SuperVault/SuperVaultStrategy.sol` | 171 | DEEP | 1135 | High | High | Deposits, redemptions, hook execution, fee skim/HWM |
| 3 | `v2-periphery/src/SuperVault/SuperVault.sol` | 111 | DEEP | 633 | Medium | Medium | ERC7540/4626 entrypoint and escrowed redemption claims |
| 4 | `v2-periphery/src/SuperGovernor.sol` | 105 | DEEP | 847 | High | High | Registry, roles, validator config, fee/staleness timelocks |
| 5 | `v2-periphery/src/oracles/ECDSAPPSOracle.sol` | 96 | DEEP | 317 | Medium | Medium | EIP-712 PPS proof validation, nonce lifecycle, batch forwarding |
| 6 | `v2-periphery/src/ValidatorBonding.sol` | 84 | STANDARD | 577 | Medium | High | Validator bond lifecycle, slashing, parameter timelocks |
| 7 | `v2-periphery/src/oracles/SuperOracleBase.sol` | 76 | STANDARD | 577 | High | Medium | Chainlink-style staleness/decimal/average provider logic |
| 8 | `v2-periphery/src/SuperVault/SuperVaultExecutor.sol` | 72 | STANDARD | 517 | High | Medium | Session-key hook execution and ERC4337 path |
| 9 | `v2-periphery/src/Bank.sol` | 49 | STANDARD | 215 | High | Low | SuperBank hook execution base with Merkle validation |
| 10 | `v2-periphery/src/SuperBank.sol` | 41 | STANDARD | 102 | Medium | Medium | Treasury distribution and SuperBank hook execution |
| 11 | `v2-periphery/src/oracles/AbstractMorphoOracle.sol` | 39 | STANDARD | 266 | Medium | Medium | Morpho view accrual and market registration |
| 12 | `v2-periphery/src/oracles/SuperOracleL2.sol` | 35 | STANDARD | 190 | Medium | Medium | L2 uptime feed and grace period checks |

Codebase size category: MEDIUM for implementation scope.

## Fund Flows
- Users deposit assets into `SuperVault`; assets move immediately to `SuperVaultStrategy`, management fee is transferred to `feeConfig.recipient`, and shares are minted by the vault.
- Redemption requests escrow shares in `SuperVaultEscrow`; managers later fulfill with strategy-held assets, burn escrowed shares, and move claimable assets into escrow for user claims.
- Performance fees are skimmed from liquid strategy assets, split between treasury and manager recipient, and reflected as a PPS reduction through `SuperVaultAggregator.updatePPSAfterSkim`.
- Upkeep tokens are deposited per strategy, deducted during accepted PPS batches, accumulated as `claimableUpkeep`, and claimed by governance to `SuperBank`.
- `SuperBank` distributes UP between sUP strategy vault and treasury and can execute governance-approved hooks.

## Trust Boundaries
- Trusted by bounty rules: SuperGovernor, governor/guardian/oracle/gas/bank roles, primary and secondary strategists/managers, PPS validator quorum.
- Permissionless: vault creation, deposits, redemption requests/claims, execution of elapsed root/fee/min-staleness timelock changes, PPS update submission with valid validator signatures.
- Semi-trusted surfaces: secondary managers can execute strategy hooks and propose primary-manager changes; primary manager controls strategy root and banned global leaves.
- External trust: registered hooks, Chainlink-style feeds, L2 uptime feeds, Morpho IRM/market views, LayerZero/OFT dependencies.

## Attack Surface Priority
1. PPS oracle and aggregator lifecycle: signature digest, quorum, nonce burn, timestamp monotonicity, post-unpause freshness, deviation/rate/staleness behavior.
2. Dual Merkle hook validation: global root, strategy root, root veto status, banned global leaves, hook `inspect()` vs executed calldata.
3. Redemption accounting: escrowed share burn, maxWithdraw/averageWithdrawPrice, partial claims, slippage floor.
4. Fee/HWM accounting: management fee gross/net math, performance fee skim, PPS-after-skim update, post-unpause skim timelock.
5. Upkeep/manager state transitions: pending upkeep withdrawals, manager takeover, pending proposal cleanup, secondary-manager retention.

## Novel Code
- `SuperVaultAggregator` PPS/update/timelock/root logic.
- `SuperVaultStrategy` hook execution and ERC7540 redemption accounting.
- `ECDSAPPSOracle` EIP-712 batch validation and nonce burn design.
- `SuperOracleBase/L2` average-provider and L2 uptime handling.
- `ValidatorBonding` independent validator bond lifecycle.

## Detection Primer
Loaded: DeFi vault/oracle/governance patterns.

## Activated Modules
| Module | Trigger Evidence |
|--------|------------------|
| access-control-state.md | Roles, managers, guardians, registry setters, executor session keys |
| erc4626-vault-deep.md | ERC4626/7540 vault entrypoint and share accounting |
| oracle-analysis.md | Chainlink-style feeds, L2 uptime feeds, PPS oracle |
| economic-design.md | Management/performance fees, upkeep incentives |
| token-flow-tracing.md | ERC20 deposits, fees, upkeep, escrow, bonding |
| external-protocol-integration.md | Hooks, Morpho, LayerZero/OFT, Chainlink feeds |
| eip-standard-compliance.md | ERC4626, ERC7540, EIP-712, ERC4337 executor |
| flash-loan-interaction.md | Deposit/withdraw, PPS/share accounting, balance checks |
| multi-tx-attack.md | Timelocks, pending redemptions, manager changes |
| cross-chain-bridge.md | UP OFT/OFTAdapter dependencies |
| account-abstraction-erc4337.md | `SuperVaultExecutor` implements account/session-key execution |

## Relevant Checklists
- ERC4626/7540 preview-vs-actual, first depositor, redemption request/fulfillment/claim accounting.
- Oracle staleness, timestamp monotonicity, validator quorum, domain separation, nonce burn.
- Hook proof completeness, banned leaf enforcement, inspect/build mismatch, root timelock/veto.
- Access-control symmetry, pending proposal cleanup, manager takeover trust boundary.
- Fee consistency, fee recipient correctness, zero-fee behavior, post-unpause skim guard.

