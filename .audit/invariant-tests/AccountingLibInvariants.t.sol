// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

import "forge-std/Test.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";
import {
    SuperVaultAccountingLib
} from "src/libraries/SuperVaultAccountingLib.sol";

/// @title SuperVaultAccountingLib — Invariant Fuzz Tests
/// @notice Tests INV-001 through INV-004 against the pure library functions
contract AccountingLibInvariantsTest is Test {
    using Math for uint256;

    SuperVaultAccountingLib internal lib;

    uint256 internal constant PRECISION = 1_000_000;
    uint16 internal constant MAX_SLIPPAGE = 500; // 5%
    uint16 internal constant MIN_SLIPPAGE = 0;

    function setUp() public {
        lib = new SuperVaultAccountingLib();
    }

    // ================================================================
    // INV-001: minAssetsOut must be >= 1 when expectedAssets > 0
    // ================================================================
    function testFuzz_INV001_minAssetsOutNeverZero(
        uint256 requestedShares,
        uint256 averageRequestPPS,
        uint16 slippageBps
    ) public {
        // Bound inputs to realistic ranges
        requestedShares = bound(requestedShares, 1, 1_000_000_000e18);
        averageRequestPPS = bound(averageRequestPPS, 1, 1_000_000_000e18);
        slippageBps = uint16(bound(slippageBps, MIN_SLIPPAGE, MAX_SLIPPAGE));

        // Compute expected assets
        uint256 expectedAssets = requestedShares.mulDiv(
            averageRequestPPS,
            PRECISION,
            Math.Rounding.Floor
        );

        // If expectedAssets == 0, the position is below 1 unit — skip invariant
        // (this is safe: tiny positions are vault minnows, not real value)
        vm.assume(expectedAssets > 0);

        uint256 minAssetsOut = SuperVaultAccountingLib.computeMinNetOut(
            requestedShares,
            averageRequestPPS,
            slippageBps,
            PRECISION
        );

        // INV-001: minAssetsOut must be at least 1 when expectedAssets > 0
        assertGe(
            minAssetsOut,
            1,
            "INV-001 VIOLATED: minAssetsOut == 0 when expectedAssets > 0"
        );
    }

    // ================================================================
    // INV-001b: Double-Floor collapse demonstration
    //   With the current implementation (both Floors), there exist
    //   inputs where expectedAssets > 0 but minAssetsOut == 0.
    //   This is the VIOLATION we discovered.
    // ================================================================
    function testFuzz_INV001b_doubleFloorCollapse(
        uint256 requestedShares,
        uint256 averageRequestPPS,
        uint16 slippageBps
    ) public {
        requestedShares = bound(requestedShares, 1, 1_000_000);
        averageRequestPPS = bound(averageRequestPPS, 1, PRECISION * 2);
        slippageBps = uint16(bound(slippageBps, 1, 500));

        uint256 expectedAssets = requestedShares.mulDiv(
            averageRequestPPS,
            PRECISION,
            Math.Rounding.Floor
        );

        // Only test positions where expectedAssets == 1 (boundary)
        if (expectedAssets != 1) return;

        uint256 minAssetsOut = SuperVaultAccountingLib.computeMinNetOut(
            requestedShares,
            averageRequestPPS,
            slippageBps,
            PRECISION
        );

        // At expectedAssets == 1 with any positive slippage, the second Floor
        // collapses minAssetsOut to 0
        if (slippageBps > 0) {
            assertEq(
                minAssetsOut,
                0,
                "INV-001b: Double Floor collapses minAssetsOut to 0 at boundary"
            );
        }
    }

    // ================================================================
    // INV-002: averageWithdrawPrice is bounded by old ~ new fulfillment price
    // ================================================================
    function testFuzz_INV002_averageWithdrawPriceBounded(
        uint256 currentMaxWithdraw,
        uint256 currentAverageWithdrawPrice,
        uint256 requestedShares,
        uint256 fulfilledAssets
    ) public {
        // Realistic ranges
        currentMaxWithdraw = bound(currentMaxWithdraw, 0, 1_000_000_000e18);
        currentAverageWithdrawPrice = bound(
            currentAverageWithdrawPrice,
            0,
            1_000_000_000e18
        );
        requestedShares = bound(requestedShares, 1, 1_000_000_000e18);
        fulfilledAssets = bound(fulfilledAssets, 1, 1_000_000_000e18);

        // When there's existing state
        if (currentMaxWithdraw > 0 && currentAverageWithdrawPrice > 0) {
            vm.assume(currentMaxWithdraw > 0);
            vm.assume(currentAverageWithdrawPrice > 0);
        }

        uint256 newAvgPrice = SuperVaultAccountingLib
            .calculateAverageWithdrawPrice(
                currentMaxWithdraw,
                currentAverageWithdrawPrice,
                requestedShares,
                fulfilledAssets,
                PRECISION
            );

        if (
            currentMaxWithdraw > 0 &&
            currentAverageWithdrawPrice > 0 &&
            requestedShares > 0 &&
            fulfilledAssets > 0
        ) {
            // The new price should be a weighted average of old and new
            uint256 newFulfillmentPrice = fulfilledAssets.mulDiv(
                PRECISION,
                requestedShares,
                Math.Rounding.Floor
            );

            bool bounded = (newAvgPrice >= currentAverageWithdrawPrice &&
                newAvgPrice <= newFulfillmentPrice) ||
                (newAvgPrice <= currentAverageWithdrawPrice &&
                    newAvgPrice >= newFulfillmentPrice);

            assertTrue(
                bounded || newAvgPrice == 0,
                "INV-002 VIOLATED: avgWithdrawPrice outside expected bounds"
            );
        }

        assertTrue(
            currentMaxWithdraw == 0 ||
                currentAverageWithdrawPrice == 0 ||
                newAvgPrice > 0,
            "INV-003 VIOLATED: avgWithdrawPrice = 0 with positive inputs"
        );
    }

    // ================================================================
    // INV-003: calculateAverageWithdrawPrice never returns 0 with positive inputs
    // ================================================================
    function testFuzz_INV003_avgPriceNonZero(
        uint256 currentMaxWithdraw,
        uint256 currentAverageWithdrawPrice,
        uint256 requestedShares,
        uint256 fulfilledAssets
    ) public {
        currentMaxWithdraw = bound(currentMaxWithdraw, 1, 1_000_000e18);
        currentAverageWithdrawPrice = bound(
            currentAverageWithdrawPrice,
            1,
            1_000_000e18
        );
        requestedShares = bound(requestedShares, 1, 1_000_000e18);
        fulfilledAssets = bound(fulfilledAssets, 1, 1_000_000e18);

        uint256 newAvgPrice = SuperVaultAccountingLib
            .calculateAverageWithdrawPrice(
                currentMaxWithdraw,
                currentAverageWithdrawPrice,
                requestedShares,
                fulfilledAssets,
                PRECISION
            );

        assertTrue(
            newAvgPrice > 0,
            "INV-003 VIOLATED: avgWithdrawPrice == 0 with all positive inputs"
        );
    }

    // ================================================================
    // INV-004: Value invariance — total claimable after merge never exceeds total pool
    // ================================================================
    function testFuzz_INV004_valueInvariance(
        uint256 currentMaxWithdraw,
        uint256 currentAverageWithdrawPrice,
        uint256 requestedShares,
        uint256 fulfilledAssets
    ) public {
        currentMaxWithdraw = bound(currentMaxWithdraw, 1, 1_000_000_000e18);
        currentAverageWithdrawPrice = bound(
            currentAverageWithdrawPrice,
            1,
            1_000_000_000e18
        );
        requestedShares = bound(requestedShares, 1, 1_000_000_000e18);
        fulfilledAssets = bound(fulfilledAssets, 1, 1_000_000_000e18);

        // Total value before merge
        uint256 oldClaimableValue = currentMaxWithdraw; // oldAssets at old price

        uint256 newAvgPrice = SuperVaultAccountingLib
            .calculateAverageWithdrawPrice(
                currentMaxWithdraw,
                currentAverageWithdrawPrice,
                requestedShares,
                fulfilledAssets,
                PRECISION
            );

        if (newAvgPrice == 0) return;

        // Total shares after merge
        uint256 existingShares = currentMaxWithdraw.mulDiv(
            PRECISION,
            currentAverageWithdrawPrice,
            Math.Rounding.Floor
        );
        uint256 totalSharesAfter = existingShares + requestedShares;

        // Max claimable at new avg price (floor rounding — worst case)
        uint256 maxClaimableAtNewPrice = totalSharesAfter.mulDiv(
            newAvgPrice,
            PRECISION,
            Math.Rounding.Floor
        );

        // The total claimable after merge using the new avg price must not exceed
        // the sum of old value + new assets (before rounding implications)
        uint256 totalInputValue = currentMaxWithdraw + fulfilledAssets;

        // Floor rounding means maxClaimableAtNewPrice <= totalInputValue
        assertLe(
            maxClaimableAtNewPrice,
            totalInputValue,
            "INV-004 VIOLATED: merged claimable exceeds total input value"
        );
    }
}
