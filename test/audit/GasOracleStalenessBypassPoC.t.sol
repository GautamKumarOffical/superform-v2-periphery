// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import { Test } from "forge-std/Test.sol";

import { SuperformGasOracle } from "../../src/oracles/SuperformGasOracle.sol";
import { SuperOracle } from "../../src/oracles/SuperOracle.sol";
import { ISuperOracle } from "../../src/interfaces/oracles/ISuperOracle.sol";
import { MockERC20 } from "../mocks/MockERC20.sol";

contract GasOracleStalenessBypassPoC is Test {
    bytes32 internal constant PROVIDER = keccak256("SUPERFORM_GAS");

    SuperformGasOracle internal gasFeed;
    SuperOracle internal oracle;
    MockERC20 internal base;
    MockERC20 internal quote;

    uint256 internal deployedAt;

    function setUp() public {
        deployedAt = 1_000_000;
        vm.warp(deployedAt);

        base = new MockERC20("Gas Unit", "GAS", 18);
        quote = new MockERC20("USD", "USD", 6);

        // Price is 2 quote tokens per base token and is never updated again.
        gasFeed = new SuperformGasOracle(2, address(this));

        address[] memory bases = new address[](1);
        bases[0] = address(base);
        address[] memory quotes = new address[](1);
        quotes[0] = address(quote);
        bytes32[] memory providers = new bytes32[](1);
        providers[0] = PROVIDER;
        address[] memory feeds = new address[](1);
        feeds[0] = address(gasFeed);

        // This test contract acts as SuperGovernor for oracle configuration calls.
        oracle = new SuperOracle(address(this), bases, quotes, providers, feeds);
    }

    function test_Control_StoredTimestampModeRejectsExpiredGasPrice() public {
        gasFeed.setUseBlockTimestamp(false);
        vm.warp(deployedAt + 1 days + 1);

        vm.expectRevert(ISuperOracle.ORACLE_UNTRUSTED_DATA.selector);
        oracle.getQuoteFromProvider(1 ether, address(base), address(quote), PROVIDER);
    }

    function test_PoC_DefaultModeMakesUnchangedPricePermanentlyFresh() public {
        assertTrue(gasFeed.useBlockTimestamp());

        // No keeper update occurs for thirty days, far beyond defaultStaleness (1 day).
        vm.warp(deployedAt + 30 days);

        (uint80 roundId, int256 answer,, uint256 updatedAt,) = gasFeed.latestRoundData();
        assertEq(roundId, 1, "no new oracle round was published");
        assertEq(answer, 2, "the original price is unchanged");
        assertEq(updatedAt, block.timestamp, "feed fabricates a fresh timestamp at read time");

        (uint256 quoted,,,) =
            oracle.getQuoteFromProvider(1 ether, address(base), address(quote), PROVIDER);

        assertEq(quoted, 2e6, "SuperOracle accepts the thirty-day-old price as fresh");
    }

    function test_PoC_TogglingToStoredTimestampImmediatelyRevealsPriceIsStale() public {
        vm.warp(deployedAt + 30 days);

        // Same unchanged round is accepted immediately before the toggle.
        oracle.getQuoteFromProvider(1 ether, address(base), address(quote), PROVIDER);

        gasFeed.setUseBlockTimestamp(false);

        // The underlying stored update timestamp was deployment time all along.
        (,,, uint256 updatedAt,) = gasFeed.latestRoundData();
        assertEq(updatedAt, deployedAt);

        vm.expectRevert(ISuperOracle.ORACLE_UNTRUSTED_DATA.selector);
        oracle.getQuoteFromProvider(1 ether, address(base), address(quote), PROVIDER);
    }
}
