# Superform v2 Periphery — Invariant Catalog

## Library Invariants (SuperVaultAccountingLib)

### INV-001: minAssetsOut must be ≥ 1 when expectedAssets > 0

- **Category**: bounds
- **Priority**: high
- **Formal**: `expectedAssets = shares * avgPPS / precision` → if `expectedAssets > 0`, then `minAssetsOut >= 1`
- **Risk**: Violation allows manager to steal shares with 0 assets (compound floor collapse)
- **Functions**: `computeMinNetOut`

### INV-002: averageWithdrawPrice is bounded by [oldAvgPrice, newFulfillmentPrice]

- **Category**: bounds
- **Priority**: medium
- **Formal**: `oldAvgPrice <= newAvgPrice <= newFulfillmentPrice` (or inverse if new price is lower)
- **Functions**: `calculateAverageWithdrawPrice`

### INV-003: calculateAverageWithdrawPrice never returns 0 when inputs > 0

- **Category**: bounds
- **Priority**: medium
- **Formal**: `shares > 0 && assets > 0` → `result > 0`
- **Functions**: `calculateAverageWithdrawPrice`

### INV-004: calculateAverageWithdrawPrice preserves value invariance

- **Category**: accounting
- **Priority**: high
- **Formal**: `newTotalAssets * precision / newTotalShares` with Floor rounding means the sum of individual claims can never exceed the total pool
- **Functions**: `calculateAverageWithdrawPrice`

## ValidatorBonding Invariants

### INV-005: Bonded amount must always ≥ unbonding amount

- **Category**: accounting
- **Priority**: high
- **Formal**: `bond.amount >= bond.unbondingAmount`
- **Functions**: `addBond`, `bondFor`, `requestUnbond`, `executeUnbond`, `cancelUnbond`, `slash`

### INV-006: Active set operators must have bonded amount ≥ minimumBond

- **Category**: access-control
- **Priority**: high
- **Formal**: `isBonded(operator)` → `bond.amount - bond.unbondingAmount >= minimumBond`
- **Functions**: `addBond`, `executeUnbond`, `slash`

### INV-007: minimumBond must be within [MIN_MINIMUM_BOND, MAX_MINIMUM_BOND]

- **Category**: bounds
- **Priority**: high
- **Formal**: `1e18 <= minimumBond <= 100_000_000e18`
- **Functions**: `proposeMinimumBond`, constructor

### INV-008: unbondingPeriod must be within [MIN_UNBONDING_PERIOD, MAX_UNBONDING_PERIOD]

- **Category**: bounds
- **Priority**: medium
- **Formal**: `1 days <= unbondingPeriod <= 365 days`
- **Functions**: `proposeUnbondingPeriod`, constructor

### INV-009: slash amount must not exceed total bond

- **Category**: bounds
- **Priority**: high
- **Formal**: `amount <= bond.amount`
- **Functions**: `slash`

### INV-010: Total sUP supply conservation across bonding/unbonding

- **Category**: token-conservation
- **Priority**: medium
- **Formal**: Sum of all operator bond amounts equals total sUP deposited into the contract
- **Functions**: `addBond`, `bondFor`, `executeUnbond`, `slash`

## ECDSAPPSOracle Invariants

### INV-011: Nonce must increment monotonically per strategy

- **Category**: ordering
- **Priority**: high
- **Formal**: Each successful `forwardPPS` call increments `noncePerStrategy[strategy]` by exactly 1
- **Functions**: `updatePPS`, `_forwardValidEntries`

### INV-012: EIP-712 digest must use standard encoding

- **Category**: bounds
- **Priority**: critical
- **Formal**: `_hashTypedDataV4(keccak256(abi.encode(...)))` — encoding must match spec
- **Functions**: `_validateProofs`

### INV-013: Unique sorted strategies in batch

- **Category**: ordering
- **Priority**: medium
- **Formal**: `strategies` array must be strictly increasing and unique
- **Functions**: `updatePPS`

## SuperVaultAggregator Invariants

### INV-014: PPS > 0 always

- **Category**: bounds
- **Priority**: high
- **Formal**: `getPPS(strategy) > 0`
- **Functions**: `createVault`, `_forwardPPS`, `updatePPSAfterSkim`

### INV-015: Performance fee cap

- **Category**: economic
- **Priority**: high
- **Formal**: `performanceFeeBps <= MAX_PERFORMANCE_FEE` (5100 = 51%)
- **Functions**: `proposeVaultFeeConfigUpdate`

### INV-016: PPS deviation check

- **Category**: economic
- **Priority**: high
- **Formal**: For non-stale strategies: `abs(newPPS - oldPPS) * PRECISION / oldPPS <= deviationThreshold`
- **Functions**: `_forwardPPS`

### INV-017: Timestamp monotonicity

- **Category**: ordering
- **Priority**: high
- **Formal**: `forwardPPS` timestamp must be strictly > `lastUpdateTimestamp`
- **Functions**: `_forwardPPS`, `updatePPSAfterSkim`

## SuperVaultStrategy Invariants

### INV-018: vaultHwmPps must be ≤ currentPPS

- **Category**: economic
- **Priority**: high
- **Formal**: `vaultHwmPps <= currentPPS` (cannot skim without growth)
- **Functions**: `skimPerformanceFee`, `executeVaultFeeConfigUpdate`

### INV-019: Management fee cap

- **Category**: economic
- **Priority**: high
- **Formal**: `managementFeeBps <= MAX_MANAGEMENT_FEE` (5000 = 50%)
- **Functions**: `proposeVaultFeeConfigUpdate`

### INV-020: Fee change timelock

- **Category**: ordering
- **Priority**: high
- **Formal**: `executeVaultFeeConfigUpdate` must be called ≥ 7 days after proposal
- **Functions**: `executeVaultFeeConfigUpdate`

### INV-021: Pending redeem must match shares in escrow

- **Category**: accounting
- **Priority**: high
- **Formal**: `escrow.balanceOf(user) >= pendingRedeemRequest(user)`
- **Functions**: `_handleRequestRedeem`

## SuperVault Invariants

### INV-022: totalSupply = sum(balanceOf) + escrow balance

- **Category**: accounting
- **Priority**: high
- **Formal**: `totalSupply() == sum(balanceOf(i)) + balanceOf(escrow)`
- **Functions**: `deposit`, `mint`, `redeem`, `withdraw`, `requestRedeem`, `cancelRedeemRequest`

### INV-023: maxDeposit = 0 when strategy paused

- **Category**: access-control
- **Priority**: high
- **Formal**: `isStrategyPaused(strategy) → maxDeposit(any) == 0`
- **Functions**: `maxDeposit`

### INV-024: maxMint = 0 when strategy paused

- **Category**: access-control
- **Priority**: medium
- **Formal**: `isStrategyPaused(strategy) → maxMint(any) == 0`
- **Functions**: `maxMint`

### INV-025: totalAssets _ precision ≥ totalSupply _ PPS

- **Category**: economic
- **Priority**: high
- **Formal**: `totalAssets() * PRECISION >= totalSupply() * getPPS()`
- **Functions**: `deposit`, `mint`, `totalAssets`

## SuperBank Invariants

### INV-026: Hook output must satisfy slippage check

- **Category**: economic
- **Priority**: medium
- **Formal**: `getOutAmount() >= expectedAssetsOrSharesOut`
- **Functions**: `_executeHooks`

### INV-027: Hook must be registered in the Merkle tree

- **Category**: access-control
- **Priority**: high
- **Formal**: Every executed hook must have valid Merkle proof matching a stored root
- **Functions**: `_executeHooks`
