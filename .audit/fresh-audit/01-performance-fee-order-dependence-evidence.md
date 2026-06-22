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

## Official documentation intent evidence

The official Superform Economics documentation states:

- Performance fees are configurable by the strategist and are applied to profits above cost basis when users redeem.
- Performance fees are taken only from realized profits.
- Those fees are obtained periodically through the fee-skimming mechanism.
- The high-water mark records the last PPS at which performance fees were taken.
- Fees apply only to PPS growth above that baseline.
- Deposits and redemptions are described as PPS-neutral.

This is the missing design evidence. It means redemption is expected to remain compatible with performance-fee charging on realized gains. A redemption path that burns fee-bearing shares before the periodic skim and thereby eliminates the corresponding fee base contradicts that documented model.

The official Transaction Lifecycle documentation describes redemption fulfillment as freeing assets, validating PPS/slippage, and allowing user claims. It does not describe fulfillment as a fee-waiver mechanism.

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

The implementation violates the documented fee model.

It proves all of the following:

1. The same economic profit can produce different fee amounts.
2. Burning shares destroys part or all of the fee base.
3. A manager can selectively exempt one cohort while leaving another cohort fee-bearing.
4. The protocol and fee recipient permanently lose the waived amount.
5. No explicit redemption logic records or settles the disappearing fee liability.
6. Equal users exposed to the same gain can receive different fee treatment solely from manager call ordering.
7. Official documentation says performance fees apply to profits above cost basis when users redeem, which the current ordering-sensitive implementation fails to enforce.

## Final intent assessment

This is no longer merely design-dependent.

The official design says performance fees apply to realized profits in the redemption lifecycle and are periodically obtained through skim. Periodic collection does not imply that the underlying fee base may disappear when shares are burned. The implementation's ability to reduce or erase that fee base before skim conflicts with the documented economics.

The issue should therefore be treated as a valid fee-accounting bug rather than an intended market or protocol-design choice.

## Reproduction

- `test/audit/PreSkimRedeemFeeEscapePoC.t.sol`
- `test/audit/SelectivePreSkimExitFeeShiftPoC.t.sol`
