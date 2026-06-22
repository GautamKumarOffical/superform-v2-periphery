# GATE-004: Stale PPS Skips Deviation Check on First Post-Unpause Update

**Verdict:** False positive / explicit emergency re-anchor design.

**Kill gate:** The behavior is formally specified, documented in code, and required by the recovery model.

## Code trace

1. `pauseStrategy()` sets `isPaused = true` and `ppsStale = true`.
2. `unpauseStrategy()` clears `isPaused` but deliberately leaves `ppsStale = true`.
3. `forwardPPS()` rejects any update timestamped at or before `lastUnpauseTimestamp`, so only a fresh post-unpause validator-signed update can proceed.
4. `_forwardPPS()` skips the deviation-threshold comparison while `ppsStale` is true.
5. A successful update stores the replacement PPS and clears `ppsStale`.
6. Later updates are once again constrained by the deviation threshold.

## Design evidence

- The live implementation states that the stale-PPS skip permits emergency updates during liquidation scenarios.
- `security/security_properties.md`, Property 10, formally specifies that deviation checking is skipped when PPS is stale.
- Property 10 calls this an escape hatch for emergency updates during liquidation scenarios.
- Property 8 requires the first accepted post-unpause signature to be timestamped after unpause, preventing reuse of a pre-unpause signature.
- The bounty Known Issues section states that PPS remaining stale after unpause until a fresh oracle update is intended behavior.

## Trust and impact gate

- The replacement PPS still requires the configured validator quorum.
- An ordinary external caller cannot choose or forge the replacement value.
- Producing a deliberately false replacement PPS requires the trusted validator quorum, which is excluded by the bounty trust model.
- Signature and quorum validation remain enforced; only comparison against an explicitly unreliable stale PPS is skipped.
- The skip lasts for one successful re-anchor. Acceptance clears stale state and restores normal deviation checks.

## Result

Killed. The first post-unpause update is intentionally a quorum-authorized re-anchor, not a security bypass. A distinct issue would need to show forged quorum, acceptance of a pre-unpause signature, or failure to clear stale state after a successful update.
