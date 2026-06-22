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

contract FeeSkimBurnsPendingOracleNoncePoC is Test {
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

        asset = new MockERC20("Asset", "ASSET", 18);

        (address vaultAddress, address strategyAddress,) = aggregator.createVault(
            ISuperVaultAggregator.VaultCreationParams({
                asset: address(asset),
                name: "Nonce Burn Vault",
                symbol: "NBV",
                mainManager: manager,
                secondaryManagers: new address[](0),
                minUpdateInterval: 1,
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

        vm.prank(manager);
        aggregator.updateDeviationThreshold(address(strategy), 1e18);

        oracle = new ECDSAPPSOracle(address(governor), "SuperformOraclePPS", "1");
        address[] memory validators = new address[](2);
        validators[0] = vm.addr(VALIDATOR_1_KEY);
        validators[1] = vm.addr(VALIDATOR_2_KEY);
        bytes[] memory publicKeys = new bytes[](2);

        governor.setValidatorConfig(1, validators, publicKeys, 2, "");
        governor.proposeActivePPSOracle(address(oracle));
        vm.warp(block.timestamp + 7 days);
        governor.executeActivePPSOracleChange();

        _submitFreshPPS(1 ether);

        asset.mint(user, 100 ether);
        vm.startPrank(user);
        asset.approve(address(vault), type(uint256).max);
        vault.deposit(100 ether, user);
        vm.stopPrank();

        asset.mint(address(strategy), 100 ether);
        _submitFreshPPS(2 ether);
    }

    function test_Control_PendingSignatureSucceedsWithoutInterveningSkim() public {
        uint256 timestamp = block.timestamp + 10;
        bytes[] memory proofs = _createProofs(address(strategy), 2.1 ether, timestamp);
        uint256 nonceBefore = oracle.noncePerStrategy(address(strategy));

        vm.warp(timestamp);
        oracle.updatePPS(_singleUpdateArgs(address(strategy), 2.1 ether, timestamp, proofs));

        assertEq(aggregator.getPPS(address(strategy)), 2.1 ether);
        assertEq(oracle.noncePerStrategy(address(strategy)), nonceBefore + 1);
    }

    function test_PoC_SkimInvalidatesAlreadySignedUpdateAndStillBurnsNonce() public {
        uint256 signedTimestamp = block.timestamp + 10;
        bytes[] memory pendingProofs = _createProofs(address(strategy), 2.1 ether, signedTimestamp);
        uint256 nonceBefore = oracle.noncePerStrategy(address(strategy));

        // The signatures are valid and not from the future at this point.
        vm.warp(signedTimestamp);

        vm.prank(manager);
        strategy.skimPerformanceFee();

        uint256 postSkimPPS = aggregator.getPPS(address(strategy));
        assertEq(aggregator.getLastUpdateTimestamp(address(strategy)), signedTimestamp);

        // Aggregator rejects timestamp <= lastUpdateTimestamp using a soft return.
        // ECDSAPPSOracle treats the batch call as successful and increments the nonce.
        oracle.updatePPS(_singleUpdateArgs(address(strategy), 2.1 ether, signedTimestamp, pendingProofs));

        assertEq(aggregator.getPPS(address(strategy)), postSkimPPS, "signed PPS was silently rejected");
        assertEq(oracle.noncePerStrategy(address(strategy)), nonceBefore + 1, "nonce was consumed despite rejection");

        // Retrying the original signatures also soft-fails because they were signed for the old nonce.
        // The retry cannot update PPS and cannot consume another nonce.
        uint256 nonceAfterBurn = oracle.noncePerStrategy(address(strategy));
        oracle.updatePPS(_singleUpdateArgs(address(strategy), 2.1 ether, signedTimestamp, pendingProofs));
        assertEq(aggregator.getPPS(address(strategy)), postSkimPPS, "stale signatures unexpectedly updated PPS");
        assertEq(oracle.noncePerStrategy(address(strategy)), nonceAfterBurn, "invalid replay consumed another nonce");
    }

    function test_PoC_AllPreSkimSignaturesAreChronologicallyUnusable() public {
        uint256 signedTimestamp = block.timestamp + 10;
        bytes[] memory pendingProofs = _createProofs(address(strategy), 2.1 ether, signedTimestamp);

        vm.warp(signedTimestamp + 1);
        vm.prank(manager);
        strategy.skimPerformanceFee();

        assertGt(aggregator.getLastUpdateTimestamp(address(strategy)), signedTimestamp);

        uint256 nonceBefore = oracle.noncePerStrategy(address(strategy));
        oracle.updatePPS(_singleUpdateArgs(address(strategy), 2.1 ether, signedTimestamp, pendingProofs));

        assertEq(oracle.noncePerStrategy(address(strategy)), nonceBefore + 1);
    }

    function _submitFreshPPS(uint256 newPPS) internal {
        uint256 timestamp = block.timestamp + 10;
        bytes[] memory proofs = _createProofs(address(strategy), newPPS, timestamp);
        vm.warp(timestamp);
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
