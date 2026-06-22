# Fresh Audit — Protocol Model and Invariants

This audit starts from the intended system model rather than the existing AI-generated findings.

## System model

### SuperVault

User-facing ERC-4626/ERC-7540 entry point.

- Deposits are synchronous.
- Redeems are asynchronous.
- Shares requested for redemption move to escrow rather than being burned immediately.
- Claim and cancellation operations must conserve shares and assets across Vault, Strategy, and Escrow.

### SuperVaultStrategy

Active vault component.

- Receives deposited assets.
- Executes manager-approved hook bundles against external protocols.
- Tracks pending and claimable redemption accounting.
- Calculates and transfers management/performance fees.
- Uses aggregator PPS as the authoritative accounting price.

### SuperVaultEscrow

Passive custody component.

- Holds shares during pending redemption requests.
- Holds assets after fulfillment until users claim.
- Only the paired vault may instruct transfers.

### SuperVaultAggregator

Factory, registry, authorization hub, pause controller, and PPS source of truth.

- Creates isolated Vault/Strategy/Escrow triads.
- Stores manager assignments and strategy state.
- Accepts PPS updates only from the active PPS oracle.
- Applies timing, staleness, pause, deviation, and upkeep controls.

### ECDSAPPSOracle

Validator-quorum gateway.

- Verifies strategy-specific signed PPS messages.
- Binds signatures to PPS, timestamp, strategy, and nonce.
- Forwards validated entries to the aggregator.

### SuperVaultExecutor

Delegated manager execution layer.

- Primary managers grant scoped session-key permissions.
- Session keys can execute hooks, fulfill redemptions, skim fees, and pause/unpause depending on permission bits.
- Supports direct calls and ERC-4337 execution.

### SuperVaultBatchOperator

Operational helper for user withdrawals/redemptions.

- Requires explicit user operator approval at each vault.
- Only the configured OPERATOR_ROLE may submit batches.
- Individual failures are skipped rather than reverting the whole batch.

## Trust boundaries

Trusted by the bounty model:

- SuperGovernor and governance roles.
- Primary and secondary managers/curators.
- Validator quorum.

Still security relevant:

- Any path that bypasses those roles.
- Any invariant failure that occurs during honest or merely permitted operation.
- Accounting behavior that silently charges, burns, duplicates, strands, or misattributes user value.
- Cross-contract state divergence where each local check passes but the overall system becomes insolvent or inconsistent.

## Core invariants

### Asset and share conservation

1. A deposit must mint shares only after the corresponding net assets reach the strategy.
2. A redeem request must not destroy shares until claimable assets are fully accounted for.
3. Burned shares must correspond to assets credited to the same controller, except explicit fees authorised by configuration.
4. Escrow-held shares plus circulating shares must reconcile with total supply before fulfillment.
5. Escrow claimable assets must never exceed assets actually transferred to escrow.
6. Cancellation must restore exactly the shares that remain pending.
7. Batch processing must not allow one controller's state or assets to subsidise another controller.

### PPS integrity

8. A stored PPS update must be authorised by the configured oracle path or an explicitly defined fee-skim adjustment.
9. PPS timestamps must remain monotonic without creating unbounded liveness failure.
10. A rejected PPS update must not desynchronise signer nonces in a way that creates prolonged loss or pause.
11. Pause/unpause transitions must not permit stale or pre-unpause signatures to become authoritative.
12. Fee skims must lower PPS by exactly the assets extracted and must not create a mismatch between strategy assets, vault supply, and stored PPS.

### Fee integrity

13. Performance fees must be charged only on economic gains that are fee-bearing under the intended high-water-mark policy.
14. High-water marks must not be lowered through unrelated configuration changes.
15. Deposits, withdrawals, and supply changes must not cause old gains to be charged twice or charged to the wrong cohort.
16. Fee extraction must not exceed liquid assets or configured caps.
17. Fee-recipient changes must not change fee accrual history unless explicitly intended and disclosed.

### Authorization

18. Manager authority must be strategy-specific and must not leak across vaults.
19. Session-key authority must remain bound to the granting manager, active generation, expiry, and permission mask.
20. Manager replacement must not revive stale delegated authority unexpectedly.
21. Hook execution must remain constrained to approved hook-plus-parameter leaves.
22. Executor and batch-helper contracts must not gain custody rights beyond explicit user or manager approval.

### Hook and ETH accounting

23. Hook output accounting must use transaction-local value changes and must not include unrelated balances.
24. ETH refunds must never transfer ETH that existed before the caller's operation or ETH belonging to another execution context.
25. Failed refunds must not strand or redirect user ETH without a recoverable accounting path.
26. Hook result state must be reset so one execution cannot reuse another execution's output.

### Liveness

27. A single malformed controller, signature, or hook result must not permanently block unrelated users where batching is intended to isolate failures.
28. Every pending redemption must have a reachable fulfillment or cancellation path under normal curator operation.
29. Timelocked changes must remain observable and executable/cancellable without hidden state overwrite.
30. Stale PPS and pause recovery must not create circular conditions that prevent all recovery actions.

## Audit order

1. Trace deposit/mint/request/fulfill/claim/cancel conservation end to end.
2. Trace hook execution and ETH/token balance deltas.
3. Rebuild performance-fee accounting across PPS growth, drawdown, deposits, withdrawals, and config changes.
4. Audit manager handover and session-key lifecycle.
5. Audit PPS acceptance/rejection state machine and nonce transitions.
6. Audit batch isolation, escrow custody, and cross-controller accounting.
7. Convert every surviving hypothesis into a local Foundry PoC before assigning severity.
