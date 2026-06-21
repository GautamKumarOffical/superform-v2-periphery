# 🔐 Security Review — Superform v2 Periphery

---

## Scope

|                                  |                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| -------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Mode**                         | ALL                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| **Files reviewed**               | `Bank.sol` · `SuperBank.sol` · `SuperGovernor.sol`<br>`SuperVault.sol` · `SuperVaultAggregator.sol` · `SuperVaultBatchOperator.sol`<br>`SuperVaultEscrow.sol` · `SuperVaultExecutor.sol` · `SuperVaultStrategy.sol`<br>`ValidatorBonding.sol` · `ECDSAPPSOracle.sol` · `FixedPriceOracle.sol`<br>`SuperOracle.sol` · `SuperOracleBase.sol` · `SuperOracleL2.sol`<br>`AbstractMorphoOracle.sol` · `MorphoBorrowCostOracle.sol` · `MorphoLendYieldSourceOracle.sol`<br>`SuperformGasOracle.sol` · `AssetMetadataLib.sol` · `SuperVaultAccountingLib.sol`<br>`Up.sol` · `UpOFT.sol` · `UpOFTAdapter.sol` |
| **Confidence threshold (1-100)** | 75                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |

Completeness: 18 unique (Contract, function) in raw, 18 covered in final.

---

## Findings

[95] **1. Non-Standard EIP-712 Encoding in ECDSAPPSOracle**

`ECDSAPPSOracle._validateProofs` · Confidence: 95

**Description**
EIP-712 struct hash uses `abi.encodePacked` instead of `abi.encode`, producing a non-standard digest that diverges from all standard EIP-712 signing libraries (ethers, viem, MetaMask).

**Fix**

```diff
-        keccak256(
-            abi.encodePacked(
-                UPDATE_PPS_TYPEHASH,
-                params.strategy,
-                params.pps,
-                params.timestamp,
-                noncePerStrategy[params.strategy]
-            )
-        )
+        keccak256(
+            abi.encode(
+                UPDATE_PPS_TYPEHASH,
+                params.strategy,
+                params.pps,
+                params.timestamp,
+                noncePerStrategy[params.strategy]
+            )
+        )
```

## [agents: 4, 9]

[92] **2. Session Key Reactivation After Manager Reinstatement**

`SuperVaultExecutor.isSessionKeyValid` · Confidence: 92

**Description**
`changePrimaryManager` and `executeChangePrimaryManager` in SuperVaultAggregator do not increment `_strategyGeneration` or call `invalidateAllSessionKeys()`. Session keys granted by manager A survive A→B→A reinstatement cycle, reactivating compromised keys.

**Fix (Option A — invalidate on change)**

```diff
  function changePrimaryManager(address strategy, address newManager, address newFeeRecipient) ... {
      ...
+     ISuperVaultExecutor(getSuperVaultExecutor(strategy)).invalidateAllSessionKeys(strategy);
      ...
  }
```

**Fix (Option B — increment generation)**

```diff
  function changePrimaryManager(address strategy, address newManager, address newFeeRecipient) ... {
      ...
+     ISuperVaultExecutor(getSuperVaultExecutor(strategy)).incrementStrategyGeneration(strategy);
      ...
  }
```

## [agents: 2, 3, 4, 5, 8, 11, 12]

[90] **3. Timestamp Monotonicity Grief via updatePPSAfterSkim**

`SuperVaultAggregator.updatePPSAfterSkim` + `_forwardPPS` · Confidence: 90

