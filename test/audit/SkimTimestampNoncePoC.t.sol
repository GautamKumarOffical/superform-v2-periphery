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

/// @notice Fully local PoC. No RPC URL or fork is required.
contract SkimTimestampNoncePoC is Test {
    using MessageHashUtils for bytes32;

    uint256 internal constant VALIDATOR_1_KEY = 0xA11CE;
    uint256 internal constant VALIDATOR_2_KEY = 0xB0B;

    SuperGovernor internal governor;
    SuperVaultAggregator internal aggregator;
    ECDSAPPSOracle internal oracle;
    MockERC20 internal asset;

    address internal strategy;
    address internal manager;

    function setUp() public {
        manager = makeAddr("manager");
        address treasury = makeAddr("treasury");

        // Use this test contract for all governor roles to keep setup fully local.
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

        (, strategy,) = aggregator.createVault(
            ISuperVaultAggregator.VaultCreationParams({
                asset: address(asset),
                name: "Timestamp PoC Vault",
                symbol: "TPV",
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

        oracle = new ECDSAPPSOracle(address(governor), "SuperformOraclePPS", "1");

        address[] memory validators = new address[](2);
        validators[0] = vm.addr(VALIDATOR_1_KEY);
        validators[1] = vm.addr(VALIDATOR_2_KEY);

        bytes[] memory publicKeys = new bytes[](2);
        publicKeys[0] = "";
        publicKeys[1] = "";

        governor.setValidatorConfig(
            1,
            validators,
            publicKeys,
            2,
            ""
        );

        governor.setAddress(governor.SUPER_VAULT_AGGREGATOR(), address(aggregator));
        governor.proposeActivePPSOracle(address(oracle));
        vm.warp(block.timestamp + 7 days);
        governor.executeActivePPSOracleChange();

        assertTrue(governor.isActivePPSOracle(address(oracle)));
        assertFalse(governor.isUpkeepPaymentsEnabled());
    }

    function test_PoC_SkimRejectsSameTimestampUpdateAndConsumesNonce() public {
        vm.warp(block.timestamp + 10);
        uint256 signedTimestamp = block.timestamp;

        uint256 oldPPS = aggregator.getPPS(strategy);
        uint256 signedPPS = oldPPS + 1;
        uint256 postSkimPPS = oldPPS - 1;

        uint256 nonceBefore = oracle.noncePerStrategy(strategy);
        bytes[] memory proofs = _createProofs(strategy, signedPPS, signedTimestamp);

        // Simulate the strategy callback performed during a successful fee skim.
        vm.prank(strategy);
        aggregator.updatePPSAfterSkim(postSkimPPS, 1);

        assertEq(aggregator.getPPS(strategy), postSkimPPS);
        assertEq(aggregator.getLastUpdateTimestamp(strategy), signedTimestamp);

        oracle.updatePPS(_singleUpdateArgs(strategy, signedPPS, signedTimestamp, proofs));

        // The update was rejected by timestamp monotonicity...
        assertEq(
            aggregator.getPPS(strategy),
            postSkimPPS,
            "same-timestamp PPS update must be rejected"
        );

        // ...but ECDSAPPSOracle still consumed the nonce because forwardPPS returned normally.
        assertEq(
            oracle.noncePerStrategy(strategy),
            nonceBefore + 1,
            "rejected update still consumes strategy nonce"
        );
    }

    function test_PoC_FreshLaterTimestampRecoversImmediately() public {
        vm.warp(block.timestamp + 10);
        uint256 staleTimestamp = block.timestamp;

        uint256 oldPPS = aggregator.getPPS(strategy);
        uint256 rejectedPPS = oldPPS + 1;
        uint256 postSkimPPS = oldPPS - 1;

        bytes[] memory staleProofs = _createProofs(strategy, rejectedPPS, staleTimestamp);

        vm.prank(strategy);
        aggregator.updatePPSAfterSkim(postSkimPPS, 1);

        oracle.updatePPS(_singleUpdateArgs(strategy, rejectedPPS, staleTimestamp, staleProofs));

        assertEq(aggregator.getPPS(strategy), postSkimPPS);
        assertEq(oracle.noncePerStrategy(strategy), 1);

        // Fresh signatures use the incremented nonce and a later timestamp.
        vm.warp(block.timestamp + 10);
        uint256 freshTimestamp = block.timestamp;
        uint256 freshPPS = oldPPS + 2;
        bytes[] memory freshProofs = _createProofs(strategy, freshPPS, freshTimestamp);

        oracle.updatePPS(_singleUpdateArgs(strategy, freshPPS, freshTimestamp, freshProofs));

        assertEq(
            aggregator.getPPS(strategy),
            freshPPS,
            "fresh signatures with a later timestamp should recover immediately"
        );
        assertEq(oracle.noncePerStrategy(strategy), 2);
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
