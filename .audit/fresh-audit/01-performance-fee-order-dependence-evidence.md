# Performance Fee Order Dependence — Evidence Record

## Question

Does the protocol intend performance fees to remain economically attributable to shares that participated in gains above the high-water mark, or do fees exist only at the instant `skimPerformanceFee()` is called?

## Repository statements

The security specification defines performance fees using:

```solidity
ppsGrowth = currentPPS - vaultHwmPps;
profit = floor(ppsGrowth * totalSupply / PRECISION);
fee = ceil(profit * performanceFeeBps / BPS_PRECISION);
```

It also states:

- Performance fees are charged only when `currentPPS > vaultHwmPps`.
- Fees are a percentage of profit above the HWM.
- `skimPerformanceFee()` transfers the fee and reduces PPS.
- Fee skimming is decoupled from PPS updates.

The specification does not state that redemption fulfillment intentionally waives unskimmed performance fees.

## Proven implementation behavior

### Path A — skim before redeem

Initial state:

- 100 total shares
- HWM = 1.0
- PPS = 2.0
- Performance fee = 10%
- Economic profit above HWM = 100 assets

Calling `skimPerformanceFee()` first collects 10 assets.

### Path B — redeem before skim

The same state and same economic profit exist.

If 50 shares are fulfilled and burned before skim:

- total supply falls to 50
- the same HWM and PPS remain
- `skimPerformanceFee()` now calculates profit using only 50 shares
- only 5 assets are collected

If all 100 shares are fulfilled and burned before skim:

- total supply becomes zero
- `skimPerformanceFee()` returns early
- zero fee is collected

Therefore:

```text
fee(skim -> redeem) != fee(redeem -> skim)
```

The difference is caused solely by operation ordering. No market price, fee rate, HWM, validator input, or economic gain changes between the two paths.

## Two-user fairness proof

Alice and Bob each hold 50 shares through the same PPS increase from 1.0 to 2.0.

Control path:

- skim first
- both positions fall from 100 assets gross value to 95 assets net value
- equal users receive equal fee treatment

Selective path:

- fulfill Alice before skim
- Alice exits with 100 assets
- skim after Alice's shares are burned
- Bob remains worth 95 assets
- only 5 assets of the expected 10-asset fee are collected

Equivalent users exposed to the same gain receive different net outcomes solely because one redemption was processed before fee crystallisation.

## Reproduction status

`test/audit/SelectivePreSkimExitFeeShiftPoC.t.sol` was executed successfully with all three tests passing:

- `test_Control_SkimFirstTreatsEqualUsersEqually()`
- `test_PoC_ManagerCanExemptAliceAndLeaveBobAsOnlyRemainingFeeBase()`
- `test_PoC_TotalFeeDependsOnlyOnCallOrdering()`

This confirms the selective fee exemption and the reduction of total fees from 10 assets to 5 assets are reproducible on the current audited code.

## What this proves

The implementation has an undocumented order-dependent fee waiver.

It proves all of the following:

1. The same economic profit can produce different fee amounts.
2. Burning shares destroys part or all of the fee base.
3. A manager can selectively exempt one cohort while leaving another cohort fee-bearing.
4. The protocol and fee recipient permanently lose the waived amount.
5. No explicit redemption logic records or settles the disappearing fee liability.
6. Equal users exposed to the same gain can receive different fee treatment solely from manager call ordering.

## What remains design-dependent

The repository does not yet provide an explicit sentence answering whether:

- performance fees accrue economically once PPS exceeds HWM; or
- managers may intentionally waive fees by fulfilling redemptions before skim.

A maintainer statement or external protocol documentation resolving that question would determine final bounty classification.

## Reproduction

- `test/audit/PreSkimRedeemFeeEscapePoC.t.sol`
- `test/audit/SelectivePreSkimExitFeeShiftPoC.t.sol`
