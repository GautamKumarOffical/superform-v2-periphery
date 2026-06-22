# Krait Fuzz Report — Superform v2 Periphery

**Date:** 2026-06-21
**Target:** `src/` — SuperVault, ValidatorBonding, SuperVaultAccountingLib
**Fuzz Runs:** 500 per invariant
**Compiler:** solc 0.8.30

---

## Executive Summary

| Status               | Count |
| -------------------- | ----- |
| **HOLDS**            | 10    |
| **VIOLATED**         | 1     |
| **INCONCLUSIVE**     | 16    |
| **Total Invariants** | 27    |

---

## VIOLATED Invariants

### INV-001: `computeMinNetOut` returns 0 when `expectedAssets > 0`

**Category:** bounds · **Priority:** High

**Contract:** [`SuperVaultAccountingLib`](src/libraries/SuperVaultAccountingLib.sol:33)
**Function:** [`computeMinNetOut`](src/libraries/SuperVaultAccountingLib.sol:33)

**Formal expression:**

```
expectedAssets = shares * avgPPS / PRECISION  (Floor)
minAssetsOut = expectedAssets * (10000 - slippage) / 10000  (Floor)
expectedAssets > 0  =>  minAssetsOut >= 1
```

**Counterexample:**

```
requestedShares   = 1_000_000
averageRequestPPS = 1
slippageBps       = 2
expectedAssets    = 1_000_000 * 1 / 1_000_000 = 1  (Floor)
minAssetsOut      = 1 * 9_998 / 10_000 = 0          (Floor)  ← violation
```

**Root cause:** Two consecutive `Math.Rounding.Floor` divisions compound. When `expectedAssets` rounds to 1 (the minimum positive value), any positive slippage tolerance causes the second Floor to collapse `minAssetsOut` to 0. The manager can claim `totalAssetsOut = 0` and the bounds check `0 >= 0 && 0 <= theoreticalAssets` passes vacuously.

**Impact:** A manager can call `fulfillRedeemRequests` with `totalAssetsOut[i] = 0` for controllers whose small positions produce `expectedAssets = 1`. The user's shares are burned with zero compensation. Exploitable with `requestedShares * avgPPS < 2 * PRECISION` for any positive slippage.

**Fix:** Change the second `mulDiv` to `Math.Rounding.Ceil`:

```diff
- minAssetsOut = expectedAssets.mulDiv(BPS_PRECISION - slippageBps, BPS_PRECISION, Math.Rounding.Floor);
+ minAssetsOut = expectedAssets.mulDiv(BPS_PRECISION - slippageBps, BPS_PRECISION, Math.Rounding.Ceil);
```

**Test file:** [`AccountingLibInvariants.t.sol`](.audit/invariant-tests/AccountingLibInvariants.t.sol) — `testFuzz_INV001_minAssetsOutNeverZero`

---

## Invariants That Hold

### Accounting Invariants

| ID      | Description                                                 | Formal Expression                           | Result               |
| ------- | ----------------------------------------------------------- | ------------------------------------------- | -------------------- |
| INV-002 | `averageWithdrawPrice` bounded by old/new fulfillment price | `oldAvg <= newAvg <= newPrice` or inverse   | **HOLDS** (500 runs) |
| INV-003 | `averageWithdrawPrice` returns non-zero with valid inputs   | `shares > 0 && assets > 0` => `result > 0`  | **HOLDS** (500 runs) |
| INV-004 | Value invariance: merged claimable <= total input value     | `maxClaimableAfter <= oldValue + newAssets` | **HOLDS** (500 runs) |

### ValidatorBonding Invariants

| ID          | Description                                            | Formal Expression                                     | Result               |
| ----------- | ------------------------------------------------------ | ----------------------------------------------------- | -------------------- |
| INV-005     | Bonded amount >= unbonding amount                      | `bond.amount >= bond.unbondingAmount`                 | **HOLDS** (500 runs) |
| INV-006     | Active operators have effective bond >= minimum        | `isBonded(op)` => `effective >= minimumBond`          | **HOLDS** (500 runs) |
| INV-006b    | Full unbond removes from active set                    | Full unbond => `isBonded() == false`                  | **HOLDS** (500 runs) |
| INV-007     | `minimumBond` within hard bounds                       | `MIN_MINIMUM_BOND <= minimumBond <= MAX_MINIMUM_BOND` | **HOLDS**            |
| INV-008     | `unbondingPeriod` within hard bounds                   | `MIN_UNBONDING <= unbondingPeriod <= MAX_UNBONDING`   | **HOLDS**            |
| INV-009     | Slash amount does not exceed bond                      | `slash(amount)` => `bond.amount -= amount`            | **HOLDS** (500 runs) |
| INV-005+009 | Slash during unbonding preserves `amount >= unbonding` | After slash, `bond.amount >= bond.unbondingAmount`    | **HOLDS** (500 runs) |

