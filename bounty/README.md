## Instructions

Superform is a non-custodial protocol that allows anyone to build and distribute onchain financial products. SuperVaults allocate user deposits across yield strategies via curator-defined hooks, with onchain price-per-share (PPS) accounting secured by a validator-attested oracle and dual Merkle hook validation.

This program rewards security researchers who responsibly disclose previously unknown vulnerabilities in Superform v2 smart contracts.

## In scope - Smart Contracts

**Min and Max Reward**

- Critical: 20,000 USDC + $UP to 100,000 USDC + $UP

- High: 5,000 USDC + $UP to 20,000 USDC + $UP

Solidity contracts powering Superform v2 - including SuperVaults, the validator-attested PPS oracle, dual Merkle hook validation, the SuperVaultAggregator, and supporting periphery. All contracts under `/src` in the in-scope repositories are eligible except those explicitly marked deprecated or in-development.

## Special Focus Areas

- PPS oracle signature/quorum validation and validator set integrity
- Dual Merkle hook validation (global root and strategy root)
- SuperVaultAggregator timelock flows on hook-root, fee, and primary strategist updates
- Banned-hook-leaf enforcement
- Monotonicity, rate-limit, deviation, and dispersion checks at the strategy level
- Post-unpause skim, upkeep withdrawal, primary strategist update, and fee configuration timelocks
- Authorization controls on upkeep balance, oracle subsidy, and other protocol-controlled funds

## Reward Payment Structure

All Critical and High rewards are paid 50% in USDC on Base and 50% in $UP tokens on Base. $UP is valued using the 7-day volume-weighted average price from CoinGecko on the UTC date the report is accepted. Unless otherwise stated in writing, $UP rewards are transferred without protocol-imposed lockup or vesting. Network fees, taxes, and any compliance-related costs are the responsibility of the recipient.

Medium severity findings are paid at Superform's discretion in $UP only (no minimum, no fixed maximum). Low and Informational findings are not rewarded.

## Deployment Addresses

Canonical list of deployed Superform v2 contracts and the chains they are live on: Superform Deployment Addresses.

- Name: v2-periphery
- Description: All contracts under `/src`, excluding any explicitly marked deprecated or in-development. Latest `main` at time of submission.
- Asset: https://github.com/superform-xyz/v2-periphery

## Out of scope

