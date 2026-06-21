FINDING | contract: SuperGovernor | function: _convertGasToUpkeepToken | bug_class: unit-scale-mismatch | group_key: SuperGovernor | _convertGasToUpkeepToken | unit-scale-mismatch
path: PPS oracle update -> SuperVaultAggregator.forwardPPS -> SUPER_GOVERNOR.getUpkeepCostPerSingleUpdate -> _convertGasToUpkeepToken -> strategy upkeep balance charged 1e9 too little.
proof: SuperformGasOracle documents and returns gas price in Gwei with decimals() = 0. With gasAmount = 100000 and gas price = 1 Gwei, the true native cost is 100000 * 1e9 = 100000000000000 wei. SuperOracleBase scaling for GAS_QUOTE -> WEI_QUOTE uses fallback 18 decimals for both synthetic addresses and feedDecimals = 0, so quoteAmount = 100000 * 1 * 1e18 / 1e18 = 100000 wei. The following Native->USD and USD->UPKEEP_TOKEN conversions therefore charge only 1/1e9 of the intended upkeep.
description: The gas oracle answer is denominated in Gwei but the conversion path treats it as wei per gas unit.
fix: Make SuperformGasOracle return wei with 0 decimals, or set/use 9 feed decimals and scale Gwei to wei before the Native->USD conversion.

LEAD | contract: SuperOracleBase | function: _scaleQuoteAmount | bug_class: intermediate-overflow | group_key: SuperOracleBase | _scaleQuoteAmount | intermediate-overflow
code_smells: The helper calls Math.mulDiv(baseAmount, uint256(answer) * 10 ** quoteDecimals, 10 ** (feedDecimals + baseDecimals)), so answer * 10 ** quoteDecimals and 10 ** (feedDecimals + baseDecimals) are evaluated before mulDiv can provide full-precision safety.
description: A configured quote asset or feed with sufficiently high decimals can revert oracle reads even when the final ratio would fit; exploitability depends on governance configuring such a feed/token pair.

LEAD | contract: SuperformGasOracle | function: setUseBlockTimestamp/latestRoundData | bug_class: stale-price-liveness | group_key: SuperformGasOracle | latestRoundData | stale-price-liveness
code_smells: _useBlockTimestamp defaults to true and latestRoundData returns block.timestamp for updatedAt while preserving the last _answer.
description: If the keeper stops updating after a low gas price, staleness checks in SuperOracleBase continue to pass and upkeep can remain undercharged; this needs operational/liveness assumptions to prove as an exploit.