**Description**
`updatePPSAfterSkim` sets `lastUpdateTimestamp = block.timestamp`, but `_forwardPPS` requires `args.timestamp > lastUpdateTimestamp`. Oracle-signed timestamps are bounded by current block time (validators can't sign future timestamps). After every skim, all pending oracle signatures have timestamps ≤ block.timestamp, violating Property 7. The first post-skim PPS update is silently dropped. Repeated skims can freeze PPS updates indefinitely while burning validator nonces.

**Fix**

```diff
  function updatePPSAfterSkim(uint256 newPPS, uint256 fee) external {
      ...
-     data.lastUpdateTimestamp = block.timestamp;
+     // Do NOT update lastUpdateTimestamp — skims don't produce signed oracle timestamps
      ...
  }
```

## [agents: 3, 5, 8, 11, 12]

[88] **3. Stale-PPS Deviation Threshold Bypass on First Post-Unpause Update**

`SuperVaultAggregator._forwardPPS` · Confidence: 88

**Description**
The deviation threshold check is skipped when `ppsStale = true` (line 5260: `&& !_strategyData[args.strategy].ppsStale`). After unpause, `ppsStale` remains `true` until a fresh oracle update arrives, so the first post-unpause PPS update sets any value with zero deviation validation. A M-of-N validator quorum can set arbitrary PPS post-unpause.

**Fix**

```diff
-     if (currentPPS > 0 && !ppsStale) {
+     if (currentPPS > 0) {
          // deviation check
      }
```

## [agents: 3, 6, 7]

[85] **4. Compound Floor Collapse in computeMinNetOut**

`SuperVaultAccountingLib.computeMinNetOut` · Confidence: 85

**Description**
Two consecutive `Math.Rounding.Floor` divisions collapse `minAssetsOut = 0` for small positions where `shares × PPS / PRECISION < ~1.005` asset units. The bounds check `0 ≥ 0 && 0 ≤ theoreticalAssets` passes vacuously, letting a manager pass `totalAssetsOut = 0` to burn user shares with zero compensation.

**Fix**

```diff
  minAssetsOut = expectedAssets.mulDiv(
      BPS_PRECISION - slippageBps,
      BPS_PRECISION,
-     Math.Rounding.Floor
+     Math.Rounding.Ceil
  );
```

## [agents: 10]

[82] **5. Anyone Can Create Malicious SuperVaults**

`SuperVaultAggregator.createVault` · Confidence: 82

**Description**
`createVault()` has no access control — any address can deploy vault instances with arbitrary names, symbols, and manager assignments. Creates phishing vectors where impersonated vaults ("sfUSDC", "Superform USDC Vault") appear legitimate to external integrators. The deployer sets `mainManager = attacker`.

**Fix**

```diff
  function createVault(CreateVaultParams calldata params) external
+     onlyRole(SUPER_VAULT_CREATOR_ROLE)
      returns (address vault_, address strategy_, address escrow_)
  {
```

## [agents: 2]

[80] **6. HWM Reset on Fee Config Update Enables Fee Extraction on Recovery**

`SuperVaultStrategy.executeVaultFeeConfigUpdate` · Confidence: 80

**Description**
`executeVaultFeeConfigUpdate` unconditionally resets `vaultHwmPps = currentPPS`. A manager can propose a fee config during a market dip, execute after the 7-day timelock, reset the HWM to the dip level, then extract performance fees on the recovery — charging for value that was already earned before the dip.

**Fix**

```diff
- vaultHwmPps = currentPPS;
+ vaultHwmPps = Math.max(currentPPS, vaultHwmPps);
```

## [agents: 7]

[80] **7. PPS Drop Locks User Shares Between Request and Fulfillment**

`SuperVaultStrategy.fulfillRedeemRequests` · Confidence: 80

**Description**
`minAssetsOut` is anchored to `averageRequestPPS` (request-time, possibly higher) while `theoreticalAssets` is anchored to `currentPPS` (fulfillment-time, possibly lower). When PPS drops, the interval `[minAssetsOut, theoreticalAssets]` becomes empty and fulfillment reverts, locking user shares in escrow.

**Fix**

```diff
  // Use fulfillment-time PPS for both bounds when PPS has dropped
+ uint256 fulfillmentPPS = _getAggregator().getStrategyPPS(address(this));
+ if (fulfillmentPPS < averageRequestPPS) {
+     minAssetsOut = shares.mulDiv(fulfillmentPPS, PRECISION);
+ }
```

## [agents: 3, 6, 11]

[78] **8. SuperVaultEscrow Implementation Initialization Hijack**

`SuperVaultEscrow.initialize` · Confidence: 78

**Description**
`SuperVaultEscrow.initialize()` uses a custom `bool initialized` flag instead of OpenZeppelin's `initializer` modifier. Unlike `SuperVault` and `SuperVaultStrategy`, `SuperVaultEscrow` has no `_disableInitializers()` in its constructor, allowing anyone to initialize the implementation contract with arbitrary parameters.

**Fix**

```diff
  constructor() {
+     _disableInitializers();
  }
```

## [agents: 2]

[75] **9. Performance Fee Dilution via Post-Growth Deposits**

`SuperVaultStrategy.skimPerformanceFee` · Confidence: 75

**Description**
`skimPerformanceFee` computes profit as `(currentPPS - hwmPps) × totalSupply`, where `totalSupply` is read at skim time. Deposits made after PPS growth inflate totalSupply without contributing to profit, overcharging existing shareholders.

**Fix (Option A — snapshot totalSupply at HWM)**

```
Snapshot totalSupply at HWM update time and use frozen value for subsequent skims.
```

**Fix (Option B — cumulative fee per share)**

```
Track cumulative fee accrual per-share (like MasterChef rewards per LP token) instead of HWM × totalSupply.
```

## [agents: 7, 12]

[75] **10. Batch Nonce Burn on Soft Rejections**

`ECDSAPPSOracle._forwardValidEntries` · Confidence: 75

**Description**
Nonces increment for ALL strategies in a validated batch even when `forwardPPS` skips strategies via `continue` (stale timestamp, paused, rate limit). A strategy can have its nonce consumed without receiving a PPS update, forcing validators to re-sign.

**Fix**

```
Track which strategies were actually updated by forwardPPS and only increment nonces for those.
```

## [agents: 3, 4, 5, 8, 9, 11, 12]

[75] **11. Fetching/Sending ETH Prior to Balance Check in Hook Refund**

`SuperVaultExecutor._executeHooksInternal` · Confidence: 75

**Description**
Refund = `address(this).balance - balanceBefore`, where `balanceBefore = pre-call balance - msg.value`. If a hook execution sends ETH to the executor, that ETH inflates the refund, letting a session key holder extract unrelated ETH from the executor.

**Fix**

```diff
- refund = address(this).balance - balanceBefore;
+ refund = Math.min(address(this).balance - balanceBefore, msg.value);
```

## [agents: 12]

[75] **12. fulfillRedeemRequests Burns Shares Before Asset Transfer**

`SuperVaultStrategy.fulfillRedeemRequests` · Confidence: 75

**Description**
Shares are burned from escrow via `vault.burnShares()` BEFORE assets are transferred to escrow via `_asset.safeTransfer()`. Fee-on-transfer tokens or partially successful transfers result in escrow lacking assets for claimed withdrawals while shares are already destroyed.

**Fix**

```diff
  // Transfer assets to escrow first, then burn shares
+ _asset.safeTransfer(escrow, totalNetAssetsOut);
  ISuperVault(_vault).burnShares(totalRequestedShares);
- _asset.safeTransfer(escrow, totalNetAssetsOut);
```

## [agents: 12]

[75] **13. Oracle Failure Silently Waives Upkeep Costs**

`SuperVaultAggregator.forwardPPS` · Confidence: 75

**Description**
`getUpkeepCostPerSingleUpdate` is wrapped in `try/catch` that silently sets `upkeepCost = 0` on failure. A malfunctioning gas oracle or misconfigured feed makes every PPS update free (`isExempt = true`), bypassing the entire upkeep payment system.

**Fix**

```diff
  try SUPER_GOVERNOR.getUpkeepCostPerSingleUpdate(msg.sender) returns (uint256 cost) {
      upkeepCost = cost;
  } catch {
-     upkeepCost = 0;
+     upkeepCost = type(uint256).max;  // Make it unpayable rather than free
  }
```

## [agents: 1, 3, 4, 5, 6]

---

## Leads

- **Bank.\_executeHooks unrestricted hook targets** — [`Bank.sol:122`](v2-periphery/src/Bank.sol:122) — Code smells: missing aggregator block, full gas forwarding — Assembly call forwards all remaining gas to hook-controlled targets with no address restrictions, unlike SuperVaultStrategy which at least blocks the aggregator. A compromised registered hook can target any contract including SuperGovernor. [agents: 8, 9, 12]

- **AbstractMorphoOracle IRM failure silently returns stale data** — [`AbstractMorphoOracle.sol:605`](v2-periphery/src/oracles/AbstractMorphoOracle.sol:605) — Code smells: catch block returns 0 interest — `borrowRateView()` failure is silently swallowed, returning stale market data as if no interest accrued, with no way for callers to detect the failure. [agent: 9]

- **ValidatorBonding.slash unbonding deadline reset** — [`ValidatorBonding.sol:7751`](v2-periphery/src/ValidatorBonding.sol:7751) — Code smells: unbonding deadline deleted — When `slash()` pushes an unbonding operator below minimumBond, it deletes `unbondingDeadline` and `unbondingAmount`. The beneficiary loses unbonding queue position and must restart the full `requestUnbond` cycle. [agents: 7, 8]

- **SuperOracleBase.\_scaleQuoteAmount intermediate overflow** — [`SuperOracleBase.sol:2023`](v2-periphery/src/oracles/SuperOracleBase.sol:2023) — Code smells: multiplication outside Math.mulDiv — `uint256(answer) × 10**quoteDecimals` happens outside `Math.mulDiv`'s 512-bit protection. Not triggered with standard feeds/tokens but latent risk with custom feeds. [agents: 1, 10]

- **PendingCancelRedeemRequest permanently stuck** — [`SuperVaultStrategy.fulfillRedeemRequests`](v2-periphery/src/SuperVault/SuperVaultStrategy.sol:6434) — Code smells: Manager can process a controller with `pendingCancelRedeemRequest = true`, leaving the flag permanently stuck with no recovery path. Controller cannot make future redeem requests. [agent: 5]

- **ForwardPPS deviation check drains upkeep on skipped strategies** — [`SuperVaultAggregator._forwardPPS`](v2-periphery/src/SuperVault/SuperVaultAggregator.sol:1269) — Code smells: Upkeep deducted before auto-pause — Strategies pay upkeep for PPS updates that fail deviation checks, before being auto-paused. Validator can submit deviating PPS to drain upkeep balance. [agent: 7]

---

## Findings List

| #   | Confidence | Title                                                             |
| --- | ---------- | ----------------------------------------------------------------- |
| 1   | [95]       | Non-Standard EIP-712 Encoding in ECDSAPPSOracle                   |
| 2   | [92]       | Session Key Reactivation After Manager Reinstatement              |
| 3   | [90]       | Timestamp Monotonicity Grief via updatePPSAfterSkim               |
| 4   | [88]       | Stale-PPS Deviation Threshold Bypass on First Post-Unpause Update |
| 5   | [85]       | Compound Floor Collapse in computeMinNetOut                       |
| 6   | [82]       | Anyone Can Create Malicious SuperVaults                           |
| 7   | [80]       | HWM Reset on Fee Config Update Enables Fee Extraction on Recovery |
| 8   | [80]       | PPS Drop Locks User Shares Between Request and Fulfillment        |
| 9   | [78]       | SuperVaultEscrow Implementation Initialization Hijack             |
| 10  | [75]       | Performance Fee Dilution via Post-Growth Deposits                 |
| 11  | [75]       | Batch Nonce Burn on Soft Rejections                               |
| 12  | [75]       | Fetching/Sending ETH Prior to Balance Check in Hook Refund        |
| 13  | [75]       | fulfillRedeemRequests Burns Shares Before Asset Transfer          |
| 14  | [75]       | Oracle Failure Silently Waives Upkeep Costs                       |

---

> ⚠️ This review was performed by an AI assistant. AI analysis can never verify the complete absence of vulnerabilities and no guarantee of security is given. Team security reviews, bug bounty programs, and on-chain monitoring are strongly recommended. For a consultation regarding your projects' security, visit [https://www.pashov.com](https://www.pashov.com)
