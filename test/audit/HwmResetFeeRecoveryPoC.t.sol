// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import { Test } from "forge-std/Test.sol";
import { MessageHashUtils } from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

import { SuperGovernor } from "../../src/SuperGovernor.sol";
import { SuperVaultAggregator } from "../../src/SuperVault/SuperVaultAggregator.sol";
import { SuperVault } from "../../src/SuperVault/SuperVault.sol";
import { SuperVaultStrategy } from "../../src/SuperVault/SuperVaultStrategy.sol";
import { SuperVaultEscrow } from "../../src/SuperVault/SuperVaultEscrow.sol";
import { ECDSAPPSOracle } from "../../src/oracles/ECDSAPPSOracle.sol";
import { ISuperVaultAggregator } from "../../src/interfaces/SuperVault/ISuperVaultAggregator.sol";
import { ISuperVaultStrategy } from "../../src/interfaces/SuperVault/ISuperVaultStrategy.sol";
import { IECDSAPPSOracle } from "../../src/interfaces/oracles/IECDSAPPSOracle.sol";
import { MockERC20 } from "../mocks/MockERC20.sol";

/// @notice Demonstrates that executing an unchanged fee configuration during a drawdown
/// lowers the HWM and permits performance fees to be charged on recovery to the old HWM.
contract HwmResetFeeRecoveryPoC is Test {
    using MessageHashUtils for bytes32;

    uint256 internal constant VALIDATOR_1_KEY = 0xA11CE;
    uint256 internal constant VALIDATOR_2_KEY = 0xB0B;

    SuperGovernor internal governor;
    SuperVaultAggregator internal aggregator;
    ECDSAPPSOracle internal oracle;
    MockERC20 internal asset;
    SuperVault internal vault;
    SuperVaultStrategy internal strategy;

    address internal manager;
    address internal user;

    function setUp() public {
        manager = makeAddr("manager");
        user = makeAddr("user");
        address treasury = makeAddr("treasury");

        governor = new SuperGovernor(
            address(this),
            address(this),
            address(this),
            address(this),
            address(this),
            address(this),
            treasury,
            false
        );

        address vaultImpl = address(new SuperVault(address(governor)));
        address strategyImpl = address(new SuperVaultStrategy(address(governor)));
        address escrowImpl = address(new SuperVaultEscrow());

        aggregator = new SuperVaultAggregator(address(governor), vaultImpl, strategyImpl, escrowImpl);
        asset = new MockERC20("Asset", "ASSET", 18);

        (address vaultAddress, address strategyAddress,) = aggregator.createVault(
            ISuperVaultAggregator.VaultCreationParams({
                asset: address(asset),
                name: "HWM PoC Vault",
                symbol: "HPV",
                mainManager: manager,
                secondaryManagers: new address[](0),
                minUpdateInterval: 5,
                maxStaleness: 300,
                feeConfig: ISuperVaultStrategy.FeeConfig({
                    performanceFeeBps: 1_000,
                    managementFeeBps: 0,
                    recipient: manager
                })
            })
        );

        vault = SuperVault(vaultAddress);
        strategy = SuperVaultStrategy(payable(strategyAddress));
        oracle = new ECDSAPPSOracle(address(governor), "SuperformOraclePPS", "1");

        address[] memory validators = new address[](2);
        validators[0] = vm.addr(VALIDATOR_1_KEY);
        validators[1] = vm.addr(VALIDATOR_2_KEY);

        bytes[] memory publicKeys = new bytes[](2);
        governor.setValidatorConfig(1, validators, publicKeys, 2, "");
        governor.setAddress(governor.SUPER_VAULT_AGGREGATOR(), address(aggregator));
        governor.proposeActivePPSOracle(address(oracle));
        vm.warp(block.timestamp + 7 days);
        governor.executeActivePPSOracleChange();

        // Oracle activation requires a seven-day warp, which makes the creation-time PPS
        // older than the strategy's one-day expiry. Refresh it before user operations.
        _updatePPS(1 ether);

        // Seed 1,000 assets and 1,000 shares at the initial 1.0 PPS.
        deal(address(asset), user, 1_000 ether);
        vm.startPrank(user);
        asset.approve(address(vault), type(uint256).max);
        vault.deposit(1_000 ether, user);
        vm.stopPrank();

        assertEq(vault.totalSupply(), 1_000 ether);
        assertEq(strategy.vaultHwmPps(), 1 ether);
    }

    function test_PoC_IdenticalFeeConfigLowersHwmDuringDrawdown() public {
        _updatePPS(0.8 ether);

        assertEq(aggregator.getPPS(address(strategy)), 0.8 ether);
        assertEq(strategy.vaultHwmPps(), 1 ether);

        ISuperVaultStrategy.FeeConfig memory current = strategy.getConfigInfo();

        // Propose the exact same fee configuration. No economic parameter changes.
        vm.prank(manager);
        strategy.proposeVaultFeeConfigUpdate(
            current.performanceFeeBps,
            current.managementFeeBps,
            current.recipient
        );

        vm.warp(block.timestamp + 7 days);

        vm.prank(manager);
        strategy.executeVaultFeeConfigUpdate();

        assertEq(strategy.vaultHwmPps(), 0.8 ether, "identical config reset lowered HWM");
    }

    function test_PoC_RecoveryToOldHwmBecomesFeeBearingAfterIdenticalReset() public {
        _updatePPS(0.8 ether);

        ISuperVaultStrategy.FeeConfig memory current = strategy.getConfigInfo();
        vm.prank(manager);
        strategy.proposeVaultFeeConfigUpdate(
            current.performanceFeeBps,
            current.managementFeeBps,
            current.recipient
        );

        vm.warp(block.timestamp + 7 days);
        vm.prank(manager);
        strategy.executeVaultFeeConfigUpdate();

        assertEq(strategy.vaultHwmPps(), 0.8 ether);

        // PPS merely recovers to the original 1.0 HWM; it does not exceed it.
        _updatePPS(1 ether);

        uint256 managerBalanceBefore = asset.balanceOf(manager);
        uint256 strategyBalanceBefore = asset.balanceOf(address(strategy));

        vm.prank(manager);
        strategy.skimPerformanceFee();

        uint256 managerFee = asset.balanceOf(manager) - managerBalanceBefore;
        uint256 strategyAssetsSpent = strategyBalanceBefore - asset.balanceOf(address(strategy));

        assertGt(managerFee, 0, "manager receives a performance fee on recovery");
        assertGt(strategyAssetsSpent, 0, "vault assets are charged on recovery");
        assertLt(aggregator.getPPS(address(strategy)), 1 ether, "skim lowers PPS after recovery");
    }

    function test_Control_RecoveryToOldHwmWithoutResetChargesNoFee() public {
        _updatePPS(0.8 ether);
        _updatePPS(1 ether);

        uint256 managerBalanceBefore = asset.balanceOf(manager);
        uint256 strategyBalanceBefore = asset.balanceOf(address(strategy));

        vm.prank(manager);
        strategy.skimPerformanceFee();

        assertEq(asset.balanceOf(manager), managerBalanceBefore, "old HWM prevents recovery fee");
        assertEq(asset.balanceOf(address(strategy)), strategyBalanceBefore, "no vault assets should be charged");
        assertEq(strategy.vaultHwmPps(), 1 ether, "original HWM remains intact");
    }

    function _updatePPS(uint256 newPPS) internal {
        vm.warp(block.timestamp + 10);
        uint256 timestamp = block.timestamp;
        bytes[] memory proofs = _createProofs(address(strategy), newPPS, timestamp);
        oracle.updatePPS(_singleUpdateArgs(address(strategy), newPPS, timestamp, proofs));
        assertEq(aggregator.getPPS(address(strategy)), newPPS);
    }

    function _createProofs(
        address strategy_,
        uint256 pps,
        uint256 timestamp
    ) internal returns (bytes[] memory proofs) {
        bytes32 structHash = keccak256(
            abi.encodePacked(
                oracle.UPDATE_PPS_TYPEHASH(),
                strategy_,
                pps,
                timestamp,
                oracle.noncePerStrategy(strategy_)
            )
        );
        bytes32 digest = oracle.domainSeparator().toTypedDataHash(structHash);

        uint256 firstKey = VALIDATOR_1_KEY;
        uint256 secondKey = VALIDATOR_2_KEY;
        if (vm.addr(firstKey) > vm.addr(secondKey)) {
            (firstKey, secondKey) = (secondKey, firstKey);
        }

        proofs = new bytes[](2);
        (uint8 v1, bytes32 r1, bytes32 s1) = vm.sign(firstKey, digest);
        (uint8 v2, bytes32 r2, bytes32 s2) = vm.sign(secondKey, digest);
        proofs[0] = abi.encodePacked(r1, s1, v1);
        proofs[1] = abi.encodePacked(r2, s2, v2);
    }

    function _singleUpdateArgs(
        address strategy_,
        uint256 pps,
        uint256 timestamp,
        bytes[] memory proofs
    ) internal pure returns (IECDSAPPSOracle.UpdatePPSArgs memory args) {
        address[] memory strategies = new address[](1);
        strategies[0] = strategy_;

        bytes[][] memory proofsArray = new bytes[][](1);
        proofsArray[0] = proofs;

        uint256[] memory ppss = new uint256[](1);
        ppss[0] = pps;

        uint256[] memory timestamps = new uint256[](1);
        timestamps[0] = timestamp;

        args = IECDSAPPSOracle.UpdatePPSArgs({
            strategies: strategies,
            proofsArray: proofsArray,
            ppss: ppss,
            timestamps: timestamps
        });
    }
}
