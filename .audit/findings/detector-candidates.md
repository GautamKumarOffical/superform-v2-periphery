# Krait Detector Candidates

## PASS 1 BRIEF
- Candidates found: 1
- Files with no promoted H/M candidates after first pass: `SuperVault.sol`, `SuperVaultStrategy.sol`, `ECDSAPPSOracle.sol`, `SuperGovernor.sol`, `ValidatorBonding.sol`, `SuperOracleBase.sol`, `SuperOracleL2.sol`, `SuperBank.sol`, `Bank.sol`.
- Suspicious areas checked but not promoted:
  - PPS nonce burn on aggregator business-logic rejection: documented as intentional in `security/security_properties.md`.
  - ERC7540 claim `redeem(shares)` semantics: shares are already burned at fulfillment; `maxWithdraw` caps assets, so no extra asset claim path found.
  - `ECDSAPPSOracle` uses `abi.encodePacked` for fixed-width EIP-712 fields: non-standard but collision-resistant for fixed field layout and likely matched by validator tooling.
- Slither findings not covered: Slither was available, but no Slither scan was completed in this pass.

## Candidate DET-001: Banned Global Hook Leaf Can Still Validate Through Strategy Root

**Severity**: Medium candidate before critic
**File**: `v2-periphery/src/SuperVault/SuperVaultAggregator.sol`
**Lines**: 1127, 1360-1402
**Consensus**: single

**Mechanism**:
`validateHook()` first checks the global proof. `_validateSingleHook(..., isGlobalProof=true)` rejects a leaf if `_strategyData[strategy].bannedLeaves[leaf]` is true. If global validation fails, `validateHook()` then tries the strategy root. In the strategy-root branch, `_validateSingleHook(..., isGlobalProof=false)` does not check `bannedLeaves`, so the exact same leaf can validate if it exists in the strategy root.

**Initial exploit sketch**:
1. A global hook leaf `L = hash(hook, args)` is present in both global root and strategy root.
2. Primary manager bans `L` using `changeGlobalLeavesStatus([L], [true], strategy)`.
3. A manager/secondary manager calls `SuperVaultStrategy.executeHooks()` with a failing/empty global proof but a valid strategy proof for `L`.
4. `validateHook()` rejects global path, accepts strategy path, and the hook executes despite the ban.

**Reason for candidate**:
The bounty scope explicitly highlights banned-hook-leaf enforcement, and the ban mapping is leaf-based rather than proof-source-based.

**Methodology Audit Trail**:
- Step Execution: Pass1=checked, LensA=checked, LensC=checked, LensD=partial
- Rules Applied: R12=enumerated both validation paths, R16=N/A, Gate candidates pending
- Depth Evidence: TRACE global proof false -> strategy proof true; BOUNDARY same leaf in both roots
- Missing Precondition: The banned leaf must also be present in the strategy root, and an authorized manager/executor must submit the strategy proof.
- Precondition Type: STATE / ACCESS
- Postconditions Created: Hook executes through strategy root even while globally banned.
- Postcondition Types: STATE / ACCESS
- Who Benefits: Authorized manager/secondary manager.
- Status: UNVERIFIED

