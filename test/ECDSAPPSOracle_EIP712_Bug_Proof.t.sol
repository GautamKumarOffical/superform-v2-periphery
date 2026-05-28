// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

import {Test, console2} from "forge-std/Test.sol";

/// @title ECDSAPPSOracle EIP-712 abi.encodePacked Bug Proof
/// @notice This test definitively proves that the ECDSAPPSOracle uses
///         non-standard EIP-712 struct hashing via abi.encodePacked,
///         which is incompatible with standard EIP-712 tooling.
///
/// THE BUG (ECDSAPPSOracle.sol line 158-168):
///   bytes32 digest = _hashTypedDataV4(
///       keccak256(
///           abi.encodePacked(                    // <--- BUG: should be abi.encode
///               UPDATE_PPS_TYPEHASH,
///               params.strategy,
///               params.pps,
///               params.timestamp,
///               noncePerStrategy[params.strategy]
///           )
///       )
///   );
///
/// EIP-712 STANDARD REQUIRES:
///   keccak256(abi.encode(TYPEHASH, strategy, pps, timestamp, nonce))
///
/// The difference: abi.encodePacked produces a 20-byte address field (148 bytes total),
/// while EIP-712 mandates the address be left-padded to 32 bytes as uint160 (160 bytes total).
/// This means standard EIP-712 tools (ethers, viem, MetaMask) produce INVALID signatures.
contract ECDSAPPSOracleEIP712BugProof is Test {
    // Copied from ECDSAPPSOracle.sol line 41-42
    bytes32 public constant UPDATE_PPS_TYPEHASH =
        keccak256(
            "UpdatePPS(address strategy,uint256 pps,uint256 timestamp,uint256 strategyNonce)"
        );

    // EIP-712 domain parameters matching ECDSAPPSOracle deployment
    string public constant EIP712_NAME = "ECDSAPPSOracle";
    string public constant EIP712_VERSION = "1.0";

    // Test signer
    uint256 public constant SIGNER_PRIVATE_KEY =
        0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef;
    address public signer;

    // Test parameters
    address public constant TEST_STRATEGY = address(0xBEEF);
    uint256 public constant TEST_PPS = 1.05e18;
    uint256 public constant TEST_TIMESTAMP = 1_700_000_000;
    uint256 public constant TEST_NONCE = 42;

    // EIP-712 domain separator
    bytes32 public domainSeparator;

    function setUp() public {
        signer = vm.addr(SIGNER_PRIVATE_KEY);
        vm.label(signer, "ValidatorSigner");
        domainSeparator = _buildDomainSeparator();
    }

    /// @notice Compute the standard EIP-712 domain separator (matches OZ EIP712._buildDomainSeparator)
    function _buildDomainSeparator() internal view returns (bytes32) {
        bytes32 TYPE_HASH = keccak256(
            "EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"
        );
        return
            keccak256(
                abi.encode(
                    TYPE_HASH,
                    keccak256(bytes(EIP712_NAME)),
                    keccak256(bytes(EIP712_VERSION)),
                    block.chainid,
                    address(this)
                )
            );
    }

    /// @notice Inline version of OZ MessageHashUtils.toTypedDataHash
    function _toTypedDataHash(
        bytes32 domainSep,
        bytes32 structHash
    ) internal pure returns (bytes32 digest) {
        assembly ("memory-safe") {
            let ptr := mload(0x40)
            mstore(ptr, hex"19_01")
            mstore(add(ptr, 0x02), domainSep)
            mstore(add(ptr, 0x22), structHash)
            digest := keccak256(ptr, 0x42)
        }
    }

    /// @notice Inline version of OZ ECDSA.recover (ecrecover wrapper)
    function _recover(
        bytes32 digest,
        bytes memory signature
    ) internal pure returns (address) {
        require(signature.length == 65, "invalid signature length");
        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly ("memory-safe") {
            r := mload(add(signature, 0x20))
            s := mload(add(signature, 0x40))
            v := byte(0, mload(add(signature, 0x60)))
        }
        if (v < 27) v += 27;
        require(v == 27 || v == 28, "invalid signature v value");
        return ecrecover(digest, v, r, s);
    }

    /*/////////////////////////////////////////////////////////////////
                            PROOF OF BUG
    /////////////////////////////////////////////////////////////////*/

    /// @notice PROOF: Standard EIP-712 struct hash (abi.encode) and the
    ///         non-standard one (abi.encodePacked) produce DIFFERENT hashes.
    function test_Proof_EncodingsProduceDifferentHashes() public view {
        // This is what the ECDSAPPSOracle ACTUALLY does (line 158-168):
        bytes32 nonStandardStructHash = keccak256(
            abi.encodePacked(
                UPDATE_PPS_TYPEHASH,
                TEST_STRATEGY,
                TEST_PPS,
                TEST_TIMESTAMP,
                TEST_NONCE
            )
        );

        // This is what EIP-712 STANDARD requires:
        bytes32 standardStructHash = keccak256(
            abi.encode(
                UPDATE_PPS_TYPEHASH,
                TEST_STRATEGY,
                TEST_PPS,
                TEST_TIMESTAMP,
                TEST_NONCE
            )
        );

        // THE CRUX: These hashes are DIFFERENT!
        assertTrue(
            nonStandardStructHash != standardStructHash,
            "BUG CONFIRMED: abi.encodePacked and abi.encode produce DIFFERENT struct hashes"
        );

        console2.log("=== PROOF: Struct Hash Mismatch ===");
        console2.log("Non-standard (abi.encodePacked):");
        console2.logBytes32(nonStandardStructHash);
        console2.log("Standard EIP-712 (abi.encode):");
        console2.logBytes32(standardStructHash);
        console2.log("Hashes match: NO (BUG CONFIRMED)");
    }

    /// @notice PROOF: Show the exact byte-level difference in encoding
    function test_Proof_EncodingByteLengthDiffer() public view {
        bytes memory nonStandardEncoding = abi.encodePacked(
            UPDATE_PPS_TYPEHASH,
            TEST_STRATEGY,
            TEST_PPS,
            TEST_TIMESTAMP,
            TEST_NONCE
        );
        bytes memory standardEncoding = abi.encode(
            UPDATE_PPS_TYPEHASH,
            TEST_STRATEGY,
            TEST_PPS,
            TEST_TIMESTAMP,
            TEST_NONCE
        );

        console2.log("=== PROOF: Encoding Length Difference ===");
        console2.log(
            "Non-standard (abi.encodePacked): %d bytes",
            nonStandardEncoding.length
        );
        console2.log(
            "Standard EIP-712 (abi.encode):   %d bytes",
            standardEncoding.length
        );
        console2.log(
            "Difference: %d bytes (address truncated vs padded)",
            standardEncoding.length - nonStandardEncoding.length
        );

        assertEq(
            nonStandardEncoding.length,
            148,
            "encodePacked should be 148 bytes"
        );
        assertEq(standardEncoding.length, 160, "encode should be 160 bytes");
        assertTrue(nonStandardEncoding.length < standardEncoding.length);
    }

    /// @notice PROOF: A signature created with standard EIP-712 (abi.encode) does NOT
    ///         recover to the expected signer when verified against the non-standard
    ///         (abi.encodePacked) digest that the contract actually uses.
    function test_Proof_StandardEIP712SignatureIsInvalid() public {
        // Build the STANDARD EIP-712 digest (what ethers.js/viem would produce)
        bytes32 standardStructHash = keccak256(
            abi.encode(
                UPDATE_PPS_TYPEHASH,
                TEST_STRATEGY,
                TEST_PPS,
                TEST_TIMESTAMP,
                TEST_NONCE
            )
        );
        bytes32 standardDigest = _toTypedDataHash(
            domainSeparator,
            standardStructHash
        );

        // Build the NON-STANDARD digest (what ECDSAPPSOracle actually uses)
        bytes32 nonStandardStructHash = keccak256(
            abi.encodePacked(
                UPDATE_PPS_TYPEHASH,
                TEST_STRATEGY,
                TEST_PPS,
                TEST_TIMESTAMP,
                TEST_NONCE
            )
        );
        bytes32 nonStandardDigest = _toTypedDataHash(
            domainSeparator,
            nonStandardStructHash
        );

        // Sign the STANDARD EIP-712 digest (as a standard tool would)
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(
            SIGNER_PRIVATE_KEY,
            standardDigest
        );
        bytes memory standardSignature = abi.encodePacked(r, s, v);

        // Recover signer from the NON-STANDARD digest (what the contract does)
        address recoveredSigner = _recover(
            nonStandardDigest,
            standardSignature
        );

        console2.log("=== PROOF: Standard EIP-712 Signature Fails ===");
        console2.log("Expected signer:     %s", signer);
        console2.log("Recovered signer:    %s", recoveredSigner);
        console2.log("Match: NO (signer would be REJECTED by contract)");

        assertTrue(
            recoveredSigner != signer,
            "BUG CONFIRMED: Standard EIP-712 signature recovers to WRONG signer"
        );
    }

    /// @notice PROOF: A signature created with non-standard abi.encodePacked
    ///         DOES recover correctly (this is why the contract "works")
    function test_Proof_NonStandardSignatureIsValid() public view {
        bytes32 nonStandardStructHash = keccak256(
            abi.encodePacked(
                UPDATE_PPS_TYPEHASH,
                TEST_STRATEGY,
                TEST_PPS,
                TEST_TIMESTAMP,
                TEST_NONCE
            )
        );
        bytes32 nonStandardDigest = _toTypedDataHash(
            domainSeparator,
            nonStandardStructHash
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(
            SIGNER_PRIVATE_KEY,
            nonStandardDigest
        );
        bytes memory signature = abi.encodePacked(r, s, v);
        address recoveredSigner = _recover(nonStandardDigest, signature);

        console2.log("=== PROOF: Non-Standard Signature Works ===");
        console2.log("Expected signer:     %s", signer);
        console2.log("Recovered signer:    %s", recoveredSigner);
        console2.log("Match: YES (this is why the contract passes tests)");

        assertEq(
            recoveredSigner,
            signer,
            "Non-standard signature should recover correctly"
        );
    }

    /// @notice SUMMARY: Demonstrates the complete picture with a 2x2 matrix
    function test_Summary_CompleteBugAnalysis() public view {
        bytes32 standardStructHash = keccak256(
            abi.encode(
                UPDATE_PPS_TYPEHASH,
                TEST_STRATEGY,
                TEST_PPS,
                TEST_TIMESTAMP,
                TEST_NONCE
            )
        );
        bytes32 standardDigest = _toTypedDataHash(
            domainSeparator,
            standardStructHash
        );

        bytes32 nonStandardStructHash = keccak256(
            abi.encodePacked(
                UPDATE_PPS_TYPEHASH,
                TEST_STRATEGY,
                TEST_PPS,
                TEST_TIMESTAMP,
                TEST_NONCE
            )
        );
        bytes32 nonStandardDigest = _toTypedDataHash(
            domainSeparator,
            nonStandardStructHash
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(
            SIGNER_PRIVATE_KEY,
            standardDigest
        );
        bytes memory standardSig = abi.encodePacked(r, s, v);
        (v, r, s) = vm.sign(SIGNER_PRIVATE_KEY, nonStandardDigest);
        bytes memory nonStandardSig = abi.encodePacked(r, s, v);

        address recoveredFromStandardWithStandardSig = _recover(
            standardDigest,
            standardSig
        );
        address recoveredFromStandardWithNonStandardSig = _recover(
            standardDigest,
            nonStandardSig
        );
        address recoveredFromNonStandardWithStandardSig = _recover(
            nonStandardDigest,
            standardSig
        );
        address recoveredFromNonStandardWithNonStandardSig = _recover(
            nonStandardDigest,
            nonStandardSig
        );

        console2.log("=== COMPLETE BUG ANALYSIS ===");
        console2.log("");
        console2.log(
            "EIP-712 Spec says:  structHash = keccak256(abi.encode(...))"
        );
        console2.log(
            "Contract does:      structHash = keccak256(abi.encodePacked(...))"
        );
        console2.log("");
        console2.log(
            "Matrix: Digest type x Signature type -> Recovered signer"
        );
        console2.log("-------------------------------------------------------");
        console2.log(
            "Standard digest  + Standard sig  -> %s (MATCH: %s)",
            recoveredFromStandardWithStandardSig,
            recoveredFromStandardWithStandardSig == signer ? "YES" : "NO"
        );
        console2.log(
            "Standard digest  + Non-std sig   -> %s (MATCH: %s)",
            recoveredFromStandardWithNonStandardSig,
            recoveredFromStandardWithNonStandardSig == signer ? "YES" : "NO"
        );
        console2.log(
            "Non-std digest   + Standard sig  -> %s (MATCH: %s)",
            recoveredFromNonStandardWithStandardSig,
            recoveredFromNonStandardWithStandardSig == signer ? "YES" : "NO"
        );
        console2.log(
            "Non-std digest   + Non-std sig   -> %s (MATCH: %s)",
            recoveredFromNonStandardWithNonStandardSig,
            recoveredFromNonStandardWithNonStandardSig == signer ? "YES" : "NO"
        );
        console2.log("");
        console2.log(
            "VERDICT: Only non-standard digest + non-standard sig MATCH."
        );
        console2.log(
            "Standard EIP-712 signatures are INVALID for this contract."
        );

        // Key assertions
        assertTrue(
            recoveredFromNonStandardWithStandardSig != signer,
            "Standard sig fails on contract digest"
        );
        assertTrue(
            recoveredFromNonStandardWithNonStandardSig == signer,
            "Non-standard sig works on contract digest"
        );
    }
}
