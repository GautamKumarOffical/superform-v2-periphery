// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import { ECDSAPPSOracleTest } from "../oracles/ECDSAPPSOracle.t.sol";
import { IECDSAPPSOracle } from "../../src/interfaces/oracles/IECDSAPPSOracle.sol";

/// @notice PoC for the interaction between updatePPSAfterSkim(), timestamp monotonicity,
/// and ECDSAPPSOracle nonce consumption.
contract SkimTimestampNoncePoC is ECDSAPPSOracleTest {
    function test_PoC_SkimRejectsSameTimestampUpdateAndConsumesNonce() public {
        // Move past the strategy's minimum update interval and use this timestamp
        // for both the validator-signed update and the simulated skim.
        vm.warp(block.timestamp + 10);
        uint256 signedTimestamp = block.timestamp;

        uint256 oldPPS = aggregatorSuperVault.getPPS(svStrategy);
        uint256 signedPPS = oldPPS + 1;
        uint256 postSkimPPS = oldPPS - 1;

        uint256 nonceBefore = oracleECDSA.noncePerStrategy(svStrategy);
        bytes[] memory proofs =
            _createValidProofs(svStrategy, signedPPS, signedTimestamp, new uint256[](0));

        // updatePPSAfterSkim() can only be called by the registered strategy.
        // It advances lastUpdateTimestamp to block.timestamp.
        vm.prank(svStrategy);
        aggregatorSuperVault.updatePPSAfterSkim(postSkimPPS, 1);

        assertEq(aggregatorSuperVault.getPPS(svStrategy), postSkimPPS);
        assertEq(aggregatorSuperVault.getLastUpdateTimestamp(svStrategy), signedTimestamp);

        IECDSAPPSOracle.UpdatePPSArgs memory args = _singleUpdateArgs(
            svStrategy,
            signedPPS,
            signedTimestamp,
            proofs
        );

        // The signatures are valid for nonceBefore, but aggregator._forwardPPS()
        // rejects the update because signedTimestamp <= lastUpdateTimestamp.
        // Since forwardPPS() returns normally, ECDSAPPSOracle still consumes the nonce.
        oracleECDSA.updatePPS(args);

        assertEq(
            aggregatorSuperVault.getPPS(svStrategy),
            postSkimPPS,
            "same-timestamp PPS update must be rejected"
        );
        assertEq(
            oracleECDSA.noncePerStrategy(svStrategy),
            nonceBefore + 1,
            "rejected update still consumes strategy nonce"
        );
    }

    function test_PoC_FreshLaterTimestampRecoversImmediately() public {
        vm.warp(block.timestamp + 10);
        uint256 staleTimestamp = block.timestamp;

        uint256 oldPPS = aggregatorSuperVault.getPPS(svStrategy);
        uint256 rejectedPPS = oldPPS + 1;
        uint256 postSkimPPS = oldPPS - 1;

        bytes[] memory staleProofs =
            _createValidProofs(svStrategy, rejectedPPS, staleTimestamp, new uint256[](0));

        vm.prank(svStrategy);
        aggregatorSuperVault.updatePPSAfterSkim(postSkimPPS, 1);

        oracleECDSA.updatePPS(
            _singleUpdateArgs(svStrategy, rejectedPPS, staleTimestamp, staleProofs)
        );

        assertEq(aggregatorSuperVault.getPPS(svStrategy), postSkimPPS);
        assertEq(oracleECDSA.noncePerStrategy(svStrategy), 1);

        // A fresh validator quorum using the incremented nonce and a later timestamp succeeds.
        vm.warp(block.timestamp + 10);
        uint256 freshTimestamp = block.timestamp;
        uint256 freshPPS = oldPPS + 2;

        bytes[] memory freshProofs =
            _createValidProofs(svStrategy, freshPPS, freshTimestamp, new uint256[](0));

        oracleECDSA.updatePPS(
            _singleUpdateArgs(svStrategy, freshPPS, freshTimestamp, freshProofs)
        );

        assertEq(
            aggregatorSuperVault.getPPS(svStrategy),
            freshPPS,
            "fresh signatures with a later timestamp should recover immediately"
        );
        assertEq(oracleECDSA.noncePerStrategy(svStrategy), 2);
    }

    function _singleUpdateArgs(
        address strategy,
        uint256 pps,
        uint256 timestamp,
        bytes[] memory proofs
    ) internal pure returns (IECDSAPPSOracle.UpdatePPSArgs memory args) {
        address[] memory strategies = new address[](1);
        strategies[0] = strategy;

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
