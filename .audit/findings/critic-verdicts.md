# Krait Critic Verdicts

## DET-001: Banned Global Hook Leaf Can Still Validate Through Strategy Root

**Verdict**: FALSE POSITIVE / DESIGN INTENTIONAL

**Kill Gate**: Gate C - intentional design.

**Evidence**:
- `SuperVaultAggregator._validateSingleHook()` checks `bannedLeaves[leaf]` only for the global proof branch.
- The interface and state comments consistently describe this as "banned global leaves", not all strategy leaves.
- The test suite explicitly includes `test_ValidateHook_StrategyLeafNotAffectedByGlobalBan()` in `v2-periphery/test/unit/SuperVaultAggregator.t.sol`, which sets a strategy root to a leaf, bans the same leaf globally, and asserts that the hook remains valid through the strategy root.
- Exploitation also requires an authorized manager/secondary manager or session-key executor path. Curator/manager malicious strategy execution is excluded by the bounty trust model unless it bypasses a protocol invariant. Here the behavior is explicitly tested as intended.

**Concrete trace checked**:
1. `validateHook()` caches roots/veto status.
2. Global proof path returns false when `bannedLeaves[leaf]` is true.
3. `validateHook()` falls through to strategy proof path.
4. Strategy proof path does not consult `bannedLeaves`.
5. Existing test asserts this exact behavior should return true.

**Result**: Killed. Do not report as a banned-leaf bypass unless a different entry point bypasses a restriction that is supposed to apply to strategy-root leaves too.

---

## GATE-001: PPS Drop Locks User Shares Between Request and Fulfillment

**Verdict**: FALSE POSITIVE / INTENDED SLIPPAGE PROTECTION

**Kill Gate**: Gate C - intended behavior; claimed permanent lock is not reachable.

**Code trace**:
1. `SuperVault.requestRedeem()` transfers the user's shares to escrow and calls `SuperVaultStrategy.handleOperations7540(RedeemRequest, ...)`.
2. `_handleRequestRedeem()` stores the request-time PPS in `state.averageRequestPPS`.
3. `fulfillRedeemRequests()` reads the current PPS and passes it into `_processExactFulfillmentBatch()`.
4. `_processExactFulfillmentBatch()` computes:
   - `theoreticalAssets` from the current PPS; and
   - `minAssetsOut` from the request-time average PPS and the user's current slippage setting.
5. If PPS drops beyond the accepted slippage, `minAssetsOut > theoreticalAssets` and fulfillment correctly reverts with `BOUNDS_EXCEEDED`.

**Why the claimed lock is not valid**:
- The user can call `setRedeemSlippage()` while a request is pending. Fulfillment reads this value at fulfillment time rather than snapshotting it at request time.
- Setting sufficient slippage restores a non-empty fulfillment range. At `10_000` BPS, `minAssetsOut` becomes zero.
- Alternatively, the user can follow the explicit asynchronous cancellation path:
  `cancelRedeemRequest()` → manager `fulfillCancelRedeemRequests()` → `claimCancelRedeemRequest()` → escrow returns the shares.
- A problematic controller cannot force global batch DoS because the manager selects the controllers included in each fulfillment batch.

**Result**: Killed. The proven behavior is only that request-time slippage protection prevents execution after a larger-than-approved PPS decline. There is no proven theft, permanent funds lock, permissionless griefing, or unavoidable system-wide DoS.

---

## GATE-002: Session Key Reactivation After Manager Reinstatement

**Verdict**: KNOWN / DOCUMENTED DESIGN LIMITATION

**Kill Gate**: Gate B/C - already known and explicitly documented in the live code and prior repository security reports.

**Code trace**:
1. `_grantSessionKey()` stores the granting primary manager and the current strategy generation.
2. Session-key validity requires:
   - non-zero and unexpired expiry;
   - matching generation;
   - required permission; and
   - `aggregator.isMainManager(data.grantedByManager, strategy)`.
3. During A → B, keys granted by A become invalid because A is no longer the main manager.
4. Manager changes do not automatically increment `_strategyGeneration`.
5. During B → A, an unexpired, non-revoked key granted by A becomes valid again because the same live-manager check passes.

**Design evidence**:
- `SuperVaultExecutor.sol` contains an explicit warning describing the A → B → A reactivation behavior and states that `invalidateAllSessionKeys()` must be called proactively to prevent revival.
- `specs/security-reports/2026-03-17-session-key-manager.md` documents the same behavior as session-key resurrection.
- `specs/security-reports/2026-04-17-super-vault-executor.md` calls it a documented design limitation requiring cross-contract changes and records the manual generation-invalidation mitigation.
- The aggregator cannot directly use the existing `invalidateAllSessionKeys()` path during a manager change because that function validates the caller as the current primary manager.

**Result**: Killed as a bounty candidate. The behavior is technically real but is expressly known, documented, and accepted under the current operational model. Only a distinct bypass of the documented mitigation or a different undocumented authorization failure should be pursued.

---

## GATE-003: Skim Timestamp Invalidates a Signed PPS Update and Consumes Its Nonce

**Verdict**: TRUE BEHAVIOR / LOW-INFORMATIONAL / OUT-OF-SCOPE IMPACT

**Kill Gate**: Gate D - working PoC confirms behavior, but no qualifying financial or prolonged liveness impact.

**PoC**:
- File: `test/audit/SkimTimestampNoncePoC.t.sol`
- Tests:
  - `test_PoC_SkimRejectsSameTimestampUpdateAndConsumesNonce()`
  - `test_PoC_FreshLaterTimestampRecoversImmediately()`
- Local result: 2 passed, 0 failed.

**Verified behavior**:
1. Validators sign a PPS update using nonce `N` and timestamp `T`.
2. `updatePPSAfterSkim()` executes at timestamp `T` and sets `lastUpdateTimestamp = T`.
3. The signed update passes ECDSA quorum validation but is rejected by `_forwardPPS()` because `T <= lastUpdateTimestamp`.
4. `forwardPPS()` returns normally instead of reverting.
5. `ECDSAPPSOracle` increments the strategy nonce to `N + 1` even though the PPS was not updated.
6. A fresh quorum using nonce `N + 1` and a later timestamp succeeds immediately.

**Timing analysis**:
- A public submitter cannot alter the signed timestamp because it is included in the EIP-712 digest.
- The aggregator rejects future timestamps and stale timestamps.
- Same-block ordering is sufficient to create the collision; arbitrary timestamp manipulation is not required.
- Deliberate triggering requires the strategy's skim path, which is manager-authorized or delegated through a session key with `SkimFee` permission.

**Severity facts**:
- No fraudulent PPS is posted.
- No quorum or signature validation is bypassed.
- No user funds are moved or frozen.
- No permanent or long-duration PPS denial was demonstrated.
- Repeated effective skims cannot indefinitely suppress all updates because another skim requires a successful intervening PPS increase above the high-water mark.
- Recovery was demonstrated in the second test with a fresh later signature round.
- The bounty excludes trusted curator attacks, gas griefing, and ordinary MEV/front-running without a qualifying protocol impact.

**Result**: Killed as a bounty candidate. Retain as a low/informational oracle-coordination race: one signed update can be wasted and its nonce consumed, but the tested system recovers immediately with fresh signatures and no qualifying security impact.

---

## Summary
- True behaviors with non-qualifying impact: 1
- Likely true: 0
- False positives/design kills: 2
- Known/documented kills: 1
- Verified H/M findings: 0