**Default Out of Scope**
Standard out-of-scope items per the [Cantina Bug Bounty Out-of-Scope Policy](https://docs.cantina.xyz/evaluations-and-standards/severity-classifications/bug-bounty-finding-severity#out-of-scope).

## Out of Scope

The following are explicitly excluded from this program in addition to the [Cantina Bug Bounty Out-of-Scope Policy](https://docs.cantina.xyz/evaluations-and-standards/severity-classifications/bug-bounty-finding-severity#out-of-scope).

**Scope Exclusions**

- Any finding already surfaced in Superform's published audit reports (including but not limited to Orion, Cantina Competition, Node Security, Cantina Code, Sujith Somraaj, Octane Security, 0xMacro, GetRecon).
- Anything in Superform v1 contracts.
- Any contract or feature which is deprecated or in active development.
- Any chain or network that Superform contracts are not deployed on.

**Privileged-Role and Trust-Model Exclusions**

- Any attack that requires compromise of a privileged role (SuperGovernor, Primary Strategist, Secondary Strategist, Guardian, Validator). These roles are trusted by design. A vulnerability that lets an attacker bypass, forge, or simulate privileged authority could still be in scope.
- Curator (primary and secondary manager) making suboptimal, risky, or malicious allocation decisions or vault configuration decisions. The curator role is trusted by design.
- Scenarios requiring a majority or supermajority of PPS validators to be compromised or collude.

**Market and External-Protocol Exclusions**

- Loss of funds in an underlying yield strategy due to that external protocol being exploited, paused, or failing.
- Oracle or price feed manipulation at the underlying yield strategy level. Mispricing claims are in scope only where the report demonstrates a direct break of Superform's PPS validation, quorum, signature verification, monotonicity, deviation, rate-limit, or dispersion controls.
- Attacks requiring control of an unrealistic proportion of vault shares (e.g. >50% of supply) to manipulate PPS. Deposit caps and curator limits make this impractical
- Loss attributable to external bridges, messaging layers, or third-party integrations.

**Attack-Class Exclusions**

- Any form of gas griefing.
- DoS attacks that do not produce loss of funds or freezing beyond normal pause recovery.
- Front-running, sandwich attacks, MEV, and reorg-based attacks that do not exploit a protocol-level invariant.
- Attacks requiring a chain reorganization or chain-level rollback.
- Attacks only feasible on testnets or with centralized block builder cooperation.

**Operational and Disclosure Exclusions**

- Any finding disclosed publicly before Superform has confirmed resolution in writing.
- Any finding submitted by current or former Superform employees, contractors, or auditors who worked on the affected code.
- Social engineering, phishing, physical attacks, or any attack targeting Superform team members or infrastructure outside the smart contracts themselves.
- Any testing conducted against mainnet deployments, Superform-operated infrastructure, or third-party systems.

**Known Issues**
Findings matching any of the following characteristics are known and ineligible:

- Any issue documented in Superform's published [audit reports](https://docs.superform.xyz/security), including acknowledged-but-unfixed items. New exploit paths, bypasses of mitigations, or materially greater impacts may still be eligible.
- Governance-controlled timelock parameters being set to low values by SuperGovernor - this is an intentional configuration lever.
- Strategies entering a paused state after dispersion, deviation, participation, or staleness thresholds are crossed - this is intended circuit-breaker behavior, not a bug.
- PPS being marked stale after unpause until a fresh oracle update - this is intended behavior.


## Severity Definitions

Final severity and reward amount may consider maximum demonstrated loss, affected TVL, number of affected vaults or users, exploit complexity, required capital, preconditions, quality of PoC, clarity of report, ease of remediation, and whether the report identifies a broader vulnerability class.

## Impact Definitions

- Critical - Direct, irrecoverable loss of user funds, or protocol-wide compromise of PPS accounting that produces loss of funds at scale, including impact across multiple SuperVaults, a material percentage of affected TVL, or an unbounded class of users.
- High - Theft or permanent freezing of unclaimed fees, yield, or a bounded subset of user funds.
- Medium - Limited financial damage, accounting inaccuracies that don't place funds at imminent loss, or temporary freezing of funds below the high-severity threshold
- Low / Informational - Code quality, defense-in-depth suggestions, or edge cases with no realistic exploitation path. Not rewarded.

## Likelihood Definitions

- High - Exploitable with publicly available tooling, no special access, no unrealistic market conditions.
- Medium - Exploitable under specific but plausible conditions.
- Low - Requires a highly specific confluence of events, attacker-funded market manipulation, or edge-case state.

## In-Scope Impacts

The following impact categories are eligible, provided the exploit path does not rely on any item listed in the out-of-scope sections.

**Critical Impacts**

- Direct theft of principal from any SuperVault without privileged role compromise
- Permanent freezing of user funds in any SuperVault or periphery contract
- Unauthorized minting or inflation of SuperVault shares.
- Bypass of the PPS oracle's signature or quorum validation that allows posting a fraudulent PPS on behalf of the validator set.
- Bypass of the dual Merkle hook validation (global root or strategy root) that allows executing a hook + parameter combination not present in the active tree.
- Bypass of the SuperVaultAggregator's timelock flow on hook-root, fee, or primary strategist updates, in a way that enables loss of funds.
- Draining of the upkeep balance, oracle subsidy, or other protocol-controlled funds without authorization.

**High Impacts**

- Theft of unclaimed protocol fees or yield accruals.
- Temporary freezing of user funds for >48 hours (excluding time attributable to Superform's or curator's own pause/unpause response).
- Permanent or long-duration denial of PPS updates that forces extended strategy pause states beyond normal recovery.
- Bypass of individual banned-hook-leaf enforcement, allowing a banned leaf to execute.
- Breaking the monotonicity, rate-limit, deviation, or dispersion checks at the strategy level in a way that produces a mispriced PPS.
- Bypass of post-unpause skim, upkeep withdrawal, primary strategist update, or fee configuration timelocks.

**Medium Impacts (discretionary, paid in $UP only)**

- Accounting inaccuracies that do not place funds at loss and are not caught by existing invariant tests.
- Bypass of a secondary validation layer where a primary layer still catches the attack.
- Edge cases in pause/unpause state transitions that do not produce loss.

In addition to the above definitions, we will also use the Cantina Bug Bounty Severity Classification Framework to determine severity.

## Proof of Concept Requirements

A working PoC is required for all submissions. Submissions without a reproducible PoC will be rejected.

Acceptable PoC formats:

- Foundry or Hardhat test against a local fork of the relevant mainnet deployment. Report must include tested commit hash.
- Self-contained test demonstrating the invariant break.

PoCs must NOT be executed against mainnet or any Superform-operated testnet. Testing must be done on local forks.

## Eligibility

To be eligible for a reward, the researcher must:

- Be the first to submit a previously unknown, in-scope vulnerability with a working PoC.
- Not be a current or former Superform employee, contractor, or auditor who contributed to the affected code in the past 12 months.
- Not be a resident of a sanctioned jurisdiction.
- Complete KYC before payout is processed.
- Not have exploited the vulnerability.
- Not publicize the vulnerability in any way unless Superform directly authorizes disclosure.
- Not have disclosed the vulnerability to any third party unless Superform directly authorizes disclosure.

## Prohibited Actions

- No testing against mainnet deployments, Superform-operated infrastructure, or third-party systems. PoCs must run on local forks only.
- No public disclosure of any finding before Superform has confirmed resolution in writing.
- No disclosure of any finding to third parties unless Superform directly authorizes disclosure.

## Other Terms

Reward amounts and severity classification are determined at Superform's sole discretion, consistent with the criteria above. Superform reserves the right to update this program at any time; participants are responsible for reviewing the current version before submitting.

All findings must be disclosed exclusively through the Cantina platform.
