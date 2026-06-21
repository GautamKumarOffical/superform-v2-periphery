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

## Summary
- True positives: 0
- Likely true: 0
- False positives/design kills: 1
- Verified H/M findings: 0