---

## Inconclusive Invariants

These invariants could not be tested in the current round due to scope, complexity, or dependency requirements.

| ID      | Contract             | Reason Not Tested                                                      |
| ------- | -------------------- | ---------------------------------------------------------------------- |
| INV-010 | ValidatorBonding     | Requires tracking total sUP supply — needs full ERC20 integration test |
| INV-011 | ECDSAPPSOracle       | Contract file appears empty/removed in current build                   |
| INV-012 | ECDSAPPSOracle       | Requires EIP-712 signature verification setup                          |
| INV-013 | ECDSAPPSOracle       | Contract file appears empty/removed in current build                   |
| INV-014 | SuperVaultAggregator | Requires full SuperVault triad deployment                              |
| INV-015 | SuperVaultAggregator | Requires SuperGovernor + fee config setup                              |
| INV-016 | SuperVaultAggregator | Requires oracle + forwardPPS integration                               |
| INV-017 | SuperVaultAggregator | Requires oracle integration                                            |
| INV-018 | SuperVaultStrategy   | Requires manager + strategy deployment                                 |
| INV-019 | SuperVaultStrategy   | Requires SuperGovernor + fee config setup                              |
| INV-020 | SuperVaultStrategy   | Requires timelock integration                                          |
| INV-021 | SuperVaultStrategy   | Requires ERC7540 redeem flow test                                      |
| INV-022 | SuperVault           | Requires full vault deployment with actors                             |
| INV-023 | SuperVault           | Requires aggregator pause integration                                  |
| INV-024 | SuperVault           | Requires aggregator pause integration                                  |
| INV-025 | SuperVault           | Requires oracle PPS updates                                            |

---

## All Invariants Table

| #   | ID      | Category           | Priority | Status       |
| --- | ------- | ------------------ | -------- | ------------ |
| 1   | INV-001 | bounds             | high     | **VIOLATED** |
| 2   | INV-002 | bounds             | medium   | HOLDS        |
| 3   | INV-003 | bounds             | medium   | HOLDS        |
| 4   | INV-004 | accounting         | high     | HOLDS        |
| 5   | INV-005 | accounting         | high     | HOLDS        |
| 6   | INV-006 | access-control     | high     | HOLDS        |
| 7   | INV-007 | bounds             | high     | HOLDS        |
| 8   | INV-008 | bounds             | medium   | HOLDS        |
| 9   | INV-009 | bounds             | high     | HOLDS        |
| 10  | INV-010 | token-conservation | medium   | INCONCLUSIVE |
| 11  | INV-011 | ordering           | high     | INCONCLUSIVE |
| 12  | INV-012 | bounds             | critical | INCONCLUSIVE |
| 13  | INV-013 | ordering           | medium   | INCONCLUSIVE |
| 14  | INV-014 | bounds             | high     | INCONCLUSIVE |
| 15  | INV-015 | economic           | high     | INCONCLUSIVE |
| 16  | INV-016 | economic           | high     | INCONCLUSIVE |
| 17  | INV-017 | ordering           | high     | INCONCLUSIVE |
| 18  | INV-018 | economic           | high     | INCONCLUSIVE |
| 19  | INV-019 | economic           | high     | INCONCLUSIVE |
| 20  | INV-020 | ordering           | high     | INCONCLUSIVE |
| 21  | INV-021 | accounting         | high     | INCONCLUSIVE |
| 22  | INV-022 | accounting         | high     | INCONCLUSIVE |
| 23  | INV-023 | access-control     | high     | INCONCLUSIVE |
| 24  | INV-024 | access-control     | medium   | INCONCLUSIVE |
| 25  | INV-025 | economic           | high     | INCONCLUSIVE |
| 26  | INV-026 | economic           | medium   | INCONCLUSIVE |
| 27  | INV-027 | access-control     | high     | INCONCLUSIVE |

---

## Test Files

Generated test files are preserved at:

- [`.audit/invariant-tests/AccountingLibInvariants.t.sol`](.audit/invariant-tests/AccountingLibInvariants.t.sol) — Tests INV-001 to INV-004 (pure library fuzzing)
- [`.audit/invariant-tests/ValidatorBondingInvariants.t.sol`](.audit/invariant-tests/ValidatorBondingInvariants.t.sol) — Tests INV-005 to INV-009 (state machine fuzzing with handler pattern)

To run: `forge test --match-path ".audit/invariant-tests/*.t.sol" --fuzz-runs 1000 -vvv`

---

> **Note:** Krait Fuzz focuses on invariant validation, not vulnerability discovery. The INV-001 violation corresponds to a finding independently confirmed by the Pashov solidity-auditor run (compound floor collapse in `computeMinNetOut`). All other tested invariants held across 500+ random sequences each, providing confidence in the correctness of the core arithmetic and bonding state machine.
