# GATE-005: Compound Floor Collapse in `computeMinNetOut`

**Verdict:** True arithmetic edge case / Low-Informational / out of scope under the current trust model.

## Verified behavior

`computeMinNetOut()` floors twice:

1. `expectedAssets = floor(requestedShares * averageRequestPPS / precision)`
2. `minAssetsOut = floor(expectedAssets * (10_000 - slippageBps) / 10_000)`

With default 50 BPS slippage, `expectedAssets == 1` produces `minAssetsOut == 0`.

`fulfillRedeemRequests()` accepts `totalAssetsOut == 0` whenever `minAssetsOut == 0` and `theoreticalAssets >= 0`. It then:

- clears the user's pending redemption state;
- burns the escrowed shares;
- skips the asset transfer because total output is zero.

A one-share-base-unit redemption is permitted because `requestRedeem()` only rejects `shares == 0`; there is no minimum redemption size.

## Impact analysis

- Immediate default-slippage impact is normally dust: at request time the first conversion must produce at most one smallest asset unit for the second floor to collapse to zero.
- The code does not mathematically cap later loss to one unit because `minAssetsOut` remains anchored to request-time PPS while `theoreticalAssets` uses current PPS. If PPS rises before fulfillment, the manager can still pass zero while the current theoretical value is larger.
- The manager does not directly receive the burned value; remaining vault shareholders benefit from the unclaimed assets.

## Trust-model gate

Only an authorized manager, or a session key explicitly granted fulfillment permission, can call `fulfillRedeemRequests()` and choose `totalAssetsOut == 0`.

The bounty excludes malicious or suboptimal actions by primary and secondary strategists. No permissionless path, authority bypass, or attacker-profit path was identified.

## Fix note

Changing only the second division to `Math.Rounding.Ceil` prevents `expectedAssets == 1` from collapsing to zero, but does not fix cases where the first conversion already returns zero. A complete defensive change should reject redemptions whose request-time expected assets are zero and round the slippage floor upward.

## Result

Killed as a bounty candidate. Retain as a low/informational defensive-accounting issue: zero-asset fulfillment and share burning are technically possible, but deliberate exploitation requires a trusted manager and normally affects dust-sized requests.
