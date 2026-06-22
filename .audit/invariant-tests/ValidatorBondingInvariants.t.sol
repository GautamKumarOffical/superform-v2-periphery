// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

import "forge-std/Test.sol";
import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {ValidatorBonding} from "src/ValidatorBonding.sol";

/// @title ValidatorBonding — Invariant Fuzz Tests
/// @notice Tests INV-005 through INV-010 against bonding state machine
contract ValidatorBondingInvariantsTest is Test {
    using Math for uint256;

    ValidatorBonding public bonding;
    IERC20 public sUP;

    address internal constant ADMIN = address(0xaaa);
    address internal constant GOVERNOR = address(0xbbb);
    address internal constant OPERATOR = address(0xccc);
    address internal constant BENEFICIARY = address(0xddd);

    uint256 internal constant MINIMUM_BOND = 100e18;
    uint256 internal constant UNBONDING_PERIOD = 7 days;

    function setUp() public {
        // Deploy a minimal sUP token (mintable by test contract)
        sUP = IERC20(address(new MockSUP()));

        bonding = new ValidatorBonding(
            address(sUP),
            MINIMUM_BOND,
            UNBONDING_PERIOD,
            ADMIN,
            GOVERNOR
        );

        // Mint sUP to test contract
        MockSUP(address(sUP)).mint(address(this), 1_000_000e18);
        MockSUP(address(sUP)).mint(OPERATOR, 1_000_000e18);
    }

    // ================================================================
    // INV-005: Bonded amount must always be >= unbonding amount
    // ================================================================
    function testFuzz_INV005_bondGtUnbondingAmount(
        uint256 bondAmount,
        uint256 unbondAmount
    ) public {
        bondAmount = bound(bondAmount, MINIMUM_BOND * 2, 1_000_000e18);
        unbondAmount = bound(unbondAmount, 1, bondAmount);

        // Bond
        _bond(OPERATOR, bondAmount);

        // Partial unbond (keep enough to stay >= minimumBond)
        uint256 keepAmount = MINIMUM_BOND;
        if (bondAmount - keepAmount < unbondAmount) {
            unbondAmount = bondAmount - keepAmount;
        }
        vm.assume(unbondAmount > 0);
        vm.assume(bondAmount - unbondAmount >= MINIMUM_BOND);

        vm.prank(OPERATOR);
        bonding.requestUnbond(OPERATOR, unbondAmount);

        // INV-005: amount >= unbondingAmount
        (
            uint256 amountAfter,
            ,
            ,
            uint256 unbondingAmountAfter,
            ,
            ,
            ,
            ,
            ,

        ) = bonding.getBondRecord(OPERATOR);
        assertGe(
            amountAfter,
            unbondingAmountAfter,
            "INV-005 VIOLATED: bond.amount < bond.unbondingAmount"
        );
    }

    // ================================================================
    // INV-006: Active operators must have bond >= minimumBond
    // ================================================================
    function testFuzz_INV006_activeBondAboveMinimum(uint256 bondAmount) public {
        bondAmount = bound(bondAmount, MINIMUM_BOND, 1_000_000e18);

        _bond(OPERATOR, bondAmount);

        bool isActive = bonding.isBonded(OPERATOR);
        (uint256 amount, , , uint256 unbondingAmount, , , , , , ) = bonding
            .getBondRecord(OPERATOR);

        uint256 effectiveBond = amount - unbondingAmount;

        if (isActive) {
            assertGe(
                effectiveBond,
                bonding.minimumBond(),
                "INV-006 VIOLATED: active operator below minimumBond"
            );
        }
    }

    // ================================================================
    // INV-006b: After unbond which removes operator from active set,
    // isBonded returns false
    // ================================================================
    function testFuzz_INV006b_fullUnbondRemovesActive(
        uint256 bondAmount
    ) public {
        bondAmount = bound(bondAmount, MINIMUM_BOND, 1_000_000e18);

        _bond(OPERATOR, bondAmount);

        assertTrue(
            bonding.isBonded(OPERATOR),
            "operator should be active after bond"
        );

        // Request full unbond
        vm.prank(OPERATOR);
        bonding.requestUnbond(OPERATOR, bondAmount);

        // Fast-forward past unbonding period
        vm.warp(block.timestamp + UNBONDING_PERIOD + 1);

        // Execute unbond
        vm.prank(OPERATOR);
        bonding.executeUnbond(OPERATOR);

        // Operator should no longer be active (amount = 0)
        assertFalse(
            bonding.isBonded(OPERATOR),
            "INV-006b: operator still active after full unbond"
        );
    }

    // ================================================================
    // INV-009: slash amount must not exceed total bond
    // ================================================================
    function testFuzz_INV009_slashNotExceedBond(
        uint256 bondAmount,
        uint256 slashAmount
    ) public {
        bondAmount = bound(bondAmount, MINIMUM_BOND, 1_000_000e18);
        slashAmount = bound(slashAmount, 0, bondAmount);

        _bond(OPERATOR, bondAmount);

        vm.prank(GOVERNOR);

        if (slashAmount > bondAmount) {
            vm.expectRevert();
            bonding.slash(OPERATOR, slashAmount, BENEFICIARY);
        } else {
            bonding.slash(OPERATOR, slashAmount, BENEFICIARY);

            (uint256 amountAfter, , , , , , , , , ) = bonding.getBondRecord(
                OPERATOR
            );
            assertEq(
                amountAfter,
                bondAmount - slashAmount,
                "INV-009 VIOLATED: remaining bond incorrect after slash"
            );
        }
    }

    // ================================================================
    // INV-005 + INV-009: Slash with active unbonding
    // Proportional slash must not over-deduct
    // ================================================================
    function testFuzz_INV005_009_slashDuringUnbonding(
        uint256 bondAmount,
        uint256 unbondAmount,
        uint256 slashAmount
    ) public {
        bondAmount = bound(bondAmount, MINIMUM_BOND * 2, 1_000_000e18);
        slashAmount = bound(slashAmount, 1, bondAmount - 1);

        // Partial unbond first: unbond between 1 and bondAmount - minimumBond
        uint256 maxUnbond = bondAmount - MINIMUM_BOND;
        unbondAmount = bound(unbondAmount, 1, maxUnbond);

        _bond(OPERATOR, bondAmount);

        vm.prank(OPERATOR);
        bonding.requestUnbond(OPERATOR, unbondAmount);

        // Slash
        vm.prank(GOVERNOR);
        bonding.slash(OPERATOR, slashAmount, BENEFICIARY);

        (
            uint256 amountAfter,
            ,
            ,
            uint256 unbondingAmountAfter,
            ,
            ,
            ,
            ,
            ,

        ) = bonding.getBondRecord(OPERATOR);

        // INV-005: amount >= unbondingAmount always
        assertGe(
            amountAfter,
            unbondingAmountAfter,
            "INV-005 VIOLATED after slash: bond < unbondingAmount"
        );
    }

    // ================================================================
    // INV-007: minimumBond bounds
    // ================================================================
    function testFuzz_INV007_minimumBondBounds() public {
        assertGe(
            bonding.minimumBond(),
            bonding.MIN_MINIMUM_BOND(),
            "INV-007: minimumBond below lower bound"
        );
        assertLe(
            bonding.minimumBond(),
            bonding.MAX_MINIMUM_BOND(),
            "INV-007: minimumBond above upper bound"
        );
    }

    // ================================================================
    // INV-008: unbondingPeriod bounds
    // ================================================================
    function testFuzz_INV008_unbondingPeriodBounds() public {
        assertGe(
            bonding.unbondingPeriod(),
            bonding.MIN_UNBONDING_PERIOD(),
            "INV-008: unbondingPeriod below lower bound"
        );
        assertLe(
            bonding.unbondingPeriod(),
            bonding.MAX_UNBONDING_PERIOD(),
            "INV-008: unbondingPeriod above upper bound"
        );
    }

    // ================================================================
    // Bonding State Machine: Invalid transitions must revert
    // ================================================================
    function testFuzz_stateMachine_unbondWithoutBond() public {
        // Cannot request unbond without bond
        vm.prank(OPERATOR);
        vm.expectRevert();
        bonding.requestUnbond(OPERATOR, 1e18);
    }

    // ================================================================
    // Helpers
    // ================================================================
    function _bond(address operator, uint256 amount) internal {
        MockSUP(address(sUP)).mint(operator, amount);
        vm.prank(operator);
        MockSUP(address(sUP)).approve(address(bonding), amount);
        vm.prank(operator);
        bonding.bond(amount, operator, operator);
    }
}

/// @notice Minimal ERC20 for testing bonding
contract MockSUP is IERC20 {
    string public name = "Mock sUP";
    string public symbol = "msUP";
    uint8 public decimals = 18;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function mint(address to, uint256 amount) external {
        totalSupply += amount;
        balanceOf[to] += amount;
    }

    function burn(address from, uint256 amount) external {
        balanceOf[from] -= amount;
        totalSupply -= amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }

    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) external returns (bool) {
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }

    function supportsInterface(
        bytes4 interfaceId
    ) external pure returns (bool) {
        return interfaceId == type(IERC20).interfaceId;
    }
}
