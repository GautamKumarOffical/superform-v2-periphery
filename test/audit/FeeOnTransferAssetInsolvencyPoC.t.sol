// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import { Test } from "forge-std/Test.sol";
import { ERC20 } from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

import { SuperGovernor } from "../../src/SuperGovernor.sol";
import { SuperVaultAggregator } from "../../src/SuperVault/SuperVaultAggregator.sol";
import { SuperVault } from "../../src/SuperVault/SuperVault.sol";
import { SuperVaultStrategy } from "../../src/SuperVault/SuperVaultStrategy.sol";
import { SuperVaultEscrow } from "../../src/SuperVault/SuperVaultEscrow.sol";
import { ISuperVaultAggregator } from "../../src/interfaces/SuperVault/ISuperVaultAggregator.sol";
import { ISuperVaultStrategy } from "../../src/interfaces/SuperVault/ISuperVaultStrategy.sol";
import { ISuperVault } from "../../src/interfaces/SuperVault/ISuperVault.sol";

contract MockTaxToken is ERC20 {
    uint256 internal constant TAX_BPS = 1_000; // 10%
    uint256 internal constant BPS = 10_000;

    constructor() ERC20("Tax Token", "TAX") { }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }

    function _update(address from, address to, uint256 value) internal override {
        if (from == address(0) || to == address(0)) {
            super._update(from, to, value);
            return;
        }

        uint256 tax = value * TAX_BPS / BPS;
        super._update(from, address(0xdead), tax);
        super._update(from, to, value - tax);
    }
}

/// @notice Demonstrates that nominal transfer accounting makes a SuperVault insolvent
/// when its permissionlessly selected asset charges a transfer fee.
contract FeeOnTransferAssetInsolvencyPoC is Test {
    SuperGovernor internal governor;
    SuperVaultAggregator internal aggregator;
    MockTaxToken internal asset;
    SuperVault internal vault;
    SuperVaultStrategy internal strategy;

    address internal manager;
    address internal user;

    function setUp() public {
        manager = makeAddr("manager");
        user = makeAddr("user");

        governor = new SuperGovernor(
            address(this),
            address(this),
            address(this),
            address(this),
            address(this),
            address(this),
            makeAddr("treasury"),
            false
        );

        address vaultImpl = address(new SuperVault(address(governor)));
        address strategyImpl = address(new SuperVaultStrategy(address(governor)));
        address escrowImpl = address(new SuperVaultEscrow());

        aggregator = new SuperVaultAggregator(address(governor), vaultImpl, strategyImpl, escrowImpl);
        governor.setAddress(governor.SUPER_VAULT_AGGREGATOR(), address(aggregator));

        asset = new MockTaxToken();

        (address vaultAddress, address strategyAddress,) = aggregator.createVault(
            ISuperVaultAggregator.VaultCreationParams({
                asset: address(asset),
                name: "Tax Asset Vault",
                symbol: "TAV",
                mainManager: manager,
                secondaryManagers: new address[](0),
                minUpdateInterval: 5,
                maxStaleness: 300,
                feeConfig: ISuperVaultStrategy.FeeConfig({
                    performanceFeeBps: 0,
                    managementFeeBps: 0,
                    recipient: manager
                })
            })
        );

        vault = SuperVault(vaultAddress);
        strategy = SuperVaultStrategy(payable(strategyAddress));

        asset.mint(user, 100 ether);
    }

    function test_PoC_DepositMintsAgainstNominalInsteadOfReceivedAssets() public {
        vm.startPrank(user);
        asset.approve(address(vault), type(uint256).max);
        uint256 shares = vault.deposit(100 ether, user);
        vm.stopPrank();

        // The strategy received only 90 assets, but the vault minted 100 shares at PPS 1.0.
        assertEq(asset.balanceOf(address(strategy)), 90 ether);
        assertEq(shares, 100 ether);
        assertEq(vault.balanceOf(user), 100 ether);
        assertEq(vault.totalAssets(), 100 ether, "reported assets exceed actual strategy assets");
    }

    function test_PoC_FulfillmentBurnsSharesButCreditsMoreAssetsThanEscrowReceived() public {
        vm.startPrank(user);
        asset.approve(address(vault), type(uint256).max);
        vault.deposit(100 ether, user);
        vault.requestRedeem(100 ether, user, user);
        strategy.setRedeemSlippage(10_000); // permit fulfillment below stale nominal PPS
        vm.stopPrank();

        address[] memory controllers = new address[](1);
        controllers[0] = user;
        uint256[] memory outputs = new uint256[](1);
        outputs[0] = 90 ether;

        vm.prank(manager);
        strategy.fulfillRedeemRequests(controllers, outputs);

        // The 90-asset nominal transfer is taxed, so escrow receives only 81.
        assertEq(asset.balanceOf(vault.escrow()), 81 ether);
        assertEq(vault.totalSupply(), 0, "all user shares were burned");
        assertEq(vault.maxWithdraw(user), 90 ether, "state credits nominal transfer amount");

        // The user cannot claim the amount recorded as withdrawable.
        vm.prank(user);
        vm.expectRevert(ISuperVault.NOT_ENOUGH_ASSETS.selector);
        vault.withdraw(90 ether, user, user);

        // A partial claim consumes accounting by the nominal amount, while another 10% is
        // taken during escrow -> user transfer. The remaining accounting is unbacked.
        uint256 userBefore = asset.balanceOf(user);
        vm.prank(user);
        vault.withdraw(81 ether, user, user);

        assertEq(asset.balanceOf(user) - userBefore, 72.9 ether);
        assertEq(vault.maxWithdraw(user), 9 ether);
        assertEq(asset.balanceOf(vault.escrow()), 0);

        vm.prank(user);
        vm.expectRevert(ISuperVault.NOT_ENOUGH_ASSETS.selector);
        vault.withdraw(9 ether, user, user);
    }
}
