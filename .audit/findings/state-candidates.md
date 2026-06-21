# Krait State Audit Candidates

## Coupled State Dependency Map

### SuperVault / SuperVaultStrategy / SuperVaultEscrow
| State | Coupled With | Invariant |
|-------|--------------|-----------|
| Escrowed shares | `pendingRedeemRequest[controller]` | Shares escrowed for a request should match pending shares until fulfillment or cancellation. |
| Burned escrow shares | `maxWithdraw[controller]`, `averageWithdrawPrice[controller]` | Fulfilled shares are burned once; claimable assets are tracked by `maxWithdraw`. |
| `maxWithdraw` | Escrow asset balance | Sum of claimable assets should be covered by assets held by escrow. |
| `averageRequestPPS` | `pendingRedeemRequest` | Average request PPS resets when pending shares are cleared. |
| `vaultHwmPps` | aggregator PPS | HWM changes after fee skim/config reset should match PPS baseline. |

### SuperVaultAggregator
| State | Coupled With | Invariant |
|-------|--------------|-----------|
| `pps` | `lastUpdateTimestamp`, `ppsStale`, `isPaused` | Accepted PPS updates advance timestamp and clear stale flag; rejected updates should not mutate PPS. |
| `strategyUpkeepBalance` | `claimableUpkeep` | Deducted upkeep is added to claimable upkeep once. |
| pending manager/root/min-interval proposals | current manager/root/min-interval state | Manager changes clear obsolete proposals. |
| `bannedLeaves` | global/strategy root validation | Banned global leaves are rejected on the global-root validation path. |

### ValidatorBonding
| State | Coupled With | Invariant |
|-------|--------------|-----------|
| `bond.amount` | `_operators`, `status`, `unbondingAmount` | Active operators must have bonded status and enough non-unbonding amount. |
| `unbondingAmount` | `unbondingDeadline`, `unbondingInitiator` | Pending unbond state clears on execute/cancel/slash below minimum. |

## Desynchronization Candidates

No state desynchronization candidate survived to H/M severity in this pass.

### Checked And Killed: ERC7540 Partial Claims
`SuperVault.redeem(shares)` and `withdraw(assets)` do not burn shares at claim time because fulfillment already burns escrowed shares through `SuperVaultStrategy.fulfillRedeemRequests()` -> `SuperVault.burnShares()`. Claim-time state is asset-based (`maxWithdraw`) and capped before `SuperVaultEscrow.returnAssets()`. Rounding can make the event/input `shares` imprecise, but no path was found to claim more assets than `maxWithdraw`.

