### ./script/ConfigureFlareLZEndpoint.s.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import { Script, console2 } from "forge-std/Script.sol";

interface ILayerZeroEndpointV2Flare {
    struct SetConfigParam {
        uint32 eid;
        uint32 configType;
        bytes config;
    }

    function setSendLibrary(address _oapp, uint32 _eid, address _newLib) external;
    function setReceiveLibrary(address _oapp, uint32 _eid, address _newLib, uint256 _gracePeriod) external;
    function setConfig(address _oapp, address _lib, SetConfigParam[] calldata _params) external;
}

/// @title ConfigureFlareLZEndpointETH
/// @notice Configures LZ Endpoint for ETH -> Flare OFT pathway
/// @dev These transactions can be executed by the delegate (deployer: 0x6E3dadcAf328ebB58753e89a3e589F5C5e988dF8)
///
/// Simulate on Ethereum:
///   forge script script/ConfigureFlareLZEndpoint.s.sol:ConfigureFlareLZEndpointETH -f ethereum -vvv
///
/// Execute on Ethereum:
///   forge script script/ConfigureFlareLZEndpoint.s.sol:ConfigureFlareLZEndpointETH -f ethereum --broadcast -vvv
contract ConfigureFlareLZEndpointETH is Script {
    // LayerZero constants
    address constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    uint32 constant FLARE_EID = 30295;

    // Config types
    uint32 constant EXECUTOR_CONFIG_TYPE = 1;
    uint32 constant ULN_CONFIG_TYPE = 2;

    // Ethereum addresses
    address constant ETH_ADAPTER = 0x722ff7C0665F4b1823c9C4cFcDF73A43de5865BD;
    address constant SEND_LIB_ETH = 0xbB2Ea70C9E858123480642Cf96acbcCE1372dCe1;
    address constant RECEIVE_LIB_ETH = 0xc02Ab410f0734EFa3F14628780e6e695156024C2;
    address constant DVN1_ETH = 0x589dEDbD617e0CBcB916A9223F4d1300c294236b;
    address constant EXECUTOR_ETH = 0x173272739Bd7Aa6e4e214714048a9fE699453059;

    // ULN Config struct
    struct UlnConfig {
        uint64 confirmations;
        uint8 requiredDVNCount;
        uint8 optionalDVNCount;
        uint8 optionalDVNThreshold;
        address[] requiredDVNs;
        address[] optionalDVNs;
    }

    // Executor Config struct
    struct ExecutorConfig {
        uint32 maxMessageSize;
        address executor;
    }

    function run() public {
        vm.startBroadcast();

        ILayerZeroEndpointV2Flare endpoint = ILayerZeroEndpointV2Flare(LZ_ENDPOINT);

        // TX 1: setSendLibrary (ETH -> Flare)
        console2.log("TX 1: Setting send library for Flare pathway...");
        endpoint.setSendLibrary(ETH_ADAPTER, FLARE_EID, SEND_LIB_ETH);
        console2.log("  Done: setSendLibrary");

        // TX 2: setReceiveLibrary (ETH <- Flare)
        console2.log("TX 2: Setting receive library for Flare pathway...");
        endpoint.setReceiveLibrary(ETH_ADAPTER, FLARE_EID, RECEIVE_LIB_ETH, 0);
        console2.log("  Done: setReceiveLibrary");

        // TX 3: setConfig for SendLib (Executor + ULN) - ETH -> Flare
        console2.log("TX 3: Setting send config (ETH -> Flare)...");
        _setSendConfig(endpoint);
        console2.log("  Done: setConfig (SendLib)");

        // TX 4: setConfig for ReceiveLib (ULN only) - ETH <- Flare
        console2.log("TX 4: Setting receive config (ETH <- Flare)...");
        _setReceiveConfig(endpoint);
        console2.log("  Done: setConfig (ReceiveLib)");

        vm.stopBroadcast();

        console2.log("");
        console2.log("All Ethereum -> Flare LZ Endpoint configurations complete!");
    }

    function _setSendConfig(ILayerZeroEndpointV2Flare endpoint) internal {
        address[] memory requiredDVNs = new address[](1);
        requiredDVNs[0] = DVN1_ETH;

        address[] memory optionalDVNs = new address[](0);

        // ETH -> Flare: 15 ETH confirmations (matches Flare receive config)
        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: 15,
            requiredDVNCount: 1,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: requiredDVNs,
            optionalDVNs: optionalDVNs
        });

        ExecutorConfig memory execConfig = ExecutorConfig({ maxMessageSize: 10_000, executor: EXECUTOR_ETH });

        ILayerZeroEndpointV2Flare.SetConfigParam[] memory params =
            new ILayerZeroEndpointV2Flare.SetConfigParam[](2);
        params[0] = ILayerZeroEndpointV2Flare.SetConfigParam({
            eid: FLARE_EID,
            configType: EXECUTOR_CONFIG_TYPE,
            config: abi.encode(execConfig)
        });
        params[1] = ILayerZeroEndpointV2Flare.SetConfigParam({
            eid: FLARE_EID,
            configType: ULN_CONFIG_TYPE,
            config: abi.encode(ulnConfig)
        });

        endpoint.setConfig(ETH_ADAPTER, SEND_LIB_ETH, params);
    }

    function _setReceiveConfig(ILayerZeroEndpointV2Flare endpoint) internal {
        address[] memory requiredDVNs = new address[](1);
        requiredDVNs[0] = DVN1_ETH;

        address[] memory optionalDVNs = new address[](0);

        // ETH <- Flare: 1 Flare confirmation (matches Flare send config)
        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: requiredDVNs,
            optionalDVNs: optionalDVNs
        });

        ILayerZeroEndpointV2Flare.SetConfigParam[] memory params =
            new ILayerZeroEndpointV2Flare.SetConfigParam[](1);
        params[0] = ILayerZeroEndpointV2Flare.SetConfigParam({
            eid: FLARE_EID,
            configType: ULN_CONFIG_TYPE,
            config: abi.encode(ulnConfig)
        });

        endpoint.setConfig(ETH_ADAPTER, RECEIVE_LIB_ETH, params);
    }
}

/// @title ConfigureFlareLZEndpointBase
/// @notice Configures LZ Endpoint for Base -> Flare OFT pathway
/// @dev These transactions can be executed by the delegate (deployer: 0x6E3dadcAf328ebB58753e89a3e589F5C5e988dF8)
///
/// Simulate on Base:
///   forge script script/ConfigureFlareLZEndpoint.s.sol:ConfigureFlareLZEndpointBase -f base -vvv
///
/// Execute on Base:
///   forge script script/ConfigureFlareLZEndpoint.s.sol:ConfigureFlareLZEndpointBase -f base --broadcast -vvv
contract ConfigureFlareLZEndpointBase is Script {
    // LayerZero constants
    address constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    uint32 constant FLARE_EID = 30295;

    // Config types
    uint32 constant EXECUTOR_CONFIG_TYPE = 1;
    uint32 constant ULN_CONFIG_TYPE = 2;

    // Base addresses
    address constant BASE_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    address constant SEND_LIB_BASE = 0xB5320B0B3a13cC860893E2Bd79FCd7e13484Dda2;
    address constant RECEIVE_LIB_BASE = 0xc70AB6f32772f59fBfc23889Caf4Ba3376C84bAf;
    address constant DVN1_BASE = 0x9e059a54699a285714207b43B055483E78FAac25;
    address constant EXECUTOR_BASE = 0x2CCA08ae69E0C44b18a57Ab2A87644234dAebaE4;

    // ULN Config struct
    struct UlnConfig {
        uint64 confirmations;
        uint8 requiredDVNCount;
        uint8 optionalDVNCount;
        uint8 optionalDVNThreshold;
        address[] requiredDVNs;
        address[] optionalDVNs;
    }

    // Executor Config struct
    struct ExecutorConfig {
        uint32 maxMessageSize;
        address executor;
    }

    function run() public {
        vm.startBroadcast();

        ILayerZeroEndpointV2Flare endpoint = ILayerZeroEndpointV2Flare(LZ_ENDPOINT);

        // TX 1: setSendLibrary (Base -> Flare)
        console2.log("TX 1: Setting send library for Flare pathway...");
        endpoint.setSendLibrary(BASE_OFT, FLARE_EID, SEND_LIB_BASE);
        console2.log("  Done: setSendLibrary");

        // TX 2: setReceiveLibrary (Base <- Flare)
        console2.log("TX 2: Setting receive library for Flare pathway...");
        endpoint.setReceiveLibrary(BASE_OFT, FLARE_EID, RECEIVE_LIB_BASE, 0);
        console2.log("  Done: setReceiveLibrary");

        // TX 3: setConfig for SendLib (Executor + ULN) - Base -> Flare
        console2.log("TX 3: Setting send config (Base -> Flare)...");
        _setSendConfig(endpoint);
        console2.log("  Done: setConfig (SendLib)");

        // TX 4: setConfig for ReceiveLib (ULN only) - Base <- Flare
        console2.log("TX 4: Setting receive config (Base <- Flare)...");
        _setReceiveConfig(endpoint);
        console2.log("  Done: setConfig (ReceiveLib)");

        vm.stopBroadcast();

        console2.log("");
        console2.log("All Base -> Flare LZ Endpoint configurations complete!");
    }

    function _setSendConfig(ILayerZeroEndpointV2Flare endpoint) internal {
        address[] memory requiredDVNs = new address[](1);
        requiredDVNs[0] = DVN1_BASE;

        address[] memory optionalDVNs = new address[](0);

        // Base -> Flare: 10 Base confirmations (matches Flare receive config)
        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: 10,
            requiredDVNCount: 1,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: requiredDVNs,
            optionalDVNs: optionalDVNs
        });

        ExecutorConfig memory execConfig = ExecutorConfig({ maxMessageSize: 10_000, executor: EXECUTOR_BASE });

        ILayerZeroEndpointV2Flare.SetConfigParam[] memory params =
            new ILayerZeroEndpointV2Flare.SetConfigParam[](2);
        params[0] = ILayerZeroEndpointV2Flare.SetConfigParam({
            eid: FLARE_EID,
            configType: EXECUTOR_CONFIG_TYPE,
            config: abi.encode(execConfig)
        });
        params[1] = ILayerZeroEndpointV2Flare.SetConfigParam({
            eid: FLARE_EID,
            configType: ULN_CONFIG_TYPE,
            config: abi.encode(ulnConfig)
        });

        endpoint.setConfig(BASE_OFT, SEND_LIB_BASE, params);
    }

    function _setReceiveConfig(ILayerZeroEndpointV2Flare endpoint) internal {
        address[] memory requiredDVNs = new address[](1);
        requiredDVNs[0] = DVN1_BASE;

        address[] memory optionalDVNs = new address[](0);

        // Base <- Flare: 1 Flare confirmation (matches Flare send config)
        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: requiredDVNs,
            optionalDVNs: optionalDVNs
        });

        ILayerZeroEndpointV2Flare.SetConfigParam[] memory params =
            new ILayerZeroEndpointV2Flare.SetConfigParam[](1);
        params[0] = ILayerZeroEndpointV2Flare.SetConfigParam({
            eid: FLARE_EID,
            configType: ULN_CONFIG_TYPE,
            config: abi.encode(ulnConfig)
        });

        endpoint.setConfig(BASE_OFT, RECEIVE_LIB_BASE, params);
    }
}

```

### ./script/ConfigureGovernorAddresses.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { SuperGovernor } from "../src/SuperGovernor.sol";
import { console2 } from "forge-std/console2.sol";

/// @title ConfigureGovernorAddresses
/// @notice Script to register core contract addresses in SuperGovernor
/// @dev This is a standalone script to set SUPER_VAULT_AGGREGATOR, SUPER_ORACLE, and SUPER_BANK
///      addresses in SuperGovernor when the deployment script exits early due to all contracts
///      already being deployed.
contract ConfigureGovernorAddresses is DeployV2Base {
    /// @notice Configure SuperGovernor with core contract addresses
    /// @param env Environment (0 = prod, 1 = test, 2 = staging)
    /// @param chainId Chain ID for deployment
    function run(uint256 env, uint64 chainId) external broadcast(env) {
        _setBaseConfiguration(env, "");
        _configure(chainId, env);
    }

    /// @notice Configure SuperGovernor with core contract addresses (with salt namespace)
    /// @param env Environment (0 = prod, 1 = test, 2 = staging)
    /// @param chainId Chain ID for deployment
    /// @param saltNamespace Salt namespace for deployment
    function run(uint256 env, uint64 chainId, string calldata saltNamespace) external broadcast(env) {
        _setBaseConfiguration(env, saltNamespace);
        _configure(chainId, env);
    }

    function _configure(uint64 chainId, uint256 env) internal {
        console2.log("=== Configuring SuperGovernor Core Addresses ===");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);

        // Read addresses from deployment JSON
        string memory peripheryJson = _readPeripheryContractsFromOutput(chainId, env);

        if (bytes(peripheryJson).length == 0) {
            console2.log("ERROR: Could not read periphery deployment file");
            revert("PERIPHERY_JSON_NOT_FOUND");
        }

        // Parse addresses from JSON
        address superGovernor = _safeParseJsonAddress(peripheryJson, ".SuperGovernor");
        address superVaultAggregator = _safeParseJsonAddress(peripheryJson, ".SuperVaultAggregator");
        address superOracle = _safeParseJsonAddress(peripheryJson, ".SuperOracle");
        address superBank = _safeParseJsonAddress(peripheryJson, ".SuperBank");
        address ecdsappsOracle = _safeParseJsonAddress(peripheryJson, ".ECDSAPPSOracle");

        console2.log("");
        console2.log("Addresses from deployment file:");
        console2.log("  SuperGovernor:", superGovernor);
        console2.log("  SuperVaultAggregator:", superVaultAggregator);
        console2.log("  SuperOracle:", superOracle);
        console2.log("  SuperBank:", superBank);
        console2.log("  ECDSAPPSOracle:", ecdsappsOracle);

        if (superGovernor == address(0)) {
            console2.log("ERROR: SuperGovernor address not found in deployment file");
            revert("SUPER_GOVERNOR_NOT_FOUND");
        }

        SuperGovernor governor = SuperGovernor(superGovernor);

        // Set SuperVaultAggregator
        if (superVaultAggregator != address(0)) {
            _setAddressIfNeeded(governor, governor.SUPER_VAULT_AGGREGATOR(), superVaultAggregator, "SUPER_VAULT_AGGREGATOR");
        } else {
            console2.log("SKIP: SuperVaultAggregator not in deployment file");
        }

        // Set SuperOracle
        if (superOracle != address(0)) {
            _setAddressIfNeeded(governor, governor.SUPER_ORACLE(), superOracle, "SUPER_ORACLE");
        } else {
            console2.log("SKIP: SuperOracle not in deployment file");
        }

        // Set SuperBank
        if (superBank != address(0)) {
            _setAddressIfNeeded(governor, governor.SUPER_BANK(), superBank, "SUPER_BANK");
        } else {
            console2.log("SKIP: SuperBank not in deployment file");
        }

        // Set Active PPS Oracle (ECDSAPPSOracle)
        if (ecdsappsOracle != address(0)) {
            _setActivePPSOracleIfNeeded(governor, ecdsappsOracle);
        } else {
            console2.log("SKIP: ECDSAPPSOracle not in deployment file");
        }

        // Set Validator Configuration
        _setValidatorConfigIfNeeded(governor);

        console2.log("");
        console2.log("=== Configuration Complete ===");
    }

    /// @notice Set validator configuration if not already set
    function _setValidatorConfigIfNeeded(SuperGovernor governor) internal {
        // Get current validator config
        (, address[] memory currentValidators,, uint256 currentQuorum) = governor.getValidatorConfig();

        console2.log("");
        console2.log("Validator Configuration:");
        console2.log("  Current validator count:", currentValidators.length);
        console2.log("  Current quorum:", currentQuorum);
        console2.log("  Expected validator count:", validators.length);
        console2.log("  Expected quorum:", INITIAL_VALIDATOR_QUORUM);

        // Check if already configured correctly
        if (currentValidators.length == validators.length && currentQuorum == INITIAL_VALIDATOR_QUORUM) {
            // Verify all validators match
            bool allMatch = true;
            for (uint256 i = 0; i < validators.length; i++) {
                if (currentValidators[i] != validators[i]) {
                    allMatch = false;
                    break;
                }
            }
            if (allMatch) {
                console2.log("SKIP: Validator configuration already set correctly");
                return;
            }
        }

        // Set validator configuration
        console2.log("SET: Validator configuration with %s validators", validators.length);
        governor.setValidatorConfig(
            INITIAL_VALIDATOR_CONFIG_VERSION,
            validators,
            validatorPublicKeys,
            INITIAL_VALIDATOR_QUORUM,
            "" // offchainConfig - empty for initial setup
        );
        console2.log("SUCCESS: Validator configuration set");
    }

    /// @notice Set the active PPS oracle if not already set
    function _setActivePPSOracleIfNeeded(SuperGovernor governor, address expected) internal {
        // Check if already set correctly
        try governor.getActivePPSOracle() returns (address current) {
            if (current == expected) {
                console2.log("SKIP: Active PPS Oracle already set correctly to %s", current);
                return;
            } else {
                // Already set to different address - requires timelock to change
                console2.log("WARNING: Active PPS Oracle already set to different address: %s", current);
                console2.log("WARNING: Use proposeActivePPSOracle + executeActivePPSOracleChange to change it");
                return;
            }
        } catch {
            // Not set yet - can set directly
            console2.log("SET: Active PPS Oracle to %s", expected);
        }

        // Set the active PPS oracle
        governor.setActivePPSOracle(expected);
        console2.log("SUCCESS: Active PPS Oracle configured");
    }

    /// @notice Set an address in SuperGovernor if not already set to the expected value
    function _setAddressIfNeeded(
        SuperGovernor governor,
        bytes32 key,
        address expected,
        string memory keyName
    ) internal {
        // Check if already set correctly
        try governor.getAddress(key) returns (address current) {
            if (current == expected) {
                console2.log("SKIP: %s already set correctly to %s", keyName, current);
                return;
            } else {
                console2.log("UPDATE: %s from %s to %s", keyName, current, expected);
            }
        } catch {
            console2.log("SET: %s to %s", keyName, expected);
        }

        // Set the address
        governor.setAddress(key, expected);
        console2.log("SUCCESS: %s configured", keyName);
    }

    /// @notice Read periphery contracts from output files
    function _readPeripheryContractsFromOutput(uint64 chainId, uint256 env) internal view returns (string memory) {
        string memory peripheryRoot = vm.projectRoot();
        string memory chainName = _getChainName(chainId);

        string memory envName;
        if (env == 0) {
            envName = "prod";
        } else if (env == 2) {
            envName = "staging";
        } else {
            envName = "test";
        }

        string memory outputPath = string(
            abi.encodePacked(
                peripheryRoot,
                "/script/output/",
                envName,
                "/",
                vm.toString(uint256(chainId)),
                "/",
                chainName,
                "-latest.json"
            )
        );

        console2.log("Reading from:", outputPath);

        try vm.readFile(outputPath) returns (string memory fileContent) {
            return fileContent;
        } catch {
            console2.log("Failed to read:", outputPath);
            return "";
        }
    }

    /// @notice Get chain name from chain ID
    function _getChainName(uint64 chainId) internal pure returns (string memory) {
        if (chainId == 1) return "Ethereum";
        if (chainId == 8453) return "Base";
        if (chainId == 999) return "HyperEVM";
        if (chainId == 14) return "Flare";
        if (chainId == 10) return "Optimism";
        if (chainId == 42161) return "Arbitrum";
        return "Unknown";
    }

    /// @notice Safely parse an address from JSON
    function _safeParseJsonAddress(string memory json, string memory key) internal pure returns (address) {
        try vm.parseJsonAddress(json, key) returns (address addr) {
            return addr;
        } catch {
            return address(0);
        }
    }
}

```

### ./script/ConfigureHyperEVMLZEndpoint.s.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import { Script, console2 } from "forge-std/Script.sol";

interface ILayerZeroEndpointV2 {
    struct SetConfigParam {
        uint32 eid;
        uint32 configType;
        bytes config;
    }

    function setSendLibrary(address _oapp, uint32 _eid, address _newLib) external;
    function setReceiveLibrary(address _oapp, uint32 _eid, address _newLib, uint256 _gracePeriod) external;
    function setConfig(address _oapp, address _lib, SetConfigParam[] calldata _params) external;
}

/// @title ConfigureHyperEVMLZEndpoint
/// @notice Configures LZ Endpoint for ETH/Base -> HyperEVM OFT pathways (TX 3-6)
/// @dev These transactions can be executed by the delegate (deployer: 0x6E3dadcAf328ebB58753e89a3e589F5C5e988dF8)
///
/// Simulate on Ethereum:
///   forge script script/ConfigureHyperEVMLZEndpoint.s.sol:ConfigureHyperEVMLZEndpointETH -f ethereum -vvv
///
/// Execute on Ethereum:
///   forge script script/ConfigureHyperEVMLZEndpoint.s.sol:ConfigureHyperEVMLZEndpointETH -f ethereum --broadcast -vvv
///
/// Simulate on Base:
///   forge script script/ConfigureHyperEVMLZEndpoint.s.sol:ConfigureHyperEVMLZEndpointBase -f base -vvv
///
/// Execute on Base:
///   forge script script/ConfigureHyperEVMLZEndpoint.s.sol:ConfigureHyperEVMLZEndpointBase -f base --broadcast -vvv
contract ConfigureHyperEVMLZEndpointETH is Script {
    // LayerZero constants
    address constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    uint32 constant HYPEREVM_EID = 30367;

    // Config types
    uint32 constant EXECUTOR_CONFIG_TYPE = 1;
    uint32 constant ULN_CONFIG_TYPE = 2;

    // Ethereum addresses
    address constant ETH_ADAPTER = 0x722ff7C0665F4b1823c9C4cFcDF73A43de5865BD;
    address constant SEND_LIB_ETH = 0xbB2Ea70C9E858123480642Cf96acbcCE1372dCe1;
    address constant RECEIVE_LIB_ETH = 0xc02Ab410f0734EFa3F14628780e6e695156024C2;
    address constant DVN1_ETH = 0x589dEDbD617e0CBcB916A9223F4d1300c294236b;
    address constant EXECUTOR_ETH = 0x173272739Bd7Aa6e4e214714048a9fE699453059;

    // ULN Config struct
    struct UlnConfig {
        uint64 confirmations;
        uint8 requiredDVNCount;
        uint8 optionalDVNCount;
        uint8 optionalDVNThreshold;
        address[] requiredDVNs;
        address[] optionalDVNs;
    }

    // Executor Config struct
    struct ExecutorConfig {
        uint32 maxMessageSize;
        address executor;
    }

    function run() public {
        vm.startBroadcast();

        ILayerZeroEndpointV2 endpoint = ILayerZeroEndpointV2(LZ_ENDPOINT);

        // TX 3: setSendLibrary
        console2.log("TX 3: Setting send library...");
        endpoint.setSendLibrary(ETH_ADAPTER, HYPEREVM_EID, SEND_LIB_ETH);
        console2.log("  Done: setSendLibrary");

        // TX 4: setReceiveLibrary
        console2.log("TX 4: Setting receive library...");
        endpoint.setReceiveLibrary(ETH_ADAPTER, HYPEREVM_EID, RECEIVE_LIB_ETH, 0);
        console2.log("  Done: setReceiveLibrary");

        // TX 5: setConfig for SendLib (Executor + ULN)
        console2.log("TX 5: Setting send config...");
        _setSendConfig(endpoint);
        console2.log("  Done: setConfig (SendLib)");

        // TX 6: setConfig for ReceiveLib (ULN only)
        console2.log("TX 6: Setting receive config...");
        _setReceiveConfig(endpoint);
        console2.log("  Done: setConfig (ReceiveLib)");

        vm.stopBroadcast();

        console2.log("");
        console2.log("All Ethereum LZ Endpoint configurations complete!");
    }

    function _setSendConfig(ILayerZeroEndpointV2 endpoint) internal {
        address[] memory requiredDVNs = new address[](1);
        requiredDVNs[0] = DVN1_ETH;

        address[] memory optionalDVNs = new address[](0);

        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: 15,
            requiredDVNCount: 1,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: requiredDVNs,
            optionalDVNs: optionalDVNs
        });

        ExecutorConfig memory execConfig = ExecutorConfig({ maxMessageSize: 10_000, executor: EXECUTOR_ETH });

        ILayerZeroEndpointV2.SetConfigParam[] memory params = new ILayerZeroEndpointV2.SetConfigParam[](2);
        params[0] = ILayerZeroEndpointV2.SetConfigParam({
            eid: HYPEREVM_EID,
            configType: EXECUTOR_CONFIG_TYPE,
            config: abi.encode(execConfig)
        });
        params[1] = ILayerZeroEndpointV2.SetConfigParam({
            eid: HYPEREVM_EID,
            configType: ULN_CONFIG_TYPE,
            config: abi.encode(ulnConfig)
        });

        endpoint.setConfig(ETH_ADAPTER, SEND_LIB_ETH, params);
    }

    function _setReceiveConfig(ILayerZeroEndpointV2 endpoint) internal {
        address[] memory requiredDVNs = new address[](1);
        requiredDVNs[0] = DVN1_ETH;

        address[] memory optionalDVNs = new address[](0);

        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: 1, // HyperEVM confirmations
            requiredDVNCount: 1,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: requiredDVNs,
            optionalDVNs: optionalDVNs
        });

        ILayerZeroEndpointV2.SetConfigParam[] memory params = new ILayerZeroEndpointV2.SetConfigParam[](1);
        params[0] = ILayerZeroEndpointV2.SetConfigParam({
            eid: HYPEREVM_EID,
            configType: ULN_CONFIG_TYPE,
            config: abi.encode(ulnConfig)
        });

        endpoint.setConfig(ETH_ADAPTER, RECEIVE_LIB_ETH, params);
    }
}

contract ConfigureHyperEVMLZEndpointBase is Script {
    // LayerZero constants
    address constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    uint32 constant HYPEREVM_EID = 30367;

    // Config types
    uint32 constant EXECUTOR_CONFIG_TYPE = 1;
    uint32 constant ULN_CONFIG_TYPE = 2;

    // Base addresses
    address constant BASE_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    address constant SEND_LIB_BASE = 0xB5320B0B3a13cC860893E2Bd79FCd7e13484Dda2;
    address constant RECEIVE_LIB_BASE = 0xc70AB6f32772f59fBfc23889Caf4Ba3376C84bAf;
    address constant DVN1_BASE = 0x9e059a54699a285714207b43B055483E78FAac25;
    address constant EXECUTOR_BASE = 0x2CCA08ae69E0C44b18a57Ab2A87644234dAebaE4;

    // ULN Config struct
    struct UlnConfig {
        uint64 confirmations;
        uint8 requiredDVNCount;
        uint8 optionalDVNCount;
        uint8 optionalDVNThreshold;
        address[] requiredDVNs;
        address[] optionalDVNs;
    }

    // Executor Config struct
    struct ExecutorConfig {
        uint32 maxMessageSize;
        address executor;
    }

    function run() public {
        vm.startBroadcast();

        ILayerZeroEndpointV2 endpoint = ILayerZeroEndpointV2(LZ_ENDPOINT);

        // TX 3: setSendLibrary
        console2.log("TX 3: Setting send library...");
        endpoint.setSendLibrary(BASE_OFT, HYPEREVM_EID, SEND_LIB_BASE);
        console2.log("  Done: setSendLibrary");

        // TX 4: setReceiveLibrary
        console2.log("TX 4: Setting receive library...");
        endpoint.setReceiveLibrary(BASE_OFT, HYPEREVM_EID, RECEIVE_LIB_BASE, 0);
        console2.log("  Done: setReceiveLibrary");

        // TX 5: setConfig for SendLib (Executor + ULN)
        console2.log("TX 5: Setting send config...");
        _setSendConfig(endpoint);
        console2.log("  Done: setConfig (SendLib)");

        // TX 6: setConfig for ReceiveLib (ULN only)
        console2.log("TX 6: Setting receive config...");
        _setReceiveConfig(endpoint);
        console2.log("  Done: setConfig (ReceiveLib)");

        vm.stopBroadcast();

        console2.log("");
        console2.log("All Base LZ Endpoint configurations complete!");
    }

    function _setSendConfig(ILayerZeroEndpointV2 endpoint) internal {
        address[] memory requiredDVNs = new address[](1);
        requiredDVNs[0] = DVN1_BASE;

        address[] memory optionalDVNs = new address[](0);

        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: 10,
            requiredDVNCount: 1,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: requiredDVNs,
            optionalDVNs: optionalDVNs
        });

        ExecutorConfig memory execConfig = ExecutorConfig({ maxMessageSize: 10_000, executor: EXECUTOR_BASE });

        ILayerZeroEndpointV2.SetConfigParam[] memory params = new ILayerZeroEndpointV2.SetConfigParam[](2);
        params[0] = ILayerZeroEndpointV2.SetConfigParam({
            eid: HYPEREVM_EID,
            configType: EXECUTOR_CONFIG_TYPE,
            config: abi.encode(execConfig)
        });
        params[1] = ILayerZeroEndpointV2.SetConfigParam({
            eid: HYPEREVM_EID,
            configType: ULN_CONFIG_TYPE,
            config: abi.encode(ulnConfig)
        });

        endpoint.setConfig(BASE_OFT, SEND_LIB_BASE, params);
    }

    function _setReceiveConfig(ILayerZeroEndpointV2 endpoint) internal {
        address[] memory requiredDVNs = new address[](1);
        requiredDVNs[0] = DVN1_BASE;

        address[] memory optionalDVNs = new address[](0);

        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: 1, // HyperEVM confirmations
            requiredDVNCount: 1,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: requiredDVNs,
            optionalDVNs: optionalDVNs
        });

        ILayerZeroEndpointV2.SetConfigParam[] memory params = new ILayerZeroEndpointV2.SetConfigParam[](1);
        params[0] = ILayerZeroEndpointV2.SetConfigParam({
            eid: HYPEREVM_EID,
            configType: ULN_CONFIG_TYPE,
            config: abi.encode(ulnConfig)
        });

        endpoint.setConfig(BASE_OFT, RECEIVE_LIB_BASE, params);
    }
}

```

### ./script/ConfigureV2Periphery.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { ISuperGovernor } from "../src/interfaces/ISuperGovernor.sol";
import { console2 } from "forge-std/console2.sol";

contract ConfigureV2Periphery is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    /// @notice Core hook addresses from v2-core deployment
    struct HookAddresses {
        address approveErc20Hook;
        address transferErc20Hook;
        address batchTransferHook;
        address batchTransferFromHook;
        address deposit4626VaultHook;
        address approveAndDeposit4626VaultHook;
        address redeem4626VaultHook;
        address deposit5115VaultHook;
        address redeem5115VaultHook;
        address approveAndDeposit5115VaultHook;
        address deposit7540VaultHook;
        address requestDeposit7540VaultHook;
        address approveAndRequestDeposit7540VaultHook;
        address redeem7540VaultHook;
        address requestRedeem7540VaultHook;
        address swap1InchHook;
        address swapOdosHook;
        address approveAndSwapOdosHook;
        address cancelDepositRequest7540Hook;
        address cancelRedeemRequest7540Hook;
        address claimCancelDepositRequest7540Hook;
        address claimCancelRedeemRequest7540Hook;
        address merklClaimRewardHook;
        address pendleRouterRedeemHook;
        address pendleRouterSwapHook;
        address pendleUnifiedHook;
        address acrossSendFundsAndExecuteOnDstHook;
    }

    /// @notice Configuration parameters for hook setup
    struct ConfigParams {
        uint256 env;
        uint64 chainId;
        string saltNamespace;
        string coreSalt;
        address superGovernor;
    }

    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Configure SuperGovernor with all v2-core hooks (with default core salt)
    /// @param env Environment (0/2 = production, 1 = test)
    /// @param chainId Chain ID for deployment
    /// @param saltNamespace Salt namespace for deployment
    function run(uint256 env, uint64 chainId, string calldata saltNamespace) external broadcast(env) {
        _configure(env, chainId, saltNamespace, "");
    }

    /// @notice Configure SuperGovernor with all v2-core hooks (with specific core salt)
    /// @param env Environment (0/2 = production, 1 = test)
    /// @param chainId Chain ID for deployment
    /// @param saltNamespace Salt namespace for deployment
    /// @param coreSalt Core deployment salt to use (empty for default behavior)
    function run(
        uint256 env,
        uint64 chainId,
        string calldata saltNamespace,
        string calldata coreSalt
    )
        external
        broadcast(env)
    {
        _configure(env, chainId, saltNamespace, coreSalt);
    }

    /*//////////////////////////////////////////////////////////////
                        CONFIGURATION LOGIC
    //////////////////////////////////////////////////////////////*/

    /// @notice Internal configuration function
    function _configure(uint256 env, uint64 chainId, string memory saltNamespace, string memory coreSalt) internal {
        // Set base configuration
        _setBaseConfiguration(env, saltNamespace);

        // Create config params
        ConfigParams memory params = ConfigParams({
            env: env,
            chainId: chainId,
            saltNamespace: saltNamespace,
            coreSalt: coreSalt,
            superGovernor: address(0) // Will be populated
        });

        console2.log("=== Configuring V2 Periphery Hooks ===");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("Salt Namespace:", saltNamespace);
        console2.log("Core Salt:", coreSalt);

        // Get SuperGovernor address
        params.superGovernor = _getSuperGovernorAddress(params);
        if (params.superGovernor == address(0)) {
            console2.log("ERROR: SuperGovernor not deployed or not found");
            return;
        }

        console2.log("SuperGovernor address:", params.superGovernor);

        // Get core hook addresses
        HookAddresses memory hooks = _getCoreHookAddresses(params);

        // Register all hooks with SuperGovernor
        _registerAllHooks(params.superGovernor, hooks);

        // Set UP and UPKEEP_TOKEN addresses in SuperGovernor
        _setTokenAddresses(params.superGovernor, params.chainId, params.env);

        // NOTE: Gas info for ECDSAPPSOracle is now set during deployment in DeployV2Periphery.s.sol

        console2.log("=== Configuration Complete ===");
    }

    /// @notice Set UP and UPKEEP_TOKEN addresses in SuperGovernor
    /// @dev On mainnet: Both UP and UPKEEP_TOKEN are set to UP_TOKEN
    /// @dev On L2s: UP is set to address(0) (not available), UPKEEP_TOKEN is set to UP_TOKEN_BASE
    function _setTokenAddresses(address superGovernor, uint64 chainId, uint256 env) internal {
        ISuperGovernor governor = ISuperGovernor(superGovernor);

        console2.log("Setting token addresses in SuperGovernor...");

        if (chainId == MAINNET_CHAIN_ID) {
            // Mainnet: Both UP and UPKEEP_TOKEN are the UP token
            console2.log("  Chain: Mainnet");
            console2.log("  UP token:", UP_TOKEN);
            console2.log("  UPKEEP_TOKEN:", UPKEEP_TOKEN_MAINNET);

            // Check if already configured
            bool upAlreadySet = _isAddressSet(governor, keccak256("UP"), UP_TOKEN);
            bool upkeepAlreadySet = _isAddressSet(governor, keccak256("UPKEEP_TOKEN"), UPKEEP_TOKEN_MAINNET);

            if (upAlreadySet && upkeepAlreadySet) {
                console2.log("SKIPPED: Token addresses already configured correctly (mainnet)");
                return;
            }

            if (!upAlreadySet) {
                governor.setAddress(keccak256("UP"), UP_TOKEN);
                console2.log("  Set UP token");
            }
            if (!upkeepAlreadySet) {
                governor.setAddress(keccak256("UPKEEP_TOKEN"), UPKEEP_TOKEN_MAINNET);
                console2.log("  Set UPKEEP_TOKEN");
            }

            console2.log("SUCCESS: UP and UPKEEP_TOKEN addresses set (mainnet)");
        } else if (chainId == BASE_CHAIN_ID) {
            // Base: Both UP and UPKEEP_TOKEN are set to UP_TOKEN_BASE
            console2.log("  Chain: Base");
            console2.log("  UP token:", UP_TOKEN_BASE);
            console2.log("  UPKEEP_TOKEN:", UPKEEP_TOKEN_BASE);

            // Check if already configured
            bool upAlreadySet = _isAddressSet(governor, keccak256("UP"), UP_TOKEN_BASE);
            bool upkeepAlreadySet = _isAddressSet(governor, keccak256("UPKEEP_TOKEN"), UPKEEP_TOKEN_BASE);

            if (upAlreadySet && upkeepAlreadySet) {
                console2.log("SKIPPED: Token addresses already configured correctly (Base)");
                return;
            }

            if (!upAlreadySet) {
                governor.setAddress(keccak256("UP"), UP_TOKEN_BASE);
                console2.log("  Set UP token");
            }
            if (!upkeepAlreadySet) {
                governor.setAddress(keccak256("UPKEEP_TOKEN"), UPKEEP_TOKEN_BASE);
                console2.log("  Set UPKEEP_TOKEN");
            }

            console2.log("SUCCESS: UP and UPKEEP_TOKEN addresses set (Base)");
        } else if (chainId == HYPEREVM_CHAIN_ID) {
            // HyperEVM: Both UP and UPKEEP_TOKEN are the UpOFT token
            address upToken = env == 2 ? UP_TOKEN_HYPEREVM_STAGING : UP_TOKEN_HYPEREVM;
            address upkeepToken = env == 2 ? UPKEEP_TOKEN_HYPEREVM_STAGING : UPKEEP_TOKEN_HYPEREVM;
            console2.log("  Chain: HyperEVM");
            console2.log("  UP token:", upToken);
            console2.log("  UPKEEP_TOKEN:", upkeepToken);

            bool upAlreadySet = _isAddressSet(governor, keccak256("UP"), upToken);
            bool upkeepAlreadySet = _isAddressSet(governor, keccak256("UPKEEP_TOKEN"), upkeepToken);

            if (upAlreadySet && upkeepAlreadySet) {
                console2.log("SKIPPED: Token addresses already configured correctly (HyperEVM)");
                return;
            }

            if (!upAlreadySet) {
                governor.setAddress(keccak256("UP"), upToken);
                console2.log("  Set UP token");
            }
            if (!upkeepAlreadySet) {
                governor.setAddress(keccak256("UPKEEP_TOKEN"), upkeepToken);
                console2.log("  Set UPKEEP_TOKEN");
            }

            console2.log("SUCCESS: UP and UPKEEP_TOKEN addresses set (HyperEVM)");
        } else if (chainId == FLARE_CHAIN_ID) {
            // Flare: Both UP and UPKEEP_TOKEN are the UpOFT token
            address upToken = env == 2 ? UP_TOKEN_FLARE_STAGING : UP_TOKEN_FLARE;
            address upkeepToken = env == 2 ? UPKEEP_TOKEN_FLARE_STAGING : UPKEEP_TOKEN_FLARE;
            console2.log("  Chain: Flare");
            console2.log("  UP token:", upToken);
            console2.log("  UPKEEP_TOKEN:", upkeepToken);

            bool upAlreadySet = _isAddressSet(governor, keccak256("UP"), upToken);
            bool upkeepAlreadySet = _isAddressSet(governor, keccak256("UPKEEP_TOKEN"), upkeepToken);

            if (upAlreadySet && upkeepAlreadySet) {
                console2.log("SKIPPED: Token addresses already configured correctly (Flare)");
                return;
            }

            if (!upAlreadySet) {
                governor.setAddress(keccak256("UP"), upToken);
                console2.log("  Set UP token");
            }
            if (!upkeepAlreadySet) {
                governor.setAddress(keccak256("UPKEEP_TOKEN"), upkeepToken);
                console2.log("  Set UPKEEP_TOKEN");
            }

            console2.log("SUCCESS: UP and UPKEEP_TOKEN addresses set (Flare)");
        } else {
            console2.log("WARNING: Unknown chain ID, skipping token address setup");
        }
    }

    /// @notice Check if an address is already set to the expected value
    /// @return True if the address is already set to the expected value
    function _isAddressSet(ISuperGovernor governor, bytes32 key, address expected) internal view returns (bool) {
        try governor.getAddress(key) returns (address current) {
            return current == expected;
        } catch {
            return false;
        }
    }

    /// @notice Get SuperGovernor address from deployment files
    function _getSuperGovernorAddress(ConfigParams memory params) internal view returns (address) {
        // Try to get from local contract addresses first (if already deployed in this session)
        address superGovernor = _getContract(params.chainId, "SuperGovernor");
        if (superGovernor != address(0)) {
            console2.log("Found SuperGovernor from local deployment:", superGovernor);
            return superGovernor;
        }

        // If not found locally, read from periphery deployment JSON files
        PeripheryJsonData memory data =
            _readPeripheryContractsFromOutputWithChainName(params.chainId, params.env, params.saltNamespace);

        if (bytes(data.json).length > 0 && bytes(data.chainName).length > 0) {
            // Parse using the latest.json structure: .networks.{ChainName}.contracts.{ContractName}
            string memory key = string(abi.encodePacked(".networks.", data.chainName, ".contracts.SuperGovernor"));
            address governorAddr = _safeParseJsonAddress(data.json, key);
            if (governorAddr != address(0)) {
                console2.log("Found SuperGovernor from periphery deployment file:", governorAddr);
                return governorAddr;
            }
        }

        console2.log("SuperGovernor not found in deployment files");
        return address(0);
    }

    /// @notice Get all core hook addresses from v2-core deployment
    function _getCoreHookAddresses(ConfigParams memory params) internal view returns (HookAddresses memory hooks) {
        console2.log("Loading core hook addresses from deployment files...");

        // Read core deployment JSON using the same pattern as v2-core
        string memory coreJson = _readCoreContractsFromOutput(params.chainId, params.env, params.saltNamespace);

        if (bytes(coreJson).length > 0) {
            console2.log("Successfully loaded core contracts from deployment files");

            // Parse JSON to extract hook addresses using vm.parseJsonAddress
            hooks = _parseHookAddresses(coreJson);
            console2.log("Core hook addresses parsed from deployment files");
        } else {
            console2.log("WARNING: Failed to load core contracts, using empty addresses");
            // Return empty struct - all addresses will be zero
        }

        return hooks;
    }

    /// @notice Parse hook addresses from core deployment JSON using vm.parseJsonAddress
    function _parseHookAddresses(string memory coreJson) internal pure returns (HookAddresses memory hooks) {
        // Parse each hook address from the JSON structure using the actual JSON keys from deployment
        // Keys match the contract names in the v2-core deployment JSON files

        hooks.approveErc20Hook = _safeParseJsonAddress(coreJson, ".ApproveERC20Hook");
        hooks.transferErc20Hook = _safeParseJsonAddress(coreJson, ".TransferERC20Hook");
        hooks.batchTransferHook = _safeParseJsonAddress(coreJson, ".BatchTransferHook");
        hooks.batchTransferFromHook = _safeParseJsonAddress(coreJson, ".BatchTransferFromHook");
        hooks.deposit4626VaultHook = _safeParseJsonAddress(coreJson, ".Deposit4626VaultHook");
        hooks.approveAndDeposit4626VaultHook = _safeParseJsonAddress(coreJson, ".ApproveAndDeposit4626VaultHook");
        hooks.redeem4626VaultHook = _safeParseJsonAddress(coreJson, ".Redeem4626VaultHook");
        hooks.deposit5115VaultHook = _safeParseJsonAddress(coreJson, ".Deposit5115VaultHook");
        hooks.redeem5115VaultHook = _safeParseJsonAddress(coreJson, ".Redeem5115VaultHook");
        hooks.approveAndDeposit5115VaultHook = _safeParseJsonAddress(coreJson, ".ApproveAndDeposit5115VaultHook");
        hooks.deposit7540VaultHook = _safeParseJsonAddress(coreJson, ".Deposit7540VaultHook");
        hooks.requestDeposit7540VaultHook = _safeParseJsonAddress(coreJson, ".RequestDeposit7540VaultHook");
        hooks.approveAndRequestDeposit7540VaultHook =
            _safeParseJsonAddress(coreJson, ".ApproveAndRequestDeposit7540VaultHook");
        hooks.redeem7540VaultHook = _safeParseJsonAddress(coreJson, ".Redeem7540VaultHook");
        hooks.requestRedeem7540VaultHook = _safeParseJsonAddress(coreJson, ".RequestRedeem7540VaultHook");
        hooks.swap1InchHook = _safeParseJsonAddress(coreJson, ".Swap1InchHook");
        hooks.swapOdosHook = _safeParseJsonAddress(coreJson, ".SwapOdosV2Hook");
        hooks.approveAndSwapOdosHook = _safeParseJsonAddress(coreJson, ".ApproveAndSwapOdosV2Hook");
        hooks.cancelDepositRequest7540Hook = _safeParseJsonAddress(coreJson, ".CancelDepositRequest7540Hook");
        hooks.cancelRedeemRequest7540Hook = _safeParseJsonAddress(coreJson, ".CancelRedeemRequest7540Hook");
        hooks.claimCancelDepositRequest7540Hook = _safeParseJsonAddress(coreJson, ".ClaimCancelDepositRequest7540Hook");
        hooks.claimCancelRedeemRequest7540Hook = _safeParseJsonAddress(coreJson, ".ClaimCancelRedeemRequest7540Hook");
        hooks.merklClaimRewardHook = _safeParseJsonAddress(coreJson, ".MerklClaimRewardHook");
        hooks.pendleRouterRedeemHook = _safeParseJsonAddress(coreJson, ".PendleRouterRedeemHook");
        hooks.pendleRouterSwapHook = _safeParseJsonAddress(coreJson, ".PendleRouterSwapHook");
        hooks.pendleUnifiedHook = _safeParseJsonAddress(coreJson, ".PendleUnifiedHook");
        hooks.acrossSendFundsAndExecuteOnDstHook =
            _safeParseJsonAddress(coreJson, ".AcrossSendFundsAndExecuteOnDstHook");
    }

    /// @notice Safely parse an address from JSON, returning zero address on failure
    function _safeParseJsonAddress(string memory json, string memory key) internal pure returns (address) {
        try vm.parseJsonAddress(json, key) returns (address addr) {
            return addr;
        } catch {
            return address(0);
        }
    }

    /// @notice Read core contracts from output files (following v2-core pattern)
    function _readCoreContractsFromOutput(
        uint64 chainId,
        uint256 env,
        string memory branchName
    )
        internal
        view
        returns (string memory)
    {
        // Use the v2-core project root to read core deployment files
        string memory coreRoot = string.concat(vm.projectRoot(), "/lib/v2-core");

        // Map chain ID to chain name
        string memory chainName = _getChainName(chainId);

        string memory envName;
        if (env == 0) {
            envName = "prod";
        } else if (env == 1) {
            require(bytes(branchName).length > 0, "BRANCH_NAME_REQUIRED_FOR_ENV_1");
            envName = branchName;
        } else {
            envName = "staging"; // env=2
        }

        // Construct path: lib/v2-core/script/output/{env}/{chainId}/{ChainName}-latest.json
        string memory outputPath = string(
            abi.encodePacked(
                coreRoot, "/script/output/", envName, "/", vm.toString(uint256(chainId)), "/", chainName, "-latest.json"
            )
        );

        console2.log("Reading core contracts from:", outputPath);

        try vm.readFile(outputPath) returns (string memory fileContent) {
            console2.log("Successfully read core deployment file");
            return fileContent;
        } catch {
            console2.log("Failed to read core deployment file:", outputPath);
            return "";
        }
    }

    /// @notice Struct to hold periphery JSON data and chain name for parsing
    struct PeripheryJsonData {
        string json;
        string chainName;
    }

    /// @notice Read periphery contracts from latest.json
    function _readPeripheryContractsFromOutput(
        uint64 chainId,
        uint256 env,
        string memory branchName
    )
        internal
        view
        returns (string memory)
    {
        PeripheryJsonData memory data = _readPeripheryContractsFromOutputWithChainName(chainId, env, branchName);
        return data.json;
    }

    /// @notice Read periphery contracts from latest.json with chain name
    function _readPeripheryContractsFromOutputWithChainName(
        uint64 chainId,
        uint256 env,
        string memory branchName
    )
        internal
        view
        returns (PeripheryJsonData memory data)
    {
        // Use the current project root for periphery deployment files
        string memory peripheryRoot = vm.projectRoot();

        string memory envName;
        if (env == 0) {
            envName = "prod";
        } else if (env == 1) {
            require(bytes(branchName).length > 0, "BRANCH_NAME_REQUIRED_FOR_ENV_1");
            envName = branchName;
        } else {
            envName = "staging"; // env=2
        }

        // Read from latest.json which contains all networks
        string memory latestPath = string(
            abi.encodePacked(peripheryRoot, "/script/output/", envName, "/latest.json")
        );

        console2.log("Reading periphery contracts from:", latestPath);

        try vm.readFile(latestPath) returns (string memory fileContent) {
            console2.log("Successfully read latest.json");

            // Extract the contracts for this specific chain
            string memory chainName = _getChainNameFromLatestJson(fileContent, chainId);
            if (bytes(chainName).length == 0) {
                console2.log("Chain ID not found in latest.json:", chainId);
                return data; // Return empty data
            }

            console2.log("Found network:", chainName);

            // Verify the contracts section exists for this network
            string memory contractsKey = string(abi.encodePacked(".networks.", chainName, ".contracts"));
            try vm.parseJson(fileContent, contractsKey) returns (bytes memory) {
                data.json = fileContent;
                data.chainName = chainName;
                return data;
            } catch {
                console2.log("Failed to parse contracts for network:", chainName);
                return data; // Return empty data
            }
        } catch {
            console2.log("Failed to read latest.json:", latestPath);
            return data; // Return empty data
        }
    }

    /// @notice Get chain name from chain ID (for file paths)
    function _getChainName(uint64 chainId) internal pure returns (string memory) {
        if (chainId == 1) return "Ethereum";
        if (chainId == 8453) return "Base";
        if (chainId == 10) return "Optimism";
        if (chainId == 42161) return "Arbitrum";
        if (chainId == 137) return "Polygon";
        if (chainId == 43114) return "Avalanche";
        if (chainId == 56) return "BNB";
        if (chainId == 80094) return "Berachain";
        if (chainId == 146) return "Sonic";
        if (chainId == 100) return "Gnosis";
        if (chainId == 130) return "Unichain";
        if (chainId == 480) return "Worldchain";
        if (chainId == 999) return "HyperEVM";
        if (chainId == 14) return "Flare";
        return "Unknown";
    }

    /// @notice Get chain name from latest.json by searching for chain ID
    /// @dev Returns empty string for unknown chains (so caller can handle gracefully)
    function _getChainNameFromLatestJson(string memory, uint64 chainId) internal pure returns (string memory) {
        string memory name = _getChainName(chainId);
        // Return empty for "Unknown" so caller handles missing chains gracefully
        if (keccak256(bytes(name)) == keccak256(bytes("Unknown"))) {
            return "";
        }
        return name;
    }

    /// @notice Hook registration result codes
    uint256 internal constant HOOK_NOT_DEPLOYED = 0;
    uint256 internal constant HOOK_NEWLY_REGISTERED = 1;
    uint256 internal constant HOOK_ALREADY_REGISTERED = 2;
    uint256 internal constant HOOK_REGISTRATION_FAILED = 3;

    /// @notice Register all hooks with SuperGovernor
    function _registerAllHooks(address superGovernor, HookAddresses memory hooks) internal {
        ISuperGovernor governor = ISuperGovernor(superGovernor);
        uint256 totalHooks = 27; // Total number of hooks in HookAddresses struct
        uint256 newlyRegistered = 0;
        uint256 alreadyRegistered = 0;
        uint256 notDeployed = 0;
        uint256 failed = 0;

        console2.log("Registering hooks with SuperGovernor...");
        console2.log("All hooks currently allowed as fulfill request hooks! WARNING...");

        // Register each hook and track results
        uint256 result;

        // ERC20 hooks
        result = _registerHook(governor, hooks.approveErc20Hook, "approveErc20Hook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.transferErc20Hook, "transferErc20Hook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.batchTransferHook, "batchTransferHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.batchTransferFromHook, "batchTransferFromHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        // 4626 Vault hooks
        result = _registerHook(governor, hooks.deposit4626VaultHook, "deposit4626VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.approveAndDeposit4626VaultHook, "approveAndDeposit4626VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.redeem4626VaultHook, "redeem4626VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        // 5115 Vault hooks
        result = _registerHook(governor, hooks.deposit5115VaultHook, "deposit5115VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.redeem5115VaultHook, "redeem5115VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.approveAndDeposit5115VaultHook, "approveAndDeposit5115VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        // 7540 Vault hooks
        result = _registerHook(governor, hooks.deposit7540VaultHook, "deposit7540VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.redeem7540VaultHook, "redeem7540VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result =
            _registerHook(governor, hooks.approveAndRequestDeposit7540VaultHook, "approveAndRequestDeposit7540VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        // Async request hooks
        result = _registerHook(governor, hooks.requestDeposit7540VaultHook, "requestDeposit7540VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.requestRedeem7540VaultHook, "requestRedeem7540VaultHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.claimCancelDepositRequest7540Hook, "claimCancelDepositRequest7540Hook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.claimCancelRedeemRequest7540Hook, "claimCancelRedeemRequest7540Hook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        // Cancel request hooks
        result = _registerHook(governor, hooks.cancelDepositRequest7540Hook, "cancelDepositRequest7540Hook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.cancelRedeemRequest7540Hook, "cancelRedeemRequest7540Hook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        // Swap hooks
        result = _registerHook(governor, hooks.swap1InchHook, "swap1InchHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.swapOdosHook, "swapOdosHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.approveAndSwapOdosHook, "approveAndSwapOdosHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        // Protocol-specific hooks
        result = _registerHook(governor, hooks.merklClaimRewardHook, "merklClaimRewardHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        // Pendle hooks
        result = _registerHook(governor, hooks.pendleRouterRedeemHook, "pendleRouterRedeemHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.pendleRouterSwapHook, "pendleRouterSwapHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        result = _registerHook(governor, hooks.pendleUnifiedHook, "pendleUnifiedHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        // Across bridge hooks
        result = _registerHook(governor, hooks.acrossSendFundsAndExecuteOnDstHook, "acrossSendFundsAndExecuteOnDstHook");
        (newlyRegistered, alreadyRegistered, notDeployed, failed) =
            _updateCounts(result, newlyRegistered, alreadyRegistered, notDeployed, failed);

        console2.log("");
        console2.log("=== Hook Registration Summary ===");
        console2.log("Total hooks processed:", totalHooks);
        console2.log("- Newly registered:", newlyRegistered);
        console2.log("- Already registered (skipped):", alreadyRegistered);
        console2.log("- Not deployed on chain:", notDeployed);
        console2.log("- Failed:", failed);
    }

    /// @notice Update hook registration counts based on result
    function _updateCounts(
        uint256 result,
        uint256 newlyRegistered,
        uint256 alreadyRegistered,
        uint256 notDeployed,
        uint256 failed
    )
        internal
        pure
        returns (uint256, uint256, uint256, uint256)
    {
        if (result == HOOK_NEWLY_REGISTERED) {
            return (newlyRegistered + 1, alreadyRegistered, notDeployed, failed);
        } else if (result == HOOK_ALREADY_REGISTERED) {
            return (newlyRegistered, alreadyRegistered + 1, notDeployed, failed);
        } else if (result == HOOK_NOT_DEPLOYED) {
            return (newlyRegistered, alreadyRegistered, notDeployed + 1, failed);
        } else {
            return (newlyRegistered, alreadyRegistered, notDeployed, failed + 1);
        }
    }

    /// @notice Register a single hook with SuperGovernor
    /// @return Result code: 0=not deployed, 1=newly registered, 2=already registered, 3=failed
    function _registerHook(
        ISuperGovernor governor,
        address hookAddress,
        string memory hookName
    )
        internal
        returns (uint256)
    {
        if (hookAddress == address(0)) {
            console2.log("SKIP: %s (not deployed on this chain)", hookName);
            return HOOK_NOT_DEPLOYED;
        }

        // Check if hook is already registered
        if (governor.isHookRegistered(hookAddress)) {
            console2.log("SKIP: %s already registered at %s", hookName, hookAddress);
            return HOOK_ALREADY_REGISTERED;
        }

        try governor.registerHook(hookAddress) {
            console2.log("SUCCESS: Registered %s at %s", hookName, hookAddress);
            return HOOK_NEWLY_REGISTERED;
        } catch Error(string memory reason) {
            console2.log("FAILED: %s registration failed - %s", hookName, reason);
            return HOOK_REGISTRATION_FAILED;
        } catch {
            console2.log("FAILED: %s registration failed - unknown error", hookName);
            return HOOK_REGISTRATION_FAILED;
        }
    }
}

```

### ./script/DeployMorphoOracles.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { MorphoLendYieldSourceOracle } from "../src/oracles/MorphoLendYieldSourceOracle.sol";
import { MorphoBorrowCostOracle } from "../src/oracles/MorphoBorrowCostOracle.sol";
import { DeterministicDeployerLib } from "lib/v2-core/src/vendor/nexus/DeterministicDeployerLib.sol";
import { console2 } from "forge-std/console2.sol";

/// @title DeployMorphoOracles
/// @notice Deployment script for MorphoLendYieldSourceOracle and MorphoBorrowCostOracle
/// @dev Deploys both oracles with the deployer as admin (DEFAULT_ADMIN_ROLE + MANAGER_ROLE)
contract DeployMorphoOracles is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                              CONSTANTS
    //////////////////////////////////////////////////////////////*/

    string internal constant MORPHO_LEND_ORACLE_KEY = "MorphoLendYieldSourceOracle";
    string internal constant MORPHO_BORROW_ORACLE_KEY = "MorphoBorrowCostOracle";

    /// @notice Morpho Blue singleton addresses per chain
    address internal constant MORPHO_MAINNET = 0xBBBBBbbBBb9cC5e90e3b3Af64bdAF62C37EEFFCb;
    address internal constant MORPHO_BASE = 0xBBBBBbbBBb9cC5e90e3b3Af64bdAF62C37EEFFCb;
    address internal constant MORPHO_OPTIMISM = 0xce95AfbB8EA029495c66020883F87aaE8864AF92;
    address internal constant MORPHO_ARBITRUM = 0x6c247b1F6182318877311737BaC0844bAa518F5e;
    address internal constant MORPHO_BNB = 0x01b0Bd309AA75547f7a37Ad7B1219A898E67a83a;

    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Deploy both Morpho oracles
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to deploy on
    function run(uint256 env, uint64 chainId) external broadcast(env) {
        _deploy(env, chainId);
    }

    /// @notice Check deployment status of both Morpho oracles
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to check
    function runCheck(uint256 env, uint64 chainId) external broadcast(env) {
        _setBaseConfiguration(env, "");

        address morpho = _getMorphoAddress(chainId);
        address admin = msg.sender;
        address superLedgerConfiguration = _getSuperLedgerConfiguration();

        console2.log("====== Morpho Oracles Deployment Check ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("Morpho:", morpho);
        console2.log("Admin:", admin);
        console2.log("SuperLedgerConfiguration:", superLedgerConfiguration);
        console2.log("");

        // Check lend oracle
        address lendAddr = _computeLendOracleAddress(morpho, superLedgerConfiguration, admin);
        bool lendDeployed = lendAddr.code.length > 0;
        console2.log("=== MorphoLendYieldSourceOracle ===");
        console2.log("Computed address:", lendAddr);
        console2.log("Is deployed:", lendDeployed);

        if (lendDeployed) {
            MorphoLendYieldSourceOracle lendOracle = MorphoLendYieldSourceOracle(lendAddr);
            console2.log("Has DEFAULT_ADMIN_ROLE:", lendOracle.hasRole(lendOracle.DEFAULT_ADMIN_ROLE(), admin));
            console2.log("Has MANAGER_ROLE:", lendOracle.hasRole(lendOracle.MANAGER_ROLE(), admin));
        }
        console2.log("");

        // Check borrow oracle
        address borrowAddr = _computeBorrowOracleAddress(morpho, superLedgerConfiguration, admin);
        bool borrowDeployed = borrowAddr.code.length > 0;
        console2.log("=== MorphoBorrowCostOracle ===");
        console2.log("Computed address:", borrowAddr);
        console2.log("Is deployed:", borrowDeployed);

        if (borrowDeployed) {
            MorphoBorrowCostOracle borrowOracle = MorphoBorrowCostOracle(borrowAddr);
            console2.log("Has DEFAULT_ADMIN_ROLE:", borrowOracle.hasRole(borrowOracle.DEFAULT_ADMIN_ROLE(), admin));
            console2.log("Has MANAGER_ROLE:", borrowOracle.hasRole(borrowOracle.MANAGER_ROLE(), admin));
        }

        console2.log("");
        console2.log("====== Check Complete ======");
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Internal deployment function
    function _deploy(uint256 env, uint64 chainId) internal {
        _setBaseConfiguration(env, "");

        address morpho = _getMorphoAddress(chainId);
        address admin = msg.sender;
        address slc = _getSuperLedgerConfiguration();

        console2.log("====== Deploying Morpho Oracles ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("Morpho:", morpho);
        console2.log("Admin:", admin);
        console2.log("SuperLedgerConfiguration:", slc);
        console2.log("");

        // Validate
        require(morpho != address(0), "UNSUPPORTED_CHAIN");
        require(admin != address(0), "INVALID_ADMIN");
        require(slc != address(0), "INVALID_SUPER_LEDGER_CONFIGURATION");

        // Deploy and verify lend oracle
        address lendAddr = _deployLendOracle(chainId, morpho, slc, admin);

        // Deploy and verify borrow oracle
        address borrowAddr = _deployBorrowOracle(chainId, morpho, slc, admin);

        // Write JSON output
        _writeMorphoOraclesJson(env, chainId, lendAddr, borrowAddr);

        console2.log("");
        console2.log("====== Deployment Complete ======");
    }

    /// @notice Deploy and verify the lend oracle
    function _deployLendOracle(
        uint64 chainId,
        address morpho,
        address slc,
        address admin
    )
        internal
        returns (address lendAddr)
    {
        lendAddr = __deployContract(
            MORPHO_LEND_ORACLE_KEY,
            chainId,
            __getSalt(MORPHO_LEND_ORACLE_KEY),
            abi.encodePacked(type(MorphoLendYieldSourceOracle).creationCode, abi.encode(morpho, slc, admin))
        );

        MorphoLendYieldSourceOracle lendOracle = MorphoLendYieldSourceOracle(lendAddr);
        require(lendOracle.hasRole(lendOracle.DEFAULT_ADMIN_ROLE(), admin), "LEND_ADMIN_ROLE_MISMATCH");
        require(lendOracle.hasRole(lendOracle.MANAGER_ROLE(), admin), "LEND_MANAGER_ROLE_MISMATCH");
        require(address(lendOracle.MORPHO()) == morpho, "LEND_MORPHO_MISMATCH");

        console2.log("");
        console2.log("=== MorphoLendYieldSourceOracle Verified ===");
        console2.log("Address:", lendAddr);
        console2.log("");
    }

    /// @notice Deploy and verify the borrow oracle
    function _deployBorrowOracle(
        uint64 chainId,
        address morpho,
        address slc,
        address admin
    )
        internal
        returns (address borrowAddr)
    {
        borrowAddr = __deployContract(
            MORPHO_BORROW_ORACLE_KEY,
            chainId,
            __getSalt(MORPHO_BORROW_ORACLE_KEY),
            abi.encodePacked(type(MorphoBorrowCostOracle).creationCode, abi.encode(morpho, slc, admin))
        );

        MorphoBorrowCostOracle borrowOracle = MorphoBorrowCostOracle(borrowAddr);
        require(borrowOracle.hasRole(borrowOracle.DEFAULT_ADMIN_ROLE(), admin), "BORROW_ADMIN_ROLE_MISMATCH");
        require(borrowOracle.hasRole(borrowOracle.MANAGER_ROLE(), admin), "BORROW_MANAGER_ROLE_MISMATCH");
        require(address(borrowOracle.MORPHO()) == morpho, "BORROW_MORPHO_MISMATCH");

        console2.log("");
        console2.log("=== MorphoBorrowCostOracle Verified ===");
        console2.log("Address:", borrowAddr);
        console2.log("");
    }

    /// @notice Compute the SuperLedgerConfiguration address for the current environment
    function _getSuperLedgerConfiguration() internal view returns (address) {
        return __computeCoreContractAddress(SUPER_LEDGER_CONFIGURATION_KEY, "");
    }

    /// @notice Get Morpho singleton address for a given chain
    function _getMorphoAddress(uint64 chainId) internal pure returns (address) {
        if (chainId == MAINNET_CHAIN_ID) return MORPHO_MAINNET;
        if (chainId == BASE_CHAIN_ID) return MORPHO_BASE;
        if (chainId == OPTIMISM_CHAIN_ID) return MORPHO_OPTIMISM;
        if (chainId == ARBITRUM_CHAIN_ID) return MORPHO_ARBITRUM;
        if (chainId == BNB_CHAIN_ID) return MORPHO_BNB;
        return address(0);
    }

    /// @notice Merge Morpho oracle addresses into {ChainName}-latest.json
    function _writeMorphoOraclesJson(
        uint256 env,
        uint64 chainId,
        address lendAddr,
        address borrowAddr
    )
        internal
    {
        string memory root = vm.projectRoot();
        string memory envFolder = env == 0 ? "prod" : "staging";
        string memory outputFolder =
            string(abi.encodePacked(root, "/script/output/", envFolder, "/", vm.toString(uint256(chainId)), "/"));

        // Create directory if needed
        vm.createDir(outputFolder, true);

        string memory chainName = chainNames[chainId];
        require(bytes(chainName).length > 0, "UNSUPPORTED_CHAIN_NAME");

        string memory outputPath = string(abi.encodePacked(outputFolder, chainName, "-latest.json"));
        vm.writeJson(vm.toString(lendAddr), outputPath, ".MorphoLendYieldSourceOracle");
        vm.writeJson(vm.toString(borrowAddr), outputPath, ".MorphoBorrowCostOracle");

        console2.log("");
        console2.log("Morpho oracle addresses merged into:", outputPath);
    }

    /// @notice Compute deterministic address for MorphoLendYieldSourceOracle
    function _computeLendOracleAddress(
        address morpho,
        address superLedgerConfiguration,
        address admin
    )
        internal
        returns (address)
    {
        return DeterministicDeployerLib.computeAddress(
            abi.encodePacked(
                type(MorphoLendYieldSourceOracle).creationCode,
                abi.encode(morpho, superLedgerConfiguration, admin)
            ),
            __getSalt(MORPHO_LEND_ORACLE_KEY)
        );
    }

    /// @notice Compute deterministic address for MorphoBorrowCostOracle
    function _computeBorrowOracleAddress(
        address morpho,
        address superLedgerConfiguration,
        address admin
    )
        internal
        returns (address)
    {
        return DeterministicDeployerLib.computeAddress(
            abi.encodePacked(
                type(MorphoBorrowCostOracle).creationCode,
                abi.encode(morpho, superLedgerConfiguration, admin)
            ),
            __getSalt(MORPHO_BORROW_ORACLE_KEY)
        );
    }
}

```

### ./script/DeploySuperVaultBatchOperator.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { SuperVaultBatchOperator } from "../src/SuperVault/SuperVaultBatchOperator.sol";
import { DeterministicDeployerLib } from "lib/v2-core/src/vendor/nexus/DeterministicDeployerLib.sol";
import { console2 } from "forge-std/console2.sol";

/// @title DeploySuperVaultBatchOperator
/// @notice Deployment script for SuperVaultBatchOperator - batch withdrawal/redeem operator for SuperVaults
/// @dev Deploys across multiple chains with deterministic addresses
contract DeploySuperVaultBatchOperator is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                              CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Contract key for SuperVaultBatchOperator
    string internal constant BATCH_OPERATOR_KEY = "SuperVaultBatchOperator";

    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Deploy SuperVaultBatchOperator on a single chain
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to deploy on
    /// @param branchName Branch name for vnet deployments (required when env == 1, ignored otherwise)
    function run(uint256 env, uint64 chainId, string calldata branchName) external broadcast(env) {
        _validateEnvAndBranchName(env, branchName);
        address admin = _getAdminForChain(chainId);
        address operator = _getOperatorForEnvAndChain(env, chainId);
        _deploy(env, chainId, admin, operator, branchName);
    }

    /// @notice Deploy SuperVaultBatchOperator on multiple chains
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainIds Array of chain IDs to deploy on
    /// @param branchName Branch name for vnet deployments (required when env == 1, ignored otherwise)
    function runMultiChain(uint256 env, uint64[] calldata chainIds, string calldata branchName) external broadcast(env) {
        _validateEnvAndBranchName(env, branchName);

        console2.log("====== Deploying SuperVaultBatchOperator (Multi-Chain) ======");
        console2.log("Environment:", env);
        if (env == 1) {
            console2.log("Branch Name:", branchName);
        }
        console2.log("Number of chains:", chainIds.length);
        console2.log("");

        for (uint256 i = 0; i < chainIds.length; i++) {
            address admin = _getAdminForChain(chainIds[i]);
            address operator = _getOperatorForEnvAndChain(env, chainIds[i]);
            _deploy(env, chainIds[i], admin, operator, branchName);
            console2.log("");
        }

        console2.log("====== Multi-Chain Deployment Complete ======");
    }

    /// @notice Check if SuperVaultBatchOperator is deployed
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to check
    /// @param branchName Branch name for vnet deployments (required when env == 1, ignored otherwise)
    function runCheck(uint256 env, uint64 chainId, string calldata branchName) external broadcast(env) {
        _validateEnvAndBranchName(env, branchName);
        _setBaseConfiguration(env, branchName);

        address admin = _getAdminForChain(chainId);
        address operator = _getOperatorForEnvAndChain(env, chainId);

        console2.log("====== SuperVaultBatchOperator Deployment Check ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        if (env == 1) {
            console2.log("Branch Name:", branchName);
        }
        console2.log("Admin:", admin);
        if (chainId == FLARE_CHAIN_ID) {
            console2.log("Note: Flare uses deployer as admin (no Gnosis Safe available)");
        }
        console2.log("Operator:", operator);
        console2.log("");

        address batchOperatorAddr = _computeAddress(env, admin, operator);
        bool isDeployed = batchOperatorAddr.code.length > 0;

        console2.log("Computed address:", batchOperatorAddr);
        console2.log("Is deployed:", isDeployed);

        if (isDeployed) {
            SuperVaultBatchOperator batchOperator = SuperVaultBatchOperator(batchOperatorAddr);
            console2.log("");
            console2.log("=== Operator State ===");
            console2.log("Has DEFAULT_ADMIN_ROLE:", batchOperator.hasRole(batchOperator.DEFAULT_ADMIN_ROLE(), admin));
            console2.log("Has OPERATOR_ROLE (operator):", batchOperator.hasRole(batchOperator.OPERATOR_ROLE(), operator));
        }

        console2.log("");
        console2.log("====== Check Complete ======");
    }

    /// @notice Get admin address based on chain
    /// @dev Flare uses deployer (msg.sender) since Gnosis Safe is not available on Flare
    /// @param chainId Chain ID
    function _getAdminForChain(uint64 chainId) internal view returns (address) {
        if (chainId == FLARE_CHAIN_ID) {
            return msg.sender;
        }
        return SUPER_GOVERNOR_ADDRESS;
    }

    /// @notice Get operator address based on environment and chain
    /// @dev Flare uses a dedicated operator since Gnosis Safe is not available
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID
    function _getOperatorForEnvAndChain(uint256 env, uint64 chainId) internal pure returns (address) {
        if (chainId == FLARE_CHAIN_ID) {
            return BATCH_OPERATOR_FLARE;
        }
        if (env == 0) {
            return BATCH_OPERATOR_PROD;
        }
        // vnet and staging use the same operator
        return BATCH_OPERATOR_STAGING;
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Internal deployment function
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to deploy on
    /// @param admin Admin address
    /// @param operator Operator address
    /// @param branchName Branch name for vnet deployments
    function _deploy(uint256 env, uint64 chainId, address admin, address operator, string calldata branchName) internal {
        _setBaseConfiguration(env, branchName);

        console2.log("====== Deploying SuperVaultBatchOperator ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        if (env == 1) {
            console2.log("Branch Name:", branchName);
        }
        console2.log("Admin:", admin);
        console2.log("Operator:", operator);
        console2.log("");

        // Validate inputs
        require(admin != address(0), "INVALID_ADMIN");
        require(operator != address(0), "INVALID_OPERATOR");

        // Get bytecode from generated artifacts
        bytes memory bytecode = __getBytecode(BATCH_OPERATOR_KEY, env);
        require(bytecode.length > 0, "BYTECODE_NOT_FOUND");

        // Deploy
        address batchOperatorAddr = __deployContract(
            BATCH_OPERATOR_KEY,
            chainId,
            __getSalt(BATCH_OPERATOR_KEY),
            abi.encodePacked(bytecode, abi.encode(admin, operator))
        );

        // Verify deployment
        SuperVaultBatchOperator batchOperator = SuperVaultBatchOperator(batchOperatorAddr);
        require(batchOperator.hasRole(batchOperator.DEFAULT_ADMIN_ROLE(), admin), "ADMIN_ROLE_MISMATCH");
        require(batchOperator.hasRole(batchOperator.OPERATOR_ROLE(), operator), "OPERATOR_ROLE_MISMATCH");

        console2.log("");
        console2.log("=== Deployment Verification ===");
        console2.log("Batch Operator deployed at:", batchOperatorAddr);
        console2.log("Admin verified:", admin);
        console2.log("Operator verified:", operator);

        // Write JSON output
        _writeBatchOperatorJson(env, chainId, batchOperatorAddr, branchName);

        console2.log("");
        console2.log("====== Deployment Complete ======");
    }

    /// @notice Merge SuperVaultBatchOperator address into {ChainName}-latest.json
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID
    /// @param batchOperatorAddr Deployed batch operator address
    /// @param branchName Branch name for vnet deployments
    function _writeBatchOperatorJson(
        uint256 env,
        uint64 chainId,
        address batchOperatorAddr,
        string calldata branchName
    )
        internal
    {
        string memory root = vm.projectRoot();
        string memory envFolder;
        if (env == 0) {
            envFolder = "prod";
        } else if (env == 1) {
            envFolder = branchName;
        } else {
            envFolder = "staging";
        }

        string memory chainName = chainNames[chainId];
        string memory outputFolder =
            string(abi.encodePacked(root, "/script/output/", envFolder, "/", vm.toString(uint256(chainId)), "/"));

        // Create directory if it doesn't exist
        vm.createDir(outputFolder, true);

        string memory outputPath = string(abi.encodePacked(outputFolder, chainName, "-latest.json"));

        // Merge SuperVaultBatchOperator address into existing JSON
        // vm.writeJson with path selector will create file if it doesn't exist or update existing
        vm.writeJson(vm.toString(batchOperatorAddr), outputPath, ".SuperVaultBatchOperator");

        console2.log("");
        console2.log("SuperVaultBatchOperator merged into:", outputPath);
    }

    /// @notice Compute the deterministic address for SuperVaultBatchOperator
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param admin Admin address
    /// @param operator Operator address
    function _computeAddress(uint256 env, address admin, address operator) internal view returns (address) {
        bytes memory bytecode = __getBytecode(BATCH_OPERATOR_KEY, env);
        require(bytecode.length > 0, "BYTECODE_NOT_FOUND");
        return DeterministicDeployerLib.computeAddress(
            abi.encodePacked(bytecode, abi.encode(admin, operator)),
            __getSalt(BATCH_OPERATOR_KEY)
        );
    }
}

```

### ./script/DeploySuperVaultExecutor.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { SuperVaultExecutor } from "../src/SuperVault/SuperVaultExecutor.sol";
import { DeterministicDeployerLib } from "lib/v2-core/src/vendor/nexus/DeterministicDeployerLib.sol";
import { console2 } from "forge-std/console2.sol";

/// @title DeploySuperVaultExecutor
/// @notice Deployment script for SuperVaultExecutor - session key delegation for secondary manager functions
/// @dev Deploys across multiple chains with deterministic addresses
contract DeploySuperVaultExecutor is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                              CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Contract key for SuperVaultExecutor
    string internal constant EXECUTOR_KEY = "SuperVaultExecutor";

    /// @notice Canonical ERC-4337 v0.7 EntryPoint address (same on all EVM chains)
    address internal constant ENTRY_POINT = 0x0000000071727De22E5E9d8BAf0edAc6f37da032;

    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Deploy SuperVaultExecutor on a single chain
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to deploy on
    /// @param branchName Branch name for vnet deployments (required when env == 1, ignored otherwise)
    function run(uint256 env, uint64 chainId, string calldata branchName) external broadcast(env) {
        _validateEnvAndBranchName(env, branchName);
        _setBaseConfiguration(env, branchName);
        address superGovernor = _getSuperGovernorForEnv(env, chainId, branchName);
        address admin = SUPER_GOVERNOR_ADDRESS;
        _deploy(env, chainId, superGovernor, admin, branchName);
    }

    /// @notice Deploy SuperVaultExecutor on multiple chains
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainIds Array of chain IDs to deploy on
    /// @param branchName Branch name for vnet deployments (required when env == 1, ignored otherwise)
    function runMultiChain(uint256 env, uint64[] calldata chainIds, string calldata branchName) external broadcast(env) {
        _validateEnvAndBranchName(env, branchName);
        _setBaseConfiguration(env, branchName);
        address admin = SUPER_GOVERNOR_ADDRESS;

        console2.log("====== Deploying SuperVaultExecutor (Multi-Chain) ======");
        console2.log("Environment:", env);
        if (env == 1) {
            console2.log("Branch Name:", branchName);
        }
        console2.log("Admin (SUPER_GOVERNOR_ADDRESS):", admin);
        console2.log("Number of chains:", chainIds.length);
        console2.log("");

        for (uint256 i = 0; i < chainIds.length; i++) {
            address superGovernor = _getSuperGovernorForEnv(env, chainIds[i], branchName);
            _deploy(env, chainIds[i], superGovernor, admin, branchName);
            console2.log("");
        }

        console2.log("====== Multi-Chain Deployment Complete ======");
    }

    /// @notice Check if SuperVaultExecutor is deployed
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to check
    /// @param branchName Branch name for vnet deployments (required when env == 1, ignored otherwise)
    function runCheck(uint256 env, uint64 chainId, string calldata branchName) external broadcast(env) {
        _validateEnvAndBranchName(env, branchName);
        _setBaseConfiguration(env, branchName);

        address superGovernor = _getSuperGovernorForEnv(env, chainId, branchName);
        address admin = SUPER_GOVERNOR_ADDRESS;

        console2.log("====== SuperVaultExecutor Deployment Check ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        if (env == 1) {
            console2.log("Branch Name:", branchName);
        }
        console2.log("SuperGovernor:", superGovernor);
        console2.log("Admin (SUPER_GOVERNOR_ADDRESS):", admin);
        console2.log("");

        address executorAddr = _computeAddress(env, superGovernor, admin);
        bool isDeployed = executorAddr.code.length > 0;

        console2.log("Computed address:", executorAddr);
        console2.log("Is deployed:", isDeployed);

        if (isDeployed) {
            SuperVaultExecutor executor = SuperVaultExecutor(payable(executorAddr));
            console2.log("");
            console2.log("=== Executor State ===");
            console2.log("Has DEFAULT_ADMIN_ROLE:", executor.hasRole(executor.DEFAULT_ADMIN_ROLE(), admin));
            console2.log("SUPER_GOVERNOR:", address(executor.SUPER_GOVERNOR()));
            console2.log("ENTRY_POINT:", executor.ENTRY_POINT());
            console2.log("SUPER_VAULT_AGGREGATOR_KEY:", vm.toString(executor.SUPER_VAULT_AGGREGATOR_KEY()));
            console2.log("MAX_BATCH_SIZE:", executor.MAX_BATCH_SIZE());
        }

        console2.log("");
        console2.log("====== Check Complete ======");
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Get SuperGovernor address for the given chain and environment
    /// @dev Reads the deployed SuperGovernor address from the output JSON files.
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID
    /// @param branchName Branch name for vnet deployments
    /// @return superGovernor The SuperGovernor address
    function _getSuperGovernorForEnv(
        uint256 env,
        uint64 chainId,
        string calldata branchName
    )
        internal
        view
        returns (address superGovernor)
    {
        string memory root = vm.projectRoot();
        string memory envFolder;
        if (env == 0) {
            envFolder = "prod";
        } else if (env == 1) {
            envFolder = branchName;
        } else {
            envFolder = "staging";
        }

        string memory chainName = chainNames[chainId];
        string memory jsonPath =
            string(abi.encodePacked(root, "/script/output/", envFolder, "/", vm.toString(uint256(chainId)), "/", chainName, "-latest.json"));

        string memory json = vm.readFile(jsonPath);
        superGovernor = vm.parseJsonAddress(json, ".SuperGovernor");

        require(superGovernor != address(0), "SUPER_GOVERNOR_NOT_FOUND_IN_OUTPUT");

        // Validate the address has code on-chain
        if (superGovernor.code.length == 0) {
            console2.log("WARNING: SuperGovernor not deployed on chain", chainId);
            console2.log("Address from output JSON:", superGovernor);
        }
    }

    /// @notice Internal deployment function
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to deploy on
    /// @param superGovernor SuperGovernor address
    /// @param admin Admin address (receives DEFAULT_ADMIN_ROLE)
    /// @param branchName Branch name for vnet deployments
    function _deploy(
        uint256 env,
        uint64 chainId,
        address superGovernor,
        address admin,
        string calldata branchName
    )
        internal
    {
        _setBaseConfiguration(env, branchName);

        console2.log("====== Deploying SuperVaultExecutor ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        if (env == 1) {
            console2.log("Branch Name:", branchName);
        }
        console2.log("SuperGovernor:", superGovernor);
        console2.log("Admin:", admin);
        console2.log("");

        // Validate inputs
        require(superGovernor != address(0), "INVALID_SUPER_GOVERNOR");
        require(admin != address(0), "INVALID_ADMIN");

        // Get bytecode from generated artifacts
        bytes memory bytecode = __getBytecode(EXECUTOR_KEY, env);
        require(bytecode.length > 0, "BYTECODE_NOT_FOUND");

        // Deploy
        address executorAddr = __deployContract(
            EXECUTOR_KEY,
            chainId,
            __getSalt(EXECUTOR_KEY),
            abi.encodePacked(bytecode, abi.encode(superGovernor, admin, ENTRY_POINT))
        );

        // Verify deployment
        SuperVaultExecutor executor = SuperVaultExecutor(payable(executorAddr));
        require(executor.hasRole(executor.DEFAULT_ADMIN_ROLE(), admin), "ADMIN_ROLE_MISMATCH");
        require(address(executor.SUPER_GOVERNOR()) == superGovernor, "SUPER_GOVERNOR_MISMATCH");
        require(executor.ENTRY_POINT() == ENTRY_POINT, "ENTRY_POINT_MISMATCH");

        console2.log("");
        console2.log("=== Deployment Verification ===");
        console2.log("SuperVaultExecutor deployed at:", executorAddr);
        console2.log("Admin verified:", admin);
        console2.log("SuperGovernor verified:", superGovernor);
        console2.log("EntryPoint verified:", ENTRY_POINT);
        console2.log("SUPER_VAULT_AGGREGATOR_KEY:", vm.toString(executor.SUPER_VAULT_AGGREGATOR_KEY()));

        // Write JSON output
        _writeExecutorJson(env, chainId, executorAddr, branchName);

        console2.log("");
        console2.log("====== Deployment Complete ======");
    }

    /// @notice Merge SuperVaultExecutor address into {ChainName}-latest.json
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID
    /// @param executorAddr Deployed executor address
    /// @param branchName Branch name for vnet deployments
    function _writeExecutorJson(
        uint256 env,
        uint64 chainId,
        address executorAddr,
        string calldata branchName
    )
        internal
    {
        string memory root = vm.projectRoot();
        string memory envFolder;
        if (env == 0) {
            envFolder = "prod";
        } else if (env == 1) {
            envFolder = branchName;
        } else {
            envFolder = "staging";
        }

        string memory chainName = chainNames[chainId];
        string memory outputFolder =
            string(abi.encodePacked(root, "/script/output/", envFolder, "/", vm.toString(uint256(chainId)), "/"));

        // Create directory if it doesn't exist
        vm.createDir(outputFolder, true);

        string memory outputPath = string(abi.encodePacked(outputFolder, chainName, "-latest.json"));

        // Merge SuperVaultExecutor address into existing JSON
        vm.writeJson(vm.toString(executorAddr), outputPath, ".SuperVaultExecutor");

        console2.log("");
        console2.log("SuperVaultExecutor merged into:", outputPath);
    }

    /// @notice Compute the deterministic address for SuperVaultExecutor
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param superGovernor SuperGovernor address
    /// @param admin Admin address
    function _computeAddress(uint256 env, address superGovernor, address admin) internal view returns (address) {
        bytes memory bytecode = __getBytecode(EXECUTOR_KEY, env);
        require(bytecode.length > 0, "BYTECODE_NOT_FOUND");
        return DeterministicDeployerLib.computeAddress(
            abi.encodePacked(bytecode, abi.encode(superGovernor, admin, ENTRY_POINT)), __getSalt(EXECUTOR_KEY)
        );
    }
}

```

### ./script/DeploySuperformGasOracle.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { SuperformGasOracle } from "../src/oracles/SuperformGasOracle.sol";
import { DeterministicDeployerLib } from "lib/v2-core/src/vendor/nexus/DeterministicDeployerLib.sol";
import { console2 } from "forge-std/console2.sol";

/// @title DeploySuperformGasOracle
/// @notice Deployment script for SuperformGasOracle - a keeper-updated gas price oracle for L2s
/// @dev Used on L2 chains where Chainlink's Fast Gas feed is not available
contract DeploySuperformGasOracle is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                              CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Contract key for SuperformGasOracle
    string internal constant SUPERFORM_GAS_ORACLE_KEY = "SuperformGasOracle";

    /// @notice Default initial gas price in Gwei (oracle has 0 decimals - value is directly in Gwei)
    /// @dev This value is used for deterministic address computation and must match the deployed oracle.
    int256 internal constant DEFAULT_INITIAL_GAS_PRICE = 1_000_000;

    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Deploy SuperformGasOracle with default gas price
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to deploy on
    /// @param owner Address that can update the gas price (keeper)
    function run(uint256 env, uint64 chainId, address owner) external broadcast(env) {
        _deploy(env, chainId, DEFAULT_INITIAL_GAS_PRICE, owner);
    }

    /// @notice Deploy SuperformGasOracle with custom initial gas price
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to deploy on
    /// @param initialGasPrice Initial gas price in Gwei
    /// @param owner Address that can update the gas price (keeper)
    function run(uint256 env, uint64 chainId, int256 initialGasPrice, address owner) external broadcast(env) {
        _deploy(env, chainId, initialGasPrice, owner);
    }

    /// @notice Check if SuperformGasOracle is deployed
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId Chain ID to check
    /// @param owner Owner address used in deployment
    function runCheck(uint256 env, uint64 chainId, address owner) external broadcast(env) {
        _setBaseConfiguration(env, "");

        console2.log("====== SuperformGasOracle Deployment Check ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("Owner:", owner);
        console2.log("");

        address oracleAddr = _computeAddress(DEFAULT_INITIAL_GAS_PRICE, owner);
        bool isDeployed = oracleAddr.code.length > 0;

        console2.log("Computed address:", oracleAddr);
        console2.log("Is deployed:", isDeployed);

        if (isDeployed) {
            SuperformGasOracle oracle = SuperformGasOracle(oracleAddr);
            console2.log("");
            console2.log("=== Oracle State ===");
            console2.log("Has DEFAULT_ADMIN_ROLE:", oracle.hasRole(oracle.DEFAULT_ADMIN_ROLE(), owner));
            console2.log("Has KEEPER_ROLE:", oracle.hasRole(oracle.KEEPER_ROLE(), owner));
            console2.log("Decimals:", oracle.decimals());
            console2.log("Description:", oracle.description());

            (uint80 roundId, int256 answer,, uint256 updatedAt,) = oracle.latestRoundData();
            console2.log("Round ID:", roundId);
            console2.log("Gas Price (Gwei):", uint256(answer));
            console2.log("Last Updated:", updatedAt);
        }

        console2.log("");
        console2.log("====== Check Complete ======");
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Internal deployment function
    function _deploy(uint256 env, uint64 chainId, int256 initialGasPrice, address owner) internal {
        _setBaseConfiguration(env, "");

        console2.log("====== Deploying SuperformGasOracle ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("Initial Gas Price (Gwei):", uint256(initialGasPrice));
        console2.log("Owner:", owner);
        console2.log("");

        // Validate inputs
        require(initialGasPrice > 0, "INVALID_GAS_PRICE");
        require(owner != address(0), "INVALID_OWNER");

        // Deploy
        address oracleAddr = __deployContract(
            SUPERFORM_GAS_ORACLE_KEY,
            chainId,
            __getSalt(SUPERFORM_GAS_ORACLE_KEY),
            abi.encodePacked(type(SuperformGasOracle).creationCode, abi.encode(initialGasPrice, owner))
        );

        // Verify deployment
        SuperformGasOracle oracle = SuperformGasOracle(oracleAddr);
        require(oracle.hasRole(oracle.DEFAULT_ADMIN_ROLE(), owner), "ADMIN_ROLE_MISMATCH");
        require(oracle.hasRole(oracle.KEEPER_ROLE(), owner), "KEEPER_ROLE_MISMATCH");
        require(oracle.latestAnswer() == initialGasPrice, "GAS_PRICE_MISMATCH");

        console2.log("");
        console2.log("=== Deployment Verification ===");
        console2.log("Oracle deployed at:", oracleAddr);
        console2.log("Admin verified:", owner);
        console2.log("Keeper verified:", owner);
        console2.log("Gas price verified:", uint256(oracle.latestAnswer()));
        console2.log("Decimals:", oracle.decimals());

        // Write JSON output
        _writeGasOracleJson(env, chainId, oracleAddr);

        console2.log("");
        console2.log("====== Deployment Complete ======");
    }

    /// @notice Merge SuperformGasOracle address into {ChainName}-latest.json
    function _writeGasOracleJson(uint256 env, uint64 chainId, address oracleAddr) internal {
        string memory root = vm.projectRoot();
        string memory envFolder = env == 0 ? "prod" : "staging";
        string memory outputFolder =
            string(abi.encodePacked(root, "/script/output/", envFolder, "/", vm.toString(uint256(chainId)), "/"));

        vm.createDir(outputFolder, true);

        string memory chainName = chainNames[chainId];
        require(bytes(chainName).length > 0, "UNSUPPORTED_CHAIN_NAME");

        string memory outputPath = string(abi.encodePacked(outputFolder, chainName, "-latest.json"));
        vm.writeJson(vm.toString(oracleAddr), outputPath, ".SuperformGasOracle");

        console2.log("");
        console2.log("SuperformGasOracle merged into:", outputPath);
    }

    /// @notice Compute the deterministic address for SuperformGasOracle
    function _computeAddress(int256 initialGasPrice, address owner) internal returns (address) {
        return DeterministicDeployerLib.computeAddress(
            abi.encodePacked(type(SuperformGasOracle).creationCode, abi.encode(initialGasPrice, owner)),
            __getSalt(SUPERFORM_GAS_ORACLE_KEY)
        );
    }
}

```

### ./script/DeployUpOFT.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { DeterministicDeployerLib } from "lib/v2-core/src/vendor/nexus/DeterministicDeployerLib.sol";
import { OptionsBuilder } from "@layerzerolabs/oapp-evm/contracts/oapp/libs/OptionsBuilder.sol";
import { EnforcedOptionParam } from "@layerzerolabs/oapp-evm/contracts/oapp/libs/OAppOptionsType3.sol";
import { IOAppOptionsType3 } from "@layerzerolabs/oapp-evm/contracts/oapp/interfaces/IOAppOptionsType3.sol";
import { IOAppCore } from "@layerzerolabs/oapp-evm/contracts/oapp/interfaces/IOAppCore.sol";
import { ILayerZeroEndpointV2 } from
    "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/ILayerZeroEndpointV2.sol";
import { SetConfigParam } from
    "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/IMessageLibManager.sol";
import { UlnConfig } from "@layerzerolabs/lz-evm-messagelib-v2/contracts/uln/UlnBase.sol";
import { ExecutorConfig } from "@layerzerolabs/lz-evm-messagelib-v2/contracts/SendLibBase.sol";

import { UpOFT } from "../src/UP/UpOFT.sol";
import { UpOFTAdapter } from "../src/UP/UpOFTAdapter.sol";

contract DeployUpOFT is Script {
    using OptionsBuilder for bytes;

    address internal constant UP_TOKEN = 0x1D926bbE67425C9F507b9A0E8030eEdc7880BF33;
    address internal constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;

    uint32 internal constant ETH_EID = 30101;
    uint32 internal constant BASE_EID = 30184;
    uint32 internal constant HYPEREVM_EID = 30367;
    uint32 internal constant FLARE_EID = 30295;

    uint64 internal constant MAINNET_CHAIN_ID = 1;
    uint64 internal constant BASE_CHAIN_ID = 8453;
    uint64 internal constant HYPEREVM_CHAIN_ID = 999;
    uint64 internal constant FLARE_CHAIN_ID = 14;

    uint16 internal constant SEND = 1;
    uint16 internal constant SEND_AND_CALL = 2;

    uint128 internal constant GAS_LIMIT = 300_000;
    uint128 internal constant COMPOSE_GAS_LIMIT = 1_000_000;

    uint32 internal constant EXECUTOR_CONFIG_TYPE = 1;
    uint32 internal constant ULN_CONFIG_TYPE = 2;

    // https://docs.layerzero.network/v2/deployments/deployed-contracts
    address internal constant DVN1_BASE = 0x9e059a54699a285714207b43B055483E78FAac25; // DVN LZ Base
    address internal constant DVN2_BASE = 0xEb62f578497Bdc351dD650853a751135212fAF49; // DVN Superform Base

    address internal constant DVN1_ETH = 0x589dEDbD617e0CBcB916A9223F4d1300c294236b; // DVN LZ Eth
    address internal constant DVN2_ETH = 0x7518f30bd5867b5fA86702556245Dead173afE46; // DVN Superform Eth

    address internal constant SEND_LIB_BASE = 0xB5320B0B3a13cC860893E2Bd79FCd7e13484Dda2;
    address internal constant RECEIVE_LIB_BASE = 0xc70AB6f32772f59fBfc23889Caf4Ba3376C84bAf;

    address internal constant SEND_LIB_ETH = 0xbB2Ea70C9E858123480642Cf96acbcCE1372dCe1;
    address internal constant RECEIVE_LIB_ETH = 0xc02Ab410f0734EFa3F14628780e6e695156024C2;

    address internal constant EXECUTOR_ETH = 0x173272739Bd7Aa6e4e214714048a9fE699453059;
    address internal constant EXECUTOR_BASE = 0x2CCA08ae69E0C44b18a57Ab2A87644234dAebaE4;

    // HyperEVM LayerZero V2 contracts
    address internal constant LZ_ENDPOINT_HYPEREVM = 0x3A73033C0b1407574C76BdBAc67f126f6b4a9AA9;
    address internal constant DVN_LZ_HYPEREVM = 0xc097ab8CD7b053326DFe9fB3E3a31a0CCe3B526f; // DVN LZ HyperEVM
    address internal constant SEND_LIB_HYPEREVM = 0xfd76d9CB0Bac839725aB79127E7411fe71b1e3CA;
    address internal constant RECEIVE_LIB_HYPEREVM = 0x7cacBe439EaD55fa1c22790330b12835c6884a91;
    address internal constant EXECUTOR_HYPEREVM = 0x41Bdb4aa4A63a5b2Efc531858d3118392B1A1C3d;

    // Flare LayerZero V2 contracts (uses standard LZ_ENDPOINT)
    address internal constant DVN_LZ_FLARE = 0x9C061c9A4782294eeF65ef28Cb88233A987F4bdD; // DVN LZ Flare
    address internal constant SEND_LIB_FLARE = 0xe1844c5D63a9543023008D332Bd3d2e6f1FE1043;
    address internal constant RECEIVE_LIB_FLARE = 0x2367325334447C5E1E0f1b3a6fB947b262F58312;
    address internal constant EXECUTOR_FLARE = 0xcCE466a522984415bC91338c232d98869193D46e;

    uint32 internal constant GRACE_PERIOD = 0;

    string internal constant MNEMONIC = "test test test test test test test test test test test junk";

    bytes internal SALT_NAMESPACE;

    UlnConfig ulnEthToBase;
    UlnConfig ulnBaseToEth;
    UlnConfig ulnEthToHyperEVM;
    UlnConfig ulnHyperEVMToEth;
    UlnConfig ulnBaseToHyperEVM;
    UlnConfig ulnHyperEVMToBase;
    // Receive configs (different confirmations than send for HyperEVM pathways)
    UlnConfig ulnHyperEVMReceiveFromEth;
    UlnConfig ulnHyperEVMReceiveFromBase;
    UlnConfig ulnEthReceiveFromHyperEVM;
    UlnConfig ulnBaseReceiveFromHyperEVM;

    // Flare pathway configs (single DVN - LayerZero Labs only)
    UlnConfig ulnFlareToEth;
    UlnConfig ulnFlareToBase;
    UlnConfig ulnFlareToHyperEVM;
    // Flare receive configs
    UlnConfig ulnFlareReceiveFromEth;
    UlnConfig ulnFlareReceiveFromBase;
    UlnConfig ulnFlareReceiveFromHyperEVM;
    // Other chains' configs for Flare pathways
    UlnConfig ulnEthToFlare;
    UlnConfig ulnEthReceiveFromFlare;
    UlnConfig ulnBaseToFlare;
    UlnConfig ulnBaseReceiveFromFlare;
    UlnConfig ulnHyperEVMToFlare;
    UlnConfig ulnHyperEVMReceiveFromFlare;

    ExecutorConfig execEthToBase;
    ExecutorConfig execBaseToEth;
    ExecutorConfig execEthToHyperEVM;
    ExecutorConfig execHyperEVMToEth;
    ExecutorConfig execBaseToHyperEVM;
    ExecutorConfig execHyperEVMToBase;
    ExecutorConfig execFlareToEth;
    ExecutorConfig execFlareToBase;
    ExecutorConfig execFlareToHyperEVM;
    ExecutorConfig execEthToFlare;
    ExecutorConfig execBaseToFlare;
    ExecutorConfig execHyperEVMToFlare;

    struct OFTContracts {
        address adapter;
        address oft;
        address oftHyperEVM;
        address oftFlare;
    }

    modifier broadcast(uint256 env) {
        if (env == 1) {
            (address deployer,) = deriveRememberKey(MNEMONIC, 0);
            console2.log("Deployer:", deployer);
            vm.startBroadcast(deployer);
            _;
            vm.stopBroadcast();
        } else {
            console2.log("Broadcast msg.sender:", msg.sender);
            vm.startBroadcast();
            _;
            vm.stopBroadcast();
        }
    }

    function _setConfiguration(uint256 env, string memory saltNamespace) internal {
        require(env == 0 || env == 1 || env == 2, "INVALID_ENV");

        if (env == 0) {
            SALT_NAMESPACE = bytes("TEST1.0.0");
        } else if (env == 2) {
            SALT_NAMESPACE = bytes("STAGING1.0.0");
        } else {
            require(bytes(saltNamespace).length > 0, "TEST_ENV_REQUIRES_SALT_NAMESPACE");
            SALT_NAMESPACE = bytes(saltNamespace);
        }

        address[] memory dvnsEth = new address[](2);
        dvnsEth[0] = DVN1_ETH;
        dvnsEth[1] = DVN2_ETH;
        ulnEthToBase = UlnConfig({
            confirmations: 15,
            requiredDVNCount: 2,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsEth,
            optionalDVNs: new address[](0)
        });

        address[] memory dvnsBase = new address[](2);
        dvnsBase[0] = DVN1_BASE;
        dvnsBase[1] = DVN2_BASE;
        ulnBaseToEth = UlnConfig({
            confirmations: 15,
            requiredDVNCount: 2,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsBase,
            optionalDVNs: new address[](0)
        });

        execEthToBase = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_ETH
        });

        execBaseToEth = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_BASE
        });

        // HyperEVM pathway configs (single DVN - LayerZero Labs only)
        // NOTE: LZ requires send config confirmations to match receive config confirmations on the other side.
        //   HL→ETH: HL send=1, ETH receive=1 (1 HL block)
        //   ETH→HL: ETH send=15, HL receive=15 (15 ETH blocks)
        //   HL→Base: HL send=1, Base receive=1 (1 HL block)
        //   Base→HL: Base send=10, HL receive=10 (10 Base blocks)

        address[] memory dvnsHyperEVM = new address[](1);
        dvnsHyperEVM[0] = DVN_LZ_HYPEREVM;

        // HL→ETH send config (1 HL block, matches ETH receive)
        ulnHyperEVMToEth = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsHyperEVM,
            optionalDVNs: new address[](0)
        });

        // HL receive from ETH config (15 ETH blocks, matches ETH send)
        ulnHyperEVMReceiveFromEth = UlnConfig({
            confirmations: 15,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsHyperEVM,
            optionalDVNs: new address[](0)
        });

        // ETH→HL send config (15 ETH blocks)
        address[] memory dvnsEthForHyperEVM = new address[](1);
        dvnsEthForHyperEVM[0] = DVN1_ETH; // Only LZ Labs DVN for HyperEVM pathway
        ulnEthToHyperEVM = UlnConfig({
            confirmations: 15,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsEthForHyperEVM,
            optionalDVNs: new address[](0)
        });

        // ETH receive from HL config (1 HL block, matches HL send)
        ulnEthReceiveFromHyperEVM = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsEthForHyperEVM,
            optionalDVNs: new address[](0)
        });

        execEthToHyperEVM = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_ETH
        });

        execHyperEVMToEth = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_HYPEREVM
        });

        // Base→HL send config (10 Base blocks)
        address[] memory dvnsBaseForHyperEVM = new address[](1);
        dvnsBaseForHyperEVM[0] = DVN1_BASE; // Only LZ Labs DVN for HyperEVM pathway
        ulnBaseToHyperEVM = UlnConfig({
            confirmations: 10,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsBaseForHyperEVM,
            optionalDVNs: new address[](0)
        });

        // Base receive from HL config (1 HL block, matches HL send)
        ulnBaseReceiveFromHyperEVM = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsBaseForHyperEVM,
            optionalDVNs: new address[](0)
        });

        // HL→Base send config (1 HL block, matches Base receive)
        ulnHyperEVMToBase = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsHyperEVM,
            optionalDVNs: new address[](0)
        });

        // HL receive from Base config (10 Base blocks, matches Base send)
        ulnHyperEVMReceiveFromBase = UlnConfig({
            confirmations: 10,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsHyperEVM,
            optionalDVNs: new address[](0)
        });

        execBaseToHyperEVM = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_BASE
        });

        execHyperEVMToBase = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_HYPEREVM
        });

        // Flare pathway configs (single DVN - LayerZero Labs only)
        // NOTE: LZ requires send config confirmations to match receive config confirmations on the other side.
        //   Flare→ETH: Flare send=1, ETH receive=1 (1 Flare block)
        //   ETH→Flare: ETH send=15, Flare receive=15 (15 ETH blocks)
        //   Flare→Base: Flare send=1, Base receive=1 (1 Flare block)
        //   Base→Flare: Base send=10, Flare receive=10 (10 Base blocks)
        //   Flare→HL: Flare send=1, HL receive=1 (1 Flare block)
        //   HL→Flare: HL send=1, Flare receive=1 (1 HL block)

        address[] memory dvnsFlare = new address[](1);
        dvnsFlare[0] = DVN_LZ_FLARE;

        // Flare→ETH send config (1 Flare block, matches ETH receive)
        ulnFlareToEth = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsFlare,
            optionalDVNs: new address[](0)
        });

        // Flare→Base send config (1 Flare block, matches Base receive)
        ulnFlareToBase = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsFlare,
            optionalDVNs: new address[](0)
        });

        // Flare→HyperEVM send config (1 Flare block, matches HyperEVM receive)
        ulnFlareToHyperEVM = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsFlare,
            optionalDVNs: new address[](0)
        });

        // Flare receive from ETH config (15 ETH blocks, matches ETH send)
        ulnFlareReceiveFromEth = UlnConfig({
            confirmations: 15,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsFlare,
            optionalDVNs: new address[](0)
        });

        // Flare receive from Base config (10 Base blocks, matches Base send)
        ulnFlareReceiveFromBase = UlnConfig({
            confirmations: 10,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsFlare,
            optionalDVNs: new address[](0)
        });

        // Flare receive from HyperEVM config (1 HL block, matches HL send)
        ulnFlareReceiveFromHyperEVM = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsFlare,
            optionalDVNs: new address[](0)
        });

        // ETH→Flare send config (15 ETH blocks)
        address[] memory dvnsEthForFlare = new address[](1);
        dvnsEthForFlare[0] = DVN1_ETH; // Only LZ Labs DVN for Flare pathway
        ulnEthToFlare = UlnConfig({
            confirmations: 15,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsEthForFlare,
            optionalDVNs: new address[](0)
        });

        // ETH receive from Flare config (1 Flare block, matches Flare send)
        ulnEthReceiveFromFlare = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsEthForFlare,
            optionalDVNs: new address[](0)
        });

        // Base→Flare send config (10 Base blocks)
        address[] memory dvnsBaseForFlare = new address[](1);
        dvnsBaseForFlare[0] = DVN1_BASE; // Only LZ Labs DVN for Flare pathway
        ulnBaseToFlare = UlnConfig({
            confirmations: 10,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsBaseForFlare,
            optionalDVNs: new address[](0)
        });

        // Base receive from Flare config (1 Flare block, matches Flare send)
        ulnBaseReceiveFromFlare = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsBaseForFlare,
            optionalDVNs: new address[](0)
        });

        // HyperEVM→Flare send config (1 HL block)
        // Reuses dvnsHyperEVM from above
        ulnHyperEVMToFlare = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsHyperEVM,
            optionalDVNs: new address[](0)
        });

        // HyperEVM receive from Flare config (1 Flare block, matches Flare send)
        ulnHyperEVMReceiveFromFlare = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 1,
            optionalDVNCount: type(uint8).max,
            optionalDVNThreshold: 0,
            requiredDVNs: dvnsHyperEVM,
            optionalDVNs: new address[](0)
        });

        execFlareToEth = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_FLARE
        });

        execFlareToBase = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_FLARE
        });

        execFlareToHyperEVM = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_FLARE
        });

        execEthToFlare = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_ETH
        });

        execBaseToFlare = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_BASE
        });

        execHyperEVMToFlare = ExecutorConfig({
            maxMessageSize: 10_000,
            executor: EXECUTOR_HYPEREVM
        });
    }

    function deployAdapter(uint256 env) public {
        _deployAdapterWithBroadcast(env, "");
    }

    function deployAdapter(uint256 env, string memory saltNamespace) public {
        _deployAdapterWithBroadcast(env, saltNamespace);
    }

    function _deployAdapterWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");

        address owner;
        if (env == 1) {
            (owner,) = deriveRememberKey(MNEMONIC, 0);
        } else {
            owner = msg.sender;
        }

        console2.log("");
        console2.log("====== Deploying UpOFTAdapter on Ethereum ======");
        console2.log("Chain ID:", block.chainid);
        console2.log("Owner:", owner);

        address deployed = _deployAdapter(owner);

        console2.log("");
        console2.log("UpOFTAdapter deployed:", deployed);
        console2.log("================================================");
    }

    function deployOFT(uint256 env) public {
        _deployOFTWithBroadcast(env, "");
    }

    function deployOFT(uint256 env, string memory saltNamespace) public {
        _deployOFTWithBroadcast(env, saltNamespace);
    }

    function _deployOFTWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");

        address owner;
        if (env == 1) {
            (owner,) = deriveRememberKey(MNEMONIC, 0);
        } else {
            owner = msg.sender;
        }

        console2.log("");
        console2.log("====== Deploying UpOFT on Base ======");
        console2.log("Chain ID:", block.chainid);
        console2.log("Owner:", owner);

        address deployed = _deployOFT(owner);

        console2.log("");
        console2.log("UpOFT deployed:", deployed);
        console2.log("=====================================");
    }

    function configurePeerOnEthereum(uint256 env) public {
        _configurePeerOnEthereumWithBroadcast(env, "");
    }

    function configurePeerOnEthereum(uint256 env, string memory saltNamespace) public {
        _configurePeerOnEthereumWithBroadcast(env, saltNamespace);
    }

    function _configurePeerOnEthereumWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Peer on Ethereum ======");
        console2.log("UpOFTAdapter:", contracts.adapter);
        console2.log("Peer (Base UpOFT):", contracts.oft);

        if (contracts.adapter.code.length == 0) {
            console2.log("[!] UpOFTAdapter not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.adapter, BASE_EID, contracts.oft);
        console2.log("[+] Peer configured successfully");
        console2.log("==========================================");
    }

    function configurePeerOnBase(uint256 env) public {
        _configurePeerOnBaseWithBroadcast(env, "");
    }

    function configurePeerOnBase(uint256 env, string memory saltNamespace) public {
        _configurePeerOnBaseWithBroadcast(env, saltNamespace);
    }

    function _configurePeerOnBaseWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Peer on Base ======");
        console2.log("UpOFT:", contracts.oft);
        console2.log("Peer (Ethereum UpOFTAdapter):", contracts.adapter);

        if (contracts.oft.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.oft, ETH_EID, contracts.adapter);
        console2.log("[+] Peer configured successfully");
        console2.log("======================================");
    }

    function setEnforcedOptionsOnEthereum(uint256 env) public {
        _setEnforcedOptionsOnEthereumWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnEthereum(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnEthereumWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnEthereumWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on Ethereum ======");
        console2.log("UpOFTAdapter:", contracts.adapter);
        console2.log("Destination: Base (EID:", BASE_EID, ")");

        if (contracts.adapter.code.length == 0) {
            console2.log("[!] UpOFTAdapter not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.adapter, BASE_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("==================================================");
    }

    function setEnforcedOptionsOnBase(uint256 env) public {
        _setEnforcedOptionsOnBaseWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnBase(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnBaseWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnBaseWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on Base ======");
        console2.log("UpOFT:", contracts.oft);
        console2.log("Destination: Ethereum (EID:", ETH_EID, ")");

        if (contracts.oft.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.oft, ETH_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("==============================================");
    }

    function configureLibrariesOnEthereum(uint256 env) public {
        _configureLibrariesOnEthereumWithBroadcast(env, "");
    }

    function configureLibrariesOnEthereum(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnEthereumWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnEthereumWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on Ethereum ======");
        console2.log("UpOFTAdapter:", contracts.adapter);
        console2.log("SendLib:", SEND_LIB_ETH);
        console2.log("ReceiveLib:", RECEIVE_LIB_ETH);
        console2.log("DVN1 (LZ Labs):", DVN1_ETH);
        console2.log("DVN2 (Superform):", DVN2_ETH);
        console2.log("Executor:", EXECUTOR_BASE);

        if (contracts.adapter.code.length == 0) {
            console2.log("[!] UpOFTAdapter not deployed yet, skipping library configuration");
            return;
        }

        _setLibraries({
            oapp: contracts.adapter,
            dstEid: BASE_EID,
            srcEid: BASE_EID,
            sendLib: SEND_LIB_ETH,
            receiveLib: RECEIVE_LIB_ETH,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfig({
            oapp: contracts.adapter,
            remoteEid: BASE_EID,
            sendLib: SEND_LIB_ETH,
            uln: ulnEthToBase,
            exec: execEthToBase
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfig({
            oapp: contracts.adapter,
            remoteEid: BASE_EID,
            receiveLib: RECEIVE_LIB_ETH,
            uln: ulnEthToBase
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("================================================");
    }

    function configureLibrariesOnBase(uint256 env) public {
        _configureLibrariesOnBaseWithBroadcast(env, "");
    }

    function configureLibrariesOnBase(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnBaseWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnBaseWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on Base ======");
        console2.log("UpOFT:", contracts.oft);
        console2.log("SendLib:", SEND_LIB_BASE);
        console2.log("ReceiveLib:", RECEIVE_LIB_BASE);
        console2.log("DVN1 (LZ Labs):", DVN1_BASE);
        console2.log("DVN2 (Superform):", DVN2_BASE);
        console2.log("Executor:", EXECUTOR_ETH);

        if (contracts.oft.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping library configuration");
            return;
        }

        _setLibraries({
            oapp: contracts.oft,
            dstEid: ETH_EID,
            srcEid: ETH_EID,
            sendLib: SEND_LIB_BASE,
            receiveLib: RECEIVE_LIB_BASE,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfig({
            oapp: contracts.oft,
            remoteEid: ETH_EID,
            sendLib: SEND_LIB_BASE,
            uln: ulnBaseToEth,
            exec: execBaseToEth
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfig({
            oapp: contracts.oft,
            remoteEid: ETH_EID,
            receiveLib: RECEIVE_LIB_BASE,
            uln: ulnBaseToEth
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("============================================");
    }

    // ============ HyperEVM Functions ============

    function deployOFTOnHyperEVM(uint256 env) public {
        _deployOFTOnHyperEVMWithBroadcast(env, "");
    }

    function deployOFTOnHyperEVM(uint256 env, string memory saltNamespace) public {
        _deployOFTOnHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _deployOFTOnHyperEVMWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == HYPEREVM_CHAIN_ID, "Must run on HyperEVM");

        address owner;
        if (env == 1) {
            (owner,) = deriveRememberKey(MNEMONIC, 0);
        } else {
            owner = msg.sender;
        }

        console2.log("");
        console2.log("====== Deploying UpOFT on HyperEVM ======");
        console2.log("Chain ID:", block.chainid);
        console2.log("Owner:", owner);

        address deployed = _deployOFTHyperEVM(owner);

        console2.log("");
        console2.log("UpOFT deployed:", deployed);
        console2.log("=========================================");
    }

    function configurePeerOnHyperEVM(uint256 env) public {
        _configurePeerOnHyperEVMWithBroadcast(env, "");
    }

    function configurePeerOnHyperEVM(uint256 env, string memory saltNamespace) public {
        _configurePeerOnHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _configurePeerOnHyperEVMWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == HYPEREVM_CHAIN_ID, "Must run on HyperEVM");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Peer on HyperEVM ======");
        console2.log("UpOFT:", contracts.oftHyperEVM);
        console2.log("Peer (Ethereum UpOFTAdapter):", contracts.adapter);

        if (contracts.oftHyperEVM.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.oftHyperEVM, ETH_EID, contracts.adapter);
        console2.log("[+] Peer configured successfully");
        console2.log("==========================================");
    }

    function configurePeerOnEthereumForHyperEVM(uint256 env) public {
        _configurePeerOnEthereumForHyperEVMWithBroadcast(env, "", address(0));
    }

    function configurePeerOnEthereumForHyperEVM(uint256 env, string memory saltNamespace) public {
        _configurePeerOnEthereumForHyperEVMWithBroadcast(env, saltNamespace, address(0));
    }

    /// @param hyperEvmOft Explicit HyperEVM UpOFT address (use when caller is not the HyperEVM deployer)
    function configurePeerOnEthereumForHyperEVM(uint256 env, address hyperEvmOft) public {
        _configurePeerOnEthereumForHyperEVMWithBroadcast(env, "", hyperEvmOft);
    }

    function _configurePeerOnEthereumForHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace,
        address hyperEvmOftOverride
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");

        OFTContracts memory contracts = _computeAddresses();
        address hyperEvmOft = hyperEvmOftOverride != address(0) ? hyperEvmOftOverride : contracts.oftHyperEVM;

        console2.log("");
        console2.log("====== Configuring Peer on Ethereum for HyperEVM ======");
        console2.log("UpOFTAdapter:", contracts.adapter);
        console2.log("Peer (HyperEVM UpOFT):", hyperEvmOft);

        if (contracts.adapter.code.length == 0) {
            console2.log("[!] UpOFTAdapter not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.adapter, HYPEREVM_EID, hyperEvmOft);
        console2.log("[+] Peer configured successfully");
        console2.log("========================================================");
    }

    function setEnforcedOptionsOnHyperEVM(uint256 env) public {
        _setEnforcedOptionsOnHyperEVMWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnHyperEVM(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == HYPEREVM_CHAIN_ID, "Must run on HyperEVM");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on HyperEVM ======");
        console2.log("UpOFT:", contracts.oftHyperEVM);
        console2.log("Destination: Ethereum (EID:", ETH_EID, ")");

        if (contracts.oftHyperEVM.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.oftHyperEVM, ETH_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("==================================================");
    }

    function setEnforcedOptionsOnEthereumForHyperEVM(uint256 env) public {
        _setEnforcedOptionsOnEthereumForHyperEVMWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnEthereumForHyperEVM(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnEthereumForHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnEthereumForHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on Ethereum for HyperEVM ======");
        console2.log("UpOFTAdapter:", contracts.adapter);
        console2.log("Destination: HyperEVM (EID:", HYPEREVM_EID, ")");

        if (contracts.adapter.code.length == 0) {
            console2.log("[!] UpOFTAdapter not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.adapter, HYPEREVM_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("================================================================");
    }

    function configureLibrariesOnHyperEVM(uint256 env) public {
        _configureLibrariesOnHyperEVMWithBroadcast(env, "");
    }

    function configureLibrariesOnHyperEVM(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == HYPEREVM_CHAIN_ID, "Must run on HyperEVM");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on HyperEVM ======");
        console2.log("UpOFT:", contracts.oftHyperEVM);
        console2.log("SendLib:", SEND_LIB_HYPEREVM);
        console2.log("ReceiveLib:", RECEIVE_LIB_HYPEREVM);
        console2.log("DVN (LZ Labs):", DVN_LZ_HYPEREVM);
        console2.log("Executor:", EXECUTOR_HYPEREVM);

        if (contracts.oftHyperEVM.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping library configuration");
            return;
        }

        _setLibrariesHyperEVM({
            oapp: contracts.oftHyperEVM,
            dstEid: ETH_EID,
            srcEid: ETH_EID,
            sendLib: SEND_LIB_HYPEREVM,
            receiveLib: RECEIVE_LIB_HYPEREVM,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfigHyperEVM({
            oapp: contracts.oftHyperEVM,
            remoteEid: ETH_EID,
            sendLib: SEND_LIB_HYPEREVM,
            uln: ulnHyperEVMToEth,
            exec: execHyperEVMToEth
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfigHyperEVM({
            oapp: contracts.oftHyperEVM,
            remoteEid: ETH_EID,
            receiveLib: RECEIVE_LIB_HYPEREVM,
            uln: ulnHyperEVMReceiveFromEth
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("================================================");
    }

    function configureLibrariesOnEthereumForHyperEVM(uint256 env) public {
        _configureLibrariesOnEthereumForHyperEVMWithBroadcast(env, "");
    }

    function configureLibrariesOnEthereumForHyperEVM(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnEthereumForHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnEthereumForHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on Ethereum for HyperEVM ======");
        console2.log("UpOFTAdapter:", contracts.adapter);
        console2.log("SendLib:", SEND_LIB_ETH);
        console2.log("ReceiveLib:", RECEIVE_LIB_ETH);
        console2.log("DVN (LZ Labs):", DVN1_ETH);
        console2.log("Executor:", EXECUTOR_ETH);

        if (contracts.adapter.code.length == 0) {
            console2.log("[!] UpOFTAdapter not deployed yet, skipping library configuration");
            return;
        }

        _setLibraries({
            oapp: contracts.adapter,
            dstEid: HYPEREVM_EID,
            srcEid: HYPEREVM_EID,
            sendLib: SEND_LIB_ETH,
            receiveLib: RECEIVE_LIB_ETH,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfig({
            oapp: contracts.adapter,
            remoteEid: HYPEREVM_EID,
            sendLib: SEND_LIB_ETH,
            uln: ulnEthToHyperEVM,
            exec: execEthToHyperEVM
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfig({
            oapp: contracts.adapter,
            remoteEid: HYPEREVM_EID,
            receiveLib: RECEIVE_LIB_ETH,
            uln: ulnEthReceiveFromHyperEVM
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("============================================================");
    }

    // ============ HyperEVM <-> Base Functions ============

    function configurePeerOnHyperEVMForBase(uint256 env) public {
        _configurePeerOnHyperEVMForBaseWithBroadcast(env, "");
    }

    function configurePeerOnHyperEVMForBase(uint256 env, string memory saltNamespace) public {
        _configurePeerOnHyperEVMForBaseWithBroadcast(env, saltNamespace);
    }

    function _configurePeerOnHyperEVMForBaseWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == HYPEREVM_CHAIN_ID, "Must run on HyperEVM");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Peer on HyperEVM for Base ======");
        console2.log("UpOFT:", contracts.oftHyperEVM);
        console2.log("Peer (Base UpOFT):", contracts.oft);

        if (contracts.oftHyperEVM.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.oftHyperEVM, BASE_EID, contracts.oft);
        console2.log("[+] Peer configured successfully");
        console2.log("==================================================");
    }

    function configurePeerOnBaseForHyperEVM(uint256 env) public {
        _configurePeerOnBaseForHyperEVMWithBroadcast(env, "", address(0));
    }

    function configurePeerOnBaseForHyperEVM(uint256 env, string memory saltNamespace) public {
        _configurePeerOnBaseForHyperEVMWithBroadcast(env, saltNamespace, address(0));
    }

    /// @param hyperEvmOft Explicit HyperEVM UpOFT address (use when caller is not the HyperEVM deployer)
    function configurePeerOnBaseForHyperEVM(uint256 env, address hyperEvmOft) public {
        _configurePeerOnBaseForHyperEVMWithBroadcast(env, "", hyperEvmOft);
    }

    function _configurePeerOnBaseForHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace,
        address hyperEvmOftOverride
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");

        OFTContracts memory contracts = _computeAddresses();
        address hyperEvmOft = hyperEvmOftOverride != address(0) ? hyperEvmOftOverride : contracts.oftHyperEVM;

        console2.log("");
        console2.log("====== Configuring Peer on Base for HyperEVM ======");
        console2.log("UpOFT:", contracts.oft);
        console2.log("Peer (HyperEVM UpOFT):", hyperEvmOft);

        if (contracts.oft.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.oft, HYPEREVM_EID, hyperEvmOft);
        console2.log("[+] Peer configured successfully");
        console2.log("==================================================");
    }

    function setEnforcedOptionsOnHyperEVMForBase(uint256 env) public {
        _setEnforcedOptionsOnHyperEVMForBaseWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnHyperEVMForBase(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnHyperEVMForBaseWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnHyperEVMForBaseWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == HYPEREVM_CHAIN_ID, "Must run on HyperEVM");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on HyperEVM for Base ======");
        console2.log("UpOFT:", contracts.oftHyperEVM);
        console2.log("Destination: Base (EID:", BASE_EID, ")");

        if (contracts.oftHyperEVM.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.oftHyperEVM, BASE_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("==========================================================");
    }

    function setEnforcedOptionsOnBaseForHyperEVM(uint256 env) public {
        _setEnforcedOptionsOnBaseForHyperEVMWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnBaseForHyperEVM(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnBaseForHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnBaseForHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on Base for HyperEVM ======");
        console2.log("UpOFT:", contracts.oft);
        console2.log("Destination: HyperEVM (EID:", HYPEREVM_EID, ")");

        if (contracts.oft.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.oft, HYPEREVM_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("==========================================================");
    }

    function configureLibrariesOnHyperEVMForBase(uint256 env) public {
        _configureLibrariesOnHyperEVMForBaseWithBroadcast(env, "");
    }

    function configureLibrariesOnHyperEVMForBase(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnHyperEVMForBaseWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnHyperEVMForBaseWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == HYPEREVM_CHAIN_ID, "Must run on HyperEVM");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on HyperEVM for Base ======");
        console2.log("UpOFT:", contracts.oftHyperEVM);
        console2.log("SendLib:", SEND_LIB_HYPEREVM);
        console2.log("ReceiveLib:", RECEIVE_LIB_HYPEREVM);
        console2.log("DVN (LZ Labs):", DVN_LZ_HYPEREVM);
        console2.log("Executor:", EXECUTOR_HYPEREVM);

        if (contracts.oftHyperEVM.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping library configuration");
            return;
        }

        _setLibrariesHyperEVM({
            oapp: contracts.oftHyperEVM,
            dstEid: BASE_EID,
            srcEid: BASE_EID,
            sendLib: SEND_LIB_HYPEREVM,
            receiveLib: RECEIVE_LIB_HYPEREVM,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfigHyperEVM({
            oapp: contracts.oftHyperEVM,
            remoteEid: BASE_EID,
            sendLib: SEND_LIB_HYPEREVM,
            uln: ulnHyperEVMToBase,
            exec: execHyperEVMToBase
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfigHyperEVM({
            oapp: contracts.oftHyperEVM,
            remoteEid: BASE_EID,
            receiveLib: RECEIVE_LIB_HYPEREVM,
            uln: ulnHyperEVMReceiveFromBase
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("========================================================");
    }

    function configureLibrariesOnBaseForHyperEVM(uint256 env) public {
        _configureLibrariesOnBaseForHyperEVMWithBroadcast(env, "");
    }

    function configureLibrariesOnBaseForHyperEVM(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnBaseForHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnBaseForHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on Base for HyperEVM ======");
        console2.log("UpOFT:", contracts.oft);
        console2.log("SendLib:", SEND_LIB_BASE);
        console2.log("ReceiveLib:", RECEIVE_LIB_BASE);
        console2.log("DVN (LZ Labs):", DVN1_BASE);
        console2.log("Executor:", EXECUTOR_BASE);

        if (contracts.oft.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping library configuration");
            return;
        }

        _setLibraries({
            oapp: contracts.oft,
            dstEid: HYPEREVM_EID,
            srcEid: HYPEREVM_EID,
            sendLib: SEND_LIB_BASE,
            receiveLib: RECEIVE_LIB_BASE,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfig({
            oapp: contracts.oft,
            remoteEid: HYPEREVM_EID,
            sendLib: SEND_LIB_BASE,
            uln: ulnBaseToHyperEVM,
            exec: execBaseToHyperEVM
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfig({
            oapp: contracts.oft,
            remoteEid: HYPEREVM_EID,
            receiveLib: RECEIVE_LIB_BASE,
            uln: ulnBaseReceiveFromHyperEVM
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("========================================================");
    }

    // ============ Flare Functions ============

    function deployOFTOnFlare(uint256 env) public {
        _deployOFTOnFlareWithBroadcast(env, "");
    }

    function deployOFTOnFlare(uint256 env, string memory saltNamespace) public {
        _deployOFTOnFlareWithBroadcast(env, saltNamespace);
    }

    function _deployOFTOnFlareWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == FLARE_CHAIN_ID, "Must run on Flare");

        address owner;
        if (env == 1) {
            (owner,) = deriveRememberKey(MNEMONIC, 0);
        } else {
            owner = msg.sender;
        }

        console2.log("");
        console2.log("====== Deploying UpOFT on Flare ======");
        console2.log("Chain ID:", block.chainid);
        console2.log("Owner:", owner);

        address deployed = _deployOFTFlare(owner);

        console2.log("");
        console2.log("UpOFT deployed:", deployed);
        console2.log("======================================");
    }

    // ============ Flare <-> Ethereum Functions ============

    function configurePeerOnFlare(uint256 env) public {
        _configurePeerOnFlareWithBroadcast(env, "");
    }

    function configurePeerOnFlare(uint256 env, string memory saltNamespace) public {
        _configurePeerOnFlareWithBroadcast(env, saltNamespace);
    }

    function _configurePeerOnFlareWithBroadcast(uint256 env, string memory saltNamespace) internal broadcast(env) {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == FLARE_CHAIN_ID, "Must run on Flare");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Peer on Flare ======");
        console2.log("UpOFT:", contracts.oftFlare);
        console2.log("Peer (Ethereum UpOFTAdapter):", contracts.adapter);

        if (contracts.oftFlare.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.oftFlare, ETH_EID, contracts.adapter);
        console2.log("[+] Peer configured successfully");
        console2.log("=======================================");
    }

    function configurePeerOnEthereumForFlare(uint256 env) public {
        _configurePeerOnEthereumForFlareWithBroadcast(env, "", address(0));
    }

    function configurePeerOnEthereumForFlare(uint256 env, string memory saltNamespace) public {
        _configurePeerOnEthereumForFlareWithBroadcast(env, saltNamespace, address(0));
    }

    /// @param flareOft Explicit Flare UpOFT address (use when caller is not the Flare deployer)
    function configurePeerOnEthereumForFlare(uint256 env, address flareOft) public {
        _configurePeerOnEthereumForFlareWithBroadcast(env, "", flareOft);
    }

    function _configurePeerOnEthereumForFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace,
        address flareOftOverride
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");

        OFTContracts memory contracts = _computeAddresses();
        address flareOft = flareOftOverride != address(0) ? flareOftOverride : contracts.oftFlare;

        console2.log("");
        console2.log("====== Configuring Peer on Ethereum for Flare ======");
        console2.log("UpOFTAdapter:", contracts.adapter);
        console2.log("Peer (Flare UpOFT):", flareOft);

        if (contracts.adapter.code.length == 0) {
            console2.log("[!] UpOFTAdapter not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.adapter, FLARE_EID, flareOft);
        console2.log("[+] Peer configured successfully");
        console2.log("====================================================");
    }

    function setEnforcedOptionsOnFlare(uint256 env) public {
        _setEnforcedOptionsOnFlareWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnFlare(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnFlareWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == FLARE_CHAIN_ID, "Must run on Flare");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on Flare ======");
        console2.log("UpOFT:", contracts.oftFlare);
        console2.log("Destination: Ethereum (EID:", ETH_EID, ")");

        if (contracts.oftFlare.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.oftFlare, ETH_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("================================================");
    }

    function setEnforcedOptionsOnEthereumForFlare(uint256 env) public {
        _setEnforcedOptionsOnEthereumForFlareWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnEthereumForFlare(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnEthereumForFlareWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnEthereumForFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on Ethereum for Flare ======");
        console2.log("UpOFTAdapter:", contracts.adapter);
        console2.log("Destination: Flare (EID:", FLARE_EID, ")");

        if (contracts.adapter.code.length == 0) {
            console2.log("[!] UpOFTAdapter not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.adapter, FLARE_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("=============================================================");
    }

    function configureLibrariesOnFlare(uint256 env) public {
        _configureLibrariesOnFlareWithBroadcast(env, "");
    }

    function configureLibrariesOnFlare(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnFlareWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == FLARE_CHAIN_ID, "Must run on Flare");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on Flare ======");
        console2.log("UpOFT:", contracts.oftFlare);
        console2.log("SendLib:", SEND_LIB_FLARE);
        console2.log("ReceiveLib:", RECEIVE_LIB_FLARE);
        console2.log("DVN (LZ Labs):", DVN_LZ_FLARE);
        console2.log("Executor:", EXECUTOR_FLARE);

        if (contracts.oftFlare.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping library configuration");
            return;
        }

        _setLibraries({
            oapp: contracts.oftFlare,
            dstEid: ETH_EID,
            srcEid: ETH_EID,
            sendLib: SEND_LIB_FLARE,
            receiveLib: RECEIVE_LIB_FLARE,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfig({
            oapp: contracts.oftFlare,
            remoteEid: ETH_EID,
            sendLib: SEND_LIB_FLARE,
            uln: ulnFlareToEth,
            exec: execFlareToEth
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfig({
            oapp: contracts.oftFlare,
            remoteEid: ETH_EID,
            receiveLib: RECEIVE_LIB_FLARE,
            uln: ulnFlareReceiveFromEth
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("=============================================");
    }

    function configureLibrariesOnEthereumForFlare(uint256 env) public {
        _configureLibrariesOnEthereumForFlareWithBroadcast(env, "");
    }

    function configureLibrariesOnEthereumForFlare(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnEthereumForFlareWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnEthereumForFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on Ethereum for Flare ======");
        console2.log("UpOFTAdapter:", contracts.adapter);
        console2.log("SendLib:", SEND_LIB_ETH);
        console2.log("ReceiveLib:", RECEIVE_LIB_ETH);
        console2.log("DVN (LZ Labs):", DVN1_ETH);
        console2.log("Executor:", EXECUTOR_ETH);

        if (contracts.adapter.code.length == 0) {
            console2.log("[!] UpOFTAdapter not deployed yet, skipping library configuration");
            return;
        }

        _setLibraries({
            oapp: contracts.adapter,
            dstEid: FLARE_EID,
            srcEid: FLARE_EID,
            sendLib: SEND_LIB_ETH,
            receiveLib: RECEIVE_LIB_ETH,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfig({
            oapp: contracts.adapter,
            remoteEid: FLARE_EID,
            sendLib: SEND_LIB_ETH,
            uln: ulnEthToFlare,
            exec: execEthToFlare
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfig({
            oapp: contracts.adapter,
            remoteEid: FLARE_EID,
            receiveLib: RECEIVE_LIB_ETH,
            uln: ulnEthReceiveFromFlare
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("=========================================================");
    }

    // ============ Flare <-> Base Functions ============

    function configurePeerOnFlareForBase(uint256 env) public {
        _configurePeerOnFlareForBaseWithBroadcast(env, "");
    }

    function configurePeerOnFlareForBase(uint256 env, string memory saltNamespace) public {
        _configurePeerOnFlareForBaseWithBroadcast(env, saltNamespace);
    }

    function _configurePeerOnFlareForBaseWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == FLARE_CHAIN_ID, "Must run on Flare");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Peer on Flare for Base ======");
        console2.log("UpOFT:", contracts.oftFlare);
        console2.log("Peer (Base UpOFT):", contracts.oft);

        if (contracts.oftFlare.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.oftFlare, BASE_EID, contracts.oft);
        console2.log("[+] Peer configured successfully");
        console2.log("================================================");
    }

    function configurePeerOnBaseForFlare(uint256 env) public {
        _configurePeerOnBaseForFlareWithBroadcast(env, "", address(0));
    }

    function configurePeerOnBaseForFlare(uint256 env, string memory saltNamespace) public {
        _configurePeerOnBaseForFlareWithBroadcast(env, saltNamespace, address(0));
    }

    /// @param flareOft Explicit Flare UpOFT address (use when caller is not the Flare deployer)
    function configurePeerOnBaseForFlare(uint256 env, address flareOft) public {
        _configurePeerOnBaseForFlareWithBroadcast(env, "", flareOft);
    }

    function _configurePeerOnBaseForFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace,
        address flareOftOverride
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");

        OFTContracts memory contracts = _computeAddresses();
        address flareOft = flareOftOverride != address(0) ? flareOftOverride : contracts.oftFlare;

        console2.log("");
        console2.log("====== Configuring Peer on Base for Flare ======");
        console2.log("UpOFT:", contracts.oft);
        console2.log("Peer (Flare UpOFT):", flareOft);

        if (contracts.oft.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.oft, FLARE_EID, flareOft);
        console2.log("[+] Peer configured successfully");
        console2.log("================================================");
    }

    function setEnforcedOptionsOnFlareForBase(uint256 env) public {
        _setEnforcedOptionsOnFlareForBaseWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnFlareForBase(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnFlareForBaseWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnFlareForBaseWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == FLARE_CHAIN_ID, "Must run on Flare");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on Flare for Base ======");
        console2.log("UpOFT:", contracts.oftFlare);
        console2.log("Destination: Base (EID:", BASE_EID, ")");

        if (contracts.oftFlare.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.oftFlare, BASE_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("========================================================");
    }

    function setEnforcedOptionsOnBaseForFlare(uint256 env) public {
        _setEnforcedOptionsOnBaseForFlareWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnBaseForFlare(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnBaseForFlareWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnBaseForFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on Base for Flare ======");
        console2.log("UpOFT:", contracts.oft);
        console2.log("Destination: Flare (EID:", FLARE_EID, ")");

        if (contracts.oft.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.oft, FLARE_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("========================================================");
    }

    function configureLibrariesOnFlareForBase(uint256 env) public {
        _configureLibrariesOnFlareForBaseWithBroadcast(env, "");
    }

    function configureLibrariesOnFlareForBase(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnFlareForBaseWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnFlareForBaseWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == FLARE_CHAIN_ID, "Must run on Flare");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on Flare for Base ======");
        console2.log("UpOFT:", contracts.oftFlare);
        console2.log("SendLib:", SEND_LIB_FLARE);
        console2.log("ReceiveLib:", RECEIVE_LIB_FLARE);
        console2.log("DVN (LZ Labs):", DVN_LZ_FLARE);
        console2.log("Executor:", EXECUTOR_FLARE);

        if (contracts.oftFlare.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping library configuration");
            return;
        }

        _setLibraries({
            oapp: contracts.oftFlare,
            dstEid: BASE_EID,
            srcEid: BASE_EID,
            sendLib: SEND_LIB_FLARE,
            receiveLib: RECEIVE_LIB_FLARE,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfig({
            oapp: contracts.oftFlare,
            remoteEid: BASE_EID,
            sendLib: SEND_LIB_FLARE,
            uln: ulnFlareToBase,
            exec: execFlareToBase
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfig({
            oapp: contracts.oftFlare,
            remoteEid: BASE_EID,
            receiveLib: RECEIVE_LIB_FLARE,
            uln: ulnFlareReceiveFromBase
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("====================================================");
    }

    function configureLibrariesOnBaseForFlare(uint256 env) public {
        _configureLibrariesOnBaseForFlareWithBroadcast(env, "");
    }

    function configureLibrariesOnBaseForFlare(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnBaseForFlareWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnBaseForFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on Base for Flare ======");
        console2.log("UpOFT:", contracts.oft);
        console2.log("SendLib:", SEND_LIB_BASE);
        console2.log("ReceiveLib:", RECEIVE_LIB_BASE);
        console2.log("DVN (LZ Labs):", DVN1_BASE);
        console2.log("Executor:", EXECUTOR_BASE);

        if (contracts.oft.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping library configuration");
            return;
        }

        _setLibraries({
            oapp: contracts.oft,
            dstEid: FLARE_EID,
            srcEid: FLARE_EID,
            sendLib: SEND_LIB_BASE,
            receiveLib: RECEIVE_LIB_BASE,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfig({
            oapp: contracts.oft,
            remoteEid: FLARE_EID,
            sendLib: SEND_LIB_BASE,
            uln: ulnBaseToFlare,
            exec: execBaseToFlare
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfig({
            oapp: contracts.oft,
            remoteEid: FLARE_EID,
            receiveLib: RECEIVE_LIB_BASE,
            uln: ulnBaseReceiveFromFlare
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("====================================================");
    }

    // ============ Flare <-> HyperEVM Functions ============

    function configurePeerOnFlareForHyperEVM(uint256 env) public {
        _configurePeerOnFlareForHyperEVMWithBroadcast(env, "");
    }

    function configurePeerOnFlareForHyperEVM(uint256 env, string memory saltNamespace) public {
        _configurePeerOnFlareForHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _configurePeerOnFlareForHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == FLARE_CHAIN_ID, "Must run on Flare");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Peer on Flare for HyperEVM ======");
        console2.log("UpOFT:", contracts.oftFlare);
        console2.log("Peer (HyperEVM UpOFT):", contracts.oftHyperEVM);

        if (contracts.oftFlare.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.oftFlare, HYPEREVM_EID, contracts.oftHyperEVM);
        console2.log("[+] Peer configured successfully");
        console2.log("====================================================");
    }

    function configurePeerOnHyperEVMForFlare(uint256 env) public {
        _configurePeerOnHyperEVMForFlareWithBroadcast(env, "", address(0));
    }

    function configurePeerOnHyperEVMForFlare(uint256 env, string memory saltNamespace) public {
        _configurePeerOnHyperEVMForFlareWithBroadcast(env, saltNamespace, address(0));
    }

    /// @param flareOft Explicit Flare UpOFT address (use when caller is not the Flare deployer)
    function configurePeerOnHyperEVMForFlare(uint256 env, address flareOft) public {
        _configurePeerOnHyperEVMForFlareWithBroadcast(env, "", flareOft);
    }

    function _configurePeerOnHyperEVMForFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace,
        address flareOftOverride
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == HYPEREVM_CHAIN_ID, "Must run on HyperEVM");

        OFTContracts memory contracts = _computeAddresses();
        address flareOft = flareOftOverride != address(0) ? flareOftOverride : contracts.oftFlare;

        console2.log("");
        console2.log("====== Configuring Peer on HyperEVM for Flare ======");
        console2.log("UpOFT:", contracts.oftHyperEVM);
        console2.log("Peer (Flare UpOFT):", flareOft);

        if (contracts.oftHyperEVM.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping peer configuration");
            return;
        }
        _setPeer(contracts.oftHyperEVM, FLARE_EID, flareOft);
        console2.log("[+] Peer configured successfully");
        console2.log("====================================================");
    }

    function setEnforcedOptionsOnFlareForHyperEVM(uint256 env) public {
        _setEnforcedOptionsOnFlareForHyperEVMWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnFlareForHyperEVM(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnFlareForHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnFlareForHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == FLARE_CHAIN_ID, "Must run on Flare");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on Flare for HyperEVM ======");
        console2.log("UpOFT:", contracts.oftFlare);
        console2.log("Destination: HyperEVM (EID:", HYPEREVM_EID, ")");

        if (contracts.oftFlare.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.oftFlare, HYPEREVM_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("=============================================================");
    }

    function setEnforcedOptionsOnHyperEVMForFlare(uint256 env) public {
        _setEnforcedOptionsOnHyperEVMForFlareWithBroadcast(env, "");
    }

    function setEnforcedOptionsOnHyperEVMForFlare(uint256 env, string memory saltNamespace) public {
        _setEnforcedOptionsOnHyperEVMForFlareWithBroadcast(env, saltNamespace);
    }

    function _setEnforcedOptionsOnHyperEVMForFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == HYPEREVM_CHAIN_ID, "Must run on HyperEVM");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Setting Enforced Options on HyperEVM for Flare ======");
        console2.log("UpOFT:", contracts.oftHyperEVM);
        console2.log("Destination: Flare (EID:", FLARE_EID, ")");

        if (contracts.oftHyperEVM.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping enforced options");
            return;
        }
        _setEnforcedOptions(contracts.oftHyperEVM, FLARE_EID);
        console2.log("[+] Enforced options set successfully");
        console2.log("=============================================================");
    }

    function configureLibrariesOnFlareForHyperEVM(uint256 env) public {
        _configureLibrariesOnFlareForHyperEVMWithBroadcast(env, "");
    }

    function configureLibrariesOnFlareForHyperEVM(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnFlareForHyperEVMWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnFlareForHyperEVMWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == FLARE_CHAIN_ID, "Must run on Flare");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on Flare for HyperEVM ======");
        console2.log("UpOFT:", contracts.oftFlare);
        console2.log("SendLib:", SEND_LIB_FLARE);
        console2.log("ReceiveLib:", RECEIVE_LIB_FLARE);
        console2.log("DVN (LZ Labs):", DVN_LZ_FLARE);
        console2.log("Executor:", EXECUTOR_FLARE);

        if (contracts.oftFlare.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping library configuration");
            return;
        }

        _setLibraries({
            oapp: contracts.oftFlare,
            dstEid: HYPEREVM_EID,
            srcEid: HYPEREVM_EID,
            sendLib: SEND_LIB_FLARE,
            receiveLib: RECEIVE_LIB_FLARE,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfig({
            oapp: contracts.oftFlare,
            remoteEid: HYPEREVM_EID,
            sendLib: SEND_LIB_FLARE,
            uln: ulnFlareToHyperEVM,
            exec: execFlareToHyperEVM
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfig({
            oapp: contracts.oftFlare,
            remoteEid: HYPEREVM_EID,
            receiveLib: RECEIVE_LIB_FLARE,
            uln: ulnFlareReceiveFromHyperEVM
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("=========================================================");
    }

    function configureLibrariesOnHyperEVMForFlare(uint256 env) public {
        _configureLibrariesOnHyperEVMForFlareWithBroadcast(env, "");
    }

    function configureLibrariesOnHyperEVMForFlare(uint256 env, string memory saltNamespace) public {
        _configureLibrariesOnHyperEVMForFlareWithBroadcast(env, saltNamespace);
    }

    function _configureLibrariesOnHyperEVMForFlareWithBroadcast(
        uint256 env,
        string memory saltNamespace
    )
        internal
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        require(block.chainid == HYPEREVM_CHAIN_ID, "Must run on HyperEVM");

        OFTContracts memory contracts = _computeAddresses();

        console2.log("");
        console2.log("====== Configuring Libraries on HyperEVM for Flare ======");
        console2.log("UpOFT:", contracts.oftHyperEVM);
        console2.log("SendLib:", SEND_LIB_HYPEREVM);
        console2.log("ReceiveLib:", RECEIVE_LIB_HYPEREVM);
        console2.log("DVN (LZ Labs):", DVN_LZ_HYPEREVM);
        console2.log("Executor:", EXECUTOR_HYPEREVM);

        if (contracts.oftHyperEVM.code.length == 0) {
            console2.log("[!] UpOFT not deployed yet, skipping library configuration");
            return;
        }

        _setLibrariesHyperEVM({
            oapp: contracts.oftHyperEVM,
            dstEid: FLARE_EID,
            srcEid: FLARE_EID,
            sendLib: SEND_LIB_HYPEREVM,
            receiveLib: RECEIVE_LIB_HYPEREVM,
            gracePeriod: GRACE_PERIOD
        });
        console2.log("[+] Send/Receive libraries set");

        _setSendConfigHyperEVM({
            oapp: contracts.oftHyperEVM,
            remoteEid: FLARE_EID,
            sendLib: SEND_LIB_HYPEREVM,
            uln: ulnHyperEVMToFlare,
            exec: execHyperEVMToFlare
        });
        console2.log("[+] Send config (ULN + Executor) set");

        _setReceiveConfigHyperEVM({
            oapp: contracts.oftHyperEVM,
            remoteEid: FLARE_EID,
            receiveLib: RECEIVE_LIB_HYPEREVM,
            uln: ulnHyperEVMReceiveFromFlare
        });
        console2.log("[+] Receive config (ULN) set");

        console2.log("=========================================================");
    }

    function _computeAddresses() internal returns (OFTContracts memory contracts) {
        return _computeAddresses(msg.sender);
    }

    function _computeAddresses(address owner) internal returns (OFTContracts memory contracts) {
        bytes memory adapterBytecode =
            abi.encodePacked(type(UpOFTAdapter).creationCode, abi.encode(UP_TOKEN, LZ_ENDPOINT, owner));
        contracts.adapter = DeterministicDeployerLib.computeAddress(adapterBytecode, _getSalt("UpOFTAdapter"));

        bytes memory oftBytecode = abi.encodePacked(type(UpOFT).creationCode, abi.encode(LZ_ENDPOINT, owner));
        contracts.oft = DeterministicDeployerLib.computeAddress(oftBytecode, _getSalt("UpOFT"));

        bytes memory oftHyperEVMBytecode =
            abi.encodePacked(type(UpOFT).creationCode, abi.encode(LZ_ENDPOINT_HYPEREVM, owner));
        contracts.oftHyperEVM = DeterministicDeployerLib.computeAddress(oftHyperEVMBytecode, _getSalt("UpOFT"));

        // Flare uses standard LZ_ENDPOINT (same as Base), so needs a different salt
        bytes memory oftFlareBytecode =
            abi.encodePacked(type(UpOFT).creationCode, abi.encode(LZ_ENDPOINT, owner));
        contracts.oftFlare = DeterministicDeployerLib.computeAddress(oftFlareBytecode, _getSalt("UpOFTFlare"));
    }

    function _deployAdapter(address owner) internal returns (address) {
        bytes32 salt = _getSalt("UpOFTAdapter");
        bytes memory bytecode =
            abi.encodePacked(type(UpOFTAdapter).creationCode, abi.encode(UP_TOKEN, LZ_ENDPOINT, owner));

        address predicted = DeterministicDeployerLib.computeAddress(bytecode, salt);

        if (predicted.code.length > 0) {
            console2.log("[!] UpOFTAdapter already deployed, skipping...");
            return predicted;
        }

        address deployed = DeterministicDeployerLib.deploy(bytecode, salt);
        require(deployed == predicted, "Address mismatch");
        require(deployed.code.length > 0, "Deployment failed");

        return deployed;
    }

    function _deployOFT(address owner) internal returns (address) {
        bytes32 salt = _getSalt("UpOFT");
        bytes memory bytecode = abi.encodePacked(type(UpOFT).creationCode, abi.encode(LZ_ENDPOINT, owner));

        address predicted = DeterministicDeployerLib.computeAddress(bytecode, salt);

        if (predicted.code.length > 0) {
            console2.log("[!] UpOFT already deployed, skipping...");
            return predicted;
        }

        address deployed = DeterministicDeployerLib.deploy(bytecode, salt);
        require(deployed == predicted, "Address mismatch");
        require(deployed.code.length > 0, "Deployment failed");

        return deployed;
    }

    function _deployOFTHyperEVM(address owner) internal returns (address) {
        bytes32 salt = _getSalt("UpOFT");
        bytes memory bytecode = abi.encodePacked(type(UpOFT).creationCode, abi.encode(LZ_ENDPOINT_HYPEREVM, owner));

        address predicted = DeterministicDeployerLib.computeAddress(bytecode, salt);

        if (predicted.code.length > 0) {
            console2.log("[!] UpOFT HyperEVM already deployed, skipping...");
            return predicted;
        }

        address deployed = DeterministicDeployerLib.deploy(bytecode, salt);
        require(deployed == predicted, "Address mismatch");
        require(deployed.code.length > 0, "Deployment failed");

        return deployed;
    }

    function _deployOFTFlare(address owner) internal returns (address) {
        // Flare uses standard LZ_ENDPOINT but different salt to get unique address
        bytes32 salt = _getSalt("UpOFTFlare");
        bytes memory bytecode = abi.encodePacked(type(UpOFT).creationCode, abi.encode(LZ_ENDPOINT, owner));

        address predicted = DeterministicDeployerLib.computeAddress(bytecode, salt);

        if (predicted.code.length > 0) {
            console2.log("[!] UpOFT Flare already deployed, skipping...");
            return predicted;
        }

        address deployed = DeterministicDeployerLib.deploy(bytecode, salt);
        require(deployed == predicted, "Address mismatch");
        require(deployed.code.length > 0, "Deployment failed");

        return deployed;
    }

    function _setPeer(address oapp, uint32 peerEid, address peerAddress) internal {
        bytes32 peerBytes32 = bytes32(uint256(uint160(peerAddress)));

        if (oapp.code.length > 0) {
            bytes32 currentPeer = IOAppCore(oapp).peers(peerEid);
            if (currentPeer == peerBytes32) {
                console2.log("[!] Peer already set, skipping...");
                return;
            }
        }

        IOAppCore(oapp).setPeer(peerEid, peerBytes32);
    }

    function _setEnforcedOptions(address oapp, uint32 dstEid) internal {
        bytes memory sendOptions = OptionsBuilder.newOptions().addExecutorLzReceiveOption(GAS_LIMIT, 0);

        bytes memory sendAndCallOptions = OptionsBuilder.newOptions().addExecutorLzReceiveOption(GAS_LIMIT, 0)
            .addExecutorLzComposeOption(0, COMPOSE_GAS_LIMIT, 0);

        EnforcedOptionParam[] memory enforcedOptions = new EnforcedOptionParam[](2);
        enforcedOptions[0] = EnforcedOptionParam({ eid: dstEid, msgType: SEND, options: sendOptions });
        enforcedOptions[1] = EnforcedOptionParam({ eid: dstEid, msgType: SEND_AND_CALL, options: sendAndCallOptions });

        IOAppOptionsType3(oapp).setEnforcedOptions(enforcedOptions);
    }

    function _setLibraries(
        address oapp,
        uint32 dstEid,
        uint32 srcEid,
        address sendLib,
        address receiveLib,
        uint32 gracePeriod
    ) internal {
        // outbound messages to dstEid use sendLib
        ILayerZeroEndpointV2(LZ_ENDPOINT).setSendLibrary(oapp, dstEid, sendLib);

        // inbound messages from srcEid use receiveLib
        ILayerZeroEndpointV2(LZ_ENDPOINT).setReceiveLibrary(oapp, srcEid, receiveLib, gracePeriod);
    }

    function _setSendConfig(
        address oapp,
        uint32 remoteEid,
        address sendLib,
        UlnConfig memory uln,
        ExecutorConfig memory exec
    ) internal {
        SetConfigParam[] memory params = new SetConfigParam[](2);
        params[0] = SetConfigParam(remoteEid, EXECUTOR_CONFIG_TYPE, abi.encode(exec));
        params[1] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));

        ILayerZeroEndpointV2(LZ_ENDPOINT).setConfig(oapp, sendLib, params);
    }

    function _setReceiveConfig(
        address oapp,
        uint32 remoteEid,
        address receiveLib,
        UlnConfig memory uln
    ) internal {
        SetConfigParam[] memory params = new SetConfigParam[](1);
        params[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));

        ILayerZeroEndpointV2(LZ_ENDPOINT).setConfig(oapp, receiveLib, params);
    }

    // HyperEVM-specific library functions (use LZ_ENDPOINT_HYPEREVM)
    function _setLibrariesHyperEVM(
        address oapp,
        uint32 dstEid,
        uint32 srcEid,
        address sendLib,
        address receiveLib,
        uint32 gracePeriod
    ) internal {
        // outbound messages to dstEid use sendLib
        ILayerZeroEndpointV2(LZ_ENDPOINT_HYPEREVM).setSendLibrary(oapp, dstEid, sendLib);

        // inbound messages from srcEid use receiveLib
        ILayerZeroEndpointV2(LZ_ENDPOINT_HYPEREVM).setReceiveLibrary(oapp, srcEid, receiveLib, gracePeriod);
    }

    function _setSendConfigHyperEVM(
        address oapp,
        uint32 remoteEid,
        address sendLib,
        UlnConfig memory uln,
        ExecutorConfig memory exec
    ) internal {
        SetConfigParam[] memory params = new SetConfigParam[](2);
        params[0] = SetConfigParam(remoteEid, EXECUTOR_CONFIG_TYPE, abi.encode(exec));
        params[1] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));

        ILayerZeroEndpointV2(LZ_ENDPOINT_HYPEREVM).setConfig(oapp, sendLib, params);
    }

    function _setReceiveConfigHyperEVM(
        address oapp,
        uint32 remoteEid,
        address receiveLib,
        UlnConfig memory uln
    ) internal {
        SetConfigParam[] memory params = new SetConfigParam[](1);
        params[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));

        ILayerZeroEndpointV2(LZ_ENDPOINT_HYPEREVM).setConfig(oapp, receiveLib, params);
    }

    function _getSalt(string memory name) internal view returns (bytes32) {
        return keccak256(abi.encodePacked("SuperformV2", SALT_NAMESPACE, name, "v2.0"));
    }

    // ============ Export Functions ============

    mapping(uint64 chainId => string contracts) private exportedContracts;
    mapping(uint64 chainId => uint256 count) private contractCount;

    function _exportContract(string memory contractName, address addr, uint64 chainId) internal {
        contractCount[chainId]++;
        string memory objectKey = string(abi.encodePacked("UP_OFT_EXPORTS_", vm.toString(uint256(chainId))));
        exportedContracts[chainId] = vm.serializeAddress(objectKey, contractName, addr);
    }

    function _writeExportedContracts(uint64 chainId, string memory envName) internal {
        if (contractCount[chainId] == 0) return;

        string memory root = vm.projectRoot();
        string memory chainOutputFolder =
            string(abi.encodePacked("/script/output/", envName, "/", vm.toString(uint256(chainId)), "/"));

        // Create directory if it doesn't exist
        vm.createDir(string(abi.encodePacked(root, chainOutputFolder)), true);

        string memory chainName = _getChainName(chainId);
        string memory outputPath = string(abi.encodePacked(root, chainOutputFolder, chainName, "-latest.json"));

        string[] memory contractNames = vm.parseJsonKeys(exportedContracts[chainId], "$");
        for (uint256 i = 0; i < contractNames.length; i++) {
            string memory jsonPath = string(abi.encodePacked(".", contractNames[i]));
            address contractAddress = vm.parseJsonAddress(exportedContracts[chainId], jsonPath);
            vm.writeJson(vm.toString(contractAddress), outputPath, jsonPath);
        }

        console2.log("Exported", contractCount[chainId], "contracts to:", outputPath);
    }

    function _getChainName(uint64 chainId) internal pure returns (string memory) {
        if (chainId == MAINNET_CHAIN_ID) return "Ethereum";
        if (chainId == BASE_CHAIN_ID) return "Base";
        if (chainId == HYPEREVM_CHAIN_ID) return "HyperEVM";
        if (chainId == FLARE_CHAIN_ID) return "Flare";
        revert("UNSUPPORTED_CHAIN");
    }

    function _getEnvName(uint256 env) internal pure returns (string memory) {
        if (env == 0) return "prod";
        if (env == 2) return "staging";
        return "local";
    }

    /// @notice Export deployed contract addresses to JSON files
    /// @dev Call this after deployment to write addresses to script/output/{env}/{chainId}/{ChainName}-latest.json
    function exportAddresses(uint256 env) public {
        _exportAddresses(env, "");
    }

    function exportAddresses(uint256 env, string memory saltNamespace) public {
        _exportAddresses(env, saltNamespace);
    }

    function _exportAddresses(uint256 env, string memory saltNamespace) internal {
        _setConfiguration(env, saltNamespace);

        address owner = msg.sender;
        if (env == 1) {
            (owner,) = deriveRememberKey(MNEMONIC, 0);
        }

        OFTContracts memory contracts = _computeAddresses(owner);
        string memory envName = _getEnvName(env);

        console2.log("");
        console2.log("====== Exporting UP OFT Addresses ======");
        console2.log("Environment:", envName);
        console2.log("Owner:", owner);

        // Export Ethereum contracts
        _exportContract("UpOFTAdapter", contracts.adapter, MAINNET_CHAIN_ID);
        _writeExportedContracts(MAINNET_CHAIN_ID, envName);

        // Reset for Base
        contractCount[MAINNET_CHAIN_ID] = 0;

        // Export Base contracts
        _exportContract("UpOFT", contracts.oft, BASE_CHAIN_ID);
        _writeExportedContracts(BASE_CHAIN_ID, envName);

        // Reset for HyperEVM
        contractCount[BASE_CHAIN_ID] = 0;

        // Export HyperEVM contracts
        _exportContract("UpOFT", contracts.oftHyperEVM, HYPEREVM_CHAIN_ID);
        _writeExportedContracts(HYPEREVM_CHAIN_ID, envName);

        // Reset for Flare
        contractCount[HYPEREVM_CHAIN_ID] = 0;

        // Export Flare contracts
        _exportContract("UpOFT", contracts.oftFlare, FLARE_CHAIN_ID);
        _writeExportedContracts(FLARE_CHAIN_ID, envName);

        console2.log("");
        console2.log("====== Export Complete ======");
        console2.log("UpOFTAdapter (Ethereum):", contracts.adapter);
        console2.log("UpOFT (Base):", contracts.oft);
        console2.log("UpOFT (HyperEVM):", contracts.oftHyperEVM);
        console2.log("UpOFT (Flare):", contracts.oftFlare);
    }
}

```

### ./script/DeployV2Base.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

// external
import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

// Superform
import { DeterministicDeployerLib } from "lib/v2-core/src/vendor/nexus/DeterministicDeployerLib.sol";
import { ConfigBase } from "./utils/ConfigBase.sol";

abstract contract DeployV2Base is Script, ConfigBase {
    mapping(uint64 chainId => mapping(string contractName => address contractAddress)) public contractAddresses;

    // Deployed and total counters for checking
    uint256 internal deployed;
    uint256 internal total;

    // Bytecode directories - environment specific
    string internal constant BYTECODE_DIRECTORY = "script/locked-bytecode/";
    string internal constant BYTECODE_DEV_DIRECTORY = "script/locked-bytecode-dev/";

    // Contract deployment status tracking
    struct ContractStatus {
        bool isDeployed;
        address contractAddress;
        string contractName;
    }

    mapping(uint64 => mapping(string => ContractStatus)) internal contractDeploymentStatus;
    mapping(uint64 => string[]) internal allContractNames;

    modifier broadcast(uint256 env) {
        if (env == 1) {
            (address deployer,) = deriveRememberKey(MNEMONIC, 0);
            console2.log("Deployer: ", deployer);
            vm.startBroadcast(deployer);
            _;
            vm.stopBroadcast();
        } else {
            // For production and staging, use --account flag (msg.sender will be set by foundry)
            // The --account flag automatically sets up the signer
            console2.log("Broadcast msg.sender:", msg.sender);
            vm.startBroadcast();
            _;
            vm.stopBroadcast();
        }
    }

    /*//////////////////////////////////////////////////////////////
                          ENV VALIDATION
    //////////////////////////////////////////////////////////////*/

    /// @notice Validate environment and branchName combination
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param branchName Branch name (required for vnet)
    function _validateEnvAndBranchName(uint256 env, string calldata branchName) internal pure {
        require(env == 0 || env == 1 || env == 2, "INVALID_ENV");
        if (env == 1) {
            require(bytes(branchName).length > 0, "BRANCH_NAME_REQUIRED_FOR_VNET");
        }
    }

    function _getContract(uint64 chainId, string memory contractName) internal view returns (address) {
        return contractAddresses[chainId][contractName];
    }

    /// @notice Deploy a contract using DeterministicDeployerLib - Nexus style
    /// @param contractName Name of the contract for logging
    /// @param chainId Chain ID for tracking
    /// @param salt Salt for deterministic deployment
    /// @param creationCode Bytecode with constructor args
    /// @return deployedAddr Address of the deployed contract
    function __deployContract(
        string memory contractName,
        uint64 chainId,
        bytes32 salt,
        bytes memory creationCode
    )
        internal
        returns (address deployedAddr)
    {
        // Predict address first
        address predictedAddr = DeterministicDeployerLib.computeAddress(creationCode, salt);

        // Check if already deployed BEFORE logging "Deploying"
        if (predictedAddr.code.length > 0) {
            console2.log("[=] %s already deployed at:", contractName, predictedAddr);
            console2.log("      skipping...");
            contractAddresses[chainId][contractName] = predictedAddr;
            _exportContract(contractName, predictedAddr, chainId);
            return predictedAddr;
        }

        console2.log("[!] Deploying %s...", contractName);

        // Deploy using DeterministicDeployerLib
        deployedAddr = DeterministicDeployerLib.deploy(creationCode, salt);

        // Verify deployment
        require(deployedAddr == predictedAddr, "Address mismatch after deployment");
        require(deployedAddr.code.length > 0, "Deployment failed - no code");

        console2.log("  [+] %s deployed at:", contractName, deployedAddr);
        contractAddresses[chainId][contractName] = deployedAddr;
        _exportContract(contractName, deployedAddr, chainId);

        // Save deployment status
        _saveContractStatus(chainId, contractName, true, deployedAddr);

        return deployedAddr;
    }

    /// @notice Deploy a contract only if it's not already deployed
    /// @param contractName Name of the contract for logging
    /// @param chainId Chain ID for tracking
    /// @param salt Salt for deterministic deployment
    /// @param creationCode Bytecode with constructor args
    /// @return deployedAddr Address of the deployed or existing contract
    function __deployContractIfNeeded(
        string memory contractName,
        uint64 chainId,
        bytes32 salt,
        bytes memory creationCode
    )
        internal
        returns (address deployedAddr)
    {
        // Check if contract is already deployed
        if (_isContractDeployed(chainId, contractName)) {
            ContractStatus memory status = _getContractStatus(chainId, contractName);
            console2.log("[!] %s already deployed, skipping...", contractName);
            console2.log("      at:", status.contractAddress);
            contractAddresses[chainId][contractName] = status.contractAddress;
            _exportContract(contractName, status.contractAddress, chainId);
            return status.contractAddress;
        }

        // Deploy the contract if not already deployed
        return __deployContract(contractName, chainId, salt, creationCode);
    }

    /// @notice Check if a contract is deployed using bytecode from locked artifacts
    /// @param contractName Name of the contract
    /// @param salt Salt used for deployment
    /// @param args Constructor arguments (empty if none)
    /// @param env Environment (0 = prod uses locked-bytecode, 1/2 = dev/staging uses locked-bytecode-dev)
    /// @return isDeployed Whether the contract is deployed
    /// @return contractAddr Address of the contract
    function __checkContract(
        string memory contractName,
        bytes32 salt,
        bytes memory args,
        uint256 env
    )
        internal
        returns (bool isDeployed, address contractAddr)
    {
        return __checkContractOnChain(contractName, salt, args, uint64(block.chainid), env);
    }

    /// @notice Check if a contract is deployed on a specific chain
    /// @param contractName Name of the contract
    /// @param salt Salt used for deployment
    /// @param args Constructor arguments (empty if none)
    /// @param chainId Chain ID to check
    /// @param env Environment (0 = prod uses locked-bytecode, 1/2 = dev/staging uses locked-bytecode-dev)
    /// @return isDeployed Whether the contract is deployed
    /// @return contractAddr Address of the contract
    function __checkContractOnChain(
        string memory contractName,
        bytes32 salt,
        bytes memory args,
        uint64 chainId,
        uint256 env
    )
        internal
        returns (bool isDeployed, address contractAddr)
    {
        // First check if bytecode exists
        if (!__checkBytecodeExists(contractName, env)) {
            // If bytecode doesn't exist, log it and track as skipped
            console2.log(
                string(abi.encodePacked(contractName, " Addr: ")),
                "SKIPPED - Bytecode not found",
                " || >> Code Size: ",
                0
            );
            console2.log("");

            // Track this as a skipped contract in the deployment status
            _saveContractStatus(chainId, contractName, false, address(0));
            return (false, address(0));
        }

        // Get bytecode from environment-specific artifacts
        string memory artifactPath = __getBytecodeArtifactPath(contractName, env);
        bytes memory bytecode = vm.getCode(artifactPath);

        // Compute address
        contractAddr = DeterministicDeployerLib.computeAddress(bytecode, args, salt);

        // Check if deployed using assembly (Nexus style)
        uint256 codeSize = contractAddr.code.length;

        isDeployed = codeSize > 0;

        // Store deployment status
        _saveContractStatus(chainId, contractName, isDeployed, contractAddr);

        // Update counters
        if (isDeployed) {
            deployed++;
        }
        total++;

        // Log status
        console2.log(string(abi.encodePacked(contractName, " Addr: ")), contractAddr, " || >> Code Size: ", codeSize);
        console2.log("");
    }

    /// @notice Get bytecode path based on environment
    /// @param contractName Name of the contract
    /// @param env Environment (0 = prod uses locked-bytecode, 1/2 = dev/staging uses locked-bytecode-dev)
    /// @return artifactPath Path to the contract artifact
    function __getBytecodeArtifactPath(string memory contractName, uint256 env) internal pure returns (string memory) {
        // env 0 = production (locked-bytecode)
        // env 1 = vnet/dev (locked-bytecode-dev)
        // env 2 = staging (locked-bytecode-dev)
        if (env == 0) {
            return string(abi.encodePacked(BYTECODE_DIRECTORY, contractName, ".json"));
        } else {
            return string(abi.encodePacked(BYTECODE_DEV_DIRECTORY, contractName, ".json"));
        }
    }

    /// @notice Get bytecode from environment-specific artifacts
    /// @param contractName Name of the contract
    /// @param env Environment (0 = prod uses locked-bytecode, 1/2 = dev/staging uses locked-bytecode-dev)
    /// @return bytecode Contract bytecode (empty if not found)
    function __getBytecode(string memory contractName, uint256 env) internal view returns (bytes memory) {
        // Check if bytecode exists first to avoid revert
        if (!__checkBytecodeExists(contractName, env)) {
            // Return empty bytes if bytecode doesn't exist
            // Caller should handle this case appropriately
            return "";
        }
        string memory artifactPath = __getBytecodeArtifactPath(contractName, env);
        return vm.getCode(artifactPath);
    }

    /// @notice Check if bytecode artifact exists for a contract
    /// @param contractName Name of the contract
    /// @param env Environment (0 = prod uses locked-bytecode, 1/2 = dev/staging uses locked-bytecode-dev)
    /// @return exists Whether the bytecode artifact file exists
    function __checkBytecodeExists(string memory contractName, uint256 env) internal view returns (bool exists) {
        string memory artifactPath = __getBytecodeArtifactPath(contractName, env);

        // Use try/catch to safely check if bytecode artifact exists
        // vm.getCode() will revert if the artifact file doesn't exist
        try vm.getCode(artifactPath) returns (bytes memory) {
            // If we get here, the file exists and contains bytecode
            exists = true;
        } catch {
            // If we get here, the file doesn't exist or is invalid
            exists = false;
        }
    }

    /// @notice Compute the deterministic address of a core contract deployed by core deployment
    /// @param contractName Name of the core contract
    /// @param args Constructor arguments for the core contract
    /// @return contractAddr The computed address
    function __computeCoreContractAddress(
        string memory contractName,
        bytes memory args
    )
        internal
        view
        returns (address contractAddr)
    {
        // Get bytecode from core locked artifacts
        string memory artifactPath =
            string(abi.encodePacked("lib/v2-core/script/locked-bytecode/", contractName, ".json"));
        bytes memory bytecode = vm.getCode(artifactPath);

        // Use the same salt generation pattern as core
        bytes32 salt = keccak256(abi.encodePacked("SuperformV2", SALT_NAMESPACE, contractName, "v2.0"));

        // Compute address
        contractAddr = DeterministicDeployerLib.computeAddress(bytecode, args, salt);
    }

    /// @notice Compute the deterministic address of a core contract deployed by core deployment with specific salt
    /// @param contractName Name of the core contract
    /// @param args Constructor arguments for the core contract
    /// @param coreSaltNamespace The salt namespace used for core deployment
    /// @return contractAddr The computed address
    function __computeCoreContractAddressWithSalt(
        string memory contractName,
        bytes memory args,
        string memory coreSaltNamespace
    )
        internal
        view
        returns (address contractAddr)
    {
        // Get bytecode from core locked artifacts
        string memory artifactPath =
            string(abi.encodePacked("lib/v2-core/script/locked-bytecode/", contractName, ".json"));
        bytes memory bytecode = vm.getCode(artifactPath);

        // Use the specific core salt generation pattern (convert string to bytes to match v2-core)
        bytes32 salt = keccak256(abi.encodePacked("SuperformV2", bytes(coreSaltNamespace), contractName, "v2.0"));

        // Compute address
        contractAddr = DeterministicDeployerLib.computeAddress(bytecode, args, salt);
    }

    /// @notice Save contract deployment status
    /// @param chainId Chain ID
    /// @param contractName Name of the contract
    /// @param isDeployed Whether the contract is deployed
    /// @param contractAddr Address of the contract
    function _saveContractStatus(
        uint64 chainId,
        string memory contractName,
        bool isDeployed,
        address contractAddr
    )
        internal
    {
        // Check if this contract name hasn't been added to the list yet
        bool nameExists = false;
        for (uint256 i = 0; i < allContractNames[chainId].length; i++) {
            if (keccak256(bytes(allContractNames[chainId][i])) == keccak256(bytes(contractName))) {
                nameExists = true;
                break;
            }
        }

        if (!nameExists) {
            allContractNames[chainId].push(contractName);
        }

        contractDeploymentStatus[chainId][contractName] =
            ContractStatus({ isDeployed: isDeployed, contractAddress: contractAddr, contractName: contractName });
    }

    /// @notice Get deployment status for a specific contract
    /// @param chainId Chain ID
    /// @param contractName Name of the contract
    /// @return status Contract deployment status
    function _getContractStatus(
        uint64 chainId,
        string memory contractName
    )
        internal
        view
        returns (ContractStatus memory status)
    {
        return contractDeploymentStatus[chainId][contractName];
    }

    /// @notice Check if a contract is deployed
    /// @param chainId Chain ID
    /// @param contractName Name of the contract
    /// @return isDeployed Whether the contract is deployed
    function _isContractDeployed(uint64 chainId, string memory contractName) internal view returns (bool) {
        return contractDeploymentStatus[chainId][contractName].isDeployed;
    }

    /// @notice Get all contract names for a chain
    /// @param chainId Chain ID
    /// @return contractNames Array of contract names
    function _getAllContractNames(uint64 chainId) internal view returns (string[] memory) {
        return allContractNames[chainId];
    }

    /// @notice Log comprehensive deployment summary showing which contracts are deployed vs missing
    /// @dev This provides a clear overview of deployment status to guide conditional deployment
    /// @param chainId Chain ID
    function _logDeploymentSummary(uint64 chainId) internal view {
        console2.log("");
        console2.log("====== DEPLOYMENT STATUS SUMMARY ======");
        console2.log("Chain ID:", chainId);
        console2.log("");

        string[] memory contractNames = allContractNames[chainId];
        uint256 deployedCount = 0;
        uint256 missingCount = 0;

        // Count deployed and missing contracts
        for (uint256 i = 0; i < contractNames.length; i++) {
            ContractStatus memory status = contractDeploymentStatus[chainId][contractNames[i]];
            if (status.isDeployed) {
                deployedCount++;
            } else {
                missingCount++;
            }
        }

        console2.log("Total Contracts Checked:", contractNames.length);
        console2.log("Already Deployed:", deployedCount);
        console2.log("Missing/Need Deployment:", missingCount);
        console2.log("");

        if (deployedCount > 0) {
            console2.log("=== ALREADY DEPLOYED CONTRACTS ===");
            for (uint256 i = 0; i < contractNames.length; i++) {
                ContractStatus memory status = contractDeploymentStatus[chainId][contractNames[i]];
                if (status.isDeployed) {
                    console2.log("[DEPLOYED]", status.contractName, "at", status.contractAddress);
                }
            }
            console2.log("");
        }

        if (missingCount > 0) {
            console2.log("=== CONTRACTS NEEDING DEPLOYMENT ===");
            for (uint256 i = 0; i < contractNames.length; i++) {
                ContractStatus memory status = contractDeploymentStatus[chainId][contractNames[i]];
                if (!status.isDeployed) {
                    console2.log("[MISSING]", status.contractName, "needs deployment at", status.contractAddress);
                }
            }
            console2.log("");
        }

        console2.log("=========================================");
        console2.log("");
    }

    /// @notice Generate salt using the same pattern as current system
    /// @param name Contract name
    /// @return Salt for deployment
    function __getSalt(string memory name) internal view returns (bytes32) {
        // Use configurable salt namespace for deployment
        // This allows for different salt namespaces for production vs test/vnet deployments
        return keccak256(abi.encodePacked("SuperformV2", SALT_NAMESPACE, name, "v2.0"));
    }

    // Add a mapping to track exported contracts per chain
    mapping(uint64 chainId => string contracts) private exportedContracts;
    mapping(uint64 chainId => uint256 count) private contractCount;

    function _exportContract(string memory contractName, address addr, uint64 chainId) internal {
        // Accumulate contracts for this chain
        contractCount[chainId]++;
        string memory objectKey = string(abi.encodePacked("EXPORTS_", vm.toString(uint256(chainId))));
        exportedContracts[chainId] = vm.serializeAddress(objectKey, contractName, addr);
    }

    function _writeExportedContracts(uint64 chainId) internal {
        if (contractCount[chainId] == 0) return;

        string memory chainName = chainNames[chainId];
        string memory root = vm.projectRoot();
        string memory chainOutputFolder = string(abi.encodePacked("/script/output/"));

        // For local runs, use local directory
        if (!vm.envOr("CI", false)) {
            chainOutputFolder =
                string(abi.encodePacked(chainOutputFolder, "local/", vm.toString(uint256(chainId)), "/"));
        } else {
            // For CI runs, use branch-specific directory
            string memory branchName = vm.envString("GITHUB_REF_NAME");

            chainOutputFolder =
                string(abi.encodePacked(chainOutputFolder, branchName, "/", vm.toString(uint256(chainId)), "/"));
        }

        // Create directory if it doesn't exist
        vm.createDir(string(abi.encodePacked(root, chainOutputFolder)), true);

        // Write to {ChainName}-latest.json
        string memory outputPath = string(abi.encodePacked(root, chainOutputFolder, chainName, "-latest.json"));

        // Merge with existing file if it exists
        string memory finalJson = _mergeWithExistingJson(outputPath, chainId);

        vm.writeJson(finalJson, outputPath);

        console2.log("Exported", contractCount[chainId], "contracts to:", outputPath);
    }

    /// @notice Merge new exports with existing JSON file content
    /// @param filePath Path to the existing JSON file
    /// @param chainId Chain ID for the exports
    /// @return Merged JSON string
    function _mergeWithExistingJson(string memory filePath, uint64 chainId) internal returns (string memory) {
        string memory objectKey = string(abi.encodePacked("MERGED_", vm.toString(uint256(chainId))));
        string memory result;

        // Try to read existing file
        try vm.readFile(filePath) returns (string memory existingContent) {
            if (bytes(existingContent).length > 0) {
                // Parse existing keys and re-serialize them first
                string[] memory keys = vm.parseJsonKeys(existingContent, "$");

                for (uint256 i = 0; i < keys.length; i++) {
                    // Get the address for this key
                    string memory jsonPath = string(abi.encodePacked(".", keys[i]));
                    address existingAddr = vm.parseJsonAddress(existingContent, jsonPath);

                    // Re-serialize existing contract (this adds to the object)
                    result = vm.serializeAddress(objectKey, keys[i], existingAddr);
                }
            }
        } catch {
            // File doesn't exist or can't be read, that's fine
        }

        // Now add all new exports (this may overwrite existing keys with same name)
        // Parse new exports and add them
        string memory newExports = exportedContracts[chainId];
        if (bytes(newExports).length > 0) {
            string[] memory newKeys = vm.parseJsonKeys(newExports, "$");

            for (uint256 i = 0; i < newKeys.length; i++) {
                string memory jsonPath = string(abi.encodePacked(".", newKeys[i]));
                address newAddr = vm.parseJsonAddress(newExports, jsonPath);

                // Serialize (this overwrites any existing entry with same key)
                result = vm.serializeAddress(objectKey, newKeys[i], newAddr);
            }
        }

        // Return the final merged JSON
        // If nothing was serialized, return the original exports
        if (bytes(result).length == 0) {
            return exportedContracts[chainId];
        }
        return result;
    }
}

```

### ./script/DeployV2Periphery.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { ConfigPeriphery } from "./utils/ConfigPeriphery.sol";
import { DeterministicDeployerLib } from "lib/v2-core/src/vendor/nexus/DeterministicDeployerLib.sol";

// Periphery contracts
import { SuperGovernor } from "../src/SuperGovernor.sol";
import { SuperBank } from "../src/SuperBank.sol";
import { FixedPriceOracle } from "../src/oracles/FixedPriceOracle.sol";
import { SuperOracle } from "../src/oracles/SuperOracle.sol";
import { SuperOracleL2 } from "../src/oracles/SuperOracleL2.sol";
import { ISuperOracle } from "../src/interfaces/oracles/ISuperOracle.sol";

import { console2 } from "forge-std/console2.sol";

contract DeployV2Periphery is DeployV2Base, ConfigPeriphery {
    /*//////////////////////////////////////////////////////////////
                              STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    struct PeripheryContracts {
        address superGovernor;
        address superOracle;
        address superBank;
        address superVaultAggregator;
        address ecdsappsOracle;
        address fixedPriceOracle;
        address vaultImpl;
        address strategyImpl;
        address escrowImpl;
    }

    // Core contract addresses needed for periphery deployment
    struct CoreContractAddresses {
        address superLedgerConfiguration;
        address superValidator;
        address superDestinationValidator;
        address superExecutor;
        address superDestinationExecutor;
        address superLedger;
    }

    /// @notice Sets up complete configuration for periphery contracts
    /// @param env Environment (0/2 = production, 1 = test)
    /// @param saltNamespace Salt namespace for deployment (if empty, uses production default)
    function _setConfiguration(uint256 env, string memory saltNamespace) internal {
        // Set base configuration (chain names, common addresses)
        _setBaseConfiguration(env, saltNamespace);

        // Set periphery contract dependencies
        _setPeripheryConfiguration();
    }

    function run(uint256 env, uint64 chainId) public broadcast(env) {
        _setConfiguration(env, "");
        _validateDeployer(env);
        _deployPeriphery(chainId, env);
    }

    function run(uint256 env, uint64 chainId, string memory saltNamespace) public broadcast(env) {
        _setConfiguration(env, saltNamespace);
        _validateDeployer(env);
        _deployPeriphery(chainId, env);
    }

    function run(
        uint256 env,
        uint64 chainId,
        string memory saltNamespace,
        string memory coreSalt
    )
        public
        broadcast(env)
    {
        _setConfiguration(env, saltNamespace);
        _deployPeripheryWithCoreSalt(chainId, env, coreSalt);
    }

    /// @notice Check V2 Periphery contract addresses before deployment
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId The target chain ID
    function runCheck(uint256 env, uint64 chainId) public broadcast(env) {
        _setConfiguration(env, "");
        console2.log("====== V2 Periphery Address Verification ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("");

        // Reset counters
        deployed = 0;
        total = 0;

        _checkPeripheryContracts(chainId, env);

        // Log comprehensive deployment summary
        _logDeploymentSummary(chainId);

        // ===== SUMMARY =====
        console2.log("");
        console2.log("=====> On this chain we have", deployed, "contracts already deployed out of", total);
        console2.log("======================================");
    }

    /// @notice Estimate deployment costs for V2 Periphery contracts
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param chainId The target chain ID
    /// @dev This function estimates gas costs based on bytecode sizes and current gas prices
    function runEstimate(uint256 env, uint64 chainId) public broadcast(env) {
        _setConfiguration(env, "");
        console2.log("====== V2 Periphery Deployment Cost Estimation ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("");

        // Reset counters
        deployed = 0;
        total = 0;

        // First check which contracts need deployment
        _checkPeripheryContracts(chainId, env);

        // Get current gas price
        uint256 gasPrice = tx.gasprice;
        if (gasPrice == 0) {
            // Fallback to a reasonable default if gasprice is not available (simulation mode)
            gasPrice = 30 gwei;
        }

        console2.log("Current Gas Price:", gasPrice / 1 gwei, "gwei");
        console2.log("");

        // Estimate deployment costs for contracts that need deployment
        uint256 totalGasEstimate = 0;
        uint256 contractsNeedingDeployment = 0;

        console2.log("=== Contract Deployment Gas Estimates ===");

        // Check each contract and estimate gas if not deployed
        totalGasEstimate += _estimateContractGas(SUPER_GOVERNOR_KEY, chainId, env);
        totalGasEstimate += _estimateContractGas(ECDSAPPS_ORACLE_KEY, chainId, env);
        totalGasEstimate += _estimateContractGas(FIXED_PRICE_ORACLE_KEY, chainId, env);
        // SuperOracle (mainnet/HyperEVM) or SuperOracleL2 (L2 chains with sequencer uptime feed)
        if (chainId == MAINNET_CHAIN_ID || chainId == HYPEREVM_CHAIN_ID || chainId == FLARE_CHAIN_ID) {
            totalGasEstimate += _estimateContractGas(SUPER_ORACLE_KEY, chainId, env);
        } else {
            totalGasEstimate += _estimateContractGas(SUPER_ORACLE_L2_KEY, chainId, env);
        }
        totalGasEstimate += _estimateContractGas(SUPER_BANK_KEY, chainId, env);
        totalGasEstimate += _estimateContractGas(SUPER_VAULT_KEY, chainId, env);
        totalGasEstimate += _estimateContractGas(SUPER_VAULT_STRATEGY_KEY, chainId, env);
        totalGasEstimate += _estimateContractGas(SUPER_VAULT_ESCROW_KEY, chainId, env);
        totalGasEstimate += _estimateContractGas(SUPER_VAULT_AGGREGATOR_KEY, chainId, env);

        // Count contracts needing deployment
        contractsNeedingDeployment = total - deployed;

        console2.log("");
        console2.log("=== COST SUMMARY ===");
        console2.log("Contracts already deployed:", deployed);
        console2.log("Contracts needing deployment:", contractsNeedingDeployment);
        console2.log("Total estimated gas:", totalGasEstimate);

        uint256 totalCostWei = totalGasEstimate * gasPrice;
        uint256 totalCostGwei = totalCostWei / 1 gwei;
        uint256 totalCostEthWhole = totalCostWei / 1 ether;
        uint256 totalCostEthFraction = (totalCostWei % 1 ether) / 1e14; // 4 decimal places

        console2.log("Estimated cost (gwei):", totalCostGwei);
        console2.log("");
        console2.log("=====> ESTIMATED_NATIVE_COST_WEI:", totalCostWei);
        console2.log(
            string(
                abi.encodePacked(
                    "=====> ESTIMATED_NATIVE_COST_ETH: ",
                    vm.toString(totalCostEthWhole),
                    ".",
                    vm.toString(totalCostEthFraction)
                )
            )
        );
        console2.log("=====> CONTRACTS_TO_DEPLOY:", contractsNeedingDeployment);
        console2.log("======================================");
    }

    /// @notice Estimate gas for deploying a single contract
    /// @param contractName Name of the contract
    /// @param chainId Chain ID
    /// @param env Environment
    /// @return gasEstimate Estimated gas for deployment (0 if already deployed)
    function _estimateContractGas(
        string memory contractName,
        uint64 chainId,
        uint256 env
    )
        internal
        view
        returns (uint256 gasEstimate)
    {
        // Check if contract is already deployed
        ContractStatus memory status = contractDeploymentStatus[chainId][contractName];
        if (status.isDeployed) {
            console2.log(contractName, "- Already deployed, gas: 0");
            return 0;
        }

        // Check if bytecode exists
        if (!__checkBytecodeExists(contractName, env)) {
            console2.log(contractName, "- Bytecode not found, gas: 0");
            return 0;
        }

        // Get bytecode to estimate size-based gas
        bytes memory bytecode = __getBytecode(contractName, env);
        if (bytecode.length == 0) {
            console2.log(contractName, "- Empty bytecode, gas: 0");
            return 0;
        }

        // Gas estimation formula:
        // - Base CREATE2 cost: 32,000
        // - Per byte of init code: 200 gas (EIP-3860 initcode cost)
        // - Contract creation: ~21,000 base
        // - Storage operations during constructor: varies, estimate ~50,000 per contract
        // - Add 20% buffer for safety
        uint256 initCodeCost = bytecode.length * 200;
        uint256 baseCost = 32_000 + 21_000 + 50_000;
        gasEstimate = (baseCost + initCodeCost) * 120 / 100; // 20% buffer

        console2.log(
            string(
                abi.encodePacked(
                    contractName,
                    " - Bytecode size: ",
                    vm.toString(bytecode.length),
                    " bytes, estimated gas: ",
                    vm.toString(gasEstimate)
                )
            )
        );

        return gasEstimate;
    }

    /// @notice Validate that msg.sender matches the expected deployer
    /// @dev Only validates in simulation mode (with --sender flag)
    /// In deploy mode with --account, Foundry handles validation automatically
    function _validateDeployer(uint256 env) internal view {
        if (env == 0 || env == 2) {
            // Only validate if msg.sender is not the default sender
            // Default sender = 0x1804c8AB1F12E6bbf3894d4083f33e07309d1f38
            // If we see this, we're either in deploy mode (where --account handles it)
            // or simulation mode with wrong --sender
            if (msg.sender != 0x1804c8AB1F12E6bbf3894d4083f33e07309d1f38) {
                // We have an explicit sender (from --sender flag in simulation mode)
                // Validate it matches the expected deployer
                require(
                    msg.sender == configuration.deployer,
                    string(
                        abi.encodePacked(
                            "DEPLOYER_MISMATCH: Expected ",
                            vm.toString(configuration.deployer),
                            " but got ",
                            vm.toString(msg.sender),
                            ". Ensure --sender flag matches the configured deployer address."
                        )
                    )
                );
                console2.log("Deployer validation passed:", msg.sender);
            } else {
                // Default sender - we're in deploy mode with --account
                // Foundry will handle the validation when broadcasting
                console2.log("Deploy mode: Using --account flag, validation handled by Foundry");
            }
        }
    }

    function _deployPeriphery(uint64 chainId, uint256 env) internal {
        console2.log("Deploying V2 Periphery on chainId: ", chainId);
        console2.log("Environment:", env);

        // Compute core contract addresses deterministically
        CoreContractAddresses memory coreAddresses = _computeCoreContractAddresses();

        // Validate core contracts are deployed
        _validateCoreContracts(coreAddresses);

        // Deploy periphery contracts
        PeripheryContracts memory peripheryContracts = _deployPeripheryContracts(chainId, env);

        // Configure contracts
        _configurePeripheryContracts(peripheryContracts, coreAddresses, chainId, env);

        // Run smoke test to verify deployment
        _smokeTest(peripheryContracts, chainId, env);

        // Write all exported contracts for this chain
        _writeExportedContracts(chainId);

        console2.log("All periphery contracts deployed and configured successfully.");
    }

    function _deployPeripheryWithCoreSalt(uint64 chainId, uint256 env, string memory coreSalt) internal {
        console2.log("Deploying V2 Periphery on chainId: ", chainId);
        console2.log("Environment:", env);
        console2.log("Using core salt: ", coreSalt);

        // Compute core contract addresses deterministically using the specific core salt
        CoreContractAddresses memory coreAddresses = _computeCoreContractAddressesWithSalt(coreSalt);

        // Validate core contracts are deployed
        _validateCoreContracts(coreAddresses);

        // Deploy periphery contracts
        PeripheryContracts memory peripheryContracts = _deployPeripheryContracts(chainId, env);

        // Configure contracts
        _configurePeripheryContracts(peripheryContracts, coreAddresses, chainId, env);

        // Run smoke test to verify deployment
        _smokeTest(peripheryContracts, chainId, env);

        // Write all exported contracts for this chain
        _writeExportedContracts(chainId);

        console2.log("All periphery contracts deployed and configured successfully.");
    }

    /// @notice Check periphery contract addresses (core contracts)
    /// @param chainId Chain ID for chain-specific contracts
    /// @param env Environment (0 = prod uses locked-bytecode, 1/2 = dev/staging uses locked-bytecode-dev)
    function _checkPeripheryContracts(uint64 chainId, uint256 env) internal {
        console2.log("=== Core Periphery Contracts ===");

        // Check SuperGovernor and get its address for dependent contracts
        address superGovernorAddr = _checkSuperGovernor(env);

        // Check ECDSAPPSOracle
        _checkECDSAPPSOracle(superGovernorAddr, env);

        // Check FixedPriceOracle and get its address
        address fixedPriceOracleAddr = _checkFixedPriceOracle();

        // Check SuperOracle (same deployment for all chains with chain-specific addresses)
        _checkSuperOracle(chainId, superGovernorAddr, fixedPriceOracleAddr, env);

        // Check SuperBank
        _checkSuperBank(superGovernorAddr);

        // Check vault implementations and aggregator
        _checkVaultContracts(superGovernorAddr, env);
    }

    /// @notice Check SuperGovernor and return its computed address
    function _checkSuperGovernor(uint256 env) internal returns (address) {
        bool upkeepPaymentsEnabled = env == 0;
        bytes memory args = abi.encode(
            configuration.owner,
            configuration.governor,
            configuration.bankManager,
            configuration.oracleManager,
            configuration.gasManager,
            configuration.guardian,
            configuration.treasury,
            upkeepPaymentsEnabled
        );
        __checkContract(SUPER_GOVERNOR_KEY, __getSalt(SUPER_GOVERNOR_KEY), args, env);

        return DeterministicDeployerLib.computeAddress(
            abi.encodePacked(__getBytecode(SUPER_GOVERNOR_KEY, env), args),
            __getSalt(SUPER_GOVERNOR_KEY)
        );
    }

    /// @notice Check ECDSAPPSOracle
    function _checkECDSAPPSOracle(address superGovernorAddr, uint256 env) internal {
        bytes memory args = abi.encode(superGovernorAddr, ECDSAPPS_ORACLE_KEY, ECDSAPPS_ORACLE_VERSION);
        __checkContract(ECDSAPPS_ORACLE_KEY, __getSalt(ECDSAPPS_ORACLE_KEY), args, env);
    }

    /// @notice Check FixedPriceOracle and return its computed address
    function _checkFixedPriceOracle() internal returns (address) {
        bytes memory args = abi.encode(INITIAL_UP_PRICE, UP_PRICE_DECIMALS, configuration.deployer);
        __checkContractWithBytecode(
            FIXED_PRICE_ORACLE_KEY,
            __getSalt(FIXED_PRICE_ORACLE_KEY),
            type(FixedPriceOracle).creationCode,
            args
        );
        return DeterministicDeployerLib.computeAddress(
            abi.encodePacked(type(FixedPriceOracle).creationCode, args),
            __getSalt(FIXED_PRICE_ORACLE_KEY)
        );
    }

    /// @notice Check SuperBank
    function _checkSuperBank(address superGovernorAddr) internal {
        bytes memory args = abi.encode(superGovernorAddr);
        __checkContractWithBytecode(SUPER_BANK_KEY, __getSalt(SUPER_BANK_KEY), type(SuperBank).creationCode, args);
    }

    /// @notice Check vault implementation contracts and aggregator
    function _checkVaultContracts(address superGovernorAddr, uint256 env) internal {
        bytes memory vaultArgs = abi.encode(superGovernorAddr);

        // Check vault implementations
        __checkContract(SUPER_VAULT_KEY, __getSalt(SUPER_VAULT_KEY), vaultArgs, env);
        __checkContract(SUPER_VAULT_STRATEGY_KEY, __getSalt(SUPER_VAULT_STRATEGY_KEY), vaultArgs, env);
        __checkContract(SUPER_VAULT_ESCROW_KEY, __getSalt(SUPER_VAULT_ESCROW_KEY), "", env);

        // Compute implementation addresses for aggregator
        address vaultImpl = DeterministicDeployerLib.computeAddress(
            abi.encodePacked(__getBytecode(SUPER_VAULT_KEY, env), vaultArgs),
            __getSalt(SUPER_VAULT_KEY)
        );
        address strategyImpl = DeterministicDeployerLib.computeAddress(
            abi.encodePacked(__getBytecode(SUPER_VAULT_STRATEGY_KEY, env), vaultArgs),
            __getSalt(SUPER_VAULT_STRATEGY_KEY)
        );
        address escrowImpl = DeterministicDeployerLib.computeAddress(
            __getBytecode(SUPER_VAULT_ESCROW_KEY, env),
            __getSalt(SUPER_VAULT_ESCROW_KEY)
        );

        // Check aggregator
        bytes memory aggregatorArgs = abi.encode(superGovernorAddr, vaultImpl, strategyImpl, escrowImpl);
        __checkContract(SUPER_VAULT_AGGREGATOR_KEY, __getSalt(SUPER_VAULT_AGGREGATOR_KEY), aggregatorArgs, env);
    }

    /// @notice Check SuperOracle (mainnet) or SuperOracleL2 (L2s) with proper oracle feed configuration
    /// @dev Both mainnet and L2s use the same 3 feeds (GAS->WEI, ETH->USD, UP->USD)
    function _checkSuperOracle(uint64 chainId, address superGovernorAddr, address fixedPriceOracleAddr, uint256 env) internal {
        address[] memory bases = new address[](3);
        address[] memory quotes = new address[](3);
        bytes32[] memory providers = new bytes32[](3);
        address[] memory feeds = new address[](3);

        // Get chain-specific oracle addresses
        address gasOracle;
        address ethUsdOracle;
        address upToken;

        if (chainId == MAINNET_CHAIN_ID) {
            gasOracle = ORACLE_GAS_TO_ETH;
            ethUsdOracle = ORACLE_ETH_USD_MAINNET;
            upToken = UP_TOKEN;
        } else if (chainId == BASE_CHAIN_ID) {
            gasOracle = ORACLE_GAS_TO_WEI_BASE;
            ethUsdOracle = ORACLE_ETH_USD_BASE;
            upToken = UP_TOKEN_BASE;
            // Log warning if UP token is not deployed (non-blocking for simulation)
            if (UP_TOKEN_BASE.code.length == 0) {
                console2.log("[WARNING] UP_TOKEN_BASE not deployed - ensure UP token is deployed before actual deployment");
            }
        } else if (chainId == HYPEREVM_CHAIN_ID) {
            // Use staging addresses when env == 2
            if (env == 2) {
                gasOracle = ORACLE_GAS_TO_WEI_HYPEREVM_STAGING;
                upToken = UP_TOKEN_HYPEREVM_STAGING;
                if (UP_TOKEN_HYPEREVM_STAGING.code.length == 0) {
                    console2.log("[WARNING] UP_TOKEN_HYPEREVM_STAGING not deployed - ensure UpOFT is deployed before actual deployment");
                }
            } else {
                gasOracle = ORACLE_GAS_TO_WEI_HYPEREVM;
                upToken = UP_TOKEN_HYPEREVM;
                if (UP_TOKEN_HYPEREVM.code.length == 0) {
                    console2.log("[WARNING] UP_TOKEN_HYPEREVM not deployed - ensure UpOFT is deployed before actual deployment");
                }
            }
            ethUsdOracle = ORACLE_ETH_USD_HYPEREVM;
        } else if (chainId == FLARE_CHAIN_ID) {
            // Flare uses FTSOv2 Chainlink adapters (18 decimals) and SuperformGasOracle
            if (env == 2) {
                gasOracle = ORACLE_GAS_TO_WEI_FLARE_STAGING;
                upToken = UP_TOKEN_FLARE_STAGING;
                if (UP_TOKEN_FLARE_STAGING.code.length == 0) {
                    console2.log("[WARNING] UP_TOKEN_FLARE_STAGING not deployed - ensure UpOFT is deployed before actual deployment");
                }
            } else {
                gasOracle = ORACLE_GAS_TO_WEI_FLARE;
                upToken = UP_TOKEN_FLARE;
                if (UP_TOKEN_FLARE.code.length == 0) {
                    console2.log("[WARNING] UP_TOKEN_FLARE not deployed - ensure UpOFT is deployed before actual deployment");
                }
            }
            ethUsdOracle = ORACLE_FLR_USD_FLARE;
        } else {
            revert("Oracle addresses not configured for this chain");
        }

        // Feed 1: GAS -> WEI
        bases[0] = GAS_QUOTE;
        quotes[0] = WEI_QUOTE;
        providers[0] = PROVIDER_CHAINLINK;
        feeds[0] = gasOracle;

        // Feed 2: NATIVE -> USD
        bases[1] = NATIVE_TOKEN;
        quotes[1] = USD_TOKEN;
        providers[1] = PROVIDER_CHAINLINK;
        feeds[1] = ethUsdOracle;

        // Feed 3: UP -> USD
        bases[2] = upToken;
        quotes[2] = USD_TOKEN;
        providers[2] = PROVIDER_SUPERFORM;
        feeds[2] = fixedPriceOracleAddr;

        bytes memory superOracleArgs = abi.encode(superGovernorAddr, bases, quotes, providers, feeds);

        if (chainId == MAINNET_CHAIN_ID || chainId == HYPEREVM_CHAIN_ID || chainId == FLARE_CHAIN_ID) {
            __checkContractWithBytecode(
                SUPER_ORACLE_KEY, __getSalt(SUPER_ORACLE_KEY), type(SuperOracle).creationCode, superOracleArgs
            );
        } else {
            __checkContractWithBytecode(
                SUPER_ORACLE_L2_KEY, __getSalt(SUPER_ORACLE_L2_KEY), type(SuperOracleL2).creationCode, superOracleArgs
            );
        }
    }

    /// @notice Check contract using provided bytecode instead of locked bytecode
    /// @dev Used for contracts deployed with type().creationCode
    function __checkContractWithBytecode(
        string memory contractName,
        bytes32 salt,
        bytes memory bytecode,
        bytes memory args
    )
        internal
    {
        // Compute address with provided bytecode and args
        address contractAddr = DeterministicDeployerLib.computeAddress(abi.encodePacked(bytecode, args), salt);

        // Check if deployed
        uint256 codeSize = contractAddr.code.length;
        bool isDeployed = codeSize > 0;

        // Store deployment status
        _saveContractStatus(uint64(block.chainid), contractName, isDeployed, contractAddr);

        // Update counters
        if (isDeployed) {
            deployed++;
        }
        total++;

        // Log status
        console2.log(string(abi.encodePacked(contractName, " Addr: ")), contractAddr, " || >> Code Size: ", codeSize);
        console2.log("");
    }

    /// @notice Compute core contract addresses deterministically
    /// @return coreAddresses Struct containing all core contract addresses
    function _computeCoreContractAddresses() internal view returns (CoreContractAddresses memory coreAddresses) {
        // Compute core contract addresses using same salt pattern
        coreAddresses.superLedgerConfiguration = __computeCoreContractAddress(SUPER_LEDGER_CONFIGURATION_KEY, "");
        coreAddresses.superValidator = __computeCoreContractAddress(SUPER_VALIDATOR_KEY, "");
        coreAddresses.superDestinationValidator = __computeCoreContractAddress(SUPER_DESTINATION_VALIDATOR_KEY, "");

        // SuperExecutor requires SuperLedgerConfiguration
        coreAddresses.superExecutor =
            __computeCoreContractAddress(SUPER_EXECUTOR_KEY, abi.encode(coreAddresses.superLedgerConfiguration));

        // SuperDestinationExecutor requires SuperLedgerConfiguration and SuperDestinationValidator
        coreAddresses.superDestinationExecutor = __computeCoreContractAddress(
            SUPER_DESTINATION_EXECUTOR_KEY,
            abi.encode(coreAddresses.superLedgerConfiguration, coreAddresses.superDestinationValidator)
        );

        // SuperLedger requires SuperLedgerConfiguration and allowedExecutors
        address[] memory allowedExecutors = new address[](2);
        allowedExecutors[0] = coreAddresses.superExecutor;
        allowedExecutors[1] = coreAddresses.superDestinationExecutor;
        coreAddresses.superLedger = __computeCoreContractAddress(
            SUPER_LEDGER_KEY, abi.encode(coreAddresses.superLedgerConfiguration, allowedExecutors)
        );
    }

    /// @notice Compute core contract addresses deterministically with a specific core salt
    /// @param coreSalt The salt used for core contract deployment
    /// @return coreAddresses Struct containing all core contract addresses
    function _computeCoreContractAddressesWithSalt(string memory coreSalt)
        internal
        view
        returns (CoreContractAddresses memory coreAddresses)
    {
        // Compute core contract addresses using the specific core salt
        coreAddresses.superLedgerConfiguration =
            __computeCoreContractAddressWithSalt(SUPER_LEDGER_CONFIGURATION_KEY, "", coreSalt);
        coreAddresses.superValidator = __computeCoreContractAddressWithSalt(SUPER_VALIDATOR_KEY, "", coreSalt);
        coreAddresses.superDestinationValidator =
            __computeCoreContractAddressWithSalt(SUPER_DESTINATION_VALIDATOR_KEY, "", coreSalt);

        // SuperExecutor requires SuperLedgerConfiguration
        coreAddresses.superExecutor = __computeCoreContractAddressWithSalt(
            SUPER_EXECUTOR_KEY, abi.encode(coreAddresses.superLedgerConfiguration), coreSalt
        );

        // SuperDestinationExecutor requires SuperLedgerConfiguration and SuperDestinationValidator
        coreAddresses.superDestinationExecutor = __computeCoreContractAddressWithSalt(
            SUPER_DESTINATION_EXECUTOR_KEY,
            abi.encode(coreAddresses.superLedgerConfiguration, coreAddresses.superDestinationValidator),
            coreSalt
        );

        // SuperLedger requires SuperLedgerConfiguration and allowedExecutors
        address[] memory allowedExecutors = new address[](2);
        allowedExecutors[0] = coreAddresses.superExecutor;
        allowedExecutors[1] = coreAddresses.superDestinationExecutor;
        coreAddresses.superLedger = __computeCoreContractAddressWithSalt(
            SUPER_LEDGER_KEY, abi.encode(coreAddresses.superLedgerConfiguration, allowedExecutors), coreSalt
        );
    }

    /// @notice Validate that core contracts are deployed
    /// @param coreAddresses Core contract addresses to validate
    function _validateCoreContracts(CoreContractAddresses memory coreAddresses) internal view {
        require(coreAddresses.superLedgerConfiguration.code.length > 0, "SuperLedgerConfiguration not deployed");
        require(coreAddresses.superValidator.code.length > 0, "SuperValidator not deployed");
        require(coreAddresses.superDestinationValidator.code.length > 0, "SuperDestinationValidator not deployed");
        require(coreAddresses.superExecutor.code.length > 0, "SuperExecutor not deployed");
        require(coreAddresses.superDestinationExecutor.code.length > 0, "SuperDestinationExecutor not deployed");
        require(coreAddresses.superLedger.code.length > 0, "SuperLedger not deployed");

        console2.log("All core contracts validated successfully");
        console2.log("  SuperLedgerConfiguration:", coreAddresses.superLedgerConfiguration);
        console2.log("  SuperValidator:", coreAddresses.superValidator);
        console2.log("  SuperDestinationValidator:", coreAddresses.superDestinationValidator);
        console2.log("  SuperExecutor:", coreAddresses.superExecutor);
        console2.log("  SuperDestinationExecutor:", coreAddresses.superDestinationExecutor);
        console2.log("  SuperLedger:", coreAddresses.superLedger);
    }

    function _deployPeripheryContracts(
        uint64 chainId,
        uint256 env
    )
        internal
        returns (PeripheryContracts memory peripheryContracts)
    {
        console2.log("Starting comprehensive periphery contract deployment with full validation...");
        console2.log("Environment:", env);

        // ===== VALIDATION PHASE =====
        require(configuration.treasury != address(0), "TREASURY_ADDRESS_ZERO");
        require(configuration.owner != address(0), "OWNER_ADDRESS_ZERO");
        require(configuration.governor != address(0), "GOVERNOR_ADDRESS_ZERO");
        require(configuration.bankManager != address(0), "BANK_MANAGER_ADDRESS_ZERO");
        require(configuration.oracleManager != address(0), "ORACLE_MANAGER_ADDRESS_ZERO");
        require(configuration.gasManager != address(0), "GAS_MANAGER_ADDRESS_ZERO");
        require(configuration.guardian != address(0), "GUARDIAN_ADDRESS_ZERO");
        require(validators.length > 0, "NO_VALIDATORS_CONFIGURED");

        console2.log("All periphery dependencies validated successfully");

        // Deploy SuperGovernor
        // upkeepPaymentsEnabled is true only for production environment
        bool upkeepPaymentsEnabled = env == 0;
        peripheryContracts.superGovernor = __deployContractIfNeeded(
            SUPER_GOVERNOR_KEY,
            chainId,
            __getSalt(SUPER_GOVERNOR_KEY),
            abi.encodePacked(
                __getBytecode(SUPER_GOVERNOR_KEY, env),
                abi.encode(
                    configuration.owner,
                    configuration.governor,
                    configuration.bankManager,
                    configuration.oracleManager,
                    configuration.gasManager,
                    configuration.guardian,
                    configuration.treasury,
                    upkeepPaymentsEnabled
                )
            )
        );

        // Deploy SuperVault implementations first
        peripheryContracts.vaultImpl = __deployContractIfNeeded(
            SUPER_VAULT_KEY,
            chainId,
            __getSalt(SUPER_VAULT_KEY),
            abi.encodePacked(__getBytecode(SUPER_VAULT_KEY, env), abi.encode(peripheryContracts.superGovernor))
        );

        peripheryContracts.strategyImpl = __deployContractIfNeeded(
            SUPER_VAULT_STRATEGY_KEY,
            chainId,
            __getSalt(SUPER_VAULT_STRATEGY_KEY),
            abi.encodePacked(__getBytecode(SUPER_VAULT_STRATEGY_KEY, env), abi.encode(peripheryContracts.superGovernor))
        );

        peripheryContracts.escrowImpl = __deployContractIfNeeded(
            SUPER_VAULT_ESCROW_KEY,
            chainId,
            __getSalt(SUPER_VAULT_ESCROW_KEY),
            __getBytecode(SUPER_VAULT_ESCROW_KEY, env)
        );

        // Deploy SuperVaultAggregator (takes all four addresses)
        peripheryContracts.superVaultAggregator = __deployContractIfNeeded(
            SUPER_VAULT_AGGREGATOR_KEY,
            chainId,
            __getSalt(SUPER_VAULT_AGGREGATOR_KEY),
            abi.encodePacked(
                __getBytecode(SUPER_VAULT_AGGREGATOR_KEY, env),
                abi.encode(
                    peripheryContracts.superGovernor,
                    peripheryContracts.vaultImpl,
                    peripheryContracts.strategyImpl,
                    peripheryContracts.escrowImpl
                )
            )
        );

        // Deploy ECDSAPPSOracle
        peripheryContracts.ecdsappsOracle = __deployContractIfNeeded(
            ECDSAPPS_ORACLE_KEY,
            chainId,
            __getSalt(ECDSAPPS_ORACLE_KEY),
            abi.encodePacked(
                __getBytecode(ECDSAPPS_ORACLE_KEY, env),
                abi.encode(peripheryContracts.superGovernor, ECDSAPPS_ORACLE_KEY, ECDSAPPS_ORACLE_VERSION)
            )
        );

        // Deploy FixedPriceOracle (UP/USD temporary oracle)
        // Owner is set to deployer who can update the price
        peripheryContracts.fixedPriceOracle = __deployContractIfNeeded(
            FIXED_PRICE_ORACLE_KEY,
            chainId,
            __getSalt(FIXED_PRICE_ORACLE_KEY),
            abi.encodePacked(
                type(FixedPriceOracle).creationCode,
                abi.encode(INITIAL_UP_PRICE, UP_PRICE_DECIMALS, configuration.deployer)
            )
        );

        // Deploy SuperOracle (mainnet) or SuperOracleL2 (L2 chains)
        // Skip for test environment (env == 1) since Chainlink oracles not available on vnet
        // Mainnet: GAS->WEI, ETH->USD, UP->USD
        // L2: ETH->USD only (gas oracle and UP oracle not available)
        if (env != 1) {
            peripheryContracts.superOracle =
                _deploySuperOracle(chainId, peripheryContracts.superGovernor, peripheryContracts.fixedPriceOracle, env);
        } else {
            console2.log("[!] Skipping SuperOracle deployment for test environment");
        }

        // Deploy SuperBank
        peripheryContracts.superBank = __deployContractIfNeeded(
            SUPER_BANK_KEY,
            chainId,
            __getSalt(SUPER_BANK_KEY),
            abi.encodePacked(type(SuperBank).creationCode, abi.encode(peripheryContracts.superGovernor))
        );

        console2.log("All periphery contracts deployment completed successfully with full validation");

        return peripheryContracts;
    }

    /// @notice Deploy SuperOracle (mainnet) or SuperOracleL2 (L2 chains) with initial oracle feeds
    /// @dev Both mainnet and L2s use the same 3 feeds: GAS->WEI, ETH->USD, UP->USD
    ///      Chain-specific addresses are used for each oracle
    /// @param chainId The chain ID to deploy on
    /// @param superGovernor The SuperGovernor address
    /// @param fixedPriceOracle The FixedPriceOracle address for UP/USD pricing
    /// @param env The environment (0=prod, 2=staging)
    /// @return superOracle The deployed SuperOracle/SuperOracleL2 address
    function _deploySuperOracle(
        uint64 chainId,
        address superGovernor,
        address fixedPriceOracle,
        uint256 env
    )
        internal
        returns (address superOracle)
    {
        // Configure initial oracle feeds
        // All chains: 3 feeds (GAS->WEI, ETH->USD, UP->USD)
        // Chain-specific addresses for each oracle

        address[] memory bases = new address[](3);
        address[] memory quotes = new address[](3);
        bytes32[] memory providers = new bytes32[](3);
        address[] memory feeds = new address[](3);

        // Get chain-specific oracle addresses
        address gasOracle;
        address ethUsdOracle;
        address upToken;

        if (chainId == MAINNET_CHAIN_ID) {
            gasOracle = ORACLE_GAS_TO_ETH;
            ethUsdOracle = ORACLE_ETH_USD_MAINNET;
            upToken = UP_TOKEN;
        } else if (chainId == BASE_CHAIN_ID) {
            gasOracle = ORACLE_GAS_TO_WEI_BASE;
            ethUsdOracle = ORACLE_ETH_USD_BASE;
            upToken = UP_TOKEN_BASE;
            // Log warning if UP token is not deployed (non-blocking for simulation)
            if (UP_TOKEN_BASE.code.length == 0) {
                console2.log("[WARNING] UP_TOKEN_BASE not deployed - ensure UP token is deployed before actual deployment");
            }
        } else if (chainId == HYPEREVM_CHAIN_ID) {
            // Use staging addresses when env == 2
            if (env == 2) {
                gasOracle = ORACLE_GAS_TO_WEI_HYPEREVM_STAGING;
                upToken = UP_TOKEN_HYPEREVM_STAGING;
                if (UP_TOKEN_HYPEREVM_STAGING.code.length == 0) {
                    console2.log("[WARNING] UP_TOKEN_HYPEREVM_STAGING not deployed - ensure UpOFT is deployed before actual deployment");
                }
            } else {
                gasOracle = ORACLE_GAS_TO_WEI_HYPEREVM;
                upToken = UP_TOKEN_HYPEREVM;
                if (UP_TOKEN_HYPEREVM.code.length == 0) {
                    console2.log("[WARNING] UP_TOKEN_HYPEREVM not deployed - ensure UpOFT is deployed before actual deployment");
                }
            }
            ethUsdOracle = ORACLE_ETH_USD_HYPEREVM;
        } else if (chainId == FLARE_CHAIN_ID) {
            // Flare uses FTSOv2 Chainlink adapters (18 decimals) and SuperformGasOracle
            if (env == 2) {
                gasOracle = ORACLE_GAS_TO_WEI_FLARE_STAGING;
                upToken = UP_TOKEN_FLARE_STAGING;
                if (UP_TOKEN_FLARE_STAGING.code.length == 0) {
                    console2.log("[WARNING] UP_TOKEN_FLARE_STAGING not deployed - ensure UpOFT is deployed before actual deployment");
                }
            } else {
                gasOracle = ORACLE_GAS_TO_WEI_FLARE;
                upToken = UP_TOKEN_FLARE;
                if (UP_TOKEN_FLARE.code.length == 0) {
                    console2.log("[WARNING] UP_TOKEN_FLARE not deployed - ensure UpOFT is deployed before actual deployment");
                }
            }
            ethUsdOracle = ORACLE_FLR_USD_FLARE;
        } else {
            revert("Oracle addresses not configured for this chain");
        }

        // Feed 1: GAS -> WEI (gas price oracle)
        bases[0] = GAS_QUOTE;
        quotes[0] = WEI_QUOTE;
        providers[0] = PROVIDER_CHAINLINK;
        feeds[0] = gasOracle;

        // Feed 2: NATIVE -> USD
        bases[1] = NATIVE_TOKEN;
        quotes[1] = USD_TOKEN;
        providers[1] = PROVIDER_CHAINLINK;
        feeds[1] = ethUsdOracle;

        // Feed 3: UP -> USD (using FixedPriceOracle)
        bases[2] = upToken;
        quotes[2] = USD_TOKEN;
        providers[2] = PROVIDER_SUPERFORM;
        feeds[2] = fixedPriceOracle;

        if (chainId == MAINNET_CHAIN_ID || chainId == HYPEREVM_CHAIN_ID || chainId == FLARE_CHAIN_ID) {
            superOracle = __deployContractIfNeeded(
                SUPER_ORACLE_KEY,
                chainId,
                __getSalt(SUPER_ORACLE_KEY),
                abi.encodePacked(
                    type(SuperOracle).creationCode, abi.encode(superGovernor, bases, quotes, providers, feeds)
                )
            );

            console2.log("SuperOracle deployed at:", superOracle);
        } else {
            superOracle = __deployContractIfNeeded(
                SUPER_ORACLE_L2_KEY,
                chainId,
                __getSalt(SUPER_ORACLE_L2_KEY),
                abi.encodePacked(
                    type(SuperOracleL2).creationCode, abi.encode(superGovernor, bases, quotes, providers, feeds)
                )
            );

            console2.log("SuperOracleL2 deployed at:", superOracle);
        }

        console2.log("  Chain ID:", chainId);
        console2.log("  Configured oracles: GAS->WEI, ETH->USD, UP->USD");
        console2.log("  Gas oracle:", gasOracle);
        console2.log("  ETH/USD oracle:", ethUsdOracle);
        console2.log("  UP token:", upToken);

        return superOracle;
    }

    function _configurePeripheryContracts(
        PeripheryContracts memory peripheryContracts,
        CoreContractAddresses memory,
        uint64 chainId,
        uint256 env
    )
        internal
    {
        console2.log("Configuring core periphery contracts...");
        console2.log("msg.sender:", msg.sender);
        console2.log("SuperGovernor address:", peripheryContracts.superGovernor);

        // NOTE: SUPER_GOVERNOR_ROLE and GOVERNOR_ROLE are already granted to the deployer
        // in the SuperGovernor constructor via configuration.owner and configuration.governor

        console2.log("[Step 1] Setting active PPS oracle...");
        console2.log("  Oracle address:", peripheryContracts.ecdsappsOracle);
        // Configure SuperGovernor with oracle
        SuperGovernor sg = SuperGovernor(peripheryContracts.superGovernor);

        // Check if oracle is already set (getActivePPSOracle reverts if not set)
        address currentOracle;
        try sg.getActivePPSOracle() returns (address oracle) {
            currentOracle = oracle;
        } catch {
            currentOracle = address(0);
        }

        if (currentOracle == peripheryContracts.ecdsappsOracle) {
            console2.log("[Step 1] SKIPPED - Oracle already set to correct address");
        } else if (currentOracle == address(0)) {
            // First time setting - can use setActivePPSOracle directly
            sg.setActivePPSOracle(peripheryContracts.ecdsappsOracle);
            console2.log("[Step 1] DONE - Set active PPS oracle");
        } else {
            // Oracle already set to different address - need timelock
            console2.log("[Step 1] WARNING - Different oracle already set:", currentOracle);
            console2.log("[Step 1] Use proposeActivePPSOracle + executeActivePPSOracleChange to change it");
            console2.log("[Step 1] SKIPPED - Requires timelock process");
        }

        console2.log("[Step 2] Setting validator configuration...");
        SuperGovernor(peripheryContracts.superGovernor)
            .setValidatorConfig(
                INITIAL_VALIDATOR_CONFIG_VERSION,
                validators,
                validatorPublicKeys,
                INITIAL_VALIDATOR_QUORUM,
                "" // offchainConfig - empty for initial setup
            );
        console2.log(
            "[Step 2] DONE - Set validator configuration with",
            validators.length,
            "validators and quorum of",
            INITIAL_VALIDATOR_QUORUM
        );

        console2.log("[Step 3] Setting SuperVaultAggregator address...");
        console2.log("  Aggregator address:", peripheryContracts.superVaultAggregator);
        // Configure SuperGovernor with aggregator
        SuperGovernor(peripheryContracts.superGovernor)
            .setAddress(
                SuperGovernor(peripheryContracts.superGovernor).SUPER_VAULT_AGGREGATOR(),
                peripheryContracts.superVaultAggregator
            );
        console2.log("[Step 3] DONE - Set SuperVaultAggregator address");

        // Skip SuperOracle configuration for test environment (env == 1)
        if (env != 1) {
            console2.log("[Step 4] Setting SuperOracle address...");
            console2.log("  Oracle address:", peripheryContracts.superOracle);
            SuperGovernor(peripheryContracts.superGovernor)
                .setAddress(
                    SuperGovernor(peripheryContracts.superGovernor).SUPER_ORACLE(), peripheryContracts.superOracle
                );
            console2.log("[Step 4] DONE - Set SuperOracle address");
        } else {
            console2.log("[Step 4] Skipping SuperOracle configuration for test environment");
        }

        console2.log("[Step 5] Setting SuperBank address...");
        console2.log("  Bank address:", peripheryContracts.superBank);
        SuperGovernor(peripheryContracts.superGovernor)
            .setAddress(SuperGovernor(peripheryContracts.superGovernor).SUPER_BANK(), peripheryContracts.superBank);
        console2.log("[Step 5] DONE - Set SuperBank address");

        // Step 6: Configure uptime feed for L2 chains (Chainlink oracles may be stale during sequencer downtime)
        // Skip for test environment (env == 1) since oracles not deployed
        // Skip for HyperEVM (no sequencer uptime feed)
        if (env != 1 && chainId != MAINNET_CHAIN_ID && chainId != HYPEREVM_CHAIN_ID && chainId != FLARE_CHAIN_ID) {
            console2.log("[Step 6] Configuring L2 sequencer uptime feed...");

            SuperGovernor governor = SuperGovernor(peripheryContracts.superGovernor);
            bytes32 oracleManagerRole = keccak256("ORACLE_MANAGER_ROLE");

            // Grant ORACLE_MANAGER_ROLE to deployer temporarily (deployer has DEFAULT_ADMIN_ROLE)
            // Note: We use configuration.deployer instead of msg.sender because in Foundry scripts,
            // msg.sender may differ from the actual caller address (--sender flag) during simulation
            bool hadRole = governor.hasRole(oracleManagerRole, configuration.deployer);
            if (!hadRole) {
                governor.grantRole(oracleManagerRole, configuration.deployer);
                console2.log("  Granted ORACLE_MANAGER_ROLE to deployer:", configuration.deployer);
            }

            address[] memory dataOracles = new address[](3);
            address[] memory uptimeOracles = new address[](3);
            uint256[] memory gracePeriodsList = new uint256[](3);

            if (chainId == BASE_CHAIN_ID) {
                // ETH/USD oracle
                dataOracles[0] = ORACLE_ETH_USD_BASE;
                uptimeOracles[0] = ORACLE_SEQUENCER_UPTIME_BASE;
                gracePeriodsList[0] = 0; // Use default grace period (1 hour)

                // GAS/WEI oracle (SuperformGasOracle)
                dataOracles[1] = ORACLE_GAS_TO_WEI_BASE;
                uptimeOracles[1] = ORACLE_SEQUENCER_UPTIME_BASE;
                gracePeriodsList[1] = 0; // Use default grace period (1 hour)

                // FixedPriceOracle (UP/USD)
                dataOracles[2] = peripheryContracts.fixedPriceOracle;
                uptimeOracles[2] = ORACLE_SEQUENCER_UPTIME_BASE;
                gracePeriodsList[2] = 0; // Use default grace period (1 hour)
            } else {
                revert("ORACLE_SEQUENCER_UPTIME not configured for this chain");
            }

            governor.batchSetOracleUptimeFeed(dataOracles, uptimeOracles, gracePeriodsList);

            // Revoke temporary role
            if (!hadRole) {
                governor.revokeRole(oracleManagerRole, configuration.deployer);
                console2.log("  Revoked ORACLE_MANAGER_ROLE from deployer");
            }

            console2.log("[Step 6] DONE - Configured uptime feeds for ETH/USD, GAS/WEI, and UP/USD oracles");
        } else if (chainId == HYPEREVM_CHAIN_ID || chainId == FLARE_CHAIN_ID) {
            console2.log("[Step 6] SKIPPED - L1 chain has no sequencer uptime feed");
        }

        // Step 7: Set UP token address
        {
            address upToken;
            if (chainId == MAINNET_CHAIN_ID) {
                upToken = UP_TOKEN;
            } else if (chainId == BASE_CHAIN_ID) {
                upToken = UP_TOKEN_BASE;
            } else if (chainId == HYPEREVM_CHAIN_ID) {
                upToken = env == 2 ? UP_TOKEN_HYPEREVM_STAGING : UP_TOKEN_HYPEREVM;
            } else if (chainId == FLARE_CHAIN_ID) {
                upToken = env == 2 ? UP_TOKEN_FLARE_STAGING : UP_TOKEN_FLARE;
            } else {
                revert("UP token not configured for this chain");
            }

            console2.log("[Step 7] Setting UP token address...");
            console2.log("  UP token:", upToken);
            sg.setAddress(sg.UP(), upToken);
            console2.log("[Step 7] DONE - Set UP token address");
        }

        // Step 8: Set UPKEEP_TOKEN address
        {
            address upkeepToken;
            if (chainId == MAINNET_CHAIN_ID) {
                upkeepToken = UPKEEP_TOKEN_MAINNET;
            } else if (chainId == BASE_CHAIN_ID) {
                upkeepToken = UPKEEP_TOKEN_BASE;
            } else if (chainId == HYPEREVM_CHAIN_ID) {
                upkeepToken = env == 2 ? UPKEEP_TOKEN_HYPEREVM_STAGING : UPKEEP_TOKEN_HYPEREVM;
            } else if (chainId == FLARE_CHAIN_ID) {
                upkeepToken = env == 2 ? UPKEEP_TOKEN_FLARE_STAGING : UPKEEP_TOKEN_FLARE;
            } else {
                revert("UPKEEP token not configured for this chain");
            }

            console2.log("[Step 8] Setting UPKEEP_TOKEN address...");
            console2.log("  UPKEEP token:", upkeepToken);
            sg.setAddress(sg.UPKEEP_TOKEN(), upkeepToken);
            console2.log("[Step 8] DONE - Set UPKEEP_TOKEN address");
        }

        // NOTE: Governor roles are granted to the deployer initially via configuration.governor
        // in the SuperGovernor constructor. Transfer to the actual GOVERNOR address should happen
        // later via TransferSuperGovernorRole script after Fireblocks is set up.

        console2.log("All core periphery contracts configured successfully");
    }

    /// @notice Smoke test to verify roles and configuration are set correctly post-deployment
    /// @param peripheryContracts The deployed periphery contract addresses
    /// @param chainId The chain ID for chain-specific oracle selection
    /// @param env Environment (0 = prod, 1 = test, 2 = staging)
    function _smokeTest(PeripheryContracts memory peripheryContracts, uint64 chainId, uint256 env) internal view {
        console2.log("");
        console2.log("=== Running Smoke Test ===");

        SuperGovernor governor = SuperGovernor(peripheryContracts.superGovernor);

        // Verify SUPER_GOVERNOR_ROLE is held by deployer (use configuration.deployer for env-specific address)
        console2.log("[Role Check] DEPLOYER address:", configuration.deployer);
        console2.log(
            "[Role Check] DEPLOYER has SUPER_GOVERNOR_ROLE:",
            governor.hasRole(keccak256("SUPER_GOVERNOR_ROLE"), configuration.deployer)
        );
        console2.log(
            "[Role Check] DEPLOYER has DEFAULT_ADMIN_ROLE:",
            governor.hasRole(governor.DEFAULT_ADMIN_ROLE(), configuration.deployer)
        );

        require(
            governor.hasRole(keccak256("SUPER_GOVERNOR_ROLE"), configuration.deployer),
            "SMOKE_TEST_FAILED: Deployer missing SUPER_GOVERNOR_ROLE"
        );
        require(
            governor.hasRole(governor.DEFAULT_ADMIN_ROLE(), configuration.deployer),
            "SMOKE_TEST_FAILED: Deployer missing DEFAULT_ADMIN_ROLE"
        );

        // Verify active PPS oracle is set
        address activePPSOracle = governor.getActivePPSOracle();
        console2.log("[Config Check] Active PPS Oracle:", activePPSOracle);
        require(activePPSOracle == peripheryContracts.ecdsappsOracle, "SMOKE_TEST_FAILED: PPS Oracle mismatch");

        // Verify FixedPriceOracle is deployed and configured correctly
        console2.log("[Config Check] FixedPriceOracle:", peripheryContracts.fixedPriceOracle);
        require(peripheryContracts.fixedPriceOracle != address(0), "SMOKE_TEST_FAILED: FixedPriceOracle not deployed");
        FixedPriceOracle fixedOracle = FixedPriceOracle(peripheryContracts.fixedPriceOracle);
        require(fixedOracle.owner() == configuration.deployer, "SMOKE_TEST_FAILED: FixedPriceOracle owner mismatch");
        require(fixedOracle.decimals() == UP_PRICE_DECIMALS, "SMOKE_TEST_FAILED: FixedPriceOracle decimals mismatch");
        (, int256 price,,,) = fixedOracle.latestRoundData();
        require(price == INITIAL_UP_PRICE, "SMOKE_TEST_FAILED: FixedPriceOracle price mismatch");

        // Verify SuperVaultAggregator is set
        address aggregator = governor.getAddress(governor.SUPER_VAULT_AGGREGATOR());
        console2.log("[Config Check] SuperVaultAggregator:", aggregator);
        require(aggregator == peripheryContracts.superVaultAggregator, "SMOKE_TEST_FAILED: Aggregator mismatch");

        // Verify SuperOracle is set (skip for test environment since oracle not deployed)
        if (env != 1) {
            address superOracle = governor.getAddress(governor.SUPER_ORACLE());
            console2.log("[Config Check] SuperOracle:", superOracle);
            require(superOracle == peripheryContracts.superOracle, "SMOKE_TEST_FAILED: SuperOracle mismatch");
            require(superOracle != address(0), "SMOKE_TEST_FAILED: SuperOracle not set");
        } else {
            console2.log("[Config Check] Skipping SuperOracle verification for test environment");
        }

        // Verify SuperBank is set
        address superBank = governor.getAddress(governor.SUPER_BANK());
        console2.log("[Config Check] SuperBank:", superBank);
        require(superBank == peripheryContracts.superBank, "SMOKE_TEST_FAILED: SuperBank mismatch");
        require(superBank != address(0), "SMOKE_TEST_FAILED: SuperBank not set");

        // Verify UP token is set
        {
            address upAddr = governor.getAddress(governor.UP());
            console2.log("[Config Check] UP token:", upAddr);
            require(upAddr != address(0), "SMOKE_TEST_FAILED: UP token not set");
        }

        // Verify UPKEEP_TOKEN is set
        {
            address upkeepAddr = governor.getAddress(governor.UPKEEP_TOKEN());
            console2.log("[Config Check] UPKEEP_TOKEN:", upkeepAddr);
            require(upkeepAddr != address(0), "SMOKE_TEST_FAILED: UPKEEP_TOKEN not set");
        }

        // Verify validator configuration
        (, address[] memory validatorAddrs,, uint256 quorum) = governor.getValidatorConfig();
        console2.log("[Config Check] Validator count:", validatorAddrs.length);
        console2.log("[Config Check] Quorum:", quorum);
        require(validatorAddrs.length > 0, "SMOKE_TEST_FAILED: No validators configured");
        require(quorum == INITIAL_VALIDATOR_QUORUM, "SMOKE_TEST_FAILED: Quorum mismatch");

        // Verify oracle feeds return valid prices via SuperOracle integration
        // Skip for test environment (env == 1) since oracles may not be available on vnet
        if (env != 1) {
            _verifyOracleFeeds(peripheryContracts.superOracle, chainId, env);
        } else {
            console2.log("[Config Check] Skipping oracle feed verification for test environment");
        }

        console2.log("=== Smoke Test PASSED ===");
        console2.log("");
    }

    /// @notice Verify oracle feeds return valid prices via SuperOracle integration
    /// @dev Uses AVERAGE_PROVIDER to test the full oracle pipeline
    /// @param superOracleAddr The SuperOracle address
    /// @param chainId The chain ID for chain-specific UP token selection
    /// @param env The environment (0=prod, 2=staging)
    function _verifyOracleFeeds(address superOracleAddr, uint64 chainId, uint256 env) internal view {
        console2.log("");
        console2.log("=== Verifying Oracle Feeds via SuperOracle ===");
        console2.log("SuperOracle address:", superOracleAddr);

        bytes32 AVERAGE_PROVIDER = keccak256("AVERAGE_PROVIDER");
        ISuperOracle oracle = ISuperOracle(superOracleAddr);

        // Get chain-specific UP token
        address upToken;
        if (chainId == MAINNET_CHAIN_ID) {
            upToken = UP_TOKEN;
        } else if (chainId == BASE_CHAIN_ID) {
            upToken = UP_TOKEN_BASE;
        } else if (chainId == HYPEREVM_CHAIN_ID) {
            upToken = env == 2 ? UP_TOKEN_HYPEREVM_STAGING : UP_TOKEN_HYPEREVM;
        } else if (chainId == FLARE_CHAIN_ID) {
            upToken = env == 2 ? UP_TOKEN_FLARE_STAGING : UP_TOKEN_FLARE;
        } else {
            revert("UP token not configured for this chain");
        }

        // 1. Verify ETH/USD feed
        console2.log("[Feed 1] NATIVE_TOKEN -> USD_TOKEN (ETH/USD):");
        {
            uint256 oneEth = 1e18;
            (uint256 ethUsdQuote,, uint256 totalProviders, uint256 availableProviders) =
                oracle.getQuoteFromProvider(oneEth, NATIVE_TOKEN, USD_TOKEN, AVERAGE_PROVIDER);

            console2.log("  1 ETH = %s USD (18 decimals)", ethUsdQuote);
            console2.log("  Total providers:", totalProviders);
            console2.log("  Available providers:", availableProviders);

            require(ethUsdQuote > 0, "SMOKE_TEST_FAILED: ETH/USD quote is zero");
            require(availableProviders > 0, "SMOKE_TEST_FAILED: No available providers for ETH/USD");
            console2.log("  Status: VALID");
        }

        // 2. Verify GAS -> WEI feed
        // Note: On L2 chains, the gas oracle (SuperformGasOracle) requires keeper initialization
        // Skip validation if the oracle hasn't been initialized yet
        console2.log("[Feed 2] GAS_QUOTE -> WEI_QUOTE (Gas Price):");
        {
            uint256 oneGasUnit = 1;
            try oracle.getQuoteFromProvider(oneGasUnit, GAS_QUOTE, WEI_QUOTE, AVERAGE_PROVIDER) returns (
                uint256 gasWeiQuote, uint256, uint256 totalProviders, uint256 availableProviders
            ) {
                console2.log("  1 gas unit = %s wei", gasWeiQuote);
                console2.log("  Total providers:", totalProviders);
                console2.log("  Available providers:", availableProviders);

                if (gasWeiQuote > 0 && availableProviders > 0) {
                    console2.log("  Status: VALID");
                } else {
                    console2.log("  Status: NOT INITIALIZED (keeper needs to set price)");
                }
            } catch {
                console2.log("  Status: NOT INITIALIZED (keeper needs to set price)");
                console2.log("  [WARNING] GAS oracle not ready - run keeper to initialize");
            }
        }

        // 3. Verify UP -> USD feed
        console2.log("[Feed 3] UP_TOKEN -> USD_TOKEN (UP/USD):");
        console2.log("  UP token address:", upToken);
        {
            uint256 oneUp = 1e18;
            (uint256 upUsdQuote,, uint256 totalProviders, uint256 availableProviders) =
                oracle.getQuoteFromProvider(oneUp, upToken, USD_TOKEN, AVERAGE_PROVIDER);

            console2.log("  1 UP = %s USD (18 decimals)", upUsdQuote);
            console2.log("  Total providers:", totalProviders);
            console2.log("  Available providers:", availableProviders);

            require(upUsdQuote > 0, "SMOKE_TEST_FAILED: UP/USD quote is zero");
            require(availableProviders > 0, "SMOKE_TEST_FAILED: No available providers for UP/USD");
            console2.log("  Status: VALID");
        }

        console2.log("=== All Oracle Feeds Verified via SuperOracle ===");
    }
}

```

### ./script/DeployValidatorBonding.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { ValidatorBonding } from "../src/ValidatorBonding.sol";
import { DeterministicDeployerLib } from "lib/v2-core/src/vendor/nexus/DeterministicDeployerLib.sol";
import { console2 } from "forge-std/console2.sol";

/// @title DeployValidatorBonding
/// @notice Deployment script for ValidatorBonding - sUP bonding module for Superform validators
/// @dev Base-only deployment. Uses deterministic addresses via DeterministicDeployerLib.
contract DeployValidatorBonding is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                              CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Contract key for ValidatorBonding
    string internal constant VALIDATOR_BONDING_KEY = "ValidatorBonding";

    /// @notice sUP SuperVault address on Base mainnet (asset = UP)
    address internal constant SUP_VAULT_BASE = 0x2c71f70e2Ec720AE061Ae7E0316fC9654d94f417;

    /// @notice Minimum bond requirement: 1M sUP
    uint256 internal constant MINIMUM_BOND = 1_000_000e18;

    /// @notice Unbonding period: 7 days
    uint256 internal constant UNBONDING_PERIOD = 7 days;

    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Deploy ValidatorBonding on Base
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param branchName Branch name for vnet deployments (required when env == 1, ignored otherwise)
    function run(uint256 env, string calldata branchName) external broadcast(env) {
        _validateEnvAndBranchName(env, branchName);
        _setBaseConfiguration(env, branchName);

        address governor_ = GOVERNOR;
        address admin = SUPER_GOVERNOR_ADDRESS;
        address supToken = _getSupTokenForEnv(env);

        _deploy(env, governor_, admin, supToken, branchName);
    }

    /// @notice Check if ValidatorBonding is deployed on Base
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param branchName Branch name for vnet deployments (required when env == 1, ignored otherwise)
    function runCheck(uint256 env, string calldata branchName) external broadcast(env) {
        _validateEnvAndBranchName(env, branchName);
        _setBaseConfiguration(env, branchName);

        address governor_ = GOVERNOR;
        address admin = SUPER_GOVERNOR_ADDRESS;
        address supToken = _getSupTokenForEnv(env);

        console2.log("====== ValidatorBonding Deployment Check ======");
        console2.log("Chain ID:", BASE_CHAIN_ID);
        console2.log("Environment:", env);
        if (env == 1) {
            console2.log("Branch Name:", branchName);
        }
        console2.log("sUP Token:", supToken);
        console2.log("Admin (SUPER_GOVERNOR_ADDRESS):", admin);
        console2.log("Governor:", governor_);
        console2.log("Minimum Bond:", MINIMUM_BOND);
        console2.log("Unbonding Period:", UNBONDING_PERIOD);
        console2.log("");

        address bondingAddr = _computeAddress(env, supToken, admin, governor_);
        bool isDeployed = bondingAddr.code.length > 0;

        console2.log("Computed address:", bondingAddr);
        console2.log("Is deployed:", isDeployed);

        if (isDeployed) {
            ValidatorBonding bondingContract = ValidatorBonding(bondingAddr);
            console2.log("");
            console2.log("=== Bonding State ===");
            console2.log("SUP_TOKEN:", address(bondingContract.SUP_TOKEN()));
            console2.log("minimumBond:", bondingContract.minimumBond());
            console2.log("unbondingPeriod:", bondingContract.unbondingPeriod());
            console2.log(
                "Has DEFAULT_ADMIN_ROLE:", bondingContract.hasRole(bondingContract.DEFAULT_ADMIN_ROLE(), admin)
            );
            console2.log(
                "Has GOVERNOR_ROLE:", bondingContract.hasRole(bondingContract.GOVERNOR_ROLE(), governor_)
            );
            console2.log("Operator count:", bondingContract.getOperatorCount());
        }

        console2.log("");
        console2.log("====== Check Complete ======");
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Get sUP token address for the given environment
    /// @dev Currently only production is supported. To deploy to staging/vnet, add the appropriate
    ///      sUP address for that environment and uncomment the corresponding branch.
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @return supToken The sUP token address
    function _getSupTokenForEnv(uint256 env) internal pure returns (address supToken) {
        if (env == 0) {
            supToken = SUP_VAULT_BASE;
        } else {
            // TODO: add staging/vnet sUP addresses when available
            revert("STAGING_SUP_NOT_CONFIGURED: set a staging sUP address before deploying to non-prod");
        }
    }

    /// @notice Internal deployment function
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param governor_ Governor address (receives GOVERNOR_ROLE — for slash, parameter proposals)
    /// @param admin Admin address (receives DEFAULT_ADMIN_ROLE)
    /// @param supToken sUP token address
    /// @param branchName Branch name for vnet deployments
    function _deploy(
        uint256 env,
        address governor_,
        address admin,
        address supToken,
        string calldata branchName
    )
        internal
    {
        console2.log("====== Deploying ValidatorBonding ======");
        console2.log("Chain ID:", BASE_CHAIN_ID);
        console2.log("Environment:", env);
        if (env == 1) {
            console2.log("Branch Name:", branchName);
        }
        console2.log("sUP Token:", supToken);
        console2.log("Admin:", admin);
        console2.log("Governor:", governor_);
        console2.log("Minimum Bond:", MINIMUM_BOND);
        console2.log("Unbonding Period:", UNBONDING_PERIOD);
        console2.log("");

        // Validate inputs
        require(supToken != address(0), "INVALID_SUP_TOKEN");
        require(admin != address(0), "INVALID_ADMIN");
        require(governor_ != address(0), "INVALID_GOVERNOR");

        // Get bytecode from generated artifacts
        bytes memory bytecode = __getBytecode(VALIDATOR_BONDING_KEY, env);
        require(bytecode.length > 0, "BYTECODE_NOT_FOUND");

        // Deploy
        address bondingAddr = __deployContract(
            VALIDATOR_BONDING_KEY,
            BASE_CHAIN_ID,
            __getSalt(VALIDATOR_BONDING_KEY),
            abi.encodePacked(bytecode, abi.encode(supToken, MINIMUM_BOND, UNBONDING_PERIOD, admin, governor_))
        );

        // Verify deployment
        ValidatorBonding bondingContract = ValidatorBonding(bondingAddr);
        require(address(bondingContract.SUP_TOKEN()) == supToken, "SUP_TOKEN_MISMATCH");
        require(bondingContract.minimumBond() == MINIMUM_BOND, "MINIMUM_BOND_MISMATCH");
        require(bondingContract.unbondingPeriod() == UNBONDING_PERIOD, "UNBONDING_PERIOD_MISMATCH");
        require(bondingContract.hasRole(bondingContract.DEFAULT_ADMIN_ROLE(), admin), "ADMIN_ROLE_MISMATCH");
        require(bondingContract.hasRole(bondingContract.GOVERNOR_ROLE(), governor_), "GOVERNOR_ROLE_MISMATCH");

        console2.log("");
        console2.log("=== Deployment Verification ===");
        console2.log("ValidatorBonding deployed at:", bondingAddr);
        console2.log("sUP Token verified:", supToken);
        console2.log("Admin verified:", admin);
        console2.log("Governor verified:", governor_);
        console2.log("Minimum Bond verified:", MINIMUM_BOND);
        console2.log("Unbonding Period verified:", UNBONDING_PERIOD);

        // Write JSON output
        _writeBondingJson(env, bondingAddr, branchName);

        console2.log("");
        console2.log("====== Deployment Complete ======");
    }

    /// @notice Merge ValidatorBonding address into {ChainName}-latest.json
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param bondingAddr Deployed ValidatorBonding address
    /// @param branchName Branch name for vnet deployments
    function _writeBondingJson(uint256 env, address bondingAddr, string calldata branchName) internal {
        string memory root = vm.projectRoot();
        string memory envFolder;
        if (env == 0) {
            envFolder = "prod";
        } else if (env == 1) {
            envFolder = branchName;
        } else {
            envFolder = "staging";
        }

        string memory chainName = chainNames[BASE_CHAIN_ID];
        string memory outputFolder = string(
            abi.encodePacked(root, "/script/output/", envFolder, "/", vm.toString(uint256(BASE_CHAIN_ID)), "/")
        );

        // Create directory if it doesn't exist
        vm.createDir(outputFolder, true);

        string memory outputPath = string(abi.encodePacked(outputFolder, chainName, "-latest.json"));

        // Merge ValidatorBonding address into existing JSON
        vm.writeJson(vm.toString(bondingAddr), outputPath, ".ValidatorBonding");

        console2.log("");
        console2.log("ValidatorBonding merged into:", outputPath);
    }

    /// @notice Compute the deterministic address for ValidatorBonding
    /// @param env Environment (0 = prod, 1 = vnet, 2 = staging)
    /// @param supToken sUP token address
    /// @param admin Admin address
    /// @param governor_ Governor address
    function _computeAddress(
        uint256 env,
        address supToken,
        address admin,
        address governor_
    )
        internal
        view
        returns (address)
    {
        bytes memory bytecode = __getBytecode(VALIDATOR_BONDING_KEY, env);
        require(bytecode.length > 0, "BYTECODE_NOT_FOUND");
        return DeterministicDeployerLib.computeAddress(
            abi.encodePacked(bytecode, abi.encode(supToken, MINIMUM_BOND, UNBONDING_PERIOD, admin, governor_)),
            __getSalt(VALIDATOR_BONDING_KEY)
        );
    }
}

```

### ./script/GenerateDVNCalldata.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { SetConfigParam } from "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/IMessageLibManager.sol";
import { UlnConfig } from "@layerzerolabs/lz-evm-messagelib-v2/contracts/uln/UlnBase.sol";

/// @notice Generate setConfig calldata for updating DVNs on Ethereum (send-only) - outputs to markdown file
contract GenerateDVNCalldataETH is Script {
    address internal constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    address internal constant UP_OFT_ADAPTER = 0x722ff7C0665F4b1823c9C4cFcDF73A43de5865BD;
    address internal constant SEND_LIB = 0xbB2Ea70C9E858123480642Cf96acbcCE1372dCe1;

    uint32 internal constant BASE_EID = 30184;
    uint32 internal constant HYPEREVM_EID = 30367;
    uint32 internal constant FLARE_EID = 30295;
    uint32 internal constant ULN_CONFIG_TYPE = 2;

    // DVNs on Ethereum (sorted ascending)
    address internal constant DVN_LZ = 0x589dEDbD617e0CBcB916A9223F4d1300c294236b;
    address internal constant DVN_SUPERFORM = 0x7518f30bd5867b5fA86702556245Dead173afE46;
    address internal constant DVN_NETHERMIND = 0xa59BA433ac34D2927232918Ef5B2eaAfcF130BA5;
    address internal constant DVN_GOOGLE = 0xD56e4eAb23cb81f43168F9F45211Eb027b9aC7cc;

    string internal outputPath;

    function run() public {
        require(DVN_LZ < DVN_SUPERFORM && DVN_SUPERFORM < DVN_NETHERMIND && DVN_NETHERMIND < DVN_GOOGLE, "DVNs not sorted");

        outputPath = string.concat(vm.projectRoot(), "/script/output/dvn-calldata-ethereum.md");

        address[] memory dvns = new address[](4);
        dvns[0] = DVN_LZ;
        dvns[1] = DVN_SUPERFORM;
        dvns[2] = DVN_NETHERMIND;
        dvns[3] = DVN_GOOGLE;

        _writeHeader(dvns);
        _writeSendConfig("Base", BASE_EID, dvns, 15);
        _writeSendConfig("HyperEVM", HYPEREVM_EID, dvns, 15);
        _writeSendConfig("Flare", FLARE_EID, dvns, 15);

        console2.log("Written to:", outputPath);
    }

    function _writeHeader(address[] memory dvns) internal {
        vm.writeFile(outputPath, "# DVN Update Calldata - Ethereum (Send Only)\n\n");
        _append("## How to Execute on Etherscan\n\n");
        _append(string.concat("1. Go to LZ Endpoint on Etherscan: `", vm.toString(LZ_ENDPOINT), "`\n"));
        _append("2. Navigate to **Contract** > **Write as Proxy** tab\n");
        _append("3. Connect your wallet\n");
        _append("4. Find function **`setConfig`** (function #12)\n");
        _append("5. For each transaction below, paste the parameters into the form fields\n");
        _append("6. Alternatively, use the **Write Contract** tab and paste the **Full calldata** directly\n\n");
        _append("---\n\n");
        _append(string.concat("**Target:** LZ Endpoint [`", vm.toString(LZ_ENDPOINT), "`](https://etherscan.io/address/", vm.toString(LZ_ENDPOINT), "#writeProxyContract)\n\n"));
        _append(string.concat("**OApp:** UpOFTAdapter `", vm.toString(UP_OFT_ADAPTER), "`\n\n"));
        _append(string.concat("**Send Library:** `", vm.toString(SEND_LIB), "`\n\n"));
        _append("**DVNs (4 required, sorted ascending):**\n\n");
        _append("| # | DVN | Address |\n|---|-----|-------|\n");
        _append(string.concat("| 1 | LayerZero Labs | `", vm.toString(dvns[0]), "` |\n"));
        _append(string.concat("| 2 | Superform | `", vm.toString(dvns[1]), "` |\n"));
        _append(string.concat("| 3 | Nethermind | `", vm.toString(dvns[2]), "` |\n"));
        _append(string.concat("| 4 | Google Cloud | `", vm.toString(dvns[3]), "` |\n\n---\n\n"));
    }

    function _writeSendConfig(string memory name, uint32 remoteEid, address[] memory dvns, uint64 confirmations)
        internal
    {
        UlnConfig memory uln = _makeUlnConfig(confirmations, dvns);
        SetConfigParam[] memory params = new SetConfigParam[](1);
        params[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));
        bytes memory cd = abi.encodeWithSignature(
            "setConfig(address,address,(uint32,uint32,bytes)[])", UP_OFT_ADAPTER, SEND_LIB, params
        );

        _append(string.concat("## TX: ETH -> ", name, " Send Config\n\n"));
        _append(string.concat("Sets send-side DVNs for the ETH -> ", name, " pathway (", vm.toString(uint256(confirmations)), " ETH block confirmations)\n\n"));
        _append("### Etherscan `setConfig` form fields\n\n");
        _append(string.concat("**`_oapp` (address):**\n```\n", vm.toString(UP_OFT_ADAPTER), "\n```\n\n"));
        _append(string.concat("**`_lib` (address):**\n```\n", vm.toString(SEND_LIB), "\n```\n\n"));
        _append(string.concat("**`_params` (tuple[]):** paste this JSON into the field:\n```\n[[", vm.toString(uint256(remoteEid)), ",2,\"", vm.toString(abi.encode(uln)), "\"]]\n```\n\n"));
        _append(string.concat("**Full calldata (alternative - paste into raw tx input):**\n```\n", vm.toString(cd), "\n```\n\n---\n\n"));
    }

    function _append(string memory data) internal {
        vm.writeLine(outputPath, data);
    }

    function _makeUlnConfig(uint64 confirmations, address[] memory dvns) internal pure returns (UlnConfig memory) {
        return UlnConfig({
            confirmations: confirmations,
            requiredDVNCount: 4,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });
    }
}

/// @notice Generate setConfig calldata for updating DVNs on Base (send-only) - outputs to markdown file
contract GenerateDVNCalldataBase is Script {
    address internal constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    address internal constant UP_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    address internal constant SEND_LIB = 0xB5320B0B3a13cC860893E2Bd79FCd7e13484Dda2;

    uint32 internal constant ETH_EID = 30101;
    uint32 internal constant HYPEREVM_EID = 30367;
    uint32 internal constant FLARE_EID = 30295;
    uint32 internal constant ULN_CONFIG_TYPE = 2;

    // DVNs on Base (sorted ascending)
    address internal constant DVN_LZ = 0x9e059a54699a285714207b43B055483E78FAac25;
    address internal constant DVN_NETHERMIND = 0xcd37CA043f8479064e10635020c65FfC005d36f6;
    address internal constant DVN_GOOGLE = 0xD56e4eAb23cb81f43168F9F45211Eb027b9aC7cc;
    address internal constant DVN_SUPERFORM = 0xEb62f578497Bdc351dD650853a751135212fAF49;

    string internal outputPath;

    function run() public {
        require(DVN_LZ < DVN_NETHERMIND && DVN_NETHERMIND < DVN_GOOGLE && DVN_GOOGLE < DVN_SUPERFORM, "DVNs not sorted");

        outputPath = string.concat(vm.projectRoot(), "/script/output/dvn-calldata-base.md");

        address[] memory dvns = new address[](4);
        dvns[0] = DVN_LZ;
        dvns[1] = DVN_NETHERMIND;
        dvns[2] = DVN_GOOGLE;
        dvns[3] = DVN_SUPERFORM;

        _writeHeader(dvns);
        _writeSendConfig("ETH", ETH_EID, dvns, 10);
        _writeSendConfig("HyperEVM", HYPEREVM_EID, dvns, 10);
        _writeSendConfig("Flare", FLARE_EID, dvns, 10);

        console2.log("Written to:", outputPath);
    }

    function _writeHeader(address[] memory dvns) internal {
        vm.writeFile(outputPath, "# DVN Update Calldata - Base (Send Only)\n\n");
        _append("## How to Execute on Basescan\n\n");
        _append(string.concat("1. Go to LZ Endpoint on Basescan: `", vm.toString(LZ_ENDPOINT), "`\n"));
        _append("2. Navigate to **Contract** > **Write as Proxy** tab\n");
        _append("3. Connect your wallet\n");
        _append("4. Find function **`setConfig`** (function #12)\n");
        _append("5. For each transaction below, paste the parameters into the form fields\n");
        _append("6. Alternatively, use the **Write Contract** tab and paste the **Full calldata** directly\n\n");
        _append("---\n\n");
        _append(string.concat("**Target:** LZ Endpoint [`", vm.toString(LZ_ENDPOINT), "`](https://basescan.org/address/", vm.toString(LZ_ENDPOINT), "#writeProxyContract)\n\n"));
        _append(string.concat("**OApp:** UpOFT `", vm.toString(UP_OFT), "`\n\n"));
        _append(string.concat("**Send Library:** `", vm.toString(SEND_LIB), "`\n\n"));
        _append("**DVNs (4 required, sorted ascending):**\n\n");
        _append("| # | DVN | Address |\n|---|-----|-------|\n");
        _append(string.concat("| 1 | LayerZero Labs | `", vm.toString(dvns[0]), "` |\n"));
        _append(string.concat("| 2 | Nethermind | `", vm.toString(dvns[1]), "` |\n"));
        _append(string.concat("| 3 | Google Cloud | `", vm.toString(dvns[2]), "` |\n"));
        _append(string.concat("| 4 | Superform | `", vm.toString(dvns[3]), "` |\n\n---\n\n"));
    }

    function _writeSendConfig(string memory name, uint32 remoteEid, address[] memory dvns, uint64 confirmations)
        internal
    {
        UlnConfig memory uln = _makeUlnConfig(confirmations, dvns);
        SetConfigParam[] memory params = new SetConfigParam[](1);
        params[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));
        bytes memory cd = abi.encodeWithSignature(
            "setConfig(address,address,(uint32,uint32,bytes)[])", UP_OFT, SEND_LIB, params
        );

        _append(string.concat("## TX: Base -> ", name, " Send Config\n\n"));
        _append(string.concat("Sets send-side DVNs for the Base -> ", name, " pathway (", vm.toString(uint256(confirmations)), " Base block confirmations)\n\n"));
        _append("### Basescan `setConfig` form fields\n\n");
        _append(string.concat("**`_oapp` (address):**\n```\n", vm.toString(UP_OFT), "\n```\n\n"));
        _append(string.concat("**`_lib` (address):**\n```\n", vm.toString(SEND_LIB), "\n```\n\n"));
        _append(string.concat("**`_params` (tuple[]):** paste this JSON into the field:\n```\n[[", vm.toString(uint256(remoteEid)), ",2,\"", vm.toString(abi.encode(uln)), "\"]]\n```\n\n"));
        _append(string.concat("**Full calldata (alternative - paste into raw tx input):**\n```\n", vm.toString(cd), "\n```\n\n---\n\n"));
    }

    function _append(string memory data) internal {
        vm.writeLine(outputPath, data);
    }

    function _makeUlnConfig(uint64 confirmations, address[] memory dvns) internal pure returns (UlnConfig memory) {
        return UlnConfig({
            confirmations: confirmations,
            requiredDVNCount: 4,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });
    }
}

```

### ./script/GenerateHyperEVMCalldata.s.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import { Script, console2 } from "forge-std/Script.sol";
import { OptionsBuilder } from "@layerzerolabs/oapp-evm/contracts/oapp/libs/OptionsBuilder.sol";

interface IOAppCore {
    function setPeer(uint32 _eid, bytes32 _peer) external;
}

interface IOAppOptionsType3 {
    struct EnforcedOptionParam {
        uint32 eid;
        uint16 msgType;
        bytes options;
    }

    function setEnforcedOptions(EnforcedOptionParam[] calldata _enforcedOptions) external;
}

interface ILayerZeroEndpointV2 {
    struct SetConfigParam {
        uint32 eid;
        uint32 configType;
        bytes config;
    }

    function setSendLibrary(address _oapp, uint32 _eid, address _newLib) external;
    function setReceiveLibrary(address _oapp, uint32 _eid, address _newLib, uint256 _gracePeriod) external;
    function setConfig(address _oapp, address _lib, SetConfigParam[] calldata _params) external;
}

/// @title GenerateHyperEVMCalldata
/// @notice Generates calldata for configuring ETH/Base -> HyperEVM OFT pathways
/// @dev Run with: forge script script/GenerateHyperEVMCalldata.s.sol -vvv
contract GenerateHyperEVMCalldata is Script {
    using OptionsBuilder for bytes;

    // LayerZero constants
    address constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    uint32 constant HYPEREVM_EID = 30367;

    // Gas limits
    uint128 constant GAS_LIMIT = 300_000;
    uint128 constant COMPOSE_GAS_LIMIT = 1_000_000;

    // Message types
    uint16 constant SEND = 1;
    uint16 constant SEND_AND_CALL = 2;

    // Config types
    uint32 constant EXECUTOR_CONFIG_TYPE = 1;
    uint32 constant ULN_CONFIG_TYPE = 2;

    // Ethereum libraries
    address constant SEND_LIB_ETH = 0xbB2Ea70C9E858123480642Cf96acbcCE1372dCe1;
    address constant RECEIVE_LIB_ETH = 0xc02Ab410f0734EFa3F14628780e6e695156024C2;
    address constant DVN1_ETH = 0x589dEDbD617e0CBcB916A9223F4d1300c294236b;
    address constant EXECUTOR_ETH = 0x173272739Bd7Aa6e4e214714048a9fE699453059;

    // Base libraries
    address constant SEND_LIB_BASE = 0xB5320B0B3a13cC860893E2Bd79FCd7e13484Dda2;
    address constant RECEIVE_LIB_BASE = 0xc70AB6f32772f59fBfc23889Caf4Ba3376C84bAf;
    address constant DVN1_BASE = 0x9e059a54699a285714207b43B055483E78FAac25;
    address constant EXECUTOR_BASE = 0x2CCA08ae69E0C44b18a57Ab2A87644234dAebaE4;

    // Prod OFT addresses
    address constant ETH_ADAPTER = 0x722ff7C0665F4b1823c9C4cFcDF73A43de5865BD;
    address constant BASE_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    address constant HYPEREVM_OFT = 0x642fFC3496AcA19106BAB7A42F1F221a329654fe;

    // ULN Config struct
    struct UlnConfig {
        uint64 confirmations;
        uint8 requiredDVNCount;
        uint8 optionalDVNCount;
        uint8 optionalDVNThreshold;
        address[] requiredDVNs;
        address[] optionalDVNs;
    }

    // Executor Config struct
    struct ExecutorConfig {
        uint32 maxMessageSize;
        address executor;
    }

    function run() public view {
        console2.log("================================================================================");
        console2.log("CALLDATA FOR ETH/BASE -> HYPEREVM CONFIGURATION");
        console2.log("================================================================================");
        console2.log("");

        _generateEthereumCalldata();
        _generateBaseCalldata();
    }

    function _generateEthereumCalldata() internal view {
        console2.log("================== ETHEREUM TRANSACTIONS ==================");
        console2.log("Target OFT Adapter:", ETH_ADAPTER);
        console2.log("LZ Endpoint:", LZ_ENDPOINT);
        console2.log("");

        // 1. setPeer
        console2.log("--- TX 1: setPeer on UpOFTAdapter ---");
        console2.log("To:", ETH_ADAPTER);
        bytes memory setPeerCalldata = abi.encodeWithSelector(
            IOAppCore.setPeer.selector, HYPEREVM_EID, bytes32(uint256(uint160(HYPEREVM_OFT)))
        );
        console2.log("Calldata:");
        console2.logBytes(setPeerCalldata);
        console2.log("");

        // 2. setEnforcedOptions
        console2.log("--- TX 2: setEnforcedOptions on UpOFTAdapter ---");
        console2.log("To:", ETH_ADAPTER);
        bytes memory enforcedOptionsCalldata = _getEnforcedOptionsCalldata(HYPEREVM_EID);
        console2.log("Calldata:");
        console2.logBytes(enforcedOptionsCalldata);
        console2.log("");

        // 3. setSendLibrary
        console2.log("--- TX 3: setSendLibrary on LZ Endpoint ---");
        console2.log("To:", LZ_ENDPOINT);
        bytes memory setSendLibCalldata =
            abi.encodeWithSelector(ILayerZeroEndpointV2.setSendLibrary.selector, ETH_ADAPTER, HYPEREVM_EID, SEND_LIB_ETH);
        console2.log("Calldata:");
        console2.logBytes(setSendLibCalldata);
        console2.log("");

        // 4. setReceiveLibrary
        console2.log("--- TX 4: setReceiveLibrary on LZ Endpoint ---");
        console2.log("To:", LZ_ENDPOINT);
        bytes memory setReceiveLibCalldata = abi.encodeWithSelector(
            ILayerZeroEndpointV2.setReceiveLibrary.selector,
            ETH_ADAPTER,
            HYPEREVM_EID,
            RECEIVE_LIB_ETH,
            0 // gracePeriod
        );
        console2.log("Calldata:");
        console2.logBytes(setReceiveLibCalldata);
        console2.log("");

        // 5. setConfig for SendLib (Executor + ULN)
        console2.log("--- TX 5: setConfig (SendLib) on LZ Endpoint ---");
        console2.log("To:", LZ_ENDPOINT);
        bytes memory setSendConfigCalldata = _getSendConfigCalldata(ETH_ADAPTER, SEND_LIB_ETH, true);
        console2.log("Calldata:");
        console2.logBytes(setSendConfigCalldata);
        console2.log("");

        // 6. setConfig for ReceiveLib (ULN only)
        console2.log("--- TX 6: setConfig (ReceiveLib) on LZ Endpoint ---");
        console2.log("To:", LZ_ENDPOINT);
        bytes memory setReceiveConfigCalldata = _getReceiveConfigCalldata(ETH_ADAPTER, RECEIVE_LIB_ETH, true);
        console2.log("Calldata:");
        console2.logBytes(setReceiveConfigCalldata);
        console2.log("");
    }

    function _generateBaseCalldata() internal view {
        console2.log("================== BASE TRANSACTIONS ==================");
        console2.log("Target OFT:", BASE_OFT);
        console2.log("LZ Endpoint:", LZ_ENDPOINT);
        console2.log("");

        // 1. setPeer
        console2.log("--- TX 1: setPeer on UpOFT ---");
        console2.log("To:", BASE_OFT);
        bytes memory setPeerCalldata = abi.encodeWithSelector(
            IOAppCore.setPeer.selector, HYPEREVM_EID, bytes32(uint256(uint160(HYPEREVM_OFT)))
        );
        console2.log("Calldata:");
        console2.logBytes(setPeerCalldata);
        console2.log("");

        // 2. setEnforcedOptions
        console2.log("--- TX 2: setEnforcedOptions on UpOFT ---");
        console2.log("To:", BASE_OFT);
        bytes memory enforcedOptionsCalldata = _getEnforcedOptionsCalldata(HYPEREVM_EID);
        console2.log("Calldata:");
        console2.logBytes(enforcedOptionsCalldata);
        console2.log("");

        // 3. setSendLibrary
        console2.log("--- TX 3: setSendLibrary on LZ Endpoint ---");
        console2.log("To:", LZ_ENDPOINT);
        bytes memory setSendLibCalldata =
            abi.encodeWithSelector(ILayerZeroEndpointV2.setSendLibrary.selector, BASE_OFT, HYPEREVM_EID, SEND_LIB_BASE);
        console2.log("Calldata:");
        console2.logBytes(setSendLibCalldata);
        console2.log("");

        // 4. setReceiveLibrary
        console2.log("--- TX 4: setReceiveLibrary on LZ Endpoint ---");
        console2.log("To:", LZ_ENDPOINT);
        bytes memory setReceiveLibCalldata = abi.encodeWithSelector(
            ILayerZeroEndpointV2.setReceiveLibrary.selector,
            BASE_OFT,
            HYPEREVM_EID,
            RECEIVE_LIB_BASE,
            0 // gracePeriod
        );
        console2.log("Calldata:");
        console2.logBytes(setReceiveLibCalldata);
        console2.log("");

        // 5. setConfig for SendLib (Executor + ULN)
        console2.log("--- TX 5: setConfig (SendLib) on LZ Endpoint ---");
        console2.log("To:", LZ_ENDPOINT);
        bytes memory setSendConfigCalldata = _getSendConfigCalldata(BASE_OFT, SEND_LIB_BASE, false);
        console2.log("Calldata:");
        console2.logBytes(setSendConfigCalldata);
        console2.log("");

        // 6. setConfig for ReceiveLib (ULN only)
        console2.log("--- TX 6: setConfig (ReceiveLib) on LZ Endpoint ---");
        console2.log("To:", LZ_ENDPOINT);
        bytes memory setReceiveConfigCalldata = _getReceiveConfigCalldata(BASE_OFT, RECEIVE_LIB_BASE, false);
        console2.log("Calldata:");
        console2.logBytes(setReceiveConfigCalldata);
        console2.log("");
    }

    function _getEnforcedOptionsCalldata(uint32 dstEid) internal view returns (bytes memory) {
        bytes memory sendOptions = OptionsBuilder.newOptions().addExecutorLzReceiveOption(GAS_LIMIT, 0);

        bytes memory sendAndCallOptions =
            OptionsBuilder.newOptions().addExecutorLzReceiveOption(GAS_LIMIT, 0).addExecutorLzComposeOption(
                0, COMPOSE_GAS_LIMIT, 0
            );

        IOAppOptionsType3.EnforcedOptionParam[] memory enforcedOptions =
            new IOAppOptionsType3.EnforcedOptionParam[](2);
        enforcedOptions[0] =
            IOAppOptionsType3.EnforcedOptionParam({ eid: dstEid, msgType: SEND, options: sendOptions });
        enforcedOptions[1] =
            IOAppOptionsType3.EnforcedOptionParam({ eid: dstEid, msgType: SEND_AND_CALL, options: sendAndCallOptions });

        return abi.encodeWithSelector(IOAppOptionsType3.setEnforcedOptions.selector, enforcedOptions);
    }

    function _getSendConfigCalldata(
        address oapp,
        address sendLib,
        bool isEthereum
    )
        internal
        pure
        returns (bytes memory)
    {
        address[] memory requiredDVNs = new address[](1);
        requiredDVNs[0] = isEthereum ? DVN1_ETH : DVN1_BASE;

        address[] memory optionalDVNs = new address[](0);

        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: isEthereum ? 15 : 10,
            requiredDVNCount: 1,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: requiredDVNs,
            optionalDVNs: optionalDVNs
        });

        ExecutorConfig memory execConfig =
            ExecutorConfig({ maxMessageSize: 10_000, executor: isEthereum ? EXECUTOR_ETH : EXECUTOR_BASE });

        ILayerZeroEndpointV2.SetConfigParam[] memory params = new ILayerZeroEndpointV2.SetConfigParam[](2);
        params[0] = ILayerZeroEndpointV2.SetConfigParam({
            eid: HYPEREVM_EID,
            configType: EXECUTOR_CONFIG_TYPE,
            config: abi.encode(execConfig)
        });
        params[1] = ILayerZeroEndpointV2.SetConfigParam({
            eid: HYPEREVM_EID,
            configType: ULN_CONFIG_TYPE,
            config: abi.encode(ulnConfig)
        });

        return abi.encodeWithSelector(ILayerZeroEndpointV2.setConfig.selector, oapp, sendLib, params);
    }

    function _getReceiveConfigCalldata(
        address oapp,
        address receiveLib,
        bool isEthereum
    )
        internal
        pure
        returns (bytes memory)
    {
        address[] memory requiredDVNs = new address[](1);
        requiredDVNs[0] = isEthereum ? DVN1_ETH : DVN1_BASE;

        address[] memory optionalDVNs = new address[](0);

        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: 1, // HyperEVM confirmations
            requiredDVNCount: 1,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: requiredDVNs,
            optionalDVNs: optionalDVNs
        });

        ILayerZeroEndpointV2.SetConfigParam[] memory params = new ILayerZeroEndpointV2.SetConfigParam[](1);
        params[0] = ILayerZeroEndpointV2.SetConfigParam({
            eid: HYPEREVM_EID,
            configType: ULN_CONFIG_TYPE,
            config: abi.encode(ulnConfig)
        });

        return abi.encodeWithSelector(ILayerZeroEndpointV2.setConfig.selector, oapp, receiveLib, params);
    }
}

```

### ./script/PinLibrariesBaseFlare.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { ILayerZeroEndpointV2 } from
    "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/ILayerZeroEndpointV2.sol";

/// @notice Pin send and receive libraries on Base for the Base <-> Flare pathway
/// This must be done before DVN configs can take effect for this pathway
contract PinLibrariesBaseFlare is Script {
    address internal constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    address internal constant BASE_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;

    address internal constant SEND_LIB_BASE = 0xB5320B0B3a13cC860893E2Bd79FCd7e13484Dda2;
    address internal constant RECEIVE_LIB_BASE = 0xc70AB6f32772f59fBfc23889Caf4Ba3376C84bAf;

    uint32 internal constant FLARE_EID = 30295;

    function run() public {
        require(block.chainid == 8453, "Must run on Base");

        console2.log("====== Pin Libraries on Base for Flare pathway ======");
        console2.log("OFT:", BASE_OFT);
        console2.log("Send Library:", SEND_LIB_BASE);
        console2.log("Receive Library:", RECEIVE_LIB_BASE);
        console2.log("Remote EID (Flare):", FLARE_EID);
        console2.log("");

        vm.startBroadcast();

        ILayerZeroEndpointV2 endpoint = ILayerZeroEndpointV2(LZ_ENDPOINT);

        console2.log("TX 1: setSendLibrary (Base -> Flare)...");
        endpoint.setSendLibrary(BASE_OFT, FLARE_EID, SEND_LIB_BASE);

        console2.log("TX 2: setReceiveLibrary (Base <- Flare)...");
        endpoint.setReceiveLibrary(BASE_OFT, FLARE_EID, RECEIVE_LIB_BASE, 0);

        vm.stopBroadcast();

        console2.log("");
        console2.log("Libraries pinned on Base for Flare pathway!");
    }
}

```

### ./script/ProposeUpkeepPause.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { SuperGovernor } from "../src/SuperGovernor.sol";
import { console2 } from "forge-std/console2.sol";

/// @title ProposeUpkeepPause
/// @notice Emergency script to propose pausing upkeep payments on SuperGovernor
/// @dev This script should only be run on mainnet (chain ID 1)
/// @dev The script proposes to disable upkeep payments, which starts a timelock period
contract ProposeUpkeepPause is Script {
    /*//////////////////////////////////////////////////////////////
                            CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Production SuperGovernor address on mainnet
    address internal constant PROD_SUPER_GOVERNOR = 0xB5396ef2bF8CA360cEB4166b77AFb2bed20e74d4;

    /// @notice Staging SuperGovernor address on mainnet
    address internal constant STAGING_SUPER_GOVERNOR = 0x17FBa36DBc6122C8996F7690E3378de304ac7e52;

    /// @notice Mainnet chain ID
    uint64 internal constant MAINNET_CHAIN_ID = 1;

    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Propose pausing upkeep payments (mainnet only)
    /// @param env Environment (0 = production, 2 = staging)
    /// @param chainId Chain ID (must be mainnet = 1)
    function run(uint256 env, uint64 chainId) external {
        console2.log("=== Proposing Upkeep Payments Pause ===");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);

        // Validate chain ID (mainnet only)
        require(chainId == MAINNET_CHAIN_ID, "UPKEEP_PAUSE_MAINNET_ONLY");
        console2.log("Chain validation passed: mainnet");

        // Get SuperGovernor address
        address superGovernorAddr = _getSuperGovernorAddress(env);
        require(superGovernorAddr != address(0), "SUPER_GOVERNOR_NOT_FOUND");
        console2.log("SuperGovernor address:", superGovernorAddr);

        SuperGovernor governor = SuperGovernor(superGovernorAddr);

        // Check initial state
        console2.log("");
        console2.log("=== Initial State ===");
        bool currentStatus = governor.isUpkeepPaymentsEnabled();
        console2.log("Upkeep payments currently enabled:", currentStatus);

        // Check for pending changes
        (bool proposedStatus, uint256 effectiveTime) = governor.getProposedUpkeepPaymentsStatus();
        if (effectiveTime > 0) {
            console2.log("WARNING: There is already a pending upkeep payments change");
            console2.log("  Proposed status:", proposedStatus);
            console2.log("  Effective time:", effectiveTime);
        }

        // Start broadcast
        vm.startBroadcast();

        // Propose to disable upkeep payments
        console2.log("");
        console2.log("[Step 1] Proposing to disable upkeep payments...");
        governor.proposeUpkeepPaymentsChange(false);
        console2.log("[Step 1] DONE - Proposed upkeep payments change");

        vm.stopBroadcast();

        // Verify the proposal
        _verifyProposal(governor);

        console2.log("");
        console2.log("=== Upkeep Pause Proposal Complete ===");
        console2.log("NOTE: This is a proposal only. After the timelock period,");
        console2.log("      executeUpkeepPaymentsChange() must be called to finalize.");
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Verify the proposal was registered correctly
    function _verifyProposal(SuperGovernor governor) internal view {
        console2.log("");
        console2.log("=== Verifying Proposal ===");

        (bool proposedStatus, uint256 effectiveTime) = governor.getProposedUpkeepPaymentsStatus();
        console2.log("Proposed status (should be false):", proposedStatus);
        console2.log("Effective time:", effectiveTime);
        console2.log("Current block timestamp:", block.timestamp);

        require(!proposedStatus, "VERIFICATION_FAILED: Proposed status should be false (disabled)");
        require(effectiveTime > block.timestamp, "VERIFICATION_FAILED: Effective time should be in the future");

        console2.log("PASSED: Proposal verified successfully");
    }

    /// @notice Get SuperGovernor address based on environment
    /// @dev Uses hardcoded addresses for mainnet prod/staging for reliability
    function _getSuperGovernorAddress(uint256 env) internal pure returns (address) {
        if (env == 0) {
            return PROD_SUPER_GOVERNOR;
        } else if (env == 2) {
            return STAGING_SUPER_GOVERNOR;
        }
        return address(0);
    }
}

```

### ./script/ReplaceDVNHorizenWithSuperform.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { ILayerZeroEndpointV2 } from
    "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/ILayerZeroEndpointV2.sol";
import { SetConfigParam } from "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/IMessageLibManager.sol";
import { UlnConfig } from "@layerzerolabs/lz-evm-messagelib-v2/contracts/uln/UlnBase.sol";

/// @notice Replace Horizen DVN with Superform DVN on HyperEVM OFT
/// Previous DVNs: Canary, Nethermind, Horizen, LZ Labs (4 required)
/// New DVNs:      Superform, Canary, Nethermind, LZ Labs (4 required, sorted ascending)
contract ReplaceDVNHyperEVM is Script {
    // ============ OFT ============

    address internal constant HYPEREVM_OFT = 0x642fFC3496AcA19106BAB7A42F1F221a329654fe;

    // ============ LayerZero Infra (HyperEVM) ============

    address internal constant LZ_ENDPOINT_HYPEREVM = 0x3A73033C0b1407574C76BdBAc67f126f6b4a9AA9;
    address internal constant SEND_LIB_HYPEREVM = 0xfd76d9CB0Bac839725aB79127E7411fe71b1e3CA;
    address internal constant RECEIVE_LIB_HYPEREVM = 0x7cacBe439EaD55fa1c22790330b12835c6884a91;

    // ============ EIDs ============

    uint32 internal constant ETH_EID = 30101;
    uint32 internal constant BASE_EID = 30184;
    uint32 internal constant FLARE_EID = 30295;

    // ============ Config Types ============

    uint32 internal constant ULN_CONFIG_TYPE = 2;

    // ============ Confirmations (matches current on-chain config) ============

    uint64 internal constant CONFIRMATIONS = 20;

    // ============ DVN Addresses on HyperEVM (sorted ascending) ============
    // Superform:  0x8024Cb9EF7AC7bD51994BAf25F52BD43d924A331
    // Canary:     0x83342EC538dF0460e730a8F543Fe63063e2D44C4
    // Nethermind: 0x8E49eF1DfAe17e547CA0E7526FfDA81FbaCA810A
    // LZ Labs:    0xc097ab8CD7b053326DFe9fB3E3a31a0CCe3B526f

    address internal constant DVN_SUPERFORM_HYPEREVM = 0x8024Cb9EF7AC7bD51994BAf25F52BD43d924A331;
    address internal constant DVN_CANARY_HYPEREVM = 0x83342EC538dF0460e730a8F543Fe63063e2D44C4;
    address internal constant DVN_NETHERMIND_HYPEREVM = 0x8E49eF1DfAe17e547CA0E7526FfDA81FbaCA810A;
    address internal constant DVN_LZ_HYPEREVM = 0xc097ab8CD7b053326DFe9fB3E3a31a0CCe3B526f;

    // Horizen DVN being replaced (for reference only)
    address internal constant DVN_HORIZEN_HYPEREVM = 0xBB83Ecf372CbB6daa629ea9A9A53BEC6d601F229;

    function run() public {
        require(block.chainid == 999, "Must run on HyperEVM");

        console2.log("====== Replace Horizen DVN with Superform on HyperEVM ======");
        console2.log("OFT:", HYPEREVM_OFT);
        console2.log("");
        console2.log("Removing Horizen:", DVN_HORIZEN_HYPEREVM);
        console2.log("Adding Superform:", DVN_SUPERFORM_HYPEREVM);
        console2.log("");
        console2.log("New DVNs (sorted ascending):");
        console2.log("  1. Superform:", DVN_SUPERFORM_HYPEREVM);
        console2.log("  2. Canary:", DVN_CANARY_HYPEREVM);
        console2.log("  3. Nethermind:", DVN_NETHERMIND_HYPEREVM);
        console2.log("  4. LZ Labs:", DVN_LZ_HYPEREVM);
        console2.log("");

        // Sanity check: DVNs must be sorted ascending
        require(DVN_SUPERFORM_HYPEREVM < DVN_CANARY_HYPEREVM, "DVNs not sorted: Superform >= Canary");
        require(DVN_CANARY_HYPEREVM < DVN_NETHERMIND_HYPEREVM, "DVNs not sorted: Canary >= Nethermind");
        require(DVN_NETHERMIND_HYPEREVM < DVN_LZ_HYPEREVM, "DVNs not sorted: Nethermind >= LZ");

        address[] memory dvns = new address[](4);
        dvns[0] = DVN_SUPERFORM_HYPEREVM;
        dvns[1] = DVN_CANARY_HYPEREVM;
        dvns[2] = DVN_NETHERMIND_HYPEREVM;
        dvns[3] = DVN_LZ_HYPEREVM;

        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: CONFIRMATIONS,
            requiredDVNCount: 4,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        vm.startBroadcast();

        ILayerZeroEndpointV2 endpoint = ILayerZeroEndpointV2(LZ_ENDPOINT_HYPEREVM);

        // --- ETH pathway (send + receive) ---
        console2.log("Setting send config for ETH pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, SEND_LIB_HYPEREVM, ETH_EID, ulnConfig);
        console2.log("Setting receive config for ETH pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, RECEIVE_LIB_HYPEREVM, ETH_EID, ulnConfig);

        // --- Base pathway (send + receive) ---
        console2.log("Setting send config for Base pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, SEND_LIB_HYPEREVM, BASE_EID, ulnConfig);
        console2.log("Setting receive config for Base pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, RECEIVE_LIB_HYPEREVM, BASE_EID, ulnConfig);

        // --- Flare pathway (send + receive) ---
        console2.log("Setting send config for Flare pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, SEND_LIB_HYPEREVM, FLARE_EID, ulnConfig);
        console2.log("Setting receive config for Flare pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, RECEIVE_LIB_HYPEREVM, FLARE_EID, ulnConfig);

        vm.stopBroadcast();

        console2.log("");
        console2.log("Horizen replaced with Superform on HyperEVM!");
    }

    function _setUlnConfig(
        ILayerZeroEndpointV2 endpoint,
        address oapp,
        address lib,
        uint32 remoteEid,
        UlnConfig memory uln
    ) internal {
        SetConfigParam[] memory params = new SetConfigParam[](1);
        params[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));
        endpoint.setConfig(oapp, lib, params);
    }
}

/// @notice Replace Horizen DVN with Superform DVN on Flare OFT
/// Previous DVNs: Nethermind, LZ Labs, Canary, Horizen (4 required)
/// New DVNs:      Superform, Nethermind, LZ Labs, Canary (4 required, sorted ascending)
contract ReplaceDVNFlare is Script {
    // ============ OFT ============

    address internal constant FLARE_OFT = 0xe030A89fd2b7f858c8aA47725679CA25D467dFD1;

    // ============ LayerZero Infra (Flare) ============

    address internal constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    address internal constant SEND_LIB_FLARE = 0xe1844c5D63a9543023008D332Bd3d2e6f1FE1043;
    address internal constant RECEIVE_LIB_FLARE = 0x2367325334447C5E1E0f1b3a6fB947b262F58312;

    // ============ EIDs ============

    uint32 internal constant ETH_EID = 30101;
    uint32 internal constant BASE_EID = 30184;
    uint32 internal constant HYPEREVM_EID = 30367;

    // ============ Config Types ============

    uint32 internal constant ULN_CONFIG_TYPE = 2;

    // ============ Confirmations (matches current on-chain config) ============

    uint64 internal constant CONFIRMATIONS = 20;

    // ============ DVN Addresses on Flare (sorted ascending) ============
    // Superform:  0x9B0f8cAdA2f412c17E6f848ebBd3CbDd09226A29
    // Nethermind: 0x9bCd17A654bffAa6f8fEa38D19661a7210e22196
    // LZ Labs:    0x9C061c9A4782294eeF65ef28Cb88233A987F4bdD
    // Canary:     0xD791948db16AB4373FA394B74C727DDb7FB02520

    address internal constant DVN_SUPERFORM_FLARE = 0x9B0f8cAdA2f412c17E6f848ebBd3CbDd09226A29;
    address internal constant DVN_NETHERMIND_FLARE = 0x9bCd17A654bffAa6f8fEa38D19661a7210e22196;
    address internal constant DVN_LZ_FLARE = 0x9C061c9A4782294eeF65ef28Cb88233A987F4bdD;
    address internal constant DVN_CANARY_FLARE = 0xD791948db16AB4373FA394B74C727DDb7FB02520;

    // Horizen DVN being replaced (for reference only)
    address internal constant DVN_HORIZEN_FLARE = 0xeAA5a170d2588F84773f965281F8611D61312832;

    function run() public {
        require(block.chainid == 14, "Must run on Flare");

        console2.log("====== Replace Horizen DVN with Superform on Flare ======");
        console2.log("OFT:", FLARE_OFT);
        console2.log("");
        console2.log("Removing Horizen:", DVN_HORIZEN_FLARE);
        console2.log("Adding Superform:", DVN_SUPERFORM_FLARE);
        console2.log("");
        console2.log("New DVNs (sorted ascending):");
        console2.log("  1. Superform:", DVN_SUPERFORM_FLARE);
        console2.log("  2. Nethermind:", DVN_NETHERMIND_FLARE);
        console2.log("  3. LZ Labs:", DVN_LZ_FLARE);
        console2.log("  4. Canary:", DVN_CANARY_FLARE);
        console2.log("");

        // Sanity check: DVNs must be sorted ascending
        require(DVN_SUPERFORM_FLARE < DVN_NETHERMIND_FLARE, "DVNs not sorted: Superform >= Nethermind");
        require(DVN_NETHERMIND_FLARE < DVN_LZ_FLARE, "DVNs not sorted: Nethermind >= LZ");
        require(DVN_LZ_FLARE < DVN_CANARY_FLARE, "DVNs not sorted: LZ >= Canary");

        address[] memory dvns = new address[](4);
        dvns[0] = DVN_SUPERFORM_FLARE;
        dvns[1] = DVN_NETHERMIND_FLARE;
        dvns[2] = DVN_LZ_FLARE;
        dvns[3] = DVN_CANARY_FLARE;

        UlnConfig memory ulnConfig = UlnConfig({
            confirmations: CONFIRMATIONS,
            requiredDVNCount: 4,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        vm.startBroadcast();

        ILayerZeroEndpointV2 endpoint = ILayerZeroEndpointV2(LZ_ENDPOINT);

        // --- ETH pathway (send + receive) ---
        console2.log("Setting send config for ETH pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, SEND_LIB_FLARE, ETH_EID, ulnConfig);
        console2.log("Setting receive config for ETH pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, RECEIVE_LIB_FLARE, ETH_EID, ulnConfig);

        // --- Base pathway (send + receive) ---
        console2.log("Setting send config for Base pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, SEND_LIB_FLARE, BASE_EID, ulnConfig);
        console2.log("Setting receive config for Base pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, RECEIVE_LIB_FLARE, BASE_EID, ulnConfig);

        // --- HyperEVM pathway (send + receive) ---
        console2.log("Setting send config for HyperEVM pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, SEND_LIB_FLARE, HYPEREVM_EID, ulnConfig);
        console2.log("Setting receive config for HyperEVM pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, RECEIVE_LIB_FLARE, HYPEREVM_EID, ulnConfig);

        vm.stopBroadcast();

        console2.log("");
        console2.log("Horizen replaced with Superform on Flare!");
    }

    function _setUlnConfig(
        ILayerZeroEndpointV2 endpoint,
        address oapp,
        address lib,
        uint32 remoteEid,
        UlnConfig memory uln
    ) internal {
        SetConfigParam[] memory params = new SetConfigParam[](1);
        params[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));
        endpoint.setConfig(oapp, lib, params);
    }
}

```

### ./script/ResetOFTPeers.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { IOAppCore } from "@layerzerolabs/oapp-evm/contracts/oapp/interfaces/IOAppCore.sol";

/// @notice Reset OFT peers on HyperEVM — peers were incorrectly set to address(0)
contract ResetOFTPeersHyperEVM is Script {
    // ============ Addresses ============

    address internal constant HYPEREVM_OFT = 0x642fFC3496AcA19106BAB7A42F1F221a329654fe;
    address internal constant ETH_ADAPTER = 0x722ff7C0665F4b1823c9C4cFcDF73A43de5865BD;
    address internal constant BASE_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    address internal constant FLARE_OFT = 0xe030A89fd2b7f858c8aA47725679CA25D467dFD1;

    // ============ LayerZero EIDs ============

    uint32 internal constant ETH_EID = 30101;
    uint32 internal constant BASE_EID = 30184;
    uint32 internal constant FLARE_EID = 30295;

    function run() public {
        require(block.chainid == 999, "Must run on HyperEVM");

        IOAppCore oft = IOAppCore(HYPEREVM_OFT);

        console2.log("====== Reset OFT Peers on HyperEVM ======");
        console2.log("OFT:", HYPEREVM_OFT);
        console2.log("");

        // Log current state
        console2.log("Current peers:");
        console2.log("  ETH (30101):", vm.toString(oft.peers(ETH_EID)));
        console2.log("  Base (30184):", vm.toString(oft.peers(BASE_EID)));
        console2.log("  Flare (30295):", vm.toString(oft.peers(FLARE_EID)));
        console2.log("");

        bytes32 ethPeer = bytes32(uint256(uint160(ETH_ADAPTER)));
        bytes32 basePeer = bytes32(uint256(uint160(BASE_OFT)));
        bytes32 flarePeer = bytes32(uint256(uint160(FLARE_OFT)));

        vm.startBroadcast();

        oft.setPeer(ETH_EID, ethPeer);
        oft.setPeer(BASE_EID, basePeer);
        oft.setPeer(FLARE_EID, flarePeer);

        vm.stopBroadcast();

        // Verify
        require(oft.peers(ETH_EID) == ethPeer, "ETH peer mismatch");
        require(oft.peers(BASE_EID) == basePeer, "Base peer mismatch");
        require(oft.peers(FLARE_EID) == flarePeer, "Flare peer mismatch");

        console2.log("Peers set and verified successfully!");
    }
}

/// @notice Reset OFT peers on Flare — peers were incorrectly set to address(0)
contract ResetOFTPeersFlare is Script {
    // ============ Addresses ============

    address internal constant FLARE_OFT = 0xe030A89fd2b7f858c8aA47725679CA25D467dFD1;
    address internal constant ETH_ADAPTER = 0x722ff7C0665F4b1823c9C4cFcDF73A43de5865BD;
    address internal constant BASE_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    address internal constant HYPEREVM_OFT = 0x642fFC3496AcA19106BAB7A42F1F221a329654fe;

    // ============ LayerZero EIDs ============

    uint32 internal constant ETH_EID = 30101;
    uint32 internal constant BASE_EID = 30184;
    uint32 internal constant HYPEREVM_EID = 30367;

    function run() public {
        require(block.chainid == 14, "Must run on Flare");

        IOAppCore oft = IOAppCore(FLARE_OFT);

        console2.log("====== Reset OFT Peers on Flare ======");
        console2.log("OFT:", FLARE_OFT);
        console2.log("");

        // Log current state
        console2.log("Current peers:");
        console2.log("  ETH (30101):", vm.toString(oft.peers(ETH_EID)));
        console2.log("  Base (30184):", vm.toString(oft.peers(BASE_EID)));
        console2.log("  HyperEVM (30367):", vm.toString(oft.peers(HYPEREVM_EID)));
        console2.log("");

        bytes32 ethPeer = bytes32(uint256(uint160(ETH_ADAPTER)));
        bytes32 basePeer = bytes32(uint256(uint160(BASE_OFT)));
        bytes32 hyperEvmPeer = bytes32(uint256(uint160(HYPEREVM_OFT)));

        vm.startBroadcast();

        oft.setPeer(ETH_EID, ethPeer);
        oft.setPeer(BASE_EID, basePeer);
        oft.setPeer(HYPEREVM_EID, hyperEvmPeer);

        vm.stopBroadcast();

        // Verify
        require(oft.peers(ETH_EID) == ethPeer, "ETH peer mismatch");
        require(oft.peers(BASE_EID) == basePeer, "Base peer mismatch");
        require(oft.peers(HYPEREVM_EID) == hyperEvmPeer, "HyperEVM peer mismatch");

        console2.log("Peers set and verified successfully!");
    }
}

```

### ./script/SetDelegateETHBase.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { IOAppCore } from "@layerzerolabs/oapp-evm/contracts/oapp/interfaces/IOAppCore.sol";

/// @notice Set LZ endpoint delegate to SuperGovernor on Ethereum UpOFTAdapter
/// @dev Must be called by the current OFT owner (setDelegate is onlyOwner)
contract SetDelegateETH is Script {
    address internal constant UP_OFT_ADAPTER = 0x722ff7C0665F4b1823c9C4cFcDF73A43de5865BD;
    address internal constant SUPER_GOVERNOR = 0x89226a5Fd572f380991Bb17c20c96ba91F98aD2e;

    function run() public {
        require(block.chainid == 1, "Must run on Ethereum");

        console2.log("====== Set Delegate on Ethereum UpOFTAdapter ======");
        console2.log("OApp:", UP_OFT_ADAPTER);
        console2.log("New delegate:", SUPER_GOVERNOR);

        vm.startBroadcast();
        IOAppCore(UP_OFT_ADAPTER).setDelegate(SUPER_GOVERNOR);
        vm.stopBroadcast();

        console2.log("Delegate set successfully!");
    }
}

/// @notice Set LZ endpoint delegate to SuperGovernor on Base UpOFT
/// @dev Must be called by the current OFT owner (setDelegate is onlyOwner)
contract SetDelegateBase is Script {
    address internal constant UP_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    address internal constant SUPER_GOVERNOR = 0x89226a5Fd572f380991Bb17c20c96ba91F98aD2e;

    function run() public {
        require(block.chainid == 8453, "Must run on Base");

        console2.log("====== Set Delegate on Base UpOFT ======");
        console2.log("OApp:", UP_OFT);
        console2.log("New delegate:", SUPER_GOVERNOR);

        vm.startBroadcast();
        IOAppCore(UP_OFT).setDelegate(SUPER_GOVERNOR);
        vm.stopBroadcast();

        console2.log("Delegate set successfully!");
    }
}

```

### ./script/SetGasInfo.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { SuperGovernor } from "../src/SuperGovernor.sol";
import { console2 } from "forge-std/console2.sol";

/// @title SetGasInfo
/// @notice Emergency script to set gas info for ECDSAPPSOracle on SuperGovernor
/// @dev This script should only be run on mainnet as gas info is mainnet-specific
/// @dev The script temporarily grants GAS_MANAGER_ROLE to deployer if needed, then revokes it
contract SetGasInfo is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Set gas info for ECDSAPPSOracle (mainnet only)
    /// @param env Environment (0 = production, 2 = staging)
    /// @param chainId Chain ID (must be mainnet = 1)
    function run(uint256 env, uint64 chainId) external broadcast(env) {
        _setGasInfo(env, chainId);
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function _setGasInfo(uint256 env, uint64 chainId) internal {
        // Set base configuration (salt is fixed based on env)
        _setBaseConfiguration(env, "");

        console2.log("=== Setting Gas Info for ECDSAPPSOracle ===");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);

        // Validate chain ID (mainnet only)
        require(chainId == MAINNET_CHAIN_ID, "GAS_INFO_MAINNET_ONLY");
        console2.log("Chain validation passed: mainnet");

        // Get SuperGovernor address
        address superGovernorAddr = _getSuperGovernorAddress(chainId, env);
        require(superGovernorAddr != address(0), "SUPER_GOVERNOR_NOT_FOUND");
        console2.log("SuperGovernor address:", superGovernorAddr);

        // Get ECDSAPPSOracle address
        address ecdsaPPSOracle = _getECDSAPPSOracleAddress(chainId, env);
        require(ecdsaPPSOracle != address(0), "ECDSA_PPS_ORACLE_NOT_FOUND");
        console2.log("ECDSAPPSOracle address:", ecdsaPPSOracle);

        SuperGovernor governor = SuperGovernor(superGovernorAddr);
        bytes32 gasManagerRole = governor.GAS_MANAGER_ROLE();

        // Check initial state
        console2.log("");
        console2.log("=== Initial State ===");
        bool deployerHadRole = governor.hasRole(gasManagerRole, configuration.deployer);
        console2.log("Deployer address:", configuration.deployer);
        console2.log("Deployer has GAS_MANAGER_ROLE:", deployerHadRole);

        // Grant role temporarily if needed (deployer has DEFAULT_ADMIN_ROLE)
        if (!deployerHadRole) {
            console2.log("");
            console2.log("[Step 1] Granting GAS_MANAGER_ROLE to deployer...");
            governor.grantRole(gasManagerRole, configuration.deployer);
            console2.log("[Step 1] DONE - Granted GAS_MANAGER_ROLE to deployer");
        } else {
            console2.log("");
            console2.log("[Step 1] SKIPPED - Deployer already has GAS_MANAGER_ROLE");
        }

        // Call setGasInfo
        console2.log("");
        console2.log("[Step 2] Calling setGasInfo...");
        console2.log("  ECDSAPPSOracle:", ecdsaPPSOracle);
        console2.log("  Gas per entry:", GAS_PER_ENTRY);
        governor.setGasInfo(ecdsaPPSOracle, GAS_PER_ENTRY);
        console2.log("[Step 2] DONE - setGasInfo called successfully");

        // Revoke temporary role if it was granted
        if (!deployerHadRole) {
            console2.log("");
            console2.log("[Step 3] Revoking GAS_MANAGER_ROLE from deployer...");
            governor.revokeRole(gasManagerRole, configuration.deployer);
            console2.log("[Step 3] DONE - Revoked GAS_MANAGER_ROLE from deployer");
        } else {
            console2.log("");
            console2.log("[Step 3] SKIPPED - Deployer had role before, not revoking");
        }

        // Run smoke test
        _smokeTest(governor, gasManagerRole, deployerHadRole);

        console2.log("");
        console2.log("=== Gas Info Configuration Complete ===");
    }

    /// @notice Smoke test to verify deployer does not have GAS_MANAGER_ROLE after execution
    /// @dev Only verifies role revocation if deployer didn't have the role before
    function _smokeTest(SuperGovernor governor, bytes32 gasManagerRole, bool deployerHadRoleBefore) internal view {
        console2.log("");
        console2.log("=== Running Smoke Test ===");

        bool deployerHasRoleNow = governor.hasRole(gasManagerRole, configuration.deployer);
        console2.log("Deployer has GAS_MANAGER_ROLE now:", deployerHasRoleNow);

        if (!deployerHadRoleBefore) {
            // If deployer didn't have role before, it should not have it now
            require(!deployerHasRoleNow, "SMOKE_TEST_FAILED: Deployer should not have GAS_MANAGER_ROLE");
            console2.log("PASSED: Deployer does not have GAS_MANAGER_ROLE (as expected)");
        } else {
            // If deployer had role before, we didn't revoke it
            console2.log("PASSED: Deployer role unchanged (had role before execution)");
        }

        console2.log("=== Smoke Test PASSED ===");
    }

    /// @notice Get SuperGovernor address from deployment files
    function _getSuperGovernorAddress(uint64 chainId, uint256 env) internal view returns (address) {
        // Try to get from local contract addresses first
        address superGovernor = _getContract(chainId, "SuperGovernor");
        if (superGovernor != address(0)) {
            console2.log("Found SuperGovernor from local deployment");
            return superGovernor;
        }

        // Read from periphery deployment JSON files
        string memory peripheryJson = _readPeripheryContractsFromOutput(chainId, env);
        if (bytes(peripheryJson).length > 0) {
            address governorAddr = _safeParseJsonAddress(peripheryJson, ".SuperGovernor");
            if (governorAddr != address(0)) {
                console2.log("Found SuperGovernor from deployment file");
                return governorAddr;
            }
        }

        return address(0);
    }

    /// @notice Get ECDSAPPSOracle address from deployment files
    function _getECDSAPPSOracleAddress(uint64 chainId, uint256 env) internal view returns (address) {
        // Try to get from local contract addresses first
        address oracle = _getContract(chainId, "ECDSAPPSOracle");
        if (oracle != address(0)) {
            console2.log("Found ECDSAPPSOracle from local deployment");
            return oracle;
        }

        // Read from periphery deployment JSON files
        string memory peripheryJson = _readPeripheryContractsFromOutput(chainId, env);
        if (bytes(peripheryJson).length > 0) {
            address oracleAddr = _safeParseJsonAddress(peripheryJson, ".ECDSAPPSOracle");
            if (oracleAddr != address(0)) {
                console2.log("Found ECDSAPPSOracle from deployment file");
                return oracleAddr;
            }
        }

        return address(0);
    }

    /// @notice Read periphery contracts from output files
    function _readPeripheryContractsFromOutput(uint64 chainId, uint256 env) internal view returns (string memory) {
        string memory peripheryRoot = vm.projectRoot();
        string memory chainName = _getChainName(chainId);

        // Salt is fixed based on environment (prod or staging)
        string memory envName;
        if (env == 0) {
            envName = "prod";
        } else {
            envName = "staging"; // env=2
        }

        string memory outputPath = string(
            abi.encodePacked(
                peripheryRoot,
                "/script/output/",
                envName,
                "/",
                vm.toString(uint256(chainId)),
                "/",
                chainName,
                "-latest.json"
            )
        );

        console2.log("Reading deployment file:", outputPath);

        try vm.readFile(outputPath) returns (string memory fileContent) {
            return fileContent;
        } catch {
            console2.log("Failed to read deployment file");
            return "";
        }
    }

    /// @notice Get chain name from chain ID
    function _getChainName(uint64 chainId) internal pure returns (string memory) {
        if (chainId == 1) return "Ethereum";
        if (chainId == 8453) return "Base";
        if (chainId == 10) return "Optimism";
        if (chainId == 999) return "HyperEVM";
        if (chainId == 14) return "Flare";
        return "Unknown";
    }

    /// @notice Safely parse an address from JSON
    function _safeParseJsonAddress(string memory json, string memory key) internal pure returns (address) {
        try vm.parseJsonAddress(json, key) returns (address addr) {
            return addr;
        } catch {
            return address(0);
        }
    }
}

```

### ./script/TransferSuperGovernorRole.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { SuperGovernor } from "../src/SuperGovernor.sol";
import { FixedPriceOracle } from "../src/oracles/FixedPriceOracle.sol";
import { console2 } from "forge-std/console2.sol";

/// @title TransferSuperGovernorRole
/// @notice Script to transfer GOVERNOR_ROLE, SUPER_GOVERNOR_ROLE, and DEFAULT_ADMIN_ROLE from deployer to production
/// @dev This script should be run after deployment once Fireblocks is set up
/// @dev The transfer follows a 7-step process:
///      Step 1: Grant GOVERNOR_ROLE to production GOVERNOR address
///      Step 2: Revoke GOVERNOR_ROLE from deployer
///      Step 3: Grant SUPER_GOVERNOR_ROLE to production SUPER_GOVERNOR_ADDRESS
///      Step 4: Grant DEFAULT_ADMIN_ROLE to production SUPER_GOVERNOR_ADDRESS
///      Step 5: Revoke SUPER_GOVERNOR_ROLE from deployer
///      Step 6: Revoke DEFAULT_ADMIN_ROLE from deployer
///      Step 7: Transfer FixedPriceOracle ownership to SuperGovernor
contract TransferSuperGovernorRole is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Transfer SUPER_GOVERNOR_ROLE to the production SUPER_GOVERNOR_ADDRESS
    /// @param env Environment (0 = production, 2 = staging)
    /// @param chainId Chain ID for deployment
    /// @param saltNamespace Salt namespace for deployment
    function run(uint256 env, uint64 chainId, string calldata saltNamespace) external broadcast(env) {
        _transferRole(env, chainId, saltNamespace);
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function _transferRole(uint256 env, uint64 chainId, string memory saltNamespace) internal {
        // Set base configuration
        _setBaseConfiguration(env, saltNamespace);

        console2.log("=== Transferring Roles ===");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("Salt Namespace:", saltNamespace);

        // Get SuperGovernor address from deployment files
        address superGovernorAddr = _getSuperGovernorAddress(chainId, env, saltNamespace);
        if (superGovernorAddr == address(0)) {
            console2.log("ERROR: SuperGovernor not found");
            revert("SuperGovernor not found");
        }

        console2.log("SuperGovernor address:", superGovernorAddr);
        console2.log("Current holder (deployer):", DEPLOYER);
        console2.log("New GOVERNOR:", GOVERNOR);
        console2.log("New SUPER_GOVERNOR:", SUPER_GOVERNOR_ADDRESS);

        // Check if roles are already transferred and skip if so
        if (_checkAndSkipIfAlreadyTransferred(superGovernorAddr, chainId, env, saltNamespace)) {
            return;
        }

        // Continue with transfer
        _executeRoleTransfer(superGovernorAddr, chainId, env, saltNamespace);
    }

    /// @notice Check if roles are already transferred to production addresses
    /// @return True if already transferred (should skip), false if transfer needed
    function _checkAndSkipIfAlreadyTransferred(
        address superGovernorAddr,
        uint64 chainId,
        uint256 env,
        string memory saltNamespace
    )
        internal
        returns (bool)
    {
        SuperGovernor sg = SuperGovernor(superGovernorAddr);

        console2.log("");
        console2.log("=== Verifying Current State ===");

        // Check deployer roles (should all be false if already transferred)
        bool deployerHasRoles = sg.hasRole(keccak256("GOVERNOR_ROLE"), DEPLOYER)
            || sg.hasRole(keccak256("SUPER_GOVERNOR_ROLE"), DEPLOYER) || sg.hasRole(sg.DEFAULT_ADMIN_ROLE(), DEPLOYER);

        // Check new addresses have roles (should all be true if already transferred)
        bool newAddressesHaveRoles = sg.hasRole(keccak256("GOVERNOR_ROLE"), GOVERNOR)
            && sg.hasRole(keccak256("SUPER_GOVERNOR_ROLE"), SUPER_GOVERNOR_ADDRESS)
            && sg.hasRole(sg.DEFAULT_ADMIN_ROLE(), SUPER_GOVERNOR_ADDRESS);

        console2.log("Deployer still has roles:", deployerHasRoles);
        console2.log("New addresses have roles:", newAddressesHaveRoles);

        // Already transferred if deployer has no roles and new addresses have all roles
        if (!deployerHasRoles && newAddressesHaveRoles) {
            console2.log("");
            console2.log("=== SKIPPED: Roles Already Transferred ===");
            console2.log("All roles are already correctly assigned to production addresses.");
            console2.log("No action needed for this chain.");

            // Still check FixedPriceOracle ownership
            _transferFixedPriceOracleOwnership(chainId, env, saltNamespace, superGovernorAddr);
            return true;
        }

        return false;
    }

    /// @notice Execute the actual role transfer
    function _executeRoleTransfer(
        address superGovernorAddr,
        uint64 chainId,
        uint256 env,
        string memory saltNamespace
    )
        internal
    {
        SuperGovernor superGovernor = SuperGovernor(superGovernorAddr);
        bytes32 governorRole = keccak256("GOVERNOR_ROLE");
        bytes32 superGovernorRole = keccak256("SUPER_GOVERNOR_ROLE");
        bytes32 defaultAdminRole = superGovernor.DEFAULT_ADMIN_ROLE();

        // Verify deployer has required roles
        require(superGovernor.hasRole(governorRole, DEPLOYER), "Deployer must have GOVERNOR_ROLE");
        require(superGovernor.hasRole(superGovernorRole, DEPLOYER), "Deployer must have SUPER_GOVERNOR_ROLE");
        require(superGovernor.hasRole(defaultAdminRole, DEPLOYER), "Deployer must have DEFAULT_ADMIN_ROLE");

        // Execute transfer
        console2.log("");
        console2.log("=== Executing Role Transfer ===");

        // Step 1: Grant GOVERNOR_ROLE to production GOVERNOR address
        console2.log("[Step 1] Granting GOVERNOR_ROLE to production GOVERNOR address...");
        superGovernor.grantRole(governorRole, GOVERNOR);
        console2.log("[Step 1] DONE - Granted GOVERNOR_ROLE to:", GOVERNOR);

        // Step 2: Revoke GOVERNOR_ROLE from deployer
        console2.log("[Step 2] Revoking GOVERNOR_ROLE from deployer...");
        superGovernor.revokeRole(governorRole, DEPLOYER);
        console2.log("[Step 2] DONE - Revoked GOVERNOR_ROLE from:", DEPLOYER);

        // Verify GOVERNOR_ROLE transfer
        bool deployerHasGovernorRole = superGovernor.hasRole(governorRole, DEPLOYER);
        bool newGovernorHasRole = superGovernor.hasRole(governorRole, GOVERNOR);
        console2.log("[Verify] Deployer has GOVERNOR_ROLE:", deployerHasGovernorRole);
        console2.log("[Verify] New GOVERNOR has GOVERNOR_ROLE:", newGovernorHasRole);
        require(!deployerHasGovernorRole, "Deployer should not have GOVERNOR_ROLE");
        require(newGovernorHasRole, "New GOVERNOR should have GOVERNOR_ROLE");

        // Step 3: Grant SUPER_GOVERNOR_ROLE to new address
        console2.log("[Step 3] Granting SUPER_GOVERNOR_ROLE to new address...");
        superGovernor.grantRole(superGovernorRole, SUPER_GOVERNOR_ADDRESS);
        console2.log("[Step 3] DONE - Granted SUPER_GOVERNOR_ROLE to:", SUPER_GOVERNOR_ADDRESS);

        // Step 4: Grant DEFAULT_ADMIN_ROLE to new address
        console2.log("[Step 4] Granting DEFAULT_ADMIN_ROLE to new address...");
        superGovernor.grantRole(defaultAdminRole, SUPER_GOVERNOR_ADDRESS);
        console2.log("[Step 4] DONE - Granted DEFAULT_ADMIN_ROLE to:", SUPER_GOVERNOR_ADDRESS);

        // Step 5: Revoke SUPER_GOVERNOR_ROLE from deployer
        console2.log("[Step 5] Revoking SUPER_GOVERNOR_ROLE from deployer...");
        superGovernor.revokeRole(superGovernorRole, DEPLOYER);
        console2.log("[Step 5] DONE - Revoked SUPER_GOVERNOR_ROLE from:", DEPLOYER);

        // Step 6: Revoke DEFAULT_ADMIN_ROLE from deployer
        console2.log("[Step 6] Revoking DEFAULT_ADMIN_ROLE from deployer...");
        superGovernor.revokeRole(defaultAdminRole, DEPLOYER);
        console2.log("[Step 6] DONE - Revoked DEFAULT_ADMIN_ROLE from:", DEPLOYER);

        // Step 7: Transfer FixedPriceOracle ownership to SuperGovernor
        _transferFixedPriceOracleOwnership(chainId, env, saltNamespace, superGovernorAddr);

        // Verify final state
        _verifyFinalState(superGovernor, governorRole, superGovernorRole, defaultAdminRole);

        console2.log("");
        console2.log("=== Role Transfer Complete ===");
        console2.log("GOVERNOR_ROLE transferred to:", GOVERNOR);
        console2.log("SUPER_GOVERNOR_ROLE transferred to:", SUPER_GOVERNOR_ADDRESS);
    }

    /// @notice Verify final state after role transfer
    function _verifyFinalState(
        SuperGovernor superGovernor,
        bytes32 governorRole,
        bytes32 superGovernorRole,
        bytes32 defaultAdminRole
    )
        internal
        view
    {
        console2.log("");
        console2.log("=== Verifying Final State ===");

        bool deployerHasGovernorRole = superGovernor.hasRole(governorRole, DEPLOYER);
        bool deployerHasSuperGovernorRole = superGovernor.hasRole(superGovernorRole, DEPLOYER);
        bool deployerHasAdminRole = superGovernor.hasRole(defaultAdminRole, DEPLOYER);
        bool newGovernorHasRole = superGovernor.hasRole(governorRole, GOVERNOR);
        bool newHasSuperGovernorRole = superGovernor.hasRole(superGovernorRole, SUPER_GOVERNOR_ADDRESS);
        bool newHasAdminRole = superGovernor.hasRole(defaultAdminRole, SUPER_GOVERNOR_ADDRESS);

        console2.log("Deployer has GOVERNOR_ROLE:", deployerHasGovernorRole);
        console2.log("Deployer has SUPER_GOVERNOR_ROLE:", deployerHasSuperGovernorRole);
        console2.log("Deployer has DEFAULT_ADMIN_ROLE:", deployerHasAdminRole);
        console2.log("New GOVERNOR has GOVERNOR_ROLE:", newGovernorHasRole);
        console2.log("New address has SUPER_GOVERNOR_ROLE:", newHasSuperGovernorRole);
        console2.log("New address has DEFAULT_ADMIN_ROLE:", newHasAdminRole);

        require(!deployerHasGovernorRole, "Deployer should not have GOVERNOR_ROLE");
        require(!deployerHasSuperGovernorRole, "Deployer should not have SUPER_GOVERNOR_ROLE");
        require(!deployerHasAdminRole, "Deployer should not have DEFAULT_ADMIN_ROLE");
        require(newGovernorHasRole, "New GOVERNOR should have GOVERNOR_ROLE");
        require(newHasSuperGovernorRole, "New address should have SUPER_GOVERNOR_ROLE");
        require(newHasAdminRole, "New address should have DEFAULT_ADMIN_ROLE");
    }

    /// @notice Get SuperGovernor address from deployment files
    function _getSuperGovernorAddress(
        uint64 chainId,
        uint256 env,
        string memory saltNamespace
    )
        internal
        view
        returns (address)
    {
        // Try to get from local contract addresses first
        address superGovernor = _getContract(chainId, "SuperGovernor");
        if (superGovernor != address(0)) {
            return superGovernor;
        }

        // Read from periphery deployment JSON files
        string memory peripheryJson = _readPeripheryContractsFromOutput(chainId, env, saltNamespace);
        if (bytes(peripheryJson).length > 0) {
            address governorAddr = _safeParseJsonAddress(peripheryJson, ".SuperGovernor");
            if (governorAddr != address(0)) {
                return governorAddr;
            }
        }

        return address(0);
    }

    /// @notice Read periphery contracts from output files
    function _readPeripheryContractsFromOutput(
        uint64 chainId,
        uint256 env,
        string memory branchName
    )
        internal
        view
        returns (string memory)
    {
        string memory peripheryRoot = vm.projectRoot();
        string memory chainName = _getChainName(chainId);

        string memory envName;
        if (env == 0) {
            envName = "prod";
        } else if (env == 1) {
            require(bytes(branchName).length > 0, "BRANCH_NAME_REQUIRED_FOR_ENV_1");
            envName = branchName;
        } else {
            envName = "staging";
        }

        string memory outputPath = string(
            abi.encodePacked(
                peripheryRoot,
                "/script/output/",
                envName,
                "/",
                vm.toString(uint256(chainId)),
                "/",
                chainName,
                "-latest.json"
            )
        );

        try vm.readFile(outputPath) returns (string memory fileContent) {
            return fileContent;
        } catch {
            return "";
        }
    }

    /// @notice Transfer FixedPriceOracle ownership to SUPER_GOVERNOR_ADDRESS
    function _transferFixedPriceOracleOwnership(
        uint64 chainId,
        uint256 env,
        string memory saltNamespace,
        address /* superGovernorAddr */
    )
        internal
    {
        console2.log("[Step 7] Transferring FixedPriceOracle ownership to SUPER_GOVERNOR_ADDRESS...");
        address fixedPriceOracleAddr = _getFixedPriceOracleAddress(chainId, env, saltNamespace);
        if (fixedPriceOracleAddr != address(0)) {
            FixedPriceOracle oracle = FixedPriceOracle(fixedPriceOracleAddr);
            address currentOwner = oracle.owner();
            console2.log("  FixedPriceOracle address:", fixedPriceOracleAddr);
            console2.log("  Current owner:", currentOwner);
            console2.log("  New owner (SUPER_GOVERNOR_ADDRESS):", SUPER_GOVERNOR_ADDRESS);

            if (currentOwner == DEPLOYER) {
                oracle.transferOwnership(SUPER_GOVERNOR_ADDRESS);
                console2.log("[Step 7] DONE - Transferred FixedPriceOracle ownership to SUPER_GOVERNOR_ADDRESS");

                // Verify ownership transfer
                address newOwner = oracle.owner();
                require(newOwner == SUPER_GOVERNOR_ADDRESS, "FixedPriceOracle ownership transfer failed");
                console2.log("[Verify] FixedPriceOracle new owner:", newOwner);
            } else if (currentOwner == SUPER_GOVERNOR_ADDRESS) {
                console2.log("[Step 7] SKIPPED - FixedPriceOracle already owned by SUPER_GOVERNOR_ADDRESS");
            } else {
                console2.log("[Step 7] WARNING - FixedPriceOracle owned by unexpected address:", currentOwner);
            }
        } else {
            console2.log("[Step 7] SKIPPED - FixedPriceOracle not found (mainnet only)");
        }
    }

    /// @notice Get FixedPriceOracle address from deployment files
    function _getFixedPriceOracleAddress(
        uint64 chainId,
        uint256 env,
        string memory saltNamespace
    )
        internal
        view
        returns (address)
    {
        // Try to get from local contract addresses first
        address oracle = _getContract(chainId, "FixedPriceOracle");
        if (oracle != address(0)) {
            return oracle;
        }

        // Read from periphery deployment JSON files
        string memory peripheryJson = _readPeripheryContractsFromOutput(chainId, env, saltNamespace);
        if (bytes(peripheryJson).length > 0) {
            address oracleAddr = _safeParseJsonAddress(peripheryJson, ".FixedPriceOracle");
            if (oracleAddr != address(0)) {
                return oracleAddr;
            }
        }

        return address(0);
    }

    /// @notice Get chain name from chain ID
    function _getChainName(uint64 chainId) internal pure returns (string memory) {
        if (chainId == 1) return "Ethereum";
        if (chainId == 8453) return "Base";
        if (chainId == 10) return "Optimism";
        if (chainId == 999) return "HyperEVM";
        if (chainId == 14) return "Flare";
        return "Unknown";
    }

    /// @notice Safely parse an address from JSON
    function _safeParseJsonAddress(string memory json, string memory key) internal pure returns (address) {
        try vm.parseJsonAddress(json, key) returns (address addr) {
            return addr;
        } catch {
            return address(0);
        }
    }
}

```

### ./script/TransferSuperVaultBatchOperatorOwnership.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { SuperVaultBatchOperator } from "../src/SuperVault/SuperVaultBatchOperator.sol";
import { DeterministicDeployerLib } from "lib/v2-core/src/vendor/nexus/DeterministicDeployerLib.sol";
import { console2 } from "forge-std/console2.sol";

/// @title TransferSuperVaultBatchOperatorOwnership
/// @notice Script to transfer SuperVaultBatchOperator admin role to SUPER_GOVERNOR_ADDRESS
contract TransferSuperVaultBatchOperatorOwnership is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                              CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Contract key for SuperVaultBatchOperator
    string internal constant BATCH_OPERATOR_KEY = "SuperVaultBatchOperator";

    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Transfer admin role to SUPER_GOVERNOR_ADDRESS
    /// @param env Environment (0 = prod, 2 = staging)
    /// @param chainId Chain ID
    /// @param batchOperatorAddr The deployed SuperVaultBatchOperator address
    /// @param currentAdmin Current admin address (must match deployed operator's admin)
    function run(uint256 env, uint64 chainId, address batchOperatorAddr, address currentAdmin) external broadcast(env) {
        _setBaseConfiguration(env, "");

        console2.log("====== Transfer SuperVaultBatchOperator Admin Role ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("Batch Operator Address:", batchOperatorAddr);
        console2.log("Current Admin:", currentAdmin);
        console2.log("New Admin (SUPER_GOVERNOR_ADDRESS):", SUPER_GOVERNOR_ADDRESS);
        console2.log("");

        require(batchOperatorAddr.code.length > 0, "SuperVaultBatchOperator not deployed at given address");

        SuperVaultBatchOperator batchOperator = SuperVaultBatchOperator(batchOperatorAddr);
        bytes32 DEFAULT_ADMIN_ROLE = batchOperator.DEFAULT_ADMIN_ROLE();
        bytes32 OPERATOR_ROLE = batchOperator.OPERATOR_ROLE();

        // Check current role state
        console2.log("Batch Operator Address:", batchOperatorAddr);

        bool currentAdminHasAdmin = batchOperator.hasRole(DEFAULT_ADMIN_ROLE, currentAdmin);
        bool newAdminHasAdmin = batchOperator.hasRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS);

        console2.log("Current admin has DEFAULT_ADMIN_ROLE:", currentAdminHasAdmin);
        console2.log("SUPER_GOVERNOR has DEFAULT_ADMIN_ROLE:", newAdminHasAdmin);

        // Check if transfer is complete (skip if so)
        bool fullyTransferred = newAdminHasAdmin && !currentAdminHasAdmin;

        if (fullyTransferred) {
            console2.log("");
            console2.log("=== SKIPPED: Admin Role Already Transferred ===");
            console2.log("SUPER_GOVERNOR_ADDRESS already has admin role and current admin has none.");
            return;
        }

        // Verify we can proceed (current admin must have admin role to grant/revoke)
        require(currentAdminHasAdmin, "ADMIN_MISMATCH: Current admin does not have DEFAULT_ADMIN_ROLE");

        // Transfer admin role to SUPER_GOVERNOR_ADDRESS
        console2.log("");
        console2.log("Granting DEFAULT_ADMIN_ROLE to SUPER_GOVERNOR_ADDRESS...");

        if (!newAdminHasAdmin) {
            batchOperator.grantRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS);
            console2.log("  [+] Granted DEFAULT_ADMIN_ROLE");
        } else {
            console2.log("  [=] DEFAULT_ADMIN_ROLE already granted");
        }

        // Revoke admin role from current admin
        console2.log("");
        console2.log("Revoking DEFAULT_ADMIN_ROLE from current admin...");

        if (currentAdminHasAdmin) {
            batchOperator.revokeRole(DEFAULT_ADMIN_ROLE, currentAdmin);
            console2.log("  [-] Revoked DEFAULT_ADMIN_ROLE");
        } else {
            console2.log("  [=] DEFAULT_ADMIN_ROLE already revoked");
        }

        // Verify transfer
        require(
            batchOperator.hasRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS), "TRANSFER_FAILED: New admin role mismatch"
        );
        require(!batchOperator.hasRole(DEFAULT_ADMIN_ROLE, currentAdmin), "TRANSFER_FAILED: Old admin still has role");

        console2.log("");
        console2.log("=== Transfer Complete ===");
        console2.log("New Admin:", SUPER_GOVERNOR_ADDRESS);
        console2.log("Has DEFAULT_ADMIN_ROLE:", batchOperator.hasRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS));
        console2.log("====== Admin Role Transfer Complete ======");
    }

    /// @notice Check current role status
    /// @param env Environment (0 = prod, 2 = staging)
    /// @param chainId Chain ID
    /// @param batchOperatorAddr The deployed SuperVaultBatchOperator address
    /// @param deployedAdmin Admin address used during deployment
    function runCheck(uint256 env, uint64 chainId, address batchOperatorAddr, address deployedAdmin) external broadcast(env) {
        _setBaseConfiguration(env, "");

        console2.log("====== SuperVaultBatchOperator Role Check ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("Batch Operator Address:", batchOperatorAddr);
        console2.log("SUPER_GOVERNOR_ADDRESS:", SUPER_GOVERNOR_ADDRESS);
        console2.log("");

        if (batchOperatorAddr.code.length == 0) {
            console2.log("Status: NOT DEPLOYED at given address");
            return;
        }

        SuperVaultBatchOperator batchOperator = SuperVaultBatchOperator(batchOperatorAddr);
        bytes32 DEFAULT_ADMIN_ROLE = batchOperator.DEFAULT_ADMIN_ROLE();
        bytes32 OPERATOR_ROLE = batchOperator.OPERATOR_ROLE();

        // Get operator address for this environment
        address operator = _getOperatorForEnv(env);

        console2.log("=== Role Status ===");
        console2.log("Deployer has DEFAULT_ADMIN_ROLE:", batchOperator.hasRole(DEFAULT_ADMIN_ROLE, deployedAdmin));
        console2.log("SUPER_GOVERNOR has DEFAULT_ADMIN_ROLE:", batchOperator.hasRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS));
        console2.log("Operator has OPERATOR_ROLE:", batchOperator.hasRole(OPERATOR_ROLE, operator));
        console2.log("");

        if (batchOperator.hasRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS)) {
            console2.log("Status: ADMIN ROLE ALREADY TRANSFERRED");
        } else if (batchOperator.hasRole(DEFAULT_ADMIN_ROLE, deployedAdmin)) {
            console2.log("Status: ADMIN ROLE NEEDS TRANSFER");
            console2.log("  From:", deployedAdmin);
            console2.log("  To:", SUPER_GOVERNOR_ADDRESS);
        } else {
            console2.log("Status: UNEXPECTED - Neither deployer nor SUPER_GOVERNOR has admin role");
        }

        console2.log("");
        console2.log("====== Check Complete ======");
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Get operator address based on environment
    /// @param env Environment (0 = prod, 2 = staging)
    function _getOperatorForEnv(uint256 env) internal pure returns (address) {
        if (env == 0) {
            return BATCH_OPERATOR_PROD;
        } else {
            return BATCH_OPERATOR_STAGING;
        }
    }

    /// @notice Compute the deterministic address for SuperVaultBatchOperator
    /// @param env Environment (0 = prod, 2 = staging)
    /// @param admin Admin address
    /// @param operator Operator address
    function _computeAddress(uint256 env, address admin, address operator) internal view returns (address) {
        bytes memory bytecode = __getBytecode(BATCH_OPERATOR_KEY, env);
        require(bytecode.length > 0, "BYTECODE_NOT_FOUND");
        return DeterministicDeployerLib.computeAddress(
            abi.encodePacked(bytecode, abi.encode(admin, operator)), __getSalt(BATCH_OPERATOR_KEY)
        );
    }
}

```

### ./script/TransferSuperformGasOracleOwnership.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { SuperformGasOracle } from "../src/oracles/SuperformGasOracle.sol";
import { DeterministicDeployerLib } from "lib/v2-core/src/vendor/nexus/DeterministicDeployerLib.sol";
import { console2 } from "forge-std/console2.sol";

/// @title TransferSuperformGasOracleOwnership
/// @notice Script to transfer SuperformGasOracle admin role to SUPER_GOVERNOR_ADDRESS
contract TransferSuperformGasOracleOwnership is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                              CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Contract key for SuperformGasOracle
    string internal constant SUPERFORM_GAS_ORACLE_KEY = "SuperformGasOracle";

    /// @notice Default initial gas price (must match deployment)
    int256 internal constant DEFAULT_INITIAL_GAS_PRICE = 1_000_000;

    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Transfer admin role to SUPER_GOVERNOR_ADDRESS
    /// @param env Environment (0 = prod, 2 = staging)
    /// @param chainId Chain ID
    /// @param currentAdmin Current admin address (must match deployed oracle's admin)
    function run(uint256 env, uint64 chainId, address currentAdmin) external broadcast(env) {
        _setBaseConfiguration(env, "");

        console2.log("====== Transfer SuperformGasOracle Admin Role ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("Current Admin:", currentAdmin);
        console2.log("New Admin (SUPER_GOVERNOR_ADDRESS):", SUPER_GOVERNOR_ADDRESS);
        console2.log("");

        // Compute oracle address
        address oracleAddr = _computeAddress(DEFAULT_INITIAL_GAS_PRICE, currentAdmin);
        require(oracleAddr.code.length > 0, "SuperformGasOracle not deployed");

        SuperformGasOracle oracle = SuperformGasOracle(oracleAddr);
        bytes32 DEFAULT_ADMIN_ROLE = oracle.DEFAULT_ADMIN_ROLE();
        bytes32 KEEPER_ROLE = oracle.KEEPER_ROLE();

        // Check current role state
        console2.log("Oracle Address:", oracleAddr);

        bool currentAdminHasAdmin = oracle.hasRole(DEFAULT_ADMIN_ROLE, currentAdmin);
        bool currentAdminHasKeeper = oracle.hasRole(KEEPER_ROLE, currentAdmin);
        bool newAdminHasAdmin = oracle.hasRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS);
        bool newAdminHasKeeper = oracle.hasRole(KEEPER_ROLE, SUPER_GOVERNOR_ADDRESS);

        console2.log("Current admin has DEFAULT_ADMIN_ROLE:", currentAdminHasAdmin);
        console2.log("Current admin has KEEPER_ROLE:", currentAdminHasKeeper);
        console2.log("SUPER_GOVERNOR has DEFAULT_ADMIN_ROLE:", newAdminHasAdmin);
        console2.log("SUPER_GOVERNOR has KEEPER_ROLE:", newAdminHasKeeper);

        // Check if transfer is fully complete (skip if so)
        bool fullyTransferred = newAdminHasAdmin && newAdminHasKeeper && !currentAdminHasAdmin && !currentAdminHasKeeper;

        if (fullyTransferred) {
            console2.log("");
            console2.log("=== SKIPPED: Roles Already Fully Transferred ===");
            console2.log("SUPER_GOVERNOR_ADDRESS already has all roles and current admin has none.");
            return;
        }

        // Verify we can proceed (current admin must have admin role to grant/revoke)
        require(currentAdminHasAdmin, "ADMIN_MISMATCH: Current admin does not have DEFAULT_ADMIN_ROLE");

        // Transfer roles to SUPER_GOVERNOR_ADDRESS (only if not already granted)
        console2.log("");
        console2.log("Granting roles to SUPER_GOVERNOR_ADDRESS...");

        if (!newAdminHasAdmin) {
            oracle.grantRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS);
            console2.log("  [+] Granted DEFAULT_ADMIN_ROLE");
        } else {
            console2.log("  [=] DEFAULT_ADMIN_ROLE already granted");
        }

        if (!newAdminHasKeeper) {
            oracle.grantRole(KEEPER_ROLE, SUPER_GOVERNOR_ADDRESS);
            console2.log("  [+] Granted KEEPER_ROLE");
        } else {
            console2.log("  [=] KEEPER_ROLE already granted");
        }

        // Revoke roles from current admin (only if still has them)
        console2.log("");
        console2.log("Revoking roles from current admin...");

        if (currentAdminHasKeeper) {
            oracle.revokeRole(KEEPER_ROLE, currentAdmin);
            console2.log("  [-] Revoked KEEPER_ROLE");
        } else {
            console2.log("  [=] KEEPER_ROLE already revoked");
        }

        if (currentAdminHasAdmin) {
            oracle.revokeRole(DEFAULT_ADMIN_ROLE, currentAdmin);
            console2.log("  [-] Revoked DEFAULT_ADMIN_ROLE");
        } else {
            console2.log("  [=] DEFAULT_ADMIN_ROLE already revoked");
        }

        // Verify transfer
        require(oracle.hasRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS), "TRANSFER_FAILED: New admin role mismatch");
        require(!oracle.hasRole(DEFAULT_ADMIN_ROLE, currentAdmin), "TRANSFER_FAILED: Old admin still has role");

        console2.log("");
        console2.log("=== Transfer Complete ===");
        console2.log("New Admin:", SUPER_GOVERNOR_ADDRESS);
        console2.log("Has DEFAULT_ADMIN_ROLE:", oracle.hasRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS));
        console2.log("Has KEEPER_ROLE:", oracle.hasRole(KEEPER_ROLE, SUPER_GOVERNOR_ADDRESS));
        console2.log("====== Admin Role Transfer Complete ======");
    }

    /// @notice Check current role status
    /// @param env Environment (0 = prod, 2 = staging)
    /// @param chainId Chain ID
    /// @param deployedAdmin Admin address used during deployment
    function runCheck(uint256 env, uint64 chainId, address deployedAdmin) external broadcast(env) {
        _setBaseConfiguration(env, "");

        console2.log("====== SuperformGasOracle Role Check ======");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);
        console2.log("SUPER_GOVERNOR_ADDRESS:", SUPER_GOVERNOR_ADDRESS);
        console2.log("");

        // Compute oracle address
        address oracleAddr = _computeAddress(DEFAULT_INITIAL_GAS_PRICE, deployedAdmin);

        if (oracleAddr.code.length == 0) {
            console2.log("Oracle Address (computed):", oracleAddr);
            console2.log("Status: NOT DEPLOYED");
            return;
        }

        SuperformGasOracle oracle = SuperformGasOracle(oracleAddr);
        bytes32 DEFAULT_ADMIN_ROLE = oracle.DEFAULT_ADMIN_ROLE();
        bytes32 KEEPER_ROLE = oracle.KEEPER_ROLE();

        console2.log("Oracle Address:", oracleAddr);
        console2.log("");
        console2.log("=== Role Status ===");
        console2.log("Deployer has DEFAULT_ADMIN_ROLE:", oracle.hasRole(DEFAULT_ADMIN_ROLE, deployedAdmin));
        console2.log("Deployer has KEEPER_ROLE:", oracle.hasRole(KEEPER_ROLE, deployedAdmin));
        console2.log("SUPER_GOVERNOR has DEFAULT_ADMIN_ROLE:", oracle.hasRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS));
        console2.log("SUPER_GOVERNOR has KEEPER_ROLE:", oracle.hasRole(KEEPER_ROLE, SUPER_GOVERNOR_ADDRESS));
        console2.log("");

        if (oracle.hasRole(DEFAULT_ADMIN_ROLE, SUPER_GOVERNOR_ADDRESS)) {
            console2.log("Status: ROLES ALREADY TRANSFERRED");
        } else if (oracle.hasRole(DEFAULT_ADMIN_ROLE, deployedAdmin)) {
            console2.log("Status: ROLES NEED TRANSFER");
            console2.log("  From:", deployedAdmin);
            console2.log("  To:", SUPER_GOVERNOR_ADDRESS);
        } else {
            console2.log("Status: UNEXPECTED - Neither deployer nor SUPER_GOVERNOR has admin role");
        }

        console2.log("");
        console2.log("====== Check Complete ======");
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Compute the deterministic address for SuperformGasOracle
    function _computeAddress(int256 initialGasPrice, address admin) internal returns (address) {
        return DeterministicDeployerLib.computeAddress(
            abi.encodePacked(type(SuperformGasOracle).creationCode, abi.encode(initialGasPrice, admin)),
            __getSalt(SUPERFORM_GAS_ORACLE_KEY)
        );
    }
}

```

### ./script/TransferUpOFTOwnership.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";

contract TransferUpOFTOwnership is Script {
    // ============ Configuration ============

    /// @notice The new owner address for both UpOFTAdapter and UpOFT
    address internal constant NEW_OWNER = 0x89226a5Fd572f380991Bb17c20c96ba91F98aD2e;

    uint64 internal constant MAINNET_CHAIN_ID = 1;
    uint64 internal constant BASE_CHAIN_ID = 8453;

    string internal constant MNEMONIC = "test test test test test test test test test test test junk";

    // ============ Modifiers ============

    modifier broadcast(uint256 env) {
        if (env == 1) {
            (address deployer,) = deriveRememberKey(MNEMONIC, 0);
            console2.log("Deployer:", deployer);
            vm.startBroadcast(deployer);
            _;
            vm.stopBroadcast();
        } else {
            console2.log("Broadcast msg.sender:", msg.sender);
            vm.startBroadcast();
            _;
            vm.stopBroadcast();
        }
    }

    // ============ Public Functions ============

    /// @notice Transfer ownership of UpOFTAdapter on Ethereum
    function transferAdapterOwnership(uint256 env) public {
        _transferAdapterOwnershipWithBroadcast(env);
    }

    /// @notice Transfer ownership of UpOFT on Base
    function transferOFTOwnership(uint256 env) public {
        _transferOFTOwnershipWithBroadcast(env);
    }

    // ============ Internal Functions ============

    function _transferAdapterOwnershipWithBroadcast(uint256 env) internal broadcast(env) {
        require(block.chainid == MAINNET_CHAIN_ID, "Must run on Ethereum");
        require(NEW_OWNER != address(0), "NEW_OWNER not set");

        address adapter = _readAdapterAddress(env);

        console2.log("");
        console2.log("====== Transferring UpOFTAdapter Ownership ======");
        console2.log("Chain ID:", block.chainid);
        console2.log("UpOFTAdapter:", adapter);
        console2.log("New Owner:", NEW_OWNER);

        require(adapter.code.length > 0, "UpOFTAdapter not deployed");

        address actualOwner = Ownable(adapter).owner();
        console2.log("Current Owner (on-chain):", actualOwner);

        if (actualOwner == NEW_OWNER) {
            console2.log("[!] Ownership already transferred to NEW_OWNER, skipping...");
            return;
        }

        Ownable(adapter).transferOwnership(NEW_OWNER);

        console2.log("");
        console2.log("[+] Ownership transferred successfully!");
        console2.log("================================================");
    }

    function _transferOFTOwnershipWithBroadcast(uint256 env) internal broadcast(env) {
        require(block.chainid == BASE_CHAIN_ID, "Must run on Base");
        require(NEW_OWNER != address(0), "NEW_OWNER not set");

        address oft = _readOFTAddress(env);

        console2.log("");
        console2.log("====== Transferring UpOFT Ownership ======");
        console2.log("Chain ID:", block.chainid);
        console2.log("UpOFT:", oft);
        console2.log("New Owner:", NEW_OWNER);

        require(oft.code.length > 0, "UpOFT not deployed");

        address actualOwner = Ownable(oft).owner();
        console2.log("Current Owner (on-chain):", actualOwner);

        if (actualOwner == NEW_OWNER) {
            console2.log("[!] Ownership already transferred to NEW_OWNER, skipping...");
            return;
        }

        Ownable(oft).transferOwnership(NEW_OWNER);

        console2.log("");
        console2.log("[+] Ownership transferred successfully!");
        console2.log("==========================================");
    }

    // ============ Helper Functions ============

    function _getEnvName(uint256 env) internal pure returns (string memory) {
        if (env == 0) return "prod";
        if (env == 2) return "staging";
        return "local";
    }

    function _readAdapterAddress(uint256 env) internal view returns (address) {
        string memory envName = _getEnvName(env);
        string memory root = vm.projectRoot();
        string memory path = string(abi.encodePacked(root, "/script/output/", envName, "/1/Ethereum-latest.json"));

        string memory json = vm.readFile(path);
        address adapter = vm.parseJsonAddress(json, ".UpOFTAdapter");

        console2.log("Read UpOFTAdapter address from:", path);
        return adapter;
    }

    function _readOFTAddress(uint256 env) internal view returns (address) {
        string memory envName = _getEnvName(env);
        string memory root = vm.projectRoot();
        string memory path = string(abi.encodePacked(root, "/script/output/", envName, "/8453/Base-latest.json"));

        string memory json = vm.readFile(path);
        address oft = vm.parseJsonAddress(json, ".UpOFT");

        console2.log("Read UpOFT address from:", path);
        return oft;
    }
}

```

### ./script/TransferValidatorBondingRoles.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { DeployV2Base } from "./DeployV2Base.s.sol";
import { ValidatorBonding } from "../src/ValidatorBonding.sol";
import { console2 } from "forge-std/console2.sol";

/// @title TransferValidatorBondingRoles
/// @notice Transfers ValidatorBonding roles:
///         - DEFAULT_ADMIN_ROLE → SUPER_GOVERNOR_ADDRESS (multisig)
///         - GOVERNOR_ROLE → GOVERNOR (governance EOA)
/// @dev The deployer must currently hold DEFAULT_ADMIN_ROLE to execute this.
contract TransferValidatorBondingRoles is DeployV2Base {
    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Transfer roles to production addresses
    /// @param env Environment (0 = prod, 2 = staging)
    /// @param bondingAddr The deployed ValidatorBonding address
    /// @param currentAdmin Current admin address (the deployer)
    function run(uint256 env, address bondingAddr, address currentAdmin) external broadcast(env) {
        _setBaseConfiguration(env, "");

        console2.log("====== Transfer ValidatorBonding Roles ======");
        console2.log("Environment:", env);
        console2.log("ValidatorBonding:", bondingAddr);
        console2.log("Current Admin:", currentAdmin);
        console2.log("New Admin (SUPER_GOVERNOR_ADDRESS):", SUPER_GOVERNOR_ADDRESS);
        console2.log("New Governor (GOVERNOR):", GOVERNOR);
        console2.log("");

        require(bondingAddr.code.length > 0, "ValidatorBonding not deployed at given address");

        ValidatorBonding bonding = ValidatorBonding(bondingAddr);
        bytes32 defaultAdminRole = bonding.DEFAULT_ADMIN_ROLE();
        bytes32 governorRole = bonding.GOVERNOR_ROLE();

        // ===== Current State =====
        console2.log("=== Current Role State ===");

        bool currentAdminHasAdmin = bonding.hasRole(defaultAdminRole, currentAdmin);
        bool superGovernorHasAdmin = bonding.hasRole(defaultAdminRole, SUPER_GOVERNOR_ADDRESS);
        bool governorHasGovernor = bonding.hasRole(governorRole, GOVERNOR);

        console2.log("Current admin has DEFAULT_ADMIN_ROLE:", currentAdminHasAdmin);
        console2.log("SUPER_GOVERNOR_ADDRESS has DEFAULT_ADMIN_ROLE:", superGovernorHasAdmin);
        console2.log("GOVERNOR has GOVERNOR_ROLE:", governorHasGovernor);
        console2.log("");

        // Check if fully transferred already
        bool fullyTransferred = superGovernorHasAdmin && governorHasGovernor && !currentAdminHasAdmin;

        if (fullyTransferred) {
            console2.log("=== SKIPPED: Roles Already Transferred ===");
            return;
        }

        // Detect partial transfer state: roles were granted but admin wasn't revoked yet, or
        // admin was already revoked but some grants are missing (unrecoverable without new admin action)
        if (!currentAdminHasAdmin && !fullyTransferred) {
            console2.log("=== ERROR: Partial Transfer State Detected ===");
            console2.log("  Current admin lost DEFAULT_ADMIN_ROLE but transfer is incomplete.");
            console2.log("  SUPER_GOVERNOR_ADDRESS has admin:", superGovernorHasAdmin);
            console2.log("  GOVERNOR has governor:", governorHasGovernor);
            if (superGovernorHasAdmin) {
                console2.log("  Recovery: SUPER_GOVERNOR_ADDRESS must complete the remaining grants.");
            } else {
                console2.log("  Recovery: No admin remains. Contract admin is permanently locked.");
            }
            revert("PARTIAL_TRANSFER: current admin lost role before transfer completed. See logs above.");
        }

        require(currentAdminHasAdmin, "ADMIN_MISMATCH: Current admin does not have DEFAULT_ADMIN_ROLE");

        // ===== Step 1: Grant GOVERNOR_ROLE to GOVERNOR =====
        console2.log("=== Step 1: Grant GOVERNOR_ROLE ===");
        if (!governorHasGovernor) {
            bonding.grantRole(governorRole, GOVERNOR);
            console2.log("  [+] Granted GOVERNOR_ROLE to:", GOVERNOR);
        } else {
            console2.log("  [=] GOVERNOR_ROLE already granted to:", GOVERNOR);
        }

        // ===== Step 2: Grant DEFAULT_ADMIN_ROLE to SUPER_GOVERNOR_ADDRESS =====
        console2.log("=== Step 2: Grant DEFAULT_ADMIN_ROLE ===");
        if (!superGovernorHasAdmin) {
            bonding.grantRole(defaultAdminRole, SUPER_GOVERNOR_ADDRESS);
            console2.log("  [+] Granted DEFAULT_ADMIN_ROLE to:", SUPER_GOVERNOR_ADDRESS);
        } else {
            console2.log("  [=] DEFAULT_ADMIN_ROLE already granted to:", SUPER_GOVERNOR_ADDRESS);
        }

        // ===== Step 3: Revoke DEFAULT_ADMIN_ROLE from current admin =====
        console2.log("=== Step 3: Revoke DEFAULT_ADMIN_ROLE from current admin ===");
        if (currentAdminHasAdmin) {
            bonding.revokeRole(defaultAdminRole, currentAdmin);
            console2.log("  [-] Revoked DEFAULT_ADMIN_ROLE from:", currentAdmin);
        } else {
            console2.log("  [=] DEFAULT_ADMIN_ROLE already revoked from:", currentAdmin);
        }

        // ===== Verify =====
        console2.log("");
        console2.log("=== Verification ===");

        require(
            bonding.hasRole(defaultAdminRole, SUPER_GOVERNOR_ADDRESS),
            "TRANSFER_FAILED: SUPER_GOVERNOR_ADDRESS missing DEFAULT_ADMIN_ROLE"
        );
        require(
            bonding.hasRole(governorRole, GOVERNOR), "TRANSFER_FAILED: GOVERNOR missing GOVERNOR_ROLE"
        );
        require(
            !bonding.hasRole(defaultAdminRole, currentAdmin), "TRANSFER_FAILED: Current admin still has DEFAULT_ADMIN_ROLE"
        );

        console2.log("DEFAULT_ADMIN_ROLE -> SUPER_GOVERNOR_ADDRESS:", SUPER_GOVERNOR_ADDRESS);
        console2.log("GOVERNOR_ROLE -> GOVERNOR:", GOVERNOR);
        console2.log("Old admin revoked:", currentAdmin);
        console2.log("");
        console2.log("====== Role Transfer Complete ======");
    }

    /// @notice Check current role status
    /// @param env Environment (0 = prod, 2 = staging)
    /// @param bondingAddr The deployed ValidatorBonding address
    /// @param deployedAdmin Admin address used during deployment
    function runCheck(uint256 env, address bondingAddr, address deployedAdmin) external broadcast(env) {
        _setBaseConfiguration(env, "");

        console2.log("====== ValidatorBonding Role Check ======");
        console2.log("Environment:", env);
        console2.log("ValidatorBonding:", bondingAddr);
        console2.log("SUPER_GOVERNOR_ADDRESS:", SUPER_GOVERNOR_ADDRESS);
        console2.log("GOVERNOR:", GOVERNOR);
        console2.log("");

        if (bondingAddr.code.length == 0) {
            console2.log("Status: NOT DEPLOYED at given address");
            return;
        }

        ValidatorBonding bonding = ValidatorBonding(bondingAddr);
        bytes32 defaultAdminRole = bonding.DEFAULT_ADMIN_ROLE();
        bytes32 governorRole = bonding.GOVERNOR_ROLE();

        console2.log("=== Role Status ===");
        console2.log("Deployer has DEFAULT_ADMIN_ROLE:", bonding.hasRole(defaultAdminRole, deployedAdmin));
        console2.log("SUPER_GOVERNOR_ADDRESS has DEFAULT_ADMIN_ROLE:", bonding.hasRole(defaultAdminRole, SUPER_GOVERNOR_ADDRESS));
        console2.log("GOVERNOR has GOVERNOR_ROLE:", bonding.hasRole(governorRole, GOVERNOR));
        console2.log("");

        bool superGovernorHasAdmin = bonding.hasRole(defaultAdminRole, SUPER_GOVERNOR_ADDRESS);
        bool governorHasGovernor = bonding.hasRole(governorRole, GOVERNOR);
        bool deployerHasAdmin = bonding.hasRole(defaultAdminRole, deployedAdmin);

        if (superGovernorHasAdmin && governorHasGovernor && !deployerHasAdmin) {
            console2.log("Status: ROLES FULLY TRANSFERRED");
        } else if (deployerHasAdmin) {
            console2.log("Status: ROLES NEED TRANSFER");
            console2.log("  DEFAULT_ADMIN_ROLE: deployer ->", SUPER_GOVERNOR_ADDRESS);
            if (!governorHasGovernor) {
                console2.log("  GOVERNOR_ROLE: (none) ->", GOVERNOR);
            }
        } else {
            console2.log("Status: UNEXPECTED - Neither deployer nor SUPER_GOVERNOR has admin role");
        }

        console2.log("");
        console2.log("====== Check Complete ======");
    }
}

```

### ./script/UpdateDVNs.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { ILayerZeroEndpointV2 } from
    "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/ILayerZeroEndpointV2.sol";
import { SetConfigParam } from "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/IMessageLibManager.sol";
import { UlnConfig } from "@layerzerolabs/lz-evm-messagelib-v2/contracts/uln/UlnBase.sol";

/// @notice Update DVN configs on HyperEVM OFT — upgrade from 1 DVN (LZ Labs) to 3 DVNs
/// DVNs: LayerZero Labs, Nethermind, Deutsche Telekom (sorted ascending)
/// A 4th DVN (Superform) will be added later after deployment
contract UpdateDVNsHyperEVM is Script {
    // ============ OFT ============

    address internal constant HYPEREVM_OFT = 0x642fFC3496AcA19106BAB7A42F1F221a329654fe;

    // ============ LayerZero Infra (HyperEVM) ============

    address internal constant LZ_ENDPOINT_HYPEREVM = 0x3A73033C0b1407574C76BdBAc67f126f6b4a9AA9;
    address internal constant SEND_LIB_HYPEREVM = 0xfd76d9CB0Bac839725aB79127E7411fe71b1e3CA;
    address internal constant RECEIVE_LIB_HYPEREVM = 0x7cacBe439EaD55fa1c22790330b12835c6884a91;
    address internal constant EXECUTOR_HYPEREVM = 0x41Bdb4aa4A63a5b2Efc531858d3118392B1A1C3d;

    // ============ EIDs ============

    uint32 internal constant ETH_EID = 30101;
    uint32 internal constant BASE_EID = 30184;
    uint32 internal constant FLARE_EID = 30295;

    // ============ Config Types ============

    uint32 internal constant ULN_CONFIG_TYPE = 2;

    // ============ DVN Addresses on HyperEVM (sorted ascending) ============
    // Deutsche Telekom: 0x32fFd21260172518A8844feC76A88C8F239C384b
    // LayerZero Labs:   0xc097ab8CD7b053326DFe9fB3E3a31a0CCe3B526f
    // Nethermind:       0x8E49eF1DfAe17e547CA0E7526FfDA81FbaCA810A

    address internal constant DVN_DEUTSCHE_TELEKOM_HYPEREVM = 0x32fFd21260172518A8844feC76A88C8F239C384b;
    address internal constant DVN_LZ_HYPEREVM = 0xc097ab8CD7b053326DFe9fB3E3a31a0CCe3B526f;
    address internal constant DVN_NETHERMIND_HYPEREVM = 0x8E49eF1DfAe17e547CA0E7526FfDA81FbaCA810A;

    function run() public {
        require(block.chainid == 999, "Must run on HyperEVM");

        console2.log("====== Update DVNs on HyperEVM ======");
        console2.log("OFT:", HYPEREVM_OFT);
        console2.log("");
        console2.log("DVNs (sorted ascending):");
        console2.log("  1. Deutsche Telekom:", DVN_DEUTSCHE_TELEKOM_HYPEREVM);
        console2.log("  2. LayerZero Labs:", DVN_LZ_HYPEREVM);
        console2.log("  3. Nethermind:", DVN_NETHERMIND_HYPEREVM);
        console2.log("");

        // Sanity check: DVNs must be sorted ascending
        require(DVN_DEUTSCHE_TELEKOM_HYPEREVM < DVN_LZ_HYPEREVM, "DVNs not sorted");
        require(DVN_LZ_HYPEREVM < DVN_NETHERMIND_HYPEREVM, "DVNs not sorted");

        address[] memory dvns = new address[](3);
        dvns[0] = DVN_DEUTSCHE_TELEKOM_HYPEREVM;
        dvns[1] = DVN_LZ_HYPEREVM;
        dvns[2] = DVN_NETHERMIND_HYPEREVM;

        // HL→ETH: 1 HL block confirmation
        UlnConfig memory ulnSendToEth = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        // HL receive from ETH: 15 ETH block confirmations
        UlnConfig memory ulnReceiveFromEth = UlnConfig({
            confirmations: 15,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        // HL→Base: 1 HL block confirmation
        UlnConfig memory ulnSendToBase = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        // HL receive from Base: 10 Base block confirmations
        UlnConfig memory ulnReceiveFromBase = UlnConfig({
            confirmations: 10,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        // HL→Flare: 1 HL block confirmation
        UlnConfig memory ulnSendToFlare = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        // HL receive from Flare: 1 Flare block confirmation
        UlnConfig memory ulnReceiveFromFlare = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        vm.startBroadcast();

        ILayerZeroEndpointV2 endpoint = ILayerZeroEndpointV2(LZ_ENDPOINT_HYPEREVM);

        // --- ETH pathway ---
        console2.log("Setting send config for ETH pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, SEND_LIB_HYPEREVM, ETH_EID, ulnSendToEth);
        console2.log("Setting receive config for ETH pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, RECEIVE_LIB_HYPEREVM, ETH_EID, ulnReceiveFromEth);

        // --- Base pathway ---
        console2.log("Setting send config for Base pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, SEND_LIB_HYPEREVM, BASE_EID, ulnSendToBase);
        console2.log("Setting receive config for Base pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, RECEIVE_LIB_HYPEREVM, BASE_EID, ulnReceiveFromBase);

        // --- Flare pathway ---
        console2.log("Setting send config for Flare pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, SEND_LIB_HYPEREVM, FLARE_EID, ulnSendToFlare);
        console2.log("Setting receive config for Flare pathway...");
        _setUlnConfig(endpoint, HYPEREVM_OFT, RECEIVE_LIB_HYPEREVM, FLARE_EID, ulnReceiveFromFlare);

        vm.stopBroadcast();

        console2.log("");
        console2.log("DVN configs updated successfully on HyperEVM!");
    }

    function _setUlnConfig(
        ILayerZeroEndpointV2 endpoint,
        address oapp,
        address lib,
        uint32 remoteEid,
        UlnConfig memory uln
    ) internal {
        SetConfigParam[] memory params = new SetConfigParam[](1);
        params[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));
        endpoint.setConfig(oapp, lib, params);
    }
}

/// @notice Update DVN configs on Flare OFT — upgrade from 1 DVN (LZ Labs) to 3 DVNs
/// DVNs: Polyhedra zkBridge, Nethermind, LayerZero Labs (sorted ascending)
/// A 4th DVN (Superform) will be added later after deployment
contract UpdateDVNsFlare is Script {
    // ============ OFT ============

    address internal constant FLARE_OFT = 0xe030A89fd2b7f858c8aA47725679CA25D467dFD1;

    // ============ LayerZero Infra (Flare — uses standard LZ_ENDPOINT) ============

    address internal constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    address internal constant SEND_LIB_FLARE = 0xe1844c5D63a9543023008D332Bd3d2e6f1FE1043;
    address internal constant RECEIVE_LIB_FLARE = 0x2367325334447C5E1E0f1b3a6fB947b262F58312;
    address internal constant EXECUTOR_FLARE = 0xcCE466a522984415bC91338c232d98869193D46e;

    // ============ EIDs ============

    uint32 internal constant ETH_EID = 30101;
    uint32 internal constant BASE_EID = 30184;
    uint32 internal constant HYPEREVM_EID = 30367;

    // ============ Config Types ============

    uint32 internal constant ULN_CONFIG_TYPE = 2;

    // ============ DVN Addresses on Flare (sorted ascending) ============
    // Polyhedra zkBridge: 0x8ddF05F9A5c488b4973897E278B58895bF87Cb24
    // Nethermind:         0x9bCd17A654bffAa6f8fEa38D19661a7210e22196
    // LayerZero Labs:     0x9C061c9A4782294eeF65ef28Cb88233A987F4bdD

    address internal constant DVN_POLYHEDRA_FLARE = 0x8ddF05F9A5c488b4973897E278B58895bF87Cb24;
    address internal constant DVN_NETHERMIND_FLARE = 0x9bCd17A654bffAa6f8fEa38D19661a7210e22196;
    address internal constant DVN_LZ_FLARE = 0x9C061c9A4782294eeF65ef28Cb88233A987F4bdD;

    function run() public {
        require(block.chainid == 14, "Must run on Flare");

        console2.log("====== Update DVNs on Flare ======");
        console2.log("OFT:", FLARE_OFT);
        console2.log("");
        console2.log("DVNs (sorted ascending):");
        console2.log("  1. Polyhedra zkBridge:", DVN_POLYHEDRA_FLARE);
        console2.log("  2. Nethermind:", DVN_NETHERMIND_FLARE);
        console2.log("  3. LayerZero Labs:", DVN_LZ_FLARE);
        console2.log("");

        // Sanity check: DVNs must be sorted ascending
        require(DVN_POLYHEDRA_FLARE < DVN_NETHERMIND_FLARE, "DVNs not sorted");
        require(DVN_NETHERMIND_FLARE < DVN_LZ_FLARE, "DVNs not sorted");

        address[] memory dvns = new address[](3);
        dvns[0] = DVN_POLYHEDRA_FLARE;
        dvns[1] = DVN_NETHERMIND_FLARE;
        dvns[2] = DVN_LZ_FLARE;

        // Flare→ETH: 1 Flare block confirmation
        UlnConfig memory ulnSendToEth = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        // Flare receive from ETH: 15 ETH block confirmations
        UlnConfig memory ulnReceiveFromEth = UlnConfig({
            confirmations: 15,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        // Flare→Base: 1 Flare block confirmation
        UlnConfig memory ulnSendToBase = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        // Flare receive from Base: 10 Base block confirmations
        UlnConfig memory ulnReceiveFromBase = UlnConfig({
            confirmations: 10,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        // Flare→HyperEVM: 1 Flare block confirmation
        UlnConfig memory ulnSendToHyperEVM = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        // Flare receive from HyperEVM: 1 HL block confirmation
        UlnConfig memory ulnReceiveFromHyperEVM = UlnConfig({
            confirmations: 1,
            requiredDVNCount: 3,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });

        vm.startBroadcast();

        ILayerZeroEndpointV2 endpoint = ILayerZeroEndpointV2(LZ_ENDPOINT);

        // --- ETH pathway ---
        console2.log("Setting send config for ETH pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, SEND_LIB_FLARE, ETH_EID, ulnSendToEth);
        console2.log("Setting receive config for ETH pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, RECEIVE_LIB_FLARE, ETH_EID, ulnReceiveFromEth);

        // --- Base pathway ---
        console2.log("Setting send config for Base pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, SEND_LIB_FLARE, BASE_EID, ulnSendToBase);
        console2.log("Setting receive config for Base pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, RECEIVE_LIB_FLARE, BASE_EID, ulnReceiveFromBase);

        // --- HyperEVM pathway ---
        console2.log("Setting send config for HyperEVM pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, SEND_LIB_FLARE, HYPEREVM_EID, ulnSendToHyperEVM);
        console2.log("Setting receive config for HyperEVM pathway...");
        _setUlnConfig(endpoint, FLARE_OFT, RECEIVE_LIB_FLARE, HYPEREVM_EID, ulnReceiveFromHyperEVM);

        vm.stopBroadcast();

        console2.log("");
        console2.log("DVN configs updated successfully on Flare!");
    }

    function _setUlnConfig(
        ILayerZeroEndpointV2 endpoint,
        address oapp,
        address lib,
        uint32 remoteEid,
        UlnConfig memory uln
    ) internal {
        SetConfigParam[] memory params = new SetConfigParam[](1);
        params[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));
        endpoint.setConfig(oapp, lib, params);
    }
}

```

### ./script/UpdateDVNsETHBase.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { ILayerZeroEndpointV2 } from
    "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/ILayerZeroEndpointV2.sol";
import { SetConfigParam } from "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/IMessageLibManager.sol";
import { UlnConfig } from "@layerzerolabs/lz-evm-messagelib-v2/contracts/uln/UlnBase.sol";

/// @notice Update DVN send configs on Ethereum - ETH->Base, ETH->HyperEVM, ETH->Flare
/// DVNs: LayerZero Labs, Superform, Nethermind, Google Cloud (4 required, sorted ascending)
contract UpdateDVNsETH is Script {
    address internal constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    address internal constant UP_OFT_ADAPTER = 0x722ff7C0665F4b1823c9C4cFcDF73A43de5865BD;
    address internal constant SEND_LIB = 0xbB2Ea70C9E858123480642Cf96acbcCE1372dCe1;

    uint32 internal constant BASE_EID = 30184;
    uint32 internal constant HYPEREVM_EID = 30367;
    uint32 internal constant FLARE_EID = 30295;
    uint32 internal constant ULN_CONFIG_TYPE = 2;

    // DVNs on Ethereum (sorted ascending)
    address internal constant DVN_LZ = 0x589dEDbD617e0CBcB916A9223F4d1300c294236b;
    address internal constant DVN_SUPERFORM = 0x7518f30bd5867b5fA86702556245Dead173afE46;
    address internal constant DVN_NETHERMIND = 0xa59BA433ac34D2927232918Ef5B2eaAfcF130BA5;
    address internal constant DVN_GOOGLE = 0xD56e4eAb23cb81f43168F9F45211Eb027b9aC7cc;

    function run() public {
        require(block.chainid == 1, "Must run on Ethereum");
        require(DVN_LZ < DVN_SUPERFORM && DVN_SUPERFORM < DVN_NETHERMIND && DVN_NETHERMIND < DVN_GOOGLE, "DVNs not sorted");

        console2.log("====== Update DVN Send Configs on Ethereum ======");
        console2.log("OApp:", UP_OFT_ADAPTER);
        console2.log("Send Library:", SEND_LIB);
        console2.log("");
        console2.log("DVNs (sorted ascending):");
        console2.log("  1. LayerZero Labs:", DVN_LZ);
        console2.log("  2. Superform:", DVN_SUPERFORM);
        console2.log("  3. Nethermind:", DVN_NETHERMIND);
        console2.log("  4. Google Cloud:", DVN_GOOGLE);
        console2.log("");

        address[] memory dvns = new address[](4);
        dvns[0] = DVN_LZ;
        dvns[1] = DVN_SUPERFORM;
        dvns[2] = DVN_NETHERMIND;
        dvns[3] = DVN_GOOGLE;

        UlnConfig memory ulnSendToBase = _makeUlnConfig(15, dvns);
        UlnConfig memory ulnSendToHyperEVM = _makeUlnConfig(15, dvns);
        UlnConfig memory ulnSendToFlare = _makeUlnConfig(15, dvns);

        vm.startBroadcast();

        ILayerZeroEndpointV2 endpoint = ILayerZeroEndpointV2(LZ_ENDPOINT);

        console2.log("Setting send config for ETH -> Base...");
        _setUlnConfig(endpoint, UP_OFT_ADAPTER, SEND_LIB, BASE_EID, ulnSendToBase);

        console2.log("Setting send config for ETH -> HyperEVM...");
        _setUlnConfig(endpoint, UP_OFT_ADAPTER, SEND_LIB, HYPEREVM_EID, ulnSendToHyperEVM);

        console2.log("Setting send config for ETH -> Flare...");
        _setUlnConfig(endpoint, UP_OFT_ADAPTER, SEND_LIB, FLARE_EID, ulnSendToFlare);

        vm.stopBroadcast();

        console2.log("");
        console2.log("DVN send configs updated successfully on Ethereum!");
    }

    function _setUlnConfig(
        ILayerZeroEndpointV2 endpoint,
        address oapp,
        address lib,
        uint32 remoteEid,
        UlnConfig memory uln
    ) internal {
        SetConfigParam[] memory params = new SetConfigParam[](1);
        params[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));
        endpoint.setConfig(oapp, lib, params);
    }

    function _makeUlnConfig(uint64 confirmations, address[] memory dvns) internal pure returns (UlnConfig memory) {
        return UlnConfig({
            confirmations: confirmations,
            requiredDVNCount: 4,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });
    }
}

/// @notice Update DVN send configs on Base - Base->ETH, Base->HyperEVM, Base->Flare
/// DVNs: LayerZero Labs, Nethermind, Google Cloud, Superform (4 required, sorted ascending)
contract UpdateDVNsBase is Script {
    address internal constant LZ_ENDPOINT = 0x1a44076050125825900e736c501f859c50fE728c;
    address internal constant UP_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    address internal constant SEND_LIB = 0xB5320B0B3a13cC860893E2Bd79FCd7e13484Dda2;

    uint32 internal constant ETH_EID = 30101;
    uint32 internal constant HYPEREVM_EID = 30367;
    uint32 internal constant FLARE_EID = 30295;
    uint32 internal constant ULN_CONFIG_TYPE = 2;

    // DVNs on Base (sorted ascending)
    address internal constant DVN_LZ = 0x9e059a54699a285714207b43B055483E78FAac25;
    address internal constant DVN_NETHERMIND = 0xcd37CA043f8479064e10635020c65FfC005d36f6;
    address internal constant DVN_GOOGLE = 0xD56e4eAb23cb81f43168F9F45211Eb027b9aC7cc;
    address internal constant DVN_SUPERFORM = 0xEb62f578497Bdc351dD650853a751135212fAF49;

    function run() public {
        require(block.chainid == 8453, "Must run on Base");
        require(DVN_LZ < DVN_NETHERMIND && DVN_NETHERMIND < DVN_GOOGLE && DVN_GOOGLE < DVN_SUPERFORM, "DVNs not sorted");

        console2.log("====== Update DVN Send Configs on Base ======");
        console2.log("OApp:", UP_OFT);
        console2.log("Send Library:", SEND_LIB);
        console2.log("");
        console2.log("DVNs (sorted ascending):");
        console2.log("  1. LayerZero Labs:", DVN_LZ);
        console2.log("  2. Nethermind:", DVN_NETHERMIND);
        console2.log("  3. Google Cloud:", DVN_GOOGLE);
        console2.log("  4. Superform:", DVN_SUPERFORM);
        console2.log("");

        address[] memory dvns = new address[](4);
        dvns[0] = DVN_LZ;
        dvns[1] = DVN_NETHERMIND;
        dvns[2] = DVN_GOOGLE;
        dvns[3] = DVN_SUPERFORM;

        UlnConfig memory ulnSendToEth = _makeUlnConfig(10, dvns);
        UlnConfig memory ulnSendToHyperEVM = _makeUlnConfig(10, dvns);
        UlnConfig memory ulnSendToFlare = _makeUlnConfig(10, dvns);

        vm.startBroadcast();

        ILayerZeroEndpointV2 endpoint = ILayerZeroEndpointV2(LZ_ENDPOINT);

        console2.log("Setting send config for Base -> ETH...");
        _setUlnConfig(endpoint, UP_OFT, SEND_LIB, ETH_EID, ulnSendToEth);

        console2.log("Setting send config for Base -> HyperEVM...");
        _setUlnConfig(endpoint, UP_OFT, SEND_LIB, HYPEREVM_EID, ulnSendToHyperEVM);

        console2.log("Setting send config for Base -> Flare...");
        _setUlnConfig(endpoint, UP_OFT, SEND_LIB, FLARE_EID, ulnSendToFlare);

        vm.stopBroadcast();

        console2.log("");
        console2.log("DVN send configs updated successfully on Base!");
    }

    function _setUlnConfig(
        ILayerZeroEndpointV2 endpoint,
        address oapp,
        address lib,
        uint32 remoteEid,
        UlnConfig memory uln
    ) internal {
        SetConfigParam[] memory params = new SetConfigParam[](1);
        params[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, abi.encode(uln));
        endpoint.setConfig(oapp, lib, params);
    }

    function _makeUlnConfig(uint64 confirmations, address[] memory dvns) internal pure returns (UlnConfig memory) {
        return UlnConfig({
            confirmations: confirmations,
            requiredDVNCount: 4,
            optionalDVNCount: 0,
            optionalDVNThreshold: 0,
            requiredDVNs: dvns,
            optionalDVNs: new address[](0)
        });
    }
}

```

### ./script/UpkeepPauseExecute.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { SuperGovernor } from "../src/SuperGovernor.sol";
import { console2 } from "forge-std/console2.sol";

/// @title UpkeepPauseExecute
/// @notice Script to execute a previously proposed upkeep payments pause on SuperGovernor
/// @dev This script should only be run on mainnet (chain ID 1)
/// @dev The script executes the proposed change after the timelock period has elapsed
contract UpkeepPauseExecute is Script {
    /*//////////////////////////////////////////////////////////////
                            CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Production SuperGovernor address on mainnet
    address internal constant PROD_SUPER_GOVERNOR = 0xB5396ef2bF8CA360cEB4166b77AFb2bed20e74d4;

    /// @notice Staging SuperGovernor address on mainnet
    address internal constant STAGING_SUPER_GOVERNOR = 0x17FBa36DBc6122C8996F7690E3378de304ac7e52;

    /// @notice Mainnet chain ID
    uint64 internal constant MAINNET_CHAIN_ID = 1;

    /*//////////////////////////////////////////////////////////////
                            MAIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Execute the pending upkeep payments change (mainnet only)
    /// @param env Environment (0 = production, 2 = staging)
    /// @param chainId Chain ID (must be mainnet = 1)
    function run(uint256 env, uint64 chainId) external {
        console2.log("=== Executing Upkeep Payments Change ===");
        console2.log("Chain ID:", chainId);
        console2.log("Environment:", env);

        // Validate chain ID (mainnet only)
        require(chainId == MAINNET_CHAIN_ID, "UPKEEP_PAUSE_EXECUTE_MAINNET_ONLY");
        console2.log("Chain validation passed: mainnet");

        // Get SuperGovernor address
        address superGovernorAddr = _getSuperGovernorAddress(env);
        require(superGovernorAddr != address(0), "SUPER_GOVERNOR_NOT_FOUND");
        console2.log("SuperGovernor address:", superGovernorAddr);

        SuperGovernor governor = SuperGovernor(superGovernorAddr);

        // Check initial state
        console2.log("");
        console2.log("=== Initial State ===");
        bool currentStatus = governor.isUpkeepPaymentsEnabled();
        console2.log("Upkeep payments currently enabled:", currentStatus);

        // Check for pending changes
        (bool proposedStatus, uint256 effectiveTime) = governor.getProposedUpkeepPaymentsStatus();
        console2.log("Proposed status:", proposedStatus);
        console2.log("Effective time:", effectiveTime);
        console2.log("Current block timestamp:", block.timestamp);

        require(effectiveTime > 0, "NO_PENDING_UPKEEP_CHANGE");
        require(block.timestamp >= effectiveTime, "TIMELOCK_NOT_EXPIRED");

        // Start broadcast
        vm.startBroadcast();

        // Execute the change
        console2.log("");
        console2.log("[Step 1] Executing upkeep payments change...");
        governor.executeUpkeepPaymentsChange();
        console2.log("[Step 1] DONE - Executed upkeep payments change");

        vm.stopBroadcast();

        // Verify the change
        _verifyExecution(governor, proposedStatus);

        console2.log("");
        console2.log("=== Upkeep Payments Change Executed Successfully ===");
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Verify the change was executed correctly
    function _verifyExecution(SuperGovernor governor, bool expectedStatus) internal view {
        console2.log("");
        console2.log("=== Verifying Execution ===");

        bool newStatus = governor.isUpkeepPaymentsEnabled();
        console2.log("New upkeep payments status:", newStatus);
        console2.log("Expected status:", expectedStatus);

        require(newStatus == expectedStatus, "VERIFICATION_FAILED: Status mismatch");

        // Verify no pending change remains
        (, uint256 effectiveTime) = governor.getProposedUpkeepPaymentsStatus();
        console2.log("Pending effective time (should be 0):", effectiveTime);

        console2.log("PASSED: Execution verified successfully");
    }

    /// @notice Get SuperGovernor address based on environment
    /// @dev Uses hardcoded addresses for mainnet prod/staging for reliability
    function _getSuperGovernorAddress(uint256 env) internal pure returns (address) {
        if (env == 0) {
            return PROD_SUPER_GOVERNOR;
        } else if (env == 2) {
            return STAGING_SUPER_GOVERNOR;
        }
        return address(0);
    }
}

```

### ./script/send-up/SendUpFromBase.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { IOFT, SendParam } from "@layerzerolabs/oft-evm/contracts/interfaces/IOFT.sol";
import { MessagingFee } from "@layerzerolabs/oapp-evm/contracts/oapp/OAppSender.sol";

/// @notice Send 1 UP token from Base to HyperEVM
contract SendUpBaseToHyperEVM is Script {
    address internal constant BASE_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    uint32 internal constant HYPEREVM_EID = 30367;
    uint256 internal constant AMOUNT = 1 ether;
    uint256 internal constant MIN_AMOUNT = 0.995 ether;

    function run() public {
        require(block.chainid == 8453, "Must run on Base");

        address sender = msg.sender;
        bytes32 recipient = bytes32(uint256(uint160(sender)));

        console2.log("====== Send 1 UP: Base -> HyperEVM ======");
        console2.log("Sender/Recipient:", sender);
        console2.log("");

        SendParam memory sendParam = SendParam({
            dstEid: HYPEREVM_EID,
            to: recipient,
            amountLD: AMOUNT,
            minAmountLD: MIN_AMOUNT,
            extraOptions: hex"",
            composeMsg: hex"",
            oftCmd: hex""
        });

        MessagingFee memory fee = IOFT(BASE_OFT).quoteSend(sendParam, false);
        console2.log("Native fee:", fee.nativeFee);

        vm.startBroadcast();
        IOFT(BASE_OFT).send{ value: fee.nativeFee }(sendParam, fee, sender);
        console2.log("Sent 1 UP to HyperEVM!");
        vm.stopBroadcast();
    }
}

/// @notice Send 1 UP token from Base to Flare
contract SendUpBaseToFlare is Script {
    address internal constant BASE_OFT = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    uint32 internal constant FLARE_EID = 30295;
    uint256 internal constant AMOUNT = 1 ether;
    uint256 internal constant MIN_AMOUNT = 0.995 ether;

    function run() public {
        require(block.chainid == 8453, "Must run on Base");

        address sender = msg.sender;
        bytes32 recipient = bytes32(uint256(uint160(sender)));

        console2.log("====== Send 1 UP: Base -> Flare ======");
        console2.log("Sender/Recipient:", sender);
        console2.log("");

        SendParam memory sendParam = SendParam({
            dstEid: FLARE_EID,
            to: recipient,
            amountLD: AMOUNT,
            minAmountLD: MIN_AMOUNT,
            extraOptions: hex"",
            composeMsg: hex"",
            oftCmd: hex""
        });

        MessagingFee memory fee = IOFT(BASE_OFT).quoteSend(sendParam, false);
        console2.log("Native fee:", fee.nativeFee);

        vm.startBroadcast();
        IOFT(BASE_OFT).send{ value: fee.nativeFee }(sendParam, fee, sender);
        console2.log("Sent 1 UP to Flare!");
        vm.stopBroadcast();
    }
}

```

### ./script/send-up/SendUpFromFlare.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { IOFT, SendParam } from "@layerzerolabs/oft-evm/contracts/interfaces/IOFT.sol";
import { MessagingFee } from "@layerzerolabs/oapp-evm/contracts/oapp/OAppSender.sol";

/// @notice Send 1 UP token from Flare to ETH
contract SendUpFlareToETH is Script {
    address internal constant FLARE_OFT = 0xe030A89fd2b7f858c8aA47725679CA25D467dFD1;
    uint32 internal constant ETH_EID = 30101;
    uint256 internal constant AMOUNT = 1 ether;
    uint256 internal constant MIN_AMOUNT = 0.995 ether;

    function run() public {
        require(block.chainid == 14, "Must run on Flare");

        address sender = msg.sender;
        bytes32 recipient = bytes32(uint256(uint160(sender)));

        console2.log("====== Send 1 UP: Flare -> ETH ======");
        console2.log("Sender/Recipient:", sender);
        console2.log("");

        SendParam memory sendParam = SendParam({
            dstEid: ETH_EID,
            to: recipient,
            amountLD: AMOUNT,
            minAmountLD: MIN_AMOUNT,
            extraOptions: hex"",
            composeMsg: hex"",
            oftCmd: hex""
        });

        MessagingFee memory fee = IOFT(FLARE_OFT).quoteSend(sendParam, false);
        console2.log("Native fee:", fee.nativeFee);

        vm.startBroadcast();
        IOFT(FLARE_OFT).send{ value: fee.nativeFee }(sendParam, fee, sender);
        console2.log("Sent 1 UP to ETH!");
        vm.stopBroadcast();
    }
}

/// @notice Send 1 UP token from Flare to Base
contract SendUpFlareToBase is Script {
    address internal constant FLARE_OFT = 0xe030A89fd2b7f858c8aA47725679CA25D467dFD1;
    uint32 internal constant BASE_EID = 30184;
    uint256 internal constant AMOUNT = 1 ether;
    uint256 internal constant MIN_AMOUNT = 0.995 ether;

    function run() public {
        require(block.chainid == 14, "Must run on Flare");

        address sender = msg.sender;
        bytes32 recipient = bytes32(uint256(uint160(sender)));

        console2.log("====== Send 1 UP: Flare -> Base ======");
        console2.log("Sender/Recipient:", sender);
        console2.log("");

        SendParam memory sendParam = SendParam({
            dstEid: BASE_EID,
            to: recipient,
            amountLD: AMOUNT,
            minAmountLD: MIN_AMOUNT,
            extraOptions: hex"",
            composeMsg: hex"",
            oftCmd: hex""
        });

        MessagingFee memory fee = IOFT(FLARE_OFT).quoteSend(sendParam, false);
        console2.log("Native fee:", fee.nativeFee);

        vm.startBroadcast();
        IOFT(FLARE_OFT).send{ value: fee.nativeFee }(sendParam, fee, sender);
        console2.log("Sent 1 UP to Base!");
        vm.stopBroadcast();
    }
}

/// @notice Send 1 UP token from Flare to HyperEVM
contract SendUpFlareToHyperEVM is Script {
    address internal constant FLARE_OFT = 0xe030A89fd2b7f858c8aA47725679CA25D467dFD1;
    uint32 internal constant HYPEREVM_EID = 30367;
    uint256 internal constant AMOUNT = 1 ether;
    uint256 internal constant MIN_AMOUNT = 0.995 ether;

    function run() public {
        require(block.chainid == 14, "Must run on Flare");

        address sender = msg.sender;
        bytes32 recipient = bytes32(uint256(uint160(sender)));

        console2.log("====== Send 1 UP: Flare -> HyperEVM ======");
        console2.log("Sender/Recipient:", sender);
        console2.log("");

        SendParam memory sendParam = SendParam({
            dstEid: HYPEREVM_EID,
            to: recipient,
            amountLD: AMOUNT,
            minAmountLD: MIN_AMOUNT,
            extraOptions: hex"",
            composeMsg: hex"",
            oftCmd: hex""
        });

        MessagingFee memory fee = IOFT(FLARE_OFT).quoteSend(sendParam, false);
        console2.log("Native fee:", fee.nativeFee);

        vm.startBroadcast();
        IOFT(FLARE_OFT).send{ value: fee.nativeFee }(sendParam, fee, sender);
        console2.log("Sent 1 UP to HyperEVM!");
        vm.stopBroadcast();
    }
}

```

### ./script/send-up/SendUpFromHyperEVM.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";

import { IOFT, SendParam } from "@layerzerolabs/oft-evm/contracts/interfaces/IOFT.sol";
import { MessagingFee } from "@layerzerolabs/oapp-evm/contracts/oapp/OAppSender.sol";

/// @notice Send 1 UP token from HyperEVM to ETH
contract SendUpHyperEVMToETH is Script {
    address internal constant HYPEREVM_OFT = 0x642fFC3496AcA19106BAB7A42F1F221a329654fe;
    uint32 internal constant ETH_EID = 30101;
    uint256 internal constant AMOUNT = 1 ether;
    uint256 internal constant MIN_AMOUNT = 0.995 ether;

    function run() public {
        require(block.chainid == 999, "Must run on HyperEVM");

        address sender = msg.sender;
        bytes32 recipient = bytes32(uint256(uint160(sender)));

        console2.log("====== Send 1 UP: HyperEVM -> ETH ======");
        console2.log("Sender/Recipient:", sender);
        console2.log("");

        SendParam memory sendParam = SendParam({
            dstEid: ETH_EID,
            to: recipient,
            amountLD: AMOUNT,
            minAmountLD: MIN_AMOUNT,
            extraOptions: hex"",
            composeMsg: hex"",
            oftCmd: hex""
        });

        MessagingFee memory fee = IOFT(HYPEREVM_OFT).quoteSend(sendParam, false);
        console2.log("Native fee:", fee.nativeFee);

        vm.startBroadcast();
        IOFT(HYPEREVM_OFT).send{ value: fee.nativeFee }(sendParam, fee, sender);
        console2.log("Sent 1 UP to ETH!");
        vm.stopBroadcast();
    }
}

/// @notice Send 1 UP token from HyperEVM to Base
contract SendUpHyperEVMToBase is Script {
    address internal constant HYPEREVM_OFT = 0x642fFC3496AcA19106BAB7A42F1F221a329654fe;
    uint32 internal constant BASE_EID = 30184;
    uint256 internal constant AMOUNT = 1 ether;
    uint256 internal constant MIN_AMOUNT = 0.995 ether;

    function run() public {
        require(block.chainid == 999, "Must run on HyperEVM");

        address sender = msg.sender;
        bytes32 recipient = bytes32(uint256(uint160(sender)));

        console2.log("====== Send 1 UP: HyperEVM -> Base ======");
        console2.log("Sender/Recipient:", sender);
        console2.log("");

        SendParam memory sendParam = SendParam({
            dstEid: BASE_EID,
            to: recipient,
            amountLD: AMOUNT,
            minAmountLD: MIN_AMOUNT,
            extraOptions: hex"",
            composeMsg: hex"",
            oftCmd: hex""
        });

        MessagingFee memory fee = IOFT(HYPEREVM_OFT).quoteSend(sendParam, false);
        console2.log("Native fee:", fee.nativeFee);

        vm.startBroadcast();
        IOFT(HYPEREVM_OFT).send{ value: fee.nativeFee }(sendParam, fee, sender);
        console2.log("Sent 1 UP to Base!");
        vm.stopBroadcast();
    }
}

/// @notice Send 1 UP token from HyperEVM to Flare
contract SendUpHyperEVMToFlare is Script {
    address internal constant HYPEREVM_OFT = 0x642fFC3496AcA19106BAB7A42F1F221a329654fe;
    uint32 internal constant FLARE_EID = 30295;
    uint256 internal constant AMOUNT = 1 ether;
    uint256 internal constant MIN_AMOUNT = 0.995 ether;

    function run() public {
        require(block.chainid == 999, "Must run on HyperEVM");

        address sender = msg.sender;
        bytes32 recipient = bytes32(uint256(uint160(sender)));

        console2.log("====== Send 1 UP: HyperEVM -> Flare ======");
        console2.log("Sender/Recipient:", sender);
        console2.log("");

        SendParam memory sendParam = SendParam({
            dstEid: FLARE_EID,
            to: recipient,
            amountLD: AMOUNT,
            minAmountLD: MIN_AMOUNT,
            extraOptions: hex"",
            composeMsg: hex"",
            oftCmd: hex""
        });

        MessagingFee memory fee = IOFT(HYPEREVM_OFT).quoteSend(sendParam, false);
        console2.log("Native fee:", fee.nativeFee);

        vm.startBroadcast();
        IOFT(HYPEREVM_OFT).send{ value: fee.nativeFee }(sendParam, fee, sender);
        console2.log("Sent 1 UP to Flare!");
        vm.stopBroadcast();
    }
}

```

### ./script/send-up/SendUpToFlare.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import { IOFT, SendParam } from "@layerzerolabs/oft-evm/contracts/interfaces/IOFT.sol";
import { MessagingFee } from "@layerzerolabs/oapp-evm/contracts/oapp/OAppSender.sol";

/// @notice Send 1 UP token from ETH to Flare via the OFTAdapter
/// @dev Run with: forge script script/SendUpToFlare.s.sol:SendUpToFlare --rpc-url $ETH_RPC --broadcast --account v2-supervaults -vvv
contract SendUpToFlare is Script {
    address internal constant UP_TOKEN = 0x1D926bbE67425C9F507b9A0E8030eEdc7880BF33;
    address internal constant OFT_ADAPTER = 0x722ff7C0665F4b1823c9C4cFcDF73A43de5865BD;

    uint32 internal constant FLARE_EID = 30295;
    uint256 internal constant AMOUNT = 1 ether; // 1 UP (18 decimals)
    uint256 internal constant MIN_AMOUNT = 0.995 ether; // 0.5% slippage

    function run() public {
        require(block.chainid == 1, "Must run on Ethereum");

        address sender = msg.sender;
        bytes32 recipient = bytes32(uint256(uint160(sender)));

        console2.log("====== Send 1 UP: ETH -> Flare ======");
        console2.log("Sender/Recipient:", sender);
        console2.log("OFTAdapter:", OFT_ADAPTER);
        console2.log("Destination EID:", FLARE_EID);
        console2.log("");

        SendParam memory sendParam = SendParam({
            dstEid: FLARE_EID,
            to: recipient,
            amountLD: AMOUNT,
            minAmountLD: MIN_AMOUNT,
            extraOptions: hex"",
            composeMsg: hex"",
            oftCmd: hex""
        });

        MessagingFee memory fee = IOFT(OFT_ADAPTER).quoteSend(sendParam, false);
        console2.log("Native fee:", fee.nativeFee);
        console2.log("");

        vm.startBroadcast();

        IERC20(UP_TOKEN).approve(OFT_ADAPTER, AMOUNT);
        console2.log("Approved OFTAdapter to spend 1 UP");

        IOFT(OFT_ADAPTER).send{ value: fee.nativeFee }(sendParam, fee, sender);
        console2.log("Sent 1 UP to Flare!");

        vm.stopBroadcast();
    }
}

```

### ./script/send-up/SendUpToHyperEVM.s.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import { Script } from "forge-std/Script.sol";
import { console2 } from "forge-std/console2.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import { IOFT, SendParam } from "@layerzerolabs/oft-evm/contracts/interfaces/IOFT.sol";
import { MessagingFee } from "@layerzerolabs/oapp-evm/contracts/oapp/OAppSender.sol";

/// @notice Send 1 UP token from ETH to HyperEVM via the OFTAdapter
/// @dev Run with: forge script script/SendUpToHyperEVM.s.sol:SendUpToHyperEVM --rpc-url $ETH_RPC --broadcast --account v2-supervaults -vvv
contract SendUpToHyperEVM is Script {
    address internal constant UP_TOKEN = 0x1D926bbE67425C9F507b9A0E8030eEdc7880BF33;
    address internal constant OFT_ADAPTER = 0x722ff7C0665F4b1823c9C4cFcDF73A43de5865BD;

    uint32 internal constant HYPEREVM_EID = 30367;
    uint256 internal constant AMOUNT = 1 ether; // 1 UP (18 decimals)
    uint256 internal constant MIN_AMOUNT = 0.995 ether; // 0.5% slippage

    function run() public {
        require(block.chainid == 1, "Must run on Ethereum");

        address sender = msg.sender;
        bytes32 recipient = bytes32(uint256(uint160(sender)));

        console2.log("====== Send 1 UP: ETH -> HyperEVM ======");
        console2.log("Sender/Recipient:", sender);
        console2.log("OFTAdapter:", OFT_ADAPTER);
        console2.log("Destination EID:", HYPEREVM_EID);
        console2.log("");

        // Build SendParam
        SendParam memory sendParam = SendParam({
            dstEid: HYPEREVM_EID,
            to: recipient,
            amountLD: AMOUNT,
            minAmountLD: MIN_AMOUNT,
            extraOptions: hex"",
            composeMsg: hex"",
            oftCmd: hex""
        });

        // Quote the fee
        MessagingFee memory fee = IOFT(OFT_ADAPTER).quoteSend(sendParam, false);
        console2.log("Native fee:", fee.nativeFee);
        console2.log("");

        vm.startBroadcast();

        // Approve OFTAdapter to spend UP
        IERC20(UP_TOKEN).approve(OFT_ADAPTER, AMOUNT);
        console2.log("Approved OFTAdapter to spend 1 UP");

        // Send
        IOFT(OFT_ADAPTER).send{ value: fee.nativeFee }(sendParam, fee, sender);
        console2.log("Sent 1 UP to HyperEVM!");

        vm.stopBroadcast();
    }
}

```

### ./script/utils/ConfigBase.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import "./Constants.sol";

/// @title ConfigBase
/// @notice Base configuration contract containing common addresses, owner settings, and environment data structure
abstract contract ConfigBase is Constants {
    /*//////////////////////////////////////////////////////////////
                                 STORAGE
    //////////////////////////////////////////////////////////////*/

    /// @notice Base environment data structure for common configuration
    struct EnvironmentData {
        address deployer;
        address owner;
        address treasury;
        address oracleManager;
        address bankManager;
        address gasManager;
        address governor;
        address guardian;
        mapping(uint64 chainId => address polymerProver) polymerProvers;
    }

    EnvironmentData public configuration;

    /// @notice Array of validator addresses
    address[] public validators;
    /// @notice Array of validator public keys (corresponding to validators array)
    bytes[] public validatorPublicKeys;

    mapping(uint64 chainId => string chainName) internal chainNames;
    bytes internal SALT_NAMESPACE;
    string internal constant MNEMONIC = "test test test test test test test test test test test junk";
    string internal constant PRODUCTION_SALT_NAMESPACE = "PROD1.0.0";
    string internal constant STAGING_SALT_NAMESPACE = "STAGING1.0.0";

    address internal constant TEST_DEPLOYER = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;
    address internal constant SUPERFORM_TREASURY = 0x1dbD9b26b295A33f126456Ab4e498cd308622f08;

    /// @notice Deployer address used for initial setup (will transfer roles to GOVERNOR later)
    address internal constant DEPLOYER = 0x6E3dadcAf328ebB58753e89a3e589F5C5e988dF8;

    address internal constant GOVERNOR = 0x9e01f41da2212C1FBc32A041CfAEF72479FA48eC;
    address internal constant GUARDIAN = 0x5E8C68Ef250fdBcF696F838033CCcE23785DA03F;
    address internal constant SUPER_GOVERNOR_ADDRESS = 0x89226a5Fd572f380991Bb17c20c96ba91F98aD2e;
    address internal constant GAS_MANAGER = 0x4d7AACD4b72e6BC6eA0eee6AA61A773A8b556B99;
    address internal constant ORACLE_MANAGER = 0xC72F6950FBF6ffE315525E200F6E54A05F739311;
    address internal constant BANK_MANAGER = 0xBe3B40a05BA6120B73F94c5018Bc90E49A6275E7;

    /// @notice SuperVaultBatchOperator operator address for production environment
    address internal constant BATCH_OPERATOR_PROD = 0x92C0B875501611B91C6aF3D801424E724Ab039DE;
    /// @notice SuperVaultBatchOperator operator address for staging environment
    address internal constant BATCH_OPERATOR_STAGING = 0x02cbf3dac926743ec757b5A51310f46580e25A04;
    /// @notice SuperVaultBatchOperator operator address for Flare (no Gnosis Safe available)
    address internal constant BATCH_OPERATOR_FLARE = 0x7e218f365D6e38665a783648e8DC358Ea058C64B;

    /*//////////////////////////////////////////////////////////////
                            ORACLE ADDRESSES
    //////////////////////////////////////////////////////////////*/
    /// @notice Gas to ETH oracle (Fast Gas / Gwei feed) - Mainnet only (Chainlink)
    address internal constant ORACLE_GAS_TO_ETH = 0x169E633A2D1E6c10dD91238Ba11c4A708dfEF37C;

    /// @notice Gas to WEI oracle on Base (SuperformGasOracle - keeper updated)
    address internal constant ORACLE_GAS_TO_WEI_BASE = 0x473b88f017dE39d85a102DA01A35a1b3507eBcFc;

    /// @notice Gas to WEI oracle on HyperEVM (SuperformGasOracle - keeper updated)
    address internal constant ORACLE_GAS_TO_WEI_HYPEREVM = 0x473b88f017dE39d85a102DA01A35a1b3507eBcFc;
    /// @notice Gas to WEI oracle on HyperEVM - STAGING
    address internal constant ORACLE_GAS_TO_WEI_HYPEREVM_STAGING = 0xCa35c983e810fBFe952A6CA59120fd9a8d2d58e3;

    /// @notice Gas to WEI oracle on Flare (SuperformGasOracle - keeper updated)
    address internal constant ORACLE_GAS_TO_WEI_FLARE = 0x473b88f017dE39d85a102DA01A35a1b3507eBcFc;
    /// @notice Gas to WEI oracle on Flare - STAGING
    address internal constant ORACLE_GAS_TO_WEI_FLARE_STAGING = 0xCa35c983e810fBFe952A6CA59120fd9a8d2d58e3;

    /// @notice ETH/USD oracle on Mainnet
    address internal constant ORACLE_ETH_USD_MAINNET = 0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419;

    /// @notice ETH/USD oracle on Base
    address internal constant ORACLE_ETH_USD_BASE = 0x71041dddad3595F9CEd3DcCFBe3D1F4b0a16Bb70;

    /// @notice ETH/USD oracle on HyperEVM
    address internal constant ORACLE_ETH_USD_HYPEREVM = 0x017151e74fB3a393673B5B5149F53578c0Fa55B0;

    /// @notice FLR/USD oracle on Flare (FTSOv2 Chainlink adapter - 18 decimals)
    address internal constant ORACLE_FLR_USD_FLARE = 0xbF9D1474E817C94163Fc7cc7Da5B4543CdA76697;

    /// @notice Base Sequencer Uptime Feed (required for SuperOracleL2)
    address internal constant ORACLE_SEQUENCER_UPTIME_BASE = 0xBCF85224fc0756B9Fa45aA7892530B47e10b6433;

    // Oracle constants for SuperOracle configuration (must match SuperGovernor constants)
    address internal constant NATIVE_TOKEN = address(0xEeeeeEeeeEeEeeEeEeEeeEEEeeeeEeeeeeeeEEeE);
    address internal constant USD_TOKEN = address(840);
    address internal constant GAS_QUOTE = address(uint160(uint256(keccak256("GAS_QUOTE"))));
    address internal constant WEI_QUOTE = address(uint160(uint256(keccak256("WEI_QUOTE"))));
    address internal constant UP_TOKEN = 0x1D926bbE67425C9F507b9A0E8030eEdc7880BF33;
    address internal constant UP_TOKEN_BASE = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;
    address internal constant UP_TOKEN_HYPEREVM = 0x642fFC3496AcA19106BAB7A42F1F221a329654fe;
    address internal constant UP_TOKEN_HYPEREVM_STAGING = 0x53749a9a8dE9847DAE54E7F432616F2fDfa32B7f;
    address internal constant UP_TOKEN_FLARE = 0xe030A89fd2b7f858c8aA47725679CA25D467dFD1;
    address internal constant UP_TOKEN_FLARE_STAGING = 0x8fAc7d7Af6e2fA711d065BAB0BbD73d21f8d91D5;
    int256 internal constant INITIAL_UP_PRICE = 0.09e18; // $0.09 with 18 decimals
    uint8 internal constant UP_PRICE_DECIMALS = 18;
    bytes32 internal constant PROVIDER_CHAINLINK = keccak256("CHAINLINK");
    bytes32 internal constant PROVIDER_SUPERFORM = keccak256("SUPERFORM");

    /*//////////////////////////////////////////////////////////////
                        UPKEEP TOKEN ADDRESSES
    //////////////////////////////////////////////////////////////*/
    /// @notice UPKEEP_TOKEN is used for upkeep payments in SuperVaultAggregator
    /// @dev On mainnet: UPKEEP_TOKEN = UP_TOKEN
    /// @dev On Base: UPKEEP_TOKEN = UP_TOKEN_BASE

    /// @notice UPKEEP_TOKEN on Mainnet (same as UP_TOKEN)
    address internal constant UPKEEP_TOKEN_MAINNET = 0x1D926bbE67425C9F507b9A0E8030eEdc7880BF33;

    /// @notice UPKEEP_TOKEN on Base (UP token)
    address internal constant UPKEEP_TOKEN_BASE = 0x5b2193fDc451C1f847bE09CA9d13A4Bf60f8c86B;

    /// @notice UPKEEP_TOKEN on HyperEVM (UpOFT)
    address internal constant UPKEEP_TOKEN_HYPEREVM = 0x642fFC3496AcA19106BAB7A42F1F221a329654fe;
    /// @notice UPKEEP_TOKEN on HyperEVM - STAGING
    address internal constant UPKEEP_TOKEN_HYPEREVM_STAGING = 0x53749a9a8dE9847DAE54E7F432616F2fDfa32B7f;

    /// @notice UPKEEP_TOKEN on Flare (UpOFT)
    address internal constant UPKEEP_TOKEN_FLARE = 0xe030A89fd2b7f858c8aA47725679CA25D467dFD1;
    /// @notice UPKEEP_TOKEN on Flare - STAGING
    address internal constant UPKEEP_TOKEN_FLARE_STAGING = 0x8fAc7d7Af6e2fA711d065BAB0BbD73d21f8d91D5;

    /*//////////////////////////////////////////////////////////////
                            GAS CONFIGURATION
    //////////////////////////////////////////////////////////////*/

    /// @notice Gas per entry for ECDSAPPSOracle upkeep cost calculation
    uint256 internal constant GAS_PER_ENTRY = 135_000;

    /*//////////////////////////////////////////////////////////////
                                 INTERNAL METHODS
    //////////////////////////////////////////////////////////////*/

    /// @notice Sets up base configuration including chain names and common addresses
    /// @param env Environment: 0 = production, 1 = test, 2 = staging
    /// @param saltNamespace Salt namespace (required for env=1, ignored for env=0/2)
    function _setBaseConfiguration(uint256 env, string memory saltNamespace) internal {
        // Validate environment parameter to prevent silent fallback to test config
        require(env == 0 || env == 1 || env == 2, "INVALID_ENV");

        // Set salt namespace based on environment
        // Production and staging use fixed salts (not overridable) for deterministic addresses
        // Test environment requires explicit salt namespace
        if (env == 0) {
            // Production environment - always use production salt
            SALT_NAMESPACE = bytes(PRODUCTION_SALT_NAMESPACE);
        } else if (env == 2) {
            // Staging environment - always use staging salt
            SALT_NAMESPACE = bytes(STAGING_SALT_NAMESPACE);
        } else {
            // Test environment (env=1) requires explicit salt namespace
            require(bytes(saltNamespace).length > 0, "TEST_ENV_REQUIRES_SALT_NAMESPACE");
            SALT_NAMESPACE = bytes(saltNamespace);
        }

        // ===== MAINNET CHAIN NAMES =====
        chainNames[MAINNET_CHAIN_ID] = ETHEREUM_KEY;
        chainNames[BASE_CHAIN_ID] = BASE_KEY;
        chainNames[OPTIMISM_CHAIN_ID] = OPTIMISM_KEY;
        chainNames[ARBITRUM_CHAIN_ID] = ARBITRUM_KEY;
        chainNames[BNB_CHAIN_ID] = BNB_KEY;
        chainNames[HYPEREVM_CHAIN_ID] = HYPEREVM_KEY;
        chainNames[FLARE_CHAIN_ID] = FLARE_KEY;

        // ===== COMMON CONFIGURATION =====
        if (env == 0) {
            // Production environment
            configuration.owner = DEPLOYER;
            configuration.deployer = DEPLOYER;
            configuration.treasury = SUPERFORM_TREASURY;
            configuration.oracleManager = ORACLE_MANAGER;
            configuration.bankManager = BANK_MANAGER;
            configuration.gasManager = GAS_MANAGER;
            configuration.governor = DEPLOYER;
            configuration.guardian = GUARDIAN;

            // Set production validator addresses and public keys
            validators.push(0x31a11c7502F6A5E551F50f0871d72E8Ce02D39E2);
            validatorPublicKeys.push(
                hex"04cc93b5c7c7fd2399dcf22a9501d7db18a326a568288d93cd41dea78035652dd65b6519153abdfa2b3bf1afefd1b1492d2b0f39652863adf81055748978f483a0"
            );
        } else if (env == 2) {
            // Staging environment
            configuration.owner = DEPLOYER;
            configuration.deployer = DEPLOYER;
            configuration.treasury = SUPERFORM_TREASURY;
            configuration.oracleManager = ORACLE_MANAGER;
            configuration.bankManager = BANK_MANAGER;
            configuration.gasManager = GAS_MANAGER;
            configuration.governor = DEPLOYER;
            configuration.guardian = GUARDIAN;

            // Set staging validator addresses (empty public keys for now)
            validators.push(0x02cbf3dac926743ec757b5A51310f46580e25A04);
            validators.push(0x33E69B6b8342882274c03Bcdc8a1873c6DA52573);
            validatorPublicKeys.push("");
            validatorPublicKeys.push("");
        } else if (env == 1) {
            // Test environment (vnet)
            configuration.owner = TEST_DEPLOYER;
            configuration.deployer = TEST_DEPLOYER;
            configuration.treasury = SUPERFORM_TREASURY;
            configuration.oracleManager = TEST_DEPLOYER;
            configuration.bankManager = TEST_DEPLOYER;
            configuration.gasManager = TEST_DEPLOYER;
            configuration.governor = TEST_DEPLOYER;
            configuration.guardian = TEST_DEPLOYER;

            // Set test validator addresses (empty public keys for now)
            validators.push(0x02cbf3dac926743ec757b5A51310f46580e25A04);
            validators.push(0x33E69B6b8342882274c03Bcdc8a1873c6DA52573);
            validatorPublicKeys.push("");
            validatorPublicKeys.push("");
        }
        // No else needed - env is already validated at function start
    }
}

```

### ./script/utils/ConfigPeriphery.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import "./ConfigBase.sol";

/// @title ConfigPeriphery
/// @notice Standalone periphery configuration contract for periphery contract deployments
/// @dev Handles Polymer provers and other periphery-specific configurations
abstract contract ConfigPeriphery is ConfigBase {
    /*//////////////////////////////////////////////////////////////
                          PERIPHERY CONFIGURATION
    //////////////////////////////////////////////////////////////*/

    /// @notice Sets up periphery contract dependencies
    /// @dev Configures addresses required for periphery contract deployment and operation
    function _setPeripheryConfiguration() internal {
        // empty for now
    }
}

```

### ./script/utils/Constants.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

abstract contract Constants {
    // chain names
    string internal constant ETHEREUM_KEY = "Ethereum";
    string internal constant BASE_KEY = "Base";
    string internal constant OPTIMISM_KEY = "Optimism";
    string internal constant ARBITRUM_KEY = "Arbitrum";
    string internal constant BNB_KEY = "BNB";
    string internal constant HYPEREVM_KEY = "HyperEVM";
    string internal constant FLARE_KEY = "Flare";
    string internal constant SEPOLIA_KEY = "Sepolia";
    string internal constant ARB_SEPOLIA_KEY = "Arbitrum_Sepolia";
    string internal constant BASE_SEPOLIA_KEY = "Base_Sepolia";
    string internal constant OP_SEPOLIA_KEY = "OP_Sepolia";

    // mainnets
    uint64 internal constant MAINNET_CHAIN_ID = 1;
    uint64 internal constant BASE_CHAIN_ID = 8453;
    uint64 internal constant OPTIMISM_CHAIN_ID = 10;
    uint64 internal constant ARBITRUM_CHAIN_ID = 42_161;
    uint64 internal constant BNB_CHAIN_ID = 56;
    uint64 internal constant HYPEREVM_CHAIN_ID = 999;
    uint64 internal constant FLARE_CHAIN_ID = 14;
    // testnets
    uint64 internal constant SEPOLIA_CHAIN_ID = 11_155_111;
    uint64 internal constant ARB_SEPOLIA_CHAIN_ID = 421_613;
    uint64 internal constant BASE_SEPOLIA_CHAIN_ID = 84_532;
    uint64 internal constant OP_SEPOLIA_CHAIN_ID = 11_155_420;

    // Polymer Prover addresses per chain
    address internal constant POLYMER_PROVER_MAINNET = 0x95ccEAE71605c5d97A0AC0EA13013b058729d075;
    address internal constant POLYMER_PROVER_BASE = 0x95ccEAE71605c5d97A0AC0EA13013b058729d075;
    address internal constant POLYMER_PROVER_OPTIMISM = 0x95ccEAE71605c5d97A0AC0EA13013b058729d075;
    address internal constant POLYMER_PROVER_ARBITRUM = 0x95ccEAE71605c5d97A0AC0EA13013b058729d075;
    address internal constant POLYMER_PROVER_BNB = 0x95ccEAE71605c5d97A0AC0EA13013b058729d075;

    // periphery contract keys
    string internal constant SUPER_GOVERNOR_KEY = "SuperGovernor";
    string internal constant VAULT_BANK_KEY = "VaultBank";
    string internal constant SUPER_VAULT_AGGREGATOR_KEY = "SuperVaultAggregator";
    string internal constant ECDSAPPS_ORACLE_KEY = "ECDSAPPSOracle";
    string internal constant ECDSAPPS_ORACLE_VERSION = "1.0";
    string internal constant FIXED_PRICE_ORACLE_KEY = "FixedPriceOracle";
    string internal constant SUPER_ORACLE_KEY = "SuperOracle";
    string internal constant SUPER_ORACLE_L2_KEY = "SuperOracleL2";
    string internal constant SUPER_BANK_KEY = "SuperBank";
    string internal constant BUNDLER_REGISTRY_KEY = "BundlerRegistry";
    string internal constant SUPER_ASSET_KEY = "SuperAsset";
    string internal constant SUPER_ASSET_FACTORY_KEY = "SuperAssetFactory";
    string internal constant UP_KEY = "Up";
    string internal constant UP_DISTRIBUTOR_KEY = "UpDistributor";

    // SuperVault implementation keys (for salt generation and address tracking)
    string internal constant SUPER_VAULT_KEY = "SuperVault";
    string internal constant SUPER_VAULT_STRATEGY_KEY = "SuperVaultStrategy";
    string internal constant SUPER_VAULT_ESCROW_KEY = "SuperVaultEscrow";

    // Validator configuration defaults
    uint256 internal constant INITIAL_VALIDATOR_CONFIG_VERSION = 1;
    uint256 internal constant INITIAL_VALIDATOR_QUORUM = 1;

    // core contract keys (for deterministic address computation)
    string internal constant SUPER_DEPLOYER_KEY = "SuperDeployer";
    string internal constant SUPER_EXECUTOR_KEY = "SuperExecutor";
    string internal constant SUPER_DESTINATION_EXECUTOR_KEY = "SuperDestinationExecutor";
    string internal constant SUPER_LEDGER_KEY = "SuperLedger";
    string internal constant SUPER_LEDGER_CONFIGURATION_KEY = "SuperLedgerConfiguration";
    string internal constant SUPER_VALIDATOR_KEY = "SuperValidator";
    string internal constant SUPER_DESTINATION_VALIDATOR_KEY = "SuperDestinationValidator";
}

```

### ./script/utils/CoreS3Fetcher.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import "forge-std/console2.sol";
import "forge-std/StdJson.sol";
import "forge-std/Script.sol";

/// @title CoreS3Fetcher
/// @notice Utility to fetch core contract addresses from S3 bucket using AWS CLI
abstract contract CoreS3Fetcher is Script {
    using stdJson for string;

    /*//////////////////////////////////////////////////////////////
                            CONSTANTS
    //////////////////////////////////////////////////////////////*/
    string constant CORE_S3_BUCKET = "vnet-state";

    /*//////////////////////////////////////////////////////////////
                            ERRORS
    //////////////////////////////////////////////////////////////*/
    error CoreS3Fetcher__FetchFailed(uint256 status, string url);
    error CoreS3Fetcher__InvalidJson(string data);
    error CoreS3Fetcher__WriteFileFailed(string path);

    /*//////////////////////////////////////////////////////////////
                            FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Fetches core contract addresses from S3 and saves to local file
    /// @param branchName The branch name to fetch from (e.g., "main", "dev", "local")
    /// @return coreJson The JSON string containing core contract addresses
    function fetchAndSaveCoreContracts(string memory branchName) internal returns (string memory coreJson) {
        console2.log("Fetching core contracts from S3 for branch:", branchName);

        // Construct S3 path
        string memory s3Path = string.concat("s3://", CORE_S3_BUCKET, "/", branchName, "/latest.json");
        string memory tempFile = "script/core-output/temp_download.json";

        console2.log("S3 Path:", s3Path);

        // Use AWS CLI to fetch from S3 (handles authentication)
        string[] memory awsCmd = new string[](5);
        awsCmd[0] = "aws";
        awsCmd[1] = "s3";
        awsCmd[2] = "cp";
        awsCmd[3] = s3Path;
        awsCmd[4] = tempFile;

        try vm.ffi(awsCmd) {
            console2.log("Successfully downloaded from S3");
        } catch {
            revert CoreS3Fetcher__FetchFailed(404, s3Path);
        }

        // Read the downloaded file
        try vm.readFile(tempFile) returns (string memory content) {
            coreJson = content;
        } catch {
            revert CoreS3Fetcher__FetchFailed(500, "Failed to read downloaded file");
        }

        // Validate JSON
        if (!_isValidJson(coreJson)) {
            revert CoreS3Fetcher__InvalidJson(coreJson);
        }

        console2.log("Successfully fetched core contracts JSON from S3");

        // Clean up temp file
        string[] memory rmCmd = new string[](2);
        rmCmd[0] = "rm";
        rmCmd[1] = tempFile;
        try vm.ffi(rmCmd) { } catch { }

        // Save to local file
        _saveCoreContractsToFile(branchName, coreJson);

        return coreJson;
    }

    /// @notice Reads core contracts from local file if it exists
    /// @param branchName The branch name
    /// @return coreJson The JSON string, empty if file doesn't exist
    function readCoreContractsFromFile(string memory branchName) internal view returns (string memory coreJson) {
        string memory filePath = _getCoreOutputPath(branchName);

        try vm.readFile(filePath) returns (string memory content) {
            return content;
        } catch {
            console2.log("Core contracts file not found at:", filePath);
            return "";
        }
    }

    /// @notice Gets a contract address from the core JSON by network and contract name
    /// @param coreJson The core contracts JSON string
    /// @param networkName The network name (e.g., "Ethereum", "Base", "Optimism")
    /// @param contractName The contract name (e.g., "SuperDeployer", "ApproveERC20Hook")
    /// @return contractAddress The contract address
    function getContractAddress(
        string memory coreJson,
        string memory networkName,
        string memory contractName
    )
        internal
        pure
        returns (address contractAddress)
    {
        string memory key = string.concat(".networks.", networkName, ".contracts.", contractName);

        return coreJson.readAddress(key);
    }

    /*//////////////////////////////////////////////////////////////
                            PRIVATE FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Saves core contracts JSON to local file
    /// @param branchName The branch name
    /// @param coreJson The JSON content to save
    function _saveCoreContractsToFile(string memory branchName, string memory coreJson) private {
        string memory outputDir = string.concat("script/core-output/", branchName);
        string memory filePath = _getCoreOutputPath(branchName);

        // Create directory structure
        vm.createDir(outputDir, true);

        // Write file
        try vm.writeFile(filePath, coreJson) {
            console2.log("Successfully saved core contracts to:", filePath);
        } catch {
            revert CoreS3Fetcher__WriteFileFailed(filePath);
        }
    }

    /// @notice Gets the full path for core output file
    /// @param branchName The branch name
    /// @return filePath The full file path
    function _getCoreOutputPath(string memory branchName) private pure returns (string memory) {
        return string.concat("script/core-output/", branchName, "/latest.json");
    }

    /// @notice Validates if a string is valid JSON
    /// @param jsonStr The JSON string to validate
    /// @return isValid True if valid JSON
    function _isValidJson(string memory jsonStr) private pure returns (bool isValid) {
        try vm.parseJson(jsonStr) {
            return true;
        } catch {
            return false;
        }
    }
}

```

### ./src/Bank.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// external
import { MerkleProof } from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import { ReentrancyGuard } from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

// Superform
import { IHookExecutionData } from "./interfaces/IHookExecutionData.sol";
import {
    ISuperHook,
    ISuperHookInspector,
    ISuperHookResult,
    Execution
} from "@superform-v2-core/src/interfaces/ISuperHook.sol";

abstract contract Bank is ReentrancyGuard {
    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/
    error INVALID_HOOK();
    error INVALID_MERKLE_PROOF();
    error HOOK_VALIDATION_FAILED();
    error HOOK_EXECUTION_FAILED();
    error HOOK_NOT_REGISTERED();
    error ZERO_LENGTH_ARRAY();
    error ZERO_AMOUNT();
    error INVALID_ARRAY_LENGTH();
    error ZERO_ADDRESS();
    error MINIMUM_OUTPUT_AMOUNT_NOT_MET();

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/
    /// @notice Emitted when hooks are executed.
    /// @param hooks The addresses of the hooks that were executed.
    /// @param data The data passed to each hook.
    event HooksExecuted(address[] hooks, bytes[] data);

    /*//////////////////////////////////////////////////////////////
                                INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function _getMerkleRootForHook(address hookAddress) internal view virtual returns (bytes32);

    /// @notice Checks if a hook is registered.
    /// @param hookAddress The hook address to check.
    /// @return registered True if the hook is registered.
    function _isHookRegistered(address hookAddress) internal view virtual returns (bool);

    function _executeHooks(IHookExecutionData.HookExecutionData calldata executionData) internal virtual nonReentrant {
        uint256 hooksLength = executionData.hooks.length;
        if (hooksLength == 0) revert ZERO_LENGTH_ARRAY();

        // Validate arrays have matching lengths
        if (
            hooksLength != executionData.data.length || hooksLength != executionData.merkleProofs.length
                || hooksLength != executionData.expectedAssetsOrSharesOut.length
        ) {
            revert INVALID_ARRAY_LENGTH();
        }

        address prevHook;
        address hookAddress;
        bytes memory hookData;
        bytes32[] memory merkleProof;
        ISuperHook hook;
        bytes32 merkleRoot;
        Execution[] memory executions;
        Execution memory executionStep;
        bool success;
        uint256 expectedOutput;
        uint256 actualOutput;

        for (uint256 i; i < hooksLength; i++) {
            hookAddress = executionData.hooks[i];

            // Validate hook address is not zero
            if (hookAddress == address(0)) revert ZERO_ADDRESS();

            hookData = executionData.data[i];
            merkleProof = executionData.merkleProofs[i];
            expectedOutput = executionData.expectedAssetsOrSharesOut[i];

            hook = ISuperHook(hookAddress);

            // 1. Verify hook is registered
            if (!_isHookRegistered(hookAddress)) revert HOOK_NOT_REGISTERED();

            // 2. Get the Merkle root specific to this hook
            merkleRoot = _getMerkleRootForHook(hookAddress);

            // 3. VALIDATE HOOK CONFIGURATION
            if (!_validateHookConfiguration(hookAddress, hookData, merkleProof, merkleRoot)) {
                revert HOOK_VALIDATION_FAILED();
            }

            // 4. Set execution context
            hook.setExecutionContext(address(this));

            // 5. Build Execution Steps
            executions = hook.build(prevHook, address(this), hookData);

            uint256 len = executions.length;

            // 6. Execute all steps (no per-target validation needed)
            // Note: Uses all available gas for hook execution. Hooks are trusted and registered,
            // so unlimited gas is acceptable. This allows hooks to perform complex operations.
            // Note: Return data is discarded for gas efficiency. Hook failures will result in
            // generic HOOK_EXECUTION_FAILED error. For debugging, check hook contract logs or
            // use off-chain tooling to inspect failed transactions.
            for (uint256 j; j < len; ++j) {
                executionStep = executions[j];

                uint256 valueToSend = executionStep.value;
                address targetToCall = executionStep.target;
                bytes memory callData = executionStep.callData;

                // Execute the call
                // We call via assembly to avoid memcopying the returndata
                assembly {
                    success := call(
                        gas(), // gas - forwards all remaining gas (hooks are trusted)
                        targetToCall, // recipient
                        valueToSend, // ether value
                        add(callData, 0x20), // inloc
                        mload(callData), // inlen
                        0, // outloc
                        0 // outlen
                    )
                }

                if (!success) {
                    revert HOOK_EXECUTION_FAILED();
                }
            }

            // 6.5. VALIDATE OUTPUT AMOUNT (Slippage Protection)
            // Query the hook for actual output amount
            actualOutput = ISuperHookResult(address(hook)).getOutAmount(address(this));

            // Validate actual output meets or exceeds expected output
            // This protects against:
            // - MEV/front-running attacks
            // - Operator mistakes with wrong parameters
            // - Excessive slippage in swaps/conversions
            if (actualOutput < expectedOutput) {
                revert MINIMUM_OUTPUT_AMOUNT_NOT_MET();
            }

            // 7. Reset execution state after each hook
            hook.resetExecutionState(address(this));

            prevHook = hookAddress;
        }

        emit HooksExecuted(executionData.hooks, executionData.data);
    }

    /*//////////////////////////////////////////////////////////////
                            PRIVATE HELPERS
    //////////////////////////////////////////////////////////////*/

    /// @notice Validates a hook configuration using Merkle proof.
    /// @dev Validates the hook configuration (hook address + arguments from inspect()) instead of individual targets.
    /// @param hookAddress Address of the hook contract.
    /// @param hookData Calldata to pass to the hook.
    /// @param proof Merkle proof for this hook configuration.
    /// @param root Merkle root to verify against.
    /// @return valid True if the hook configuration is approved.
    function _validateHookConfiguration(
        address hookAddress,
        bytes memory hookData,
        bytes32[] memory proof,
        bytes32 root
    )
        private
        view
        returns (bool valid)
    {
        // If root is not set, reject
        if (root == bytes32(0)) return false;

        // Extract hook arguments using inspect()
        bytes memory hookArgs;
        try ISuperHookInspector(hookAddress).inspect(hookData) returns (bytes memory args) {
            hookArgs = args;
        } catch {
            // If hook doesn't implement ISuperHookInspector or inspect() fails, reject
            return false;
        }

        // Reject hooks with no address parameters (empty args)
        if (hookArgs.length == 0) return false;

        // Create leaf: keccak256(bytes.concat(keccak256(abi.encode(hookAddress, hookArgs))))
        bytes32 leaf = _createHookLeaf(hookAddress, hookArgs);

        // For single-leaf trees, empty proof is valid when root equals leaf
        if (proof.length == 0) {
            return root == leaf;
        }

        // Verify Merkle proof
        return MerkleProof.verify(proof, root, leaf);
    }

    /// @notice Creates a Merkle leaf for a hook configuration.
    /// @dev Matches StandardMerkleTree.of() leaf hashing: keccak256(bytes.concat(keccak256(abi.encode(...))))
    /// @param hookAddress Address of the hook contract.
    /// @param hookArgs Encoded arguments from inspect().
    /// @return leaf The Merkle leaf hash.
    function _createHookLeaf(address hookAddress, bytes memory hookArgs) private pure returns (bytes32 leaf) {
        return keccak256(bytes.concat(keccak256(abi.encode(hookAddress, hookArgs))));
    }
}

```

### ./src/SuperBank.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// External
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { IAccessControl } from "@openzeppelin/contracts/access/IAccessControl.sol";

import { Math } from "@openzeppelin/contracts/utils/math/Math.sol";

// Superform
import { ISuperBank } from "./interfaces/ISuperBank.sol";
import { ISuperGovernor, FeeType } from "./interfaces/ISuperGovernor.sol";
import { Bank } from "./Bank.sol";

/// @title SuperBank
/// @notice Compounds protocol revenue into UP and distributes it to sUP and treasury.
contract SuperBank is ISuperBank, Bank {
    using SafeERC20 for IERC20;
    using Math for uint256;

    uint256 private constant BPS_PRECISION = 10_000;
    ISuperGovernor public immutable SUPER_GOVERNOR;

    constructor(address superGovernor_) {
        if (superGovernor_ == address(0)) revert INVALID_ADDRESS();
        SUPER_GOVERNOR = ISuperGovernor(superGovernor_);
    }

    modifier onlyBankManager() {
        _onlyBankManager();
        _;
    }

    function _onlyBankManager() internal view {
        if (!IAccessControl(address(SUPER_GOVERNOR)).hasRole(SUPER_GOVERNOR.BANK_MANAGER_ROLE(), msg.sender)) {
            revert INVALID_BANK_MANAGER();
        }
    }

    /*//////////////////////////////////////////////////////////////
                        EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    // Receive function to accept direct ETH transfers if needed for hooks/executions
    receive() external payable { }

    /// @inheritdoc ISuperBank
    function distribute(uint256 upAmount) external onlyBankManager {
        if (upAmount == 0) revert ZERO_AMOUNT();

        // Cache SUPER_GOVERNOR reference to reduce external calls
        ISuperGovernor gov = SUPER_GOVERNOR;

        // Get UP token address from SuperGovernor
        address upToken = gov.getAddress(gov.UP());

        // Validate early before fetching more addresses
        if (IERC20(upToken).balanceOf(address(this)) < upAmount) revert INVALID_UP_AMOUNT_TO_DISTRIBUTE();

        // Get revenue share percentage from SuperGovernor
        uint256 revenueShare = gov.getFee(FeeType.REVENUE_SHARE);

        // Validate revenue share is within bounds
        if (revenueShare > BPS_PRECISION) revert INVALID_REVENUE_SHARE();

        // Get remaining addresses after validation
        address supStrategyVault = gov.getAddress(gov.SUP_STRATEGY());
        address treasury = gov.getAddress(gov.TREASURY());

        // Calculate amounts for sUP and Treasury
        uint256 supAmount = upAmount.mulDiv(revenueShare, BPS_PRECISION, Math.Rounding.Ceil);
        uint256 treasuryAmount = upAmount - supAmount;

        // Direct usage instead of intermediate IERC20 variable
        if (supAmount > 0) {
            IERC20(upToken).safeTransfer(supStrategyVault, supAmount);
        }

        if (treasuryAmount > 0) {
            IERC20(upToken).safeTransfer(treasury, treasuryAmount);
        }

        emit RevenueDistributed(upToken, supStrategyVault, treasury, supAmount, treasuryAmount);
    }

    /// @inheritdoc ISuperBank
    function executeHooks(ISuperBank.HookExecutionData calldata executionData) external payable onlyBankManager {
        _executeHooks(executionData);
    }

    /*//////////////////////////////////////////////////////////////
                        INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function _getMerkleRootForHook(address hookAddress) internal view override returns (bytes32) {
        return SUPER_GOVERNOR.getSuperBankHookMerkleRoot(hookAddress);
    }

    function _isHookRegistered(address hookAddress) internal view override returns (bool) {
        return SUPER_GOVERNOR.isHookRegistered(hookAddress);
    }
}

```

### ./src/SuperGovernor.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// external
import { AccessControl } from "@openzeppelin/contracts/access/AccessControl.sol";
import { EnumerableSet } from "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";
import { Math } from "@openzeppelin/contracts/utils/math/Math.sol";
import { IERC20Metadata } from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";

// Superform
import { ISuperGovernor, FeeType } from "./interfaces/ISuperGovernor.sol";
import { ISuperVaultAggregator } from "./interfaces/SuperVault/ISuperVaultAggregator.sol";
import { ISuperOracle } from "./interfaces/oracles/ISuperOracle.sol";
import { ISuperOracleL2 } from "./interfaces/oracles/ISuperOracleL2.sol";

/// @title SuperGovernor
/// @author Superform Labs
/// @notice Central registry for all deployed contracts in the Superform periphery
contract SuperGovernor is ISuperGovernor, AccessControl {
    using EnumerableSet for EnumerableSet.AddressSet;

    /*//////////////////////////////////////////////////////////////
                                 STORAGE
    //////////////////////////////////////////////////////////////*/
    // Address registry
    mapping(bytes32 id => address address_) private _addressRegistry;

    // PPS Oracle management
    // Current active PPS Oracle
    address private _activePPSOracle;
    // Proposed new active PPS Oracle
    address private _proposedActivePPSOracle;
    // Effective time for proposed active PPS Oracle change
    uint256 private _activePPSOracleEffectiveTime;

    // Hook registry
    EnumerableSet.AddressSet private _registeredHooks;

    // SuperBank Hook Target validation
    mapping(address hook => ISuperGovernor.HookMerkleRootData merkleData) private superBankHooksMerkleRoots;

    // Global freeze for manager takeovers
    bool private _managerTakeoversFrozen;

    // Validator configuration struct
    struct ValidatorConfig {
        uint256 version;
        EnumerableSet.AddressSet validators;
        bytes[] validatorPublicKeys;
        uint256 quorum;
    }

    // Validator configuration
    ValidatorConfig private _validatorConfig;

    // Fee management - packed struct for gas optimization
    struct FeeData {
        uint128 value; // Current fee value (BPS, max 10000)
        uint128 proposedValue; // Proposed fee value
        uint256 effectiveTime; // Timestamp when proposed value becomes effective
    }
    mapping(FeeType => FeeData) private _feeData;

    mapping(address _oracle => uint256 _entryGas) private _gasPerEntry;

    // Upkeep control
    bool private _upkeepPaymentsEnabled;
    bool private _proposedUpkeepPaymentsEnabled;
    uint256 private _upkeepPaymentsChangeEffectiveTime;

    // Min staleness configuration to prevent maxStaleness from being set too low
    uint256 private _minStaleness;
    uint256 private _proposedMinStaleness;
    uint256 private _minStalenessEffectiveTime;

    // Oracle constants for price conversions in _convertGasToUpkeepToken()
    // Standard ERC-7281 address for native token (ETH)
    address private constant NATIVE_TOKEN = address(0xEeeeeEeeeEeEeeEeEeEeeEEEeeeeEeeeeeeeEEeE);
    // ISO 4217 numeric code for USD (840)
    address private constant USD_TOKEN = address(840);
    // Synthetic address for gas units in oracle pricing
    address private constant GAS_QUOTE = address(uint160(uint256(keccak256("GAS_QUOTE"))));
    // Synthetic address for wei units in oracle pricing
    address private constant WEI_QUOTE = address(uint160(uint256(keccak256("WEI_QUOTE"))));
    // Provider identifier for averaged oracle prices
    bytes32 private constant AVERAGE_PROVIDER = keccak256("AVERAGE_PROVIDER");

    // Timelock configuration
    // 7-day timelock for critical parameter changes (standard governance delay)
    uint256 private constant TIMELOCK = 7 days;
    uint256 private constant BPS_MAX = 10_000; // 100% in basis points

    // Role definitions
    bytes32 private constant _SUPER_GOVERNOR_ROLE = keccak256("SUPER_GOVERNOR_ROLE");
    bytes32 private constant _GOVERNOR_ROLE = keccak256("GOVERNOR_ROLE");
    bytes32 private constant _BANK_MANAGER_ROLE = keccak256("BANK_MANAGER_ROLE");
    bytes32 private constant _GUARDIAN_ROLE = keccak256("GUARDIAN_ROLE");
    bytes32 private constant _GAS_MANAGER_ROLE = keccak256("GAS_MANAGER_ROLE");
    bytes32 private constant _ORACLE_MANAGER_ROLE = keccak256("ORACLE_MANAGER_ROLE");

    // Common contract keys
    bytes32 public constant UP = keccak256("UP");
    bytes32 public constant UPKEEP_TOKEN = keccak256("UPKEEP_TOKEN");
    bytes32 public constant SUP_STRATEGY = keccak256("SUP_STRATEGY");
    bytes32 public constant TREASURY = keccak256("TREASURY");
    bytes32 public constant SUPER_BANK = keccak256("SUPER_BANK");
    bytes32 public constant SUPER_ORACLE = keccak256("SUPER_ORACLE");
    bytes32 public constant BANK_MANAGER = keccak256("BANK_MANAGER");
    bytes32 public constant ECDSAPPSORACLE = keccak256("ECDSAPPSORACLE");
    bytes32 public constant SUPER_VAULT_AGGREGATOR = keccak256("SUPER_VAULT_AGGREGATOR");

    // Fee constants
    uint256 public constant REVENUE_SHARE = 0; // 0% starting revenue share to sUP
    uint256 public constant PERFORMANCE_FEE_SHARE = 5000; // 50% protocol share of manager's performance fee

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/
    /// @notice Initializes the SuperGovernor contract
    /// @param superGovernor Address of the default admin (will have SUPER_GOVERNOR_ROLE)
    /// @param governor Address that will have the GOVERNOR_ROLE for daily operations
    /// @param bankManager Address that will have the BANK_MANAGER_ROLE for daily operations
    /// @param oracleManager Address that will have the ORACLE_MANAGER_ROLE for daily operations
    /// @param gasManager Address that will have the GAS_MANAGER_ROLE for daily operations
    /// @param guardian Address that will have the GUARDIAN_ROLE for veto operations
    /// @param treasury Address of the treasury
    /// @param upkeepPaymentsEnabled Initial value for upkeep payments (true for mainnet, false otherwise)
    constructor(
        address superGovernor,
        address governor,
        address bankManager,
        address oracleManager,
        address gasManager,
        address guardian,
        address treasury,
        bool upkeepPaymentsEnabled
    ) {
        if (
            superGovernor == address(0) || treasury == address(0) || governor == address(0) || bankManager == address(0)
                || gasManager == address(0) || oracleManager == address(0) || guardian == address(0)
        ) revert INVALID_ADDRESS();

        // Set up roles
        _grantRole(DEFAULT_ADMIN_ROLE, superGovernor);
        _grantRole(_SUPER_GOVERNOR_ROLE, superGovernor);
        _grantRole(_GOVERNOR_ROLE, governor);
        _grantRole(_BANK_MANAGER_ROLE, bankManager);
        _grantRole(_ORACLE_MANAGER_ROLE, oracleManager);
        _grantRole(_GAS_MANAGER_ROLE, gasManager);
        _grantRole(_GUARDIAN_ROLE, guardian);

        // Set role admins
        _setRoleAdmin(_GUARDIAN_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(_GOVERNOR_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(_SUPER_GOVERNOR_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(_BANK_MANAGER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(_ORACLE_MANAGER_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(_GAS_MANAGER_ROLE, DEFAULT_ADMIN_ROLE);

        // Initialize with default fees
        // casting to 'uint128' is safe because REVENUE_SHARE and PERFORMANCE_FEE_SHARE are constants < BPS_MAX (10000)
        // forge-lint: disable-next-line(unsafe-typecast)
        _feeData[FeeType.REVENUE_SHARE].value = uint128(REVENUE_SHARE); // 0% revenue share (changeable via governance)
        // forge-lint: disable-next-line(unsafe-typecast)
        _feeData[FeeType.PERFORMANCE_FEE_SHARE].value = uint128(PERFORMANCE_FEE_SHARE); // 50% protocol fee share
        emit FeeUpdated(FeeType.REVENUE_SHARE, REVENUE_SHARE);
        emit FeeUpdated(FeeType.PERFORMANCE_FEE_SHARE, PERFORMANCE_FEE_SHARE);

        // Set treasury in address registry
        _addressRegistry[TREASURY] = treasury;
        emit AddressSet(TREASURY, address(0), treasury);

        // Initialize minimum staleness to 5 minutes (300 seconds)
        // Prevents oracle manipulation via extremely low staleness values
        // Ensures sufficient time for price feed updates across providers
        _minStaleness = 300;

        // Initialize upkeep payments enabled status
        // True for mainnet (where upkeep is needed), false otherwise
        _upkeepPaymentsEnabled = upkeepPaymentsEnabled;
    }

    /*//////////////////////////////////////////////////////////////
                       CONTRACT REGISTRY FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperGovernor
    function setAddress(bytes32 key, address value) external onlyRole(_SUPER_GOVERNOR_ROLE) {
        if (value == address(0)) revert INVALID_ADDRESS();

        address oldValue = _addressRegistry[key];

        _addressRegistry[key] = value;
        emit AddressSet(key, oldValue, value);
    }

    /*//////////////////////////////////////////////////////////////
                    PERIPHERY CONFIGURATIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperGovernor
    function changePrimaryManager(
        address strategy,
        address newManager,
        address feeRecipient
    )
        external
        onlyRole(_SUPER_GOVERNOR_ROLE)
    {
        // Check if takeovers are globally frozen
        if (_managerTakeoversFrozen) revert MANAGER_TAKEOVERS_FROZEN();

        address aggregator = _addressRegistry[SUPER_VAULT_AGGREGATOR];
        if (aggregator == address(0)) revert CONTRACT_NOT_FOUND();

        // Call the interface method to change the manager
        // This function can only be called by the SuperGovernor and bypasses the timelock
        ISuperVaultAggregator(aggregator).changePrimaryManager(strategy, newManager, feeRecipient);
    }

    /// @inheritdoc ISuperGovernor
    function resetHighWaterMark(address strategy) external onlyRole(_SUPER_GOVERNOR_ROLE) {
        if (strategy == address(0)) revert INVALID_ADDRESS();

        address aggregator = _addressRegistry[SUPER_VAULT_AGGREGATOR];
        if (aggregator == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperVaultAggregator(aggregator).resetHighWaterMark(strategy);
    }

    /// @inheritdoc ISuperGovernor
    function freezeManagerTakeover() external onlyRole(_SUPER_GOVERNOR_ROLE) {
        if (_managerTakeoversFrozen) revert MANAGER_TAKEOVERS_FROZEN();

        // Set frozen status to true (permanent, cannot be undone)
        _managerTakeoversFrozen = true;

        // Emit event for the frozen status
        emit ManagerTakeoversFrozen();
    }

    /// @inheritdoc ISuperGovernor
    function changeHooksRootUpdateTimelock(uint256 newTimelock) external onlyRole(_SUPER_GOVERNOR_ROLE) {
        address aggregator = _addressRegistry[SUPER_VAULT_AGGREGATOR];
        if (aggregator == address(0)) revert CONTRACT_NOT_FOUND();

        // Note: Zero timelock is intentionally allowed for SUPER_GOVERNOR_ROLE
        // to enable immediate hook updates in emergency situations
        // Call the SuperVaultAggregator to change the hooks root update timelock
        ISuperVaultAggregator(aggregator).setHooksRootUpdateTimelock(newTimelock);
    }

    /// @inheritdoc ISuperGovernor
    function proposeGlobalHooksRoot(bytes32 newRoot) external onlyRole(_GOVERNOR_ROLE) {
        address aggregator = _addressRegistry[SUPER_VAULT_AGGREGATOR];
        if (aggregator == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperVaultAggregator(aggregator).proposeGlobalHooksRoot(newRoot);
    }

    /// @inheritdoc ISuperGovernor
    function setGlobalHooksRootVetoStatus(bool vetoed) external onlyRole(_GUARDIAN_ROLE) {
        address aggregator = _addressRegistry[SUPER_VAULT_AGGREGATOR];
        if (aggregator == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperVaultAggregator(aggregator).setGlobalHooksRootVetoStatus(vetoed);
    }

    /// @inheritdoc ISuperGovernor
    function setStrategyHooksRootVetoStatus(address strategy, bool vetoed) external onlyRole(_GUARDIAN_ROLE) {
        if (strategy == address(0)) revert INVALID_ADDRESS();

        address aggregator = _addressRegistry[SUPER_VAULT_AGGREGATOR];
        if (aggregator == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperVaultAggregator(aggregator).setStrategyHooksRootVetoStatus(strategy, vetoed);
    }

    /// @inheritdoc ISuperGovernor
    function setOracleMaxStaleness(uint256 newMaxStaleness) external onlyRole(_ORACLE_MANAGER_ROLE) {
        if (newMaxStaleness < _minStaleness) revert MAX_STALENESS_TOO_LOW();
        address oracle = _addressRegistry[SUPER_ORACLE];
        if (oracle == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperOracle(oracle).setDefaultStaleness(newMaxStaleness);
    }

    /// @inheritdoc ISuperGovernor
    function setOracleFeedMaxStaleness(address feed, uint256 newMaxStaleness) external onlyRole(_ORACLE_MANAGER_ROLE) {
        if (feed == address(0)) revert INVALID_ADDRESS();
        if (newMaxStaleness < _minStaleness) revert MAX_STALENESS_TOO_LOW();
        address oracle = _addressRegistry[SUPER_ORACLE];
        if (oracle == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperOracle(oracle).setFeedMaxStaleness(feed, newMaxStaleness);
    }

    /// @inheritdoc ISuperGovernor
    function setOracleFeedMaxStalenessBatch(
        address[] calldata feeds_,
        uint256[] calldata newMaxStalenessList_
    )
        external
        onlyRole(_ORACLE_MANAGER_ROLE)
    {
        // Validate all staleness values before proceeding
        for (uint256 i; i < newMaxStalenessList_.length; i++) {
            if (newMaxStalenessList_[i] < _minStaleness) revert MAX_STALENESS_TOO_LOW();
        }

        address oracle = _addressRegistry[SUPER_ORACLE];
        if (oracle == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperOracle(oracle).setFeedMaxStalenessBatch(feeds_, newMaxStalenessList_);
    }

    /// @inheritdoc ISuperGovernor
    function queueOracleUpdate(
        address[] calldata bases_,
        address[] calldata quotes_,
        bytes32[] calldata providers_,
        address[] calldata feeds_
    )
        external
        onlyRole(_ORACLE_MANAGER_ROLE)
    {
        address oracle = _addressRegistry[SUPER_ORACLE];
        if (oracle == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperOracle(oracle).queueOracleUpdate(bases_, quotes_, providers_, feeds_);
    }

    /// @inheritdoc ISuperGovernor
    function executeOracleUpdate() external onlyRole(_ORACLE_MANAGER_ROLE) {
        address oracle = _addressRegistry[SUPER_ORACLE];
        if (oracle == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperOracle(oracle).executeOracleUpdate();
    }

    /// @inheritdoc ISuperGovernor
    function queueOracleProviderRemoval(bytes32[] calldata providers) external onlyRole(_ORACLE_MANAGER_ROLE) {
        address oracle = _addressRegistry[SUPER_ORACLE];
        if (oracle == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperOracle(oracle).queueProviderRemoval(providers);
    }

    /// @inheritdoc ISuperGovernor
    function batchSetOracleUptimeFeed(
        address[] calldata dataOracles_,
        address[] calldata uptimeOracles_,
        uint256[] calldata gracePeriods_
    )
        external
        onlyRole(_ORACLE_MANAGER_ROLE)
    {
        address oracleL2 = _addressRegistry[SUPER_ORACLE];
        if (oracleL2 == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperOracleL2(oracleL2).batchSetUptimeFeed(dataOracles_, uptimeOracles_, gracePeriods_);
    }

    /*//////////////////////////////////////////////////////////////
                            HOOK MANAGEMENT
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperGovernor
    function registerHook(address hook) external onlyRole(_GOVERNOR_ROLE) {
        if (hook == address(0)) revert INVALID_ADDRESS();

        if (_registeredHooks.add(hook)) {
            emit HookApproved(hook);
        }
    }

    /// @inheritdoc ISuperGovernor
    function unregisterHook(address hook) external onlyRole(_GOVERNOR_ROLE) {
        if (_registeredHooks.remove(hook)) {
            // Clear merkle root data for the unregistered hook to prevent stale data
            delete superBankHooksMerkleRoots[hook];

            emit HookRemoved(hook);
        }
    }

    /*//////////////////////////////////////////////////////////////
                        VALIDATOR MANAGEMENT
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperGovernor
    // version is provided as param and not incremented in the function to sync config versions across chains
    // offchainConfig is not stored and simply emitted to create source for offchain validators to sync on
    function setValidatorConfig(
        uint256 version,
        address[] calldata validators,
        bytes[] calldata validatorPublicKeys,
        uint256 quorum,
        bytes calldata offchainConfig
    )
        external
        onlyRole(_GOVERNOR_ROLE)
    {
        uint256 validatorsLength = validators.length;
        uint256 validatorPublicKeysLength = validatorPublicKeys.length;
        // Validate inputs
        if (validatorsLength == 0) revert EMPTY_VALIDATOR_ARRAY();
        if (validatorsLength != validatorPublicKeysLength) revert ARRAY_LENGTH_MISMATCH();
        if (quorum == 0 || quorum > validatorsLength) revert INVALID_QUORUM();

        // Clear existing validators
        _validatorConfig.validators.clear();

        // Add new validators and validate no duplicates
        for (uint256 i; i < validatorsLength; i++) {
            if (validators[i] == address(0)) revert INVALID_ADDRESS();
            if (!_validatorConfig.validators.add(validators[i])) revert VALIDATOR_ALREADY_REGISTERED();
        }

        // Update config tracking
        _validatorConfig.version = version;
        _validatorConfig.quorum = quorum;

        // Store public keys
        delete _validatorConfig.validatorPublicKeys;
        for (uint256 i; i < validatorPublicKeysLength; i++) {
            _validatorConfig.validatorPublicKeys.push(validatorPublicKeys[i]);
        }

        emit ValidatorConfigSet(_validatorConfig.version, validators, validatorPublicKeys, quorum, offchainConfig);
    }

    /*//////////////////////////////////////////////////////////////
                         PPS ORACLE MANAGEMENT
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperGovernor
    function setActivePPSOracle(address oracle) external onlyRole(_SUPER_GOVERNOR_ROLE) {
        if (oracle == address(0)) revert INVALID_ADDRESS();

        // If this is the first oracle or replacing a zero oracle, set it immediately
        if (_activePPSOracle == address(0)) {
            _activePPSOracle = oracle;
            emit ActivePPSOracleSet(oracle);
        } else {
            // Otherwise require the timelock process
            revert MUST_USE_TIMELOCK_FOR_CHANGE();
        }
    }

    /// @inheritdoc ISuperGovernor
    function proposeActivePPSOracle(address oracle) external onlyRole(_SUPER_GOVERNOR_ROLE) {
        if (oracle == address(0)) revert INVALID_ADDRESS();

        _proposedActivePPSOracle = oracle;
        _activePPSOracleEffectiveTime = block.timestamp + TIMELOCK;

        emit ActivePPSOracleProposed(oracle, _activePPSOracleEffectiveTime);
    }

    /// @inheritdoc ISuperGovernor
    function executeActivePPSOracleChange() external {
        if (_proposedActivePPSOracle == address(0)) revert NO_PROPOSED_PPS_ORACLE();

        if (block.timestamp < _activePPSOracleEffectiveTime) {
            revert TIMELOCK_NOT_EXPIRED();
        }

        address oldOracle = _activePPSOracle;
        _activePPSOracle = _proposedActivePPSOracle;

        // Reset proposal data
        _proposedActivePPSOracle = address(0);
        _activePPSOracleEffectiveTime = 0;

        emit ActivePPSOracleChanged(oldOracle, _activePPSOracle);
    }

    /// @inheritdoc ISuperGovernor
    function cancelOracleProviderRemoval() external onlyRole(_ORACLE_MANAGER_ROLE) {
        address oracle = _addressRegistry[SUPER_ORACLE];
        if (oracle == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperOracle(oracle).cancelProviderRemoval();
    }

    /// @inheritdoc ISuperGovernor
    function executeOracleProviderRemoval() external onlyRole(_ORACLE_MANAGER_ROLE) {
        address oracle = _addressRegistry[SUPER_ORACLE];
        if (oracle == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperOracle(oracle).executeProviderRemoval();
    }

    /*//////////////////////////////////////////////////////////////
                      REVENUE SHARE MANAGEMENT
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperGovernor
    function proposeFee(FeeType feeType, uint256 value) external onlyRole(_SUPER_GOVERNOR_ROLE) {
        if (value > BPS_MAX) revert INVALID_FEE_VALUE();

        FeeData storage feeData = _feeData[feeType];
        // casting to 'uint128' is safe because value is validated to be <= BPS_MAX (10000)
        // forge-lint: disable-next-line(unsafe-typecast)
        feeData.proposedValue = uint128(value);
        feeData.effectiveTime = block.timestamp + TIMELOCK;

        emit FeeProposed(feeType, value, feeData.effectiveTime);
    }

    /// @inheritdoc ISuperGovernor
    function executeFeeUpdate(FeeType feeType) external {
        FeeData storage feeData = _feeData[feeType];
        uint256 effectiveTime = feeData.effectiveTime;
        if (effectiveTime == 0) revert NO_PROPOSED_FEE(feeType);
        if (block.timestamp < effectiveTime) {
            revert TIMELOCK_NOT_EXPIRED();
        }

        // Update the fee value from proposed
        feeData.value = feeData.proposedValue;

        // Reset proposal data
        feeData.proposedValue = 0;
        feeData.effectiveTime = 0;

        emit FeeUpdated(feeType, feeData.value);
    }

    /// @inheritdoc ISuperGovernor
    function executeUpkeepClaim(uint256 amount) external onlyRole(_GOVERNOR_ROLE) {
        address aggregator = _addressRegistry[SUPER_VAULT_AGGREGATOR];
        if (aggregator == address(0)) revert CONTRACT_NOT_FOUND();

        ISuperVaultAggregator(aggregator).claimUpkeep(amount);
    }

    /*//////////////////////////////////////////////////////////////
                        UPKEEP COST MANAGEMENT
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperGovernor
    function setGasInfo(address oracle, uint256 gasIncreasePerEntryBatch) external onlyRole(_GAS_MANAGER_ROLE) {
        if (oracle == address(0)) revert INVALID_ADDRESS();
        if (gasIncreasePerEntryBatch == 0) revert INVALID_GAS_INFO();

        _gasPerEntry[oracle] = gasIncreasePerEntryBatch;
        emit GasInfoSet(oracle, gasIncreasePerEntryBatch);
    }

    /// @inheritdoc ISuperGovernor
    /// @notice Proposes a change to the upkeep payments enabled status
    /// @param enabled The proposed new status for upkeep payments
    function proposeUpkeepPaymentsChange(bool enabled) external onlyRole(_SUPER_GOVERNOR_ROLE) {
        _proposedUpkeepPaymentsEnabled = enabled;
        _upkeepPaymentsChangeEffectiveTime = block.timestamp + TIMELOCK;

        emit UpkeepPaymentsChangeProposed(enabled, _upkeepPaymentsChangeEffectiveTime);
    }

    /// @inheritdoc ISuperGovernor
    /// @notice Executes a previously proposed change to upkeep payments status after timelock expires
    function executeUpkeepPaymentsChange() external {
        if (_upkeepPaymentsChangeEffectiveTime == 0) revert NO_PENDING_CHANGE();
        if (block.timestamp < _upkeepPaymentsChangeEffectiveTime) revert TIMELOCK_NOT_EXPIRED();

        _upkeepPaymentsEnabled = _proposedUpkeepPaymentsEnabled;
        _upkeepPaymentsChangeEffectiveTime = 0;
        _proposedUpkeepPaymentsEnabled = false;

        emit UpkeepPaymentsChanged(_upkeepPaymentsEnabled);
    }

    /*//////////////////////////////////////////////////////////////
                        MIN STALENESS MANAGEMENT
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperGovernor
    function proposeMinStaleness(uint256 newMinStaleness) external onlyRole(_SUPER_GOVERNOR_ROLE) {
        _proposedMinStaleness = newMinStaleness;
        _minStalenessEffectiveTime = block.timestamp + TIMELOCK;

        emit MinStalenessProposed(newMinStaleness, _minStalenessEffectiveTime);
    }

    /// @inheritdoc ISuperGovernor
    function executeMinStalenessChange() external {
        uint256 minStalenessEffectiveTime = _minStalenessEffectiveTime;
        if (minStalenessEffectiveTime == 0) revert NO_PROPOSED_MIN_STALENESS();
        if (block.timestamp < minStalenessEffectiveTime) revert TIMELOCK_NOT_EXPIRED();

        _minStaleness = _proposedMinStaleness;

        // Reset proposal data
        _proposedMinStaleness = 0;
        _minStalenessEffectiveTime = 0;

        emit MinStalenessChanged(_minStaleness);
    }

    /*//////////////////////////////////////////////////////////////
                           SUPERBANK HOOKS MGMT
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperGovernor
    function proposeSuperBankHookMerkleRoot(address hook, bytes32 proposedRoot) external onlyRole(_GOVERNOR_ROLE) {
        if (!_registeredHooks.contains(hook)) revert HOOK_NOT_APPROVED();
        if (proposedRoot == bytes32(0)) revert ZERO_PROPOSED_MERKLE_ROOT();

        uint256 effectiveTime = block.timestamp + TIMELOCK;
        ISuperGovernor.HookMerkleRootData storage data = superBankHooksMerkleRoots[hook];
        data.proposedRoot = proposedRoot;
        data.effectiveTime = effectiveTime;

        emit SuperBankHookMerkleRootProposed(hook, proposedRoot, effectiveTime);
    }

    /// @inheritdoc ISuperGovernor
    function executeSuperBankHookMerkleRootUpdate(address hook) external {
        if (!_registeredHooks.contains(hook)) revert HOOK_NOT_APPROVED();

        ISuperGovernor.HookMerkleRootData storage data = superBankHooksMerkleRoots[hook];

        // Check if there's a proposed update
        bytes32 proposedRoot = data.proposedRoot;
        if (proposedRoot == bytes32(0)) revert NO_PROPOSED_MERKLE_ROOT();

        // Check if the effective time has passed
        if (block.timestamp < data.effectiveTime) revert TIMELOCK_NOT_EXPIRED();

        // Update the Merkle root
        data.currentRoot = proposedRoot;

        // Reset the proposal
        data.proposedRoot = bytes32(0);
        data.effectiveTime = 0;

        emit SuperBankHookMerkleRootUpdated(hook, proposedRoot);
    }

    /*//////////////////////////////////////////////////////////////
                         EXTERNAL VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperGovernor
    function SUPER_GOVERNOR_ROLE() external pure returns (bytes32) {
        return _SUPER_GOVERNOR_ROLE;
    }

    /// @inheritdoc ISuperGovernor
    function GOVERNOR_ROLE() external pure returns (bytes32) {
        return _GOVERNOR_ROLE;
    }

    /// @inheritdoc ISuperGovernor
    function BANK_MANAGER_ROLE() external pure returns (bytes32) {
        return _BANK_MANAGER_ROLE;
    }

    /// @inheritdoc ISuperGovernor
    function GAS_MANAGER_ROLE() external pure returns (bytes32) {
        return _GAS_MANAGER_ROLE;
    }

    /// @inheritdoc ISuperGovernor
    function ORACLE_MANAGER_ROLE() external pure returns (bytes32) {
        return _ORACLE_MANAGER_ROLE;
    }

    /// @inheritdoc ISuperGovernor
    function GUARDIAN_ROLE() external pure returns (bytes32) {
        return _GUARDIAN_ROLE;
    }

    /// @inheritdoc ISuperGovernor
    function getAddress(bytes32 key) external view returns (address) {
        address value = _addressRegistry[key];
        if (value == address(0)) revert CONTRACT_NOT_FOUND();
        return value;
    }

    /// @inheritdoc ISuperGovernor
    function isManagerTakeoverFrozen() external view returns (bool) {
        return _managerTakeoversFrozen;
    }

    /// @inheritdoc ISuperGovernor
    function isHookRegistered(address hook) external view returns (bool) {
        return _registeredHooks.contains(hook);
    }

    /// @inheritdoc ISuperGovernor
    function getRegisteredHooks() external view returns (address[] memory) {
        return _registeredHooks.values();
    }

    /// @inheritdoc ISuperGovernor
    function getValidatorConfig()
        external
        view
        returns (uint256 version, address[] memory validators, bytes[] memory validatorPublicKeys, uint256 quorum)
    {
        return (
            _validatorConfig.version,
            _validatorConfig.validators.values(),
            _validatorConfig.validatorPublicKeys,
            _validatorConfig.quorum
        );
    }

    /// @inheritdoc ISuperGovernor
    function isValidator(address validator) external view returns (bool) {
        return _validatorConfig.validators.contains(validator);
    }

    /// @inheritdoc ISuperGovernor
    function isGuardian(address guardian) external view returns (bool) {
        return hasRole(_GUARDIAN_ROLE, guardian);
    }

    /// @inheritdoc ISuperGovernor
    function getValidators() external view returns (address[] memory) {
        return _validatorConfig.validators.values();
    }

    /// @inheritdoc ISuperGovernor
    function getValidatorsCount() external view returns (uint256) {
        return _validatorConfig.validators.length();
    }

    /// @inheritdoc ISuperGovernor
    function getValidatorAt(uint256 index) external view returns (address) {
        return _validatorConfig.validators.at(index);
    }

    /// @inheritdoc ISuperGovernor
    function getProposedActivePPSOracle() external view returns (address proposedOracle, uint256 effectiveTime) {
        return (_proposedActivePPSOracle, _activePPSOracleEffectiveTime);
    }

    /// @inheritdoc ISuperGovernor
    function getPPSOracleQuorum() external view returns (uint256) {
        return _validatorConfig.quorum;
    }

    /// @inheritdoc ISuperGovernor
    function getActivePPSOracle() external view returns (address) {
        if (_activePPSOracle == address(0)) revert NO_ACTIVE_PPS_ORACLE();
        return _activePPSOracle;
    }

    /// @inheritdoc ISuperGovernor
    function isActivePPSOracle(address oracle) external view returns (bool) {
        return oracle == _activePPSOracle;
    }

    /// @inheritdoc ISuperGovernor
    function getFee(FeeType feeType) external view returns (uint256) {
        return _feeData[feeType].value;
    }

    /// @inheritdoc ISuperGovernor
    function getGasInfo(address oracle_) external view returns (uint256) {
        return _gasPerEntry[oracle_];
    }

    /// @inheritdoc ISuperGovernor
    function getUpkeepCostPerSingleUpdate(address oracle_) external view returns (uint256) {
        return _convertGasToUpkeepToken(_gasPerEntry[oracle_]);
    }

    /// @inheritdoc ISuperGovernor
    function getMinStaleness() external view returns (uint256) {
        return _minStaleness;
    }

    /// @inheritdoc ISuperGovernor
    function getProposedMinStaleness() external view returns (uint256 proposedMinStaleness, uint256 effectiveTime) {
        return (_proposedMinStaleness, _minStalenessEffectiveTime);
    }

    /// @inheritdoc ISuperGovernor
    function getSuperBankHookMerkleRoot(address hook) external view returns (bytes32) {
        if (!_registeredHooks.contains(hook)) revert HOOK_NOT_APPROVED();
        return superBankHooksMerkleRoots[hook].currentRoot;
    }

    /// @inheritdoc ISuperGovernor
    function getProposedSuperBankHookMerkleRoot(address hook)
        external
        view
        returns (bytes32 proposedRoot, uint256 effectiveTime)
    {
        if (!_registeredHooks.contains(hook)) revert HOOK_NOT_APPROVED();
        ISuperGovernor.HookMerkleRootData storage data = superBankHooksMerkleRoots[hook];
        return (data.proposedRoot, data.effectiveTime);
    }

    /// @inheritdoc ISuperGovernor
    function isUpkeepPaymentsEnabled() external view returns (bool enabled) {
        return _upkeepPaymentsEnabled;
    }

    /// @inheritdoc ISuperGovernor
    function getProposedUpkeepPaymentsStatus() external view returns (bool enabled, uint256 effectiveTime) {
        return (_proposedUpkeepPaymentsEnabled, _upkeepPaymentsChangeEffectiveTime);
    }

    /// @dev Advertise ISuperGovernor support for ERC-165 detection
    function supportsInterface(bytes4 interfaceId) public view override(AccessControl) returns (bool) {
        return interfaceId == type(ISuperGovernor).interfaceId || super.supportsInterface(interfaceId);
    }

    /*//////////////////////////////////////////////////////////////
                           INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Converts gas units to UPKEEP_TOKEN cost using multi-step oracle pricing
    /// @dev Performs 3 oracle conversions: Gas->Native, Native->USD, USD->UPKEEP_TOKEN
    /// @dev Uses AVERAGE_PROVIDER for all price feeds to ensure consistency
    /// @dev Uses Math.Rounding.Ceil to ensure sufficient upkeep coverage
    /// @dev Dynamically queries token decimals to support tokens with different decimal places (e.g., USDC=6, WETH=18)
    /// @param gasAmount The gas units to convert
    /// @return requiredUpkeepTokens The equivalent amount in UPKEEP_TOKEN (token's native decimals)
    function _convertGasToUpkeepToken(uint256 gasAmount) internal view returns (uint256) {
        address oracle = _addressRegistry[SUPER_ORACLE];
        if (oracle == address(0)) revert SUPER_ORACLE_NOT_FOUND();
        address upkeepToken = _addressRegistry[UPKEEP_TOKEN];
        if (upkeepToken == address(0)) revert UPKEEP_TOKEN_NOT_FOUND();

        // Get the upkeep token's decimals dynamically
        uint8 tokenDecimals = IERC20Metadata(upkeepToken).decimals();
        uint256 tokenUnit = 10 ** tokenDecimals;

        // Step 1: convert gas to native token (wei)
        (uint256 weiAmount,,,) =
            ISuperOracle(oracle).getQuoteFromProvider(gasAmount, GAS_QUOTE, WEI_QUOTE, AVERAGE_PROVIDER);

        // Step 2: convert native token to USD
        (uint256 nativeToUsd,,,) =
            ISuperOracle(oracle).getQuoteFromProvider(weiAmount, NATIVE_TOKEN, USD_TOKEN, AVERAGE_PROVIDER);

        // Step 3: convert USD to UPKEEP_TOKEN (how much USD per 1 UPKEEP_TOKEN)
        (uint256 usdPerUpkeepToken,,,) = ISuperOracle(oracle)
            .getQuoteFromProvider(
                tokenUnit, // 1 UPKEEP_TOKEN (using actual decimals)
                upkeepToken,
                USD_TOKEN,
                AVERAGE_PROVIDER
            );

        // Calculate required UPKEEP_TOKEN
        // (usdAmount * tokenUnit) / usdPerUpkeepToken = required UPKEEP_TOKEN
        // Simplifies to: usdAmount / (usdPerUpkeepToken / tokenUnit) = tokens needed
        return Math.mulDiv(nativeToUsd, tokenUnit, usdPerUpkeepToken, Math.Rounding.Ceil);
    }
}

```

### ./src/SuperVault/SuperVault.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// External
import { Math } from "@openzeppelin/contracts/utils/math/Math.sol";
import { ECDSA } from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import { IERC4626 } from "@openzeppelin/contracts/interfaces/IERC4626.sol";

// OpenZeppelin Upgradeable
import { Initializable } from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import { ReentrancyGuardUpgradeable } from "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import { ERC20Upgradeable } from "@openzeppelin/contracts-upgradeable/token/ERC20/ERC20Upgradeable.sol";
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { IERC165 } from "@openzeppelin/contracts/interfaces/IERC165.sol";
import { EIP712Upgradeable } from "@openzeppelin/contracts-upgradeable/utils/cryptography/EIP712Upgradeable.sol";
import { IERC20Metadata } from "@openzeppelin/contracts/interfaces/IERC20Metadata.sol";

// Interfaces
import { ISuperVault } from "../interfaces/SuperVault/ISuperVault.sol";
import { ISuperVaultStrategy } from "../interfaces/SuperVault/ISuperVaultStrategy.sol";
import { ISuperGovernor } from "../interfaces/ISuperGovernor.sol";
import { ISuperVaultAggregator } from "../interfaces/SuperVault/ISuperVaultAggregator.sol";
import { IERC7540Operator, IERC7540Redeem, IERC7540CancelRedeem } from "../vendor/standards/ERC7540/IERC7540Vault.sol";
import { IERC7741 } from "../vendor/standards/ERC7741/IERC7741.sol";
import { IERC7575 } from "../vendor/standards/ERC7575/IERC7575.sol";
import { ISuperVaultEscrow } from "../interfaces/SuperVault/ISuperVaultEscrow.sol";

// Libraries
import { AssetMetadataLib } from "../libraries/AssetMetadataLib.sol";

/// @title SuperVault
/// @author Superform Labs
/// @notice SuperVault vault contract implementing ERC4626 with synchronous deposits and asynchronous redeems via
/// ERC7540
contract SuperVault is Initializable, ERC20Upgradeable, ISuperVault, ReentrancyGuardUpgradeable, EIP712Upgradeable {
    using AssetMetadataLib for address;
    using SafeERC20 for IERC20;
    using Math for uint256;

    /*//////////////////////////////////////////////////////////////
                                CONSTANTS
    //////////////////////////////////////////////////////////////*/
    uint256 private constant REQUEST_ID = 0;
    uint256 private constant BPS_PRECISION = 10_000;

    // EIP712 TypeHash
    /// @notice EIP-712 typehash for operator authorization signatures
    /// @dev Used to construct the digest for EIP-712 signature validation in authorizeOperator()
    ///      Format: "AuthorizeOperator(address controller,address operator,bool approved,bytes32 nonce,uint256
    // deadline)" /      - controller: The address authorizing the operator
    ///      - operator: The address being authorized/deauthorized
    ///      - approved: True to authorize, false to revoke
    ///      - nonce: Unique nonce for replay protection (one-time use)
    ///      - deadline: Timestamp after which signature expires
    /// @dev This typehash MUST remain constant. Any changes invalidate all existing signatures.
    /// @dev Off-chain signers must use this exact structure when creating signatures for authorizeOperator()
    bytes32 public constant AUTHORIZE_OPERATOR_TYPEHASH = keccak256(
        "AuthorizeOperator(address controller,address operator,bool approved,bytes32 nonce,uint256 deadline)"
    );

    /*//////////////////////////////////////////////////////////////
                                STATE
    //////////////////////////////////////////////////////////////*/
    address public share;
    IERC20 private _asset;
    uint8 private _underlyingDecimals;
    ISuperVaultStrategy public strategy;
    address public escrow;
    uint256 public PRECISION;

    // Core contracts
    ISuperGovernor public immutable SUPER_GOVERNOR;

    /// @inheritdoc IERC7540Operator
    mapping(address owner => mapping(address operator => bool)) public isOperator;

    // Authorization tracking
    mapping(address controller => mapping(bytes32 nonce => bool used)) private _authorizations;

    /*//////////////////////////////////////////////////////////////
                            CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    constructor(address superGovernor_) {
        if (superGovernor_ == address(0)) revert ZERO_ADDRESS();
        SUPER_GOVERNOR = ISuperGovernor(superGovernor_);
        emit SuperGovernorSet(superGovernor_);

        _disableInitializers();
    }

    /*//////////////////////////////////////////////////////////////
                            INITIALIZATION
    //////////////////////////////////////////////////////////////*/

    /// @notice Initialize the vault with required parameters
    /// @dev This function can only be called once due to initializer modifier
    /// @dev SECURITY: asset, strategy, and escrow are pre-validated in SuperVaultAggregator.createVault()
    ///      to prevent initialization with invalid addresses. No additional validation needed here.
    /// @dev PRECISION is set to 10^decimals for consistent share/asset conversions
    /// @dev EIP-712 domain separator is initialized with vault name and version "1" for signature validation
    /// @param asset_ The underlying asset token address (pre-validated by aggregator)
    /// @param name_ The name of the vault token (used for ERC20 and EIP-712 domain)
    /// @param symbol_ The symbol of the vault token
    /// @param strategy_ The strategy contract address (pre-validated by aggregator)
    /// @param escrow_ The escrow contract address (pre-validated by aggregator)
    function initialize(
        address asset_,
        string memory name_,
        string memory symbol_,
        address strategy_,
        address escrow_
    )
        external
        initializer
    {
        /// @dev asset, strategy, and escrow already validated in SuperVaultAggregator during vault creation
        // Initialize parent contracts
        __ERC20_init(name_, symbol_);
        __ReentrancyGuard_init();
        __EIP712_init(name_, "1");

        // Set asset and precision
        _asset = IERC20(asset_);
        (bool success, uint8 assetDecimals) = asset_.tryGetAssetDecimals();
        if (!success) revert INVALID_ASSET();
        _underlyingDecimals = assetDecimals;
        PRECISION = 10 ** _underlyingDecimals;
        share = address(this);
        strategy = ISuperVaultStrategy(strategy_);
        escrow = escrow_;

        emit Initialized(asset_, strategy_, escrow_);
    }

    /*//////////////////////////////////////////////////////////////
                            ERC20 OVERRIDES
    //////////////////////////////////////////////////////////////*/

    /*//////////////////////////////////////////////////////////////
                        USER EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc IERC4626
    function deposit(uint256 assets, address receiver) public override nonReentrant returns (uint256 shares) {
        if (receiver == address(0)) revert ZERO_ADDRESS();
        if (assets == 0) revert ZERO_AMOUNT();

        // Forward assets from msg.sender to strategy
        _asset.safeTransferFrom(msg.sender, address(strategy), assets);

        // Single executor call: strategy skims entry fee, accounts on NET, returns net shares
        // Note: handleOperations4626Deposit already validates and reverts if shares == 0
        shares = strategy.handleOperations4626Deposit(receiver, assets);

        // Mint the net shares
        _mint(receiver, shares);

        emit Deposit(msg.sender, receiver, assets, shares);
    }

    /// @inheritdoc IERC4626
    function mint(uint256 shares, address receiver) public override nonReentrant returns (uint256 assets) {
        if (receiver == address(0)) revert ZERO_ADDRESS();
        if (shares == 0) revert ZERO_AMOUNT();

        uint256 assetsNet;
        (assets, assetsNet) = strategy.quoteMintAssetsGross(shares);

        // Forward quoted gross assets from msg.sender to strategy
        _asset.safeTransferFrom(msg.sender, address(strategy), assets);

        // Single executor call: strategy handles fees and accounts on NET
        strategy.handleOperations4626Mint(receiver, shares, assets, assetsNet);

        // Mint the exact shares asked
        _mint(receiver, shares);

        emit Deposit(msg.sender, receiver, assets, shares);
    }

    /// @inheritdoc IERC7540Redeem
    /// @notice Once owner has authorized an operator, controller must be the owner
    function requestRedeem(uint256 shares, address controller, address owner) external returns (uint256) {
        if (shares == 0) revert ZERO_AMOUNT();
        if (owner == address(0) || controller == address(0)) revert ZERO_ADDRESS();
        _validateController(owner);

        if (balanceOf(owner) < shares) revert INVALID_AMOUNT();
        if (strategy.pendingCancelRedeemRequest(owner)) revert CANCELLATION_REDEEM_REQUEST_PENDING();

        // Enforce auditor's invariant for current accounting model
        if (controller != owner) revert CONTROLLER_MUST_EQUAL_OWNER();

        // Transfer shares to escrow for temporary locking
        _approve(owner, escrow, shares);
        ISuperVaultEscrow(escrow).escrowShares(owner, shares);

        // Forward to strategy (7540 path)
        strategy.handleOperations7540(ISuperVaultStrategy.Operation.RedeemRequest, controller, address(0), shares);

        emit RedeemRequest(controller, owner, REQUEST_ID, msg.sender, shares);
        return REQUEST_ID;
    }

    /// @inheritdoc IERC7540CancelRedeem
    function cancelRedeemRequest(
        uint256,
        /*requestId*/
        address controller
    )
        external
    {
        _validateController(controller);

        // Forward to strategy (7540 path)
        strategy.handleOperations7540(ISuperVaultStrategy.Operation.CancelRedeemRequest, controller, address(0), 0);

        emit CancelRedeemRequest(controller, REQUEST_ID, msg.sender);
    }

    /// @inheritdoc IERC7540CancelRedeem
    function claimCancelRedeemRequest(
        uint256, /*requestId*/
        address receiver,
        address controller
    )
        external
        returns (uint256 shares)
    {
        if (receiver == address(0) || controller == address(0)) revert ZERO_ADDRESS();
        _validateControllerAndReceiver(controller, receiver);

        shares = strategy.claimableCancelRedeemRequest(controller);

        // Forward to strategy (7540 path)
        strategy.handleOperations7540(ISuperVaultStrategy.Operation.ClaimCancelRedeem, controller, address(0), 0);

        // Return shares to controller
        ISuperVaultEscrow(escrow).returnShares(receiver, shares);

        emit CancelRedeemClaim(receiver, controller, REQUEST_ID, msg.sender, shares);
    }

    /// @inheritdoc IERC7540Operator
    function setOperator(address operator, bool approved) external returns (bool success) {
        if (msg.sender == operator) revert UNAUTHORIZED();
        isOperator[msg.sender][operator] = approved;
        emit OperatorSet(msg.sender, operator, approved);
        return true;
    }

    /// @inheritdoc IERC7741
    function authorizeOperator(
        address controller,
        address operator,
        bool approved,
        bytes32 nonce,
        uint256 deadline,
        bytes memory signature
    )
        external
        returns (bool)
    {
        if (controller == operator) revert UNAUTHORIZED();
        if (block.timestamp > deadline) revert DEADLINE_PASSED();
        if (_authorizations[controller][nonce]) revert UNAUTHORIZED();

        _authorizations[controller][nonce] = true;

        bytes32 structHash =
            keccak256(abi.encode(AUTHORIZE_OPERATOR_TYPEHASH, controller, operator, approved, nonce, deadline));
        bytes32 digest = _hashTypedDataV4(structHash);

        if (!_isValidSignature(controller, digest, signature)) revert INVALID_SIGNATURE();

        isOperator[controller][operator] = approved;
        emit OperatorSet(controller, operator, approved);

        return true;
    }

    /*//////////////////////////////////////////////////////////////
                    USER EXTERNAL VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVault
    function getEscrowedAssets() external view returns (uint256) {
        return _asset.balanceOf(escrow);
    }

    //--ERC7540--
    /// @inheritdoc IERC7540Redeem
    function pendingRedeemRequest(
        uint256, /*requestId*/
        address controller
    )
        external
        view
        returns (uint256 pendingShares)
    {
        return strategy.pendingRedeemRequest(controller);
    }

    /// @inheritdoc IERC7540Redeem
    function claimableRedeemRequest(
        uint256, /*requestId*/
        address controller
    )
        external
        view
        returns (uint256 claimableShares)
    {
        return maxRedeem(controller);
    }

    /// @inheritdoc IERC7540CancelRedeem
    function pendingCancelRedeemRequest(
        uint256,
        /*requestId*/
        address controller
    )
        external
        view
        returns (bool isPending)
    {
        isPending = strategy.pendingCancelRedeemRequest(controller);
    }

    /// @inheritdoc IERC7540CancelRedeem
    function claimableCancelRedeemRequest(
        uint256, /*requestId*/
        address controller
    )
        external
        view
        returns (uint256 claimableShares)
    {
        return strategy.claimableCancelRedeemRequest(controller);
    }

    //--Operator Management--

    /// @inheritdoc IERC7741
    function authorizations(address controller, bytes32 nonce) external view returns (bool used) {
        return _authorizations[controller][nonce];
    }

    /// @inheritdoc IERC7741
    function DOMAIN_SEPARATOR() public view virtual returns (bytes32) {
        return _domainSeparatorV4();
    }

    /// @inheritdoc IERC7741
    function invalidateNonce(bytes32 nonce) external {
        if (_authorizations[msg.sender][nonce]) revert INVALID_NONCE();
        _authorizations[msg.sender][nonce] = true;

        emit NonceInvalidated(msg.sender, nonce);
    }

    /*//////////////////////////////////////////////////////////////
                            ERC4626 IMPLEMENTATION
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc IERC20Metadata
    function decimals() public view virtual override(ERC20Upgradeable, IERC20Metadata) returns (uint8) {
        return _underlyingDecimals;
    }

    /// @inheritdoc IERC4626
    function asset() public view virtual override returns (address) {
        return address(_asset);
    }

    /// @inheritdoc IERC4626
    function totalAssets() external view override returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return 0;
        uint256 currentPPS = _getStoredPPS();
        return Math.mulDiv(supply, currentPPS, PRECISION, Math.Rounding.Floor);
    }

    /// @inheritdoc IERC4626
    function convertToShares(uint256 assets) public view override returns (uint256) {
        uint256 pps = _getStoredPPS();
        return pps == 0 ? 0 : Math.mulDiv(assets, PRECISION, pps, Math.Rounding.Floor);
    }

    /// @inheritdoc IERC4626
    function convertToAssets(uint256 shares) public view override returns (uint256) {
        uint256 currentPPS = _getStoredPPS();
        return currentPPS == 0 ? 0 : Math.mulDiv(shares, currentPPS, PRECISION, Math.Rounding.Floor);
    }

    /// @inheritdoc IERC4626
    function maxDeposit(address) public view override returns (uint256) {
        if (!_canAcceptDeposits()) return 0;
        return type(uint256).max;
    }

    /// @inheritdoc IERC4626
    function maxMint(address) external view override returns (uint256) {
        if (!_canAcceptDeposits()) return 0;
        return type(uint256).max;
    }

    /// @inheritdoc IERC4626
    function maxWithdraw(address owner) public view override returns (uint256) {
        return strategy.claimableWithdraw(owner);
    }

    /// @inheritdoc IERC4626
    function maxRedeem(address owner) public view override returns (uint256) {
        uint256 withdrawPrice = strategy.getAverageWithdrawPrice(owner);
        if (withdrawPrice == 0) return 0;
        return maxWithdraw(owner).mulDiv(PRECISION, withdrawPrice, Math.Rounding.Floor);
    }

    /// @inheritdoc IERC4626
    function previewDeposit(uint256 assets) public view override returns (uint256) {
        uint256 pps = _getStoredPPS();
        if (pps == 0) return 0;

        (uint256 feeBps,) = _getManagementFeeConfig();

        if (feeBps == 0) return Math.mulDiv(assets, PRECISION, pps, Math.Rounding.Floor);
        // fee-on-gross: fee = ceil(gross * feeBps / BPS)
        uint256 fee = Math.mulDiv(assets, feeBps, BPS_PRECISION, Math.Rounding.Ceil);

        uint256 assetsNet = assets - fee;
        return Math.mulDiv(assetsNet, PRECISION, pps, Math.Rounding.Floor);
    }

    /// @inheritdoc IERC4626
    /// @dev Returns gross assets required to mint exact shares after management fees
    /// @dev Formula: gross = net * BPS_PRECISION / (BPS_PRECISION - feeBps)
    /// @dev Edge case: If feeBps >= 100% (10000), returns 0 (impossible to mint with 100%+ fees)
    ///      This prevents division by zero and represents mathematical impossibility.
    function previewMint(uint256 shares) public view override returns (uint256) {
        uint256 pps = _getStoredPPS();
        if (pps == 0) return 0;

        uint256 assetsGross = Math.mulDiv(shares, pps, PRECISION, Math.Rounding.Ceil);

        (uint256 feeBps,) = _getManagementFeeConfig();
        if (feeBps == 0) return assetsGross;
        if (feeBps >= BPS_PRECISION) return 0; // impossible to mint (would require infinite gross)

        return Math.mulDiv(assetsGross, BPS_PRECISION, (BPS_PRECISION - feeBps), Math.Rounding.Ceil);
    }

    /// @inheritdoc IERC4626
    function previewWithdraw(
        uint256 /* assets*/
    )
        public
        pure
        override
        returns (uint256)
    {
        revert NOT_IMPLEMENTED();
    }

    /// @inheritdoc IERC4626
    function previewRedeem(
        uint256 /* shares*/
    )
        public
        pure
        override
        returns (uint256)
    {
        revert NOT_IMPLEMENTED();
    }

    /// @inheritdoc IERC4626
    function withdraw(
        uint256 assets,
        address receiver,
        address controller
    )
        public
        override
        nonReentrant
        returns (uint256 shares)
    {
        if (receiver == address(0) || controller == address(0)) revert ZERO_ADDRESS();
        _validateControllerAndReceiver(controller, receiver);

        uint256 averageWithdrawPrice = strategy.getAverageWithdrawPrice(controller);
        if (averageWithdrawPrice == 0) revert INVALID_WITHDRAW_PRICE();

        uint256 maxWithdrawAmount = maxWithdraw(controller);
        if (assets > maxWithdrawAmount) revert INVALID_AMOUNT();

        // Calculate shares based on assets and average withdraw price
        shares = assets.mulDiv(PRECISION, averageWithdrawPrice, Math.Rounding.Ceil);

        uint256 escrowBalance = _asset.balanceOf(escrow);
        if (assets > escrowBalance) revert NOT_ENOUGH_ASSETS();

        // Update strategy state (7540 path)
        strategy.handleOperations7540(ISuperVaultStrategy.Operation.ClaimRedeem, controller, receiver, assets);

        // Transfer assets from escrow to receiver
        ISuperVaultEscrow(escrow).returnAssets(receiver, assets);

        emit Withdraw(msg.sender, receiver, controller, assets, shares);
    }

    /// @inheritdoc IERC4626
    function redeem(
        uint256 shares,
        address receiver,
        address controller
    )
        public
        override
        nonReentrant
        returns (uint256 assets)
    {
        if (receiver == address(0) || controller == address(0)) revert ZERO_ADDRESS();
        _validateControllerAndReceiver(controller, receiver);

        uint256 averageWithdrawPrice = strategy.getAverageWithdrawPrice(controller);
        if (averageWithdrawPrice == 0) revert INVALID_WITHDRAW_PRICE();

        // Calculate assets based on shares and average withdraw price
        assets = shares.mulDiv(averageWithdrawPrice, PRECISION, Math.Rounding.Floor);

        uint256 maxWithdrawAmount = maxWithdraw(controller);
        if (assets > maxWithdrawAmount) revert INVALID_AMOUNT();

        uint256 escrowBalance = _asset.balanceOf(escrow);
        if (assets > escrowBalance) revert NOT_ENOUGH_ASSETS();

        // Update strategy state (7540 path)
        strategy.handleOperations7540(ISuperVaultStrategy.Operation.ClaimRedeem, controller, receiver, assets);

        // Transfer assets from escrow to receiver
        ISuperVaultEscrow(escrow).returnAssets(receiver, assets);

        emit Withdraw(msg.sender, receiver, controller, assets, shares);
    }

    /// @inheritdoc ISuperVault
    function burnShares(uint256 amount) external {
        if (msg.sender != address(strategy)) revert UNAUTHORIZED();
        _burn(escrow, amount);
    }

    /*//////////////////////////////////////////////////////////////
                            ERC165 INTERFACE
    //////////////////////////////////////////////////////////////*/
    /// @notice Checks if contract supports a given interface
    /// @dev Implements ERC165 for ERC7540, ERC7741, ERC4626, ERC7575 support detection
    /// @param interfaceId The interface identifier to check
    /// @return True if the interface is supported, false otherwise
    function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
        return interfaceId == type(IERC7540Redeem).interfaceId || interfaceId == type(IERC165).interfaceId
            || interfaceId == type(IERC7741).interfaceId || interfaceId == type(IERC4626).interfaceId
            || interfaceId == type(IERC7575).interfaceId || interfaceId == type(IERC7540Operator).interfaceId;
    }

    /*//////////////////////////////////////////////////////////////
                        INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Validates that the caller is authorized to act on behalf of the controller
    /// @dev Enforces ERC7540Operator pattern: either direct call from controller or authorized operator
    /// @dev Operators must be authorized via setOperator() or authorizeOperator() (EIP-712 signature)
    /// @dev Used in redemption flows to prevent unauthorized claims
    /// @param controller The controller address to validate authorization for
    /// @dev Reverts with INVALID_CONTROLLER if:
    ///      - caller is not the controller AND
    ///      - caller is not an authorized operator for the controller
    function _validateController(address controller) internal view {
        if (controller != msg.sender && !_isOperator(controller, msg.sender)) revert INVALID_CONTROLLER();
    }

    /// @notice Validates controller authorization and enforces operator receiver restrictions
    /// @dev Controllers can set any receiver; operators must set receiver == controller
    /// @param controller The controller address to validate authorization for
    /// @param receiver The receiver address to validate against operator restrictions
    function _validateControllerAndReceiver(address controller, address receiver) internal view {
        // If caller is controller, all good
        if (controller == msg.sender) return;

        // Caller is not controller, must be operator
        if (!_isOperator(controller, msg.sender)) revert INVALID_CONTROLLER();

        // Caller is operator, enforce receiver == controller
        if (receiver != controller) revert RECEIVER_MUST_EQUAL_CONTROLLER();
    }

    function _isOperator(address controller, address operator) internal view returns (bool) {
        return isOperator[controller][operator];
    }

    /// @notice Verify an EIP712 signature using OpenZeppelin's ECDSA library
    /// @param signer The signer to verify
    /// @param digest The digest to verify
    /// @param signature The signature to verify
    function _isValidSignature(address signer, bytes32 digest, bytes memory signature) internal pure returns (bool) {
        address recoveredSigner = ECDSA.recover(digest, signature);
        return recoveredSigner == signer;
    }

    function _getStoredPPS() internal view returns (uint256) {
        return strategy.getStoredPPS();
    }

    /// @notice Combined check for deposits acceptance
    /// @dev Reduces external calls by fetching aggregator address once
    /// @dev Previously: 4 external calls (2x getAddress + 2x aggregator checks)
    /// @dev Now: 3 external calls (1x getAddress + 2x aggregator checks)
    /// @return True if deposits can be accepted (not paused and PPS not stale)
    function _canAcceptDeposits() internal view returns (bool) {
        address aggregatorAddress = _getAggregatorAddress();
        ISuperVaultAggregator aggregator = ISuperVaultAggregator(aggregatorAddress);
        return !aggregator.isStrategyPaused(address(strategy)) && !aggregator.isPPSStale(address(strategy));
    }

    /// @notice Helper to get aggregator address once
    /// @return Address of the SuperVaultAggregator contract
    function _getAggregatorAddress() internal view returns (address) {
        return SUPER_GOVERNOR.getAddress(SUPER_GOVERNOR.SUPER_VAULT_AGGREGATOR());
    }

    /// @dev Read management fee config (view-only for previews)
    function _getManagementFeeConfig() internal view returns (uint256 feeBps, address recipient) {
        ISuperVaultStrategy.FeeConfig memory cfg = strategy.getConfigInfo();
        return (cfg.managementFeeBps, cfg.recipient);
    }
}

```

### ./src/SuperVault/SuperVaultAggregator.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// External
import { Math } from "@openzeppelin/contracts/utils/math/Math.sol";
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { Clones } from "@openzeppelin/contracts/proxy/Clones.sol";
import { EnumerableSet } from "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";
import { MerkleProof } from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

// Superform
import { SuperVault } from "./SuperVault.sol";
import { SuperVaultStrategy } from "./SuperVaultStrategy.sol";
import { ISuperVaultStrategy } from "../interfaces/SuperVault/ISuperVaultStrategy.sol";
import { SuperVaultEscrow } from "./SuperVaultEscrow.sol";
import { ISuperGovernor } from "../interfaces/ISuperGovernor.sol";
import { ISuperVaultAggregator } from "../interfaces/SuperVault/ISuperVaultAggregator.sol";
// Libraries
import { AssetMetadataLib } from "../libraries/AssetMetadataLib.sol";

/// @title SuperVaultAggregator
/// @author Superform Labs
/// @notice Registry and PPS oracle for all SuperVaults
/// @dev Creates new SuperVault trios and manages PPS updates
contract SuperVaultAggregator is ISuperVaultAggregator {
    using AssetMetadataLib for address;
    using Clones for address;
    using SafeERC20 for IERC20;
    using Math for uint256;
    using EnumerableSet for EnumerableSet.AddressSet;

    /*//////////////////////////////////////////////////////////////
                                 STORAGE
    //////////////////////////////////////////////////////////////*/
    // Vault implementation contracts
    address public immutable VAULT_IMPLEMENTATION;
    address public immutable STRATEGY_IMPLEMENTATION;
    address public immutable ESCROW_IMPLEMENTATION;

    // Governance
    ISuperGovernor public immutable SUPER_GOVERNOR;

    // Claimable upkeep
    uint256 public claimableUpkeep;

    // Strategy data storage
    mapping(address strategy => StrategyData) private _strategyData;

    // Upkeep balances (per strategy)
    mapping(address strategy => uint256 upkeep) private _strategyUpkeepBalance;

    // Two-step upkeep withdrawal system
    mapping(address strategy => UpkeepWithdrawalRequest) public pendingUpkeepWithdrawals;

    // Registry of created vaults
    EnumerableSet.AddressSet private _superVaults;
    EnumerableSet.AddressSet private _superVaultStrategies;
    EnumerableSet.AddressSet private _superVaultEscrows;

    // Constant for basis points precision (100% = 10,000 bps)
    uint256 private constant BPS_PRECISION = 10_000;

    // Maximum performance fee allowed (51%)
    uint256 private constant MAX_PERFORMANCE_FEE = 5100;

    // Maximum number of secondary managers per strategy to prevent governance DoS on manager replacement
    uint256 public constant MAX_SECONDARY_MANAGERS = 5;

    // Default deviation threshold for new strategies (50% in 1e18 scale)
    uint256 private constant DEFAULT_DEVIATION_THRESHOLD = 5e17;

    // Timelock for upkeep withdrawal (24 hours)
    uint256 public constant UPKEEP_WITHDRAWAL_TIMELOCK = 24 hours;

    // Timelock for manager changes and Merkle root updates
    uint256 private constant _MANAGER_CHANGE_TIMELOCK = 7 days;
    uint256 private _hooksRootUpdateTimelock = 15 minutes;

    // Timelock for parameter changes (3 days)
    uint256 private constant _PARAMETER_CHANGE_TIMELOCK = 3 days;

    // Global hooks Merkle root data
    bytes32 private _globalHooksRoot;
    bytes32 private _proposedGlobalHooksRoot;
    uint256 private _globalHooksRootEffectiveTime;
    bool private _globalHooksRootVetoed;

    // Nonce for vault creation tracking
    uint256 private _vaultCreationNonce;

    /*//////////////////////////////////////////////////////////////
                               MODIFIERS
    //////////////////////////////////////////////////////////////*/
    /// @notice Validates that msg.sender is the active PPS Oracle
    modifier onlyPPSOracle() {
        _onlyPPSOracle();
        _;
    }

    function _onlyPPSOracle() internal view {
        if (!SUPER_GOVERNOR.isActivePPSOracle(msg.sender)) {
            revert UNAUTHORIZED_PPS_ORACLE();
        }
    }

    /// @notice Validates that a strategy exists (has been created by this aggregator)
    modifier validStrategy(address strategy) {
        _validStrategy(strategy);
        _;
    }

    function _validStrategy(address strategy) internal view {
        if (!_superVaultStrategies.contains(strategy)) revert UNKNOWN_STRATEGY();
    }

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/
    /// @notice Initializes the SuperVaultAggregator
    /// @param superGovernor_ Address of the SuperGovernor contract
    /// @param vaultImpl_ Address of the pre-deployed SuperVault implementation
    /// @param strategyImpl_ Address of the pre-deployed SuperVaultStrategy implementation
    /// @param escrowImpl_ Address of the pre-deployed SuperVaultEscrow implementation
    constructor(address superGovernor_, address vaultImpl_, address strategyImpl_, address escrowImpl_) {
        if (superGovernor_ == address(0)) revert ZERO_ADDRESS();
        if (vaultImpl_ == address(0)) revert ZERO_ADDRESS();
        if (strategyImpl_ == address(0)) revert ZERO_ADDRESS();
        if (escrowImpl_ == address(0)) revert ZERO_ADDRESS();

        SUPER_GOVERNOR = ISuperGovernor(superGovernor_);
        VAULT_IMPLEMENTATION = vaultImpl_;
        STRATEGY_IMPLEMENTATION = strategyImpl_;
        ESCROW_IMPLEMENTATION = escrowImpl_;
    }

    /*//////////////////////////////////////////////////////////////
                            VAULT CREATION
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVaultAggregator
    function createVault(VaultCreationParams calldata params)
        external
        returns (address superVault, address strategy, address escrow)
    {
        // Input validation
        if (params.asset == address(0) || params.mainManager == address(0) || params.feeConfig.recipient == address(0))
        {
            revert ZERO_ADDRESS();
        }

        /// @dev Check that name and symbol are not empty
        ///      We don't check for anything else and
        ///       it's up to the creator to ensure that the vault
        ///       is created with valid parameters
        if (bytes(params.name).length == 0 || bytes(params.symbol).length == 0) {
            revert INVALID_VAULT_PARAMS();
        }

        // Initialize local variables struct to avoid stack too deep
        VaultCreationLocalVars memory vars;

        vars.currentNonce = _vaultCreationNonce++;
        vars.salt = keccak256(abi.encode(msg.sender, params.asset, params.name, params.symbol, vars.currentNonce));

        // Create minimal proxies
        superVault = VAULT_IMPLEMENTATION.cloneDeterministic(vars.salt);
        escrow = ESCROW_IMPLEMENTATION.cloneDeterministic(vars.salt);
        strategy = STRATEGY_IMPLEMENTATION.cloneDeterministic(vars.salt);

        // Initialize superVault
        SuperVault(superVault).initialize(params.asset, params.name, params.symbol, strategy, escrow);

        // Initialize escrow
        SuperVaultEscrow(escrow).initialize(superVault);

        // Initialize strategy
        SuperVaultStrategy(payable(strategy)).initialize(superVault, params.feeConfig);

        // Store vault trio in registry
        _superVaults.add(superVault);
        _superVaultStrategies.add(strategy);
        _superVaultEscrows.add(escrow);

        // Get asset decimals
        (bool success, uint8 assetDecimals) = params.asset.tryGetAssetDecimals();
        if (!success) revert INVALID_ASSET();
        // Initial PPS is always 1.0 (scaled by asset decimals) for new vaults
        // This means 1 vault share = 1 unit of underlying asset at inception
        vars.initialPPS = 10 ** assetDecimals;

        // Validate maxStaleness against minimum required staleness
        if (params.maxStaleness < SUPER_GOVERNOR.getMinStaleness()) {
            revert MAX_STALENESS_TOO_LOW();
        }

        // Validate minUpdateInterval against minimum required staleness
        if (params.minUpdateInterval >= params.maxStaleness) {
            revert INVALID_VAULT_PARAMS();
        }

        // Initialize StrategyData individually to avoid mapping assignment issues
        _strategyData[strategy].pps = vars.initialPPS;
        _strategyData[strategy].lastUpdateTimestamp = block.timestamp;
        _strategyData[strategy].minUpdateInterval = params.minUpdateInterval;
        _strategyData[strategy].maxStaleness = params.maxStaleness;
        _strategyData[strategy].isPaused = false;
        _strategyData[strategy].mainManager = params.mainManager;

        uint256 secondaryLen = params.secondaryManagers.length;
        if (secondaryLen > MAX_SECONDARY_MANAGERS) revert TOO_MANY_SECONDARY_MANAGERS();

        for (uint256 i; i < secondaryLen; ++i) {
            address _secondaryManager = params.secondaryManagers[i];

            // Check if manager is a zero address
            if (_secondaryManager == address(0)) revert ZERO_ADDRESS();

            // Check if manager is already the primary manager
            if (_strategyData[strategy].mainManager == _secondaryManager) revert SECONDARY_MANAGER_CANNOT_BE_PRIMARY();

            // Add secondary manager and revert if it already exists
            if (!_strategyData[strategy].secondaryManagers.add(_secondaryManager)) {
                revert MANAGER_ALREADY_EXISTS();
            }
        }

        _strategyData[strategy].deviationThreshold = DEFAULT_DEVIATION_THRESHOLD;

        emit VaultDeployed(superVault, strategy, escrow, params.asset, params.name, params.symbol, vars.currentNonce);
        emit PPSUpdated(strategy, vars.initialPPS, _strategyData[strategy].lastUpdateTimestamp);

        return (superVault, strategy, escrow);
    }

    /*//////////////////////////////////////////////////////////////
                          PPS UPDATE FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVaultAggregator
    function forwardPPS(ForwardPPSArgs calldata args) external onlyPPSOracle {
        bool paymentsEnabled = SUPER_GOVERNOR.isUpkeepPaymentsEnabled();

        uint256 strategiesLength = args.strategies.length;
        for (uint256 i; i < strategiesLength; ++i) {
            address strategy = args.strategies[i];

            // Skip invalid strategy
            if (!_superVaultStrategies.contains(strategy)) {
                emit UnknownStrategy(strategy);
                continue;
            }

            // Skip invalid timestamp
            uint256 ts = args.timestamps[i];

            // [Property 4: Future Timestamp Rejection]
            // Reject updates with timestamps in the future. This prevents validators from
            // creating signatures with future timestamps that could be used later.
            if (ts > block.timestamp) {
                emit ProvidedTimestampExceedsBlockTimestamp(strategy, ts, block.timestamp);
                continue;
            }

            StrategyData storage data = _strategyData[strategy];

            // [Property 5: Pause Rejection]
            // Always skip paused strategies, regardless of payment settings.
            // Paused strategies should not accept any PPS updates until explicitly unpaused.
            // This check happens early to avoid unnecessary processing and gas costs.
            if (data.isPaused) {
                emit PPSUpdateRejectedStrategyPaused(strategy);
                continue; // Skip processing paused strategies
            }

            // [Property 6: Staleness Enforcement (Absolute Time)]
            // Always enforce staleness check, regardless of payment status.
            // This prevents attackers from submitting stale signatures to manipulate PPS.
            // The check must occur before payment calculation to protect all strategies.
            if (block.timestamp - ts > data.maxStaleness) {
                emit StaleUpdate(strategy, args.updateAuthority, ts);
                continue; // Skip processing stale updates
            }

            uint256 upkeepCost = 0;
            if (paymentsEnabled) {
                // Query cost directly per entry
                // Everyone pays the upkeep cost
                try SUPER_GOVERNOR.getUpkeepCostPerSingleUpdate(msg.sender) returns (uint256 cost) {
                    upkeepCost = cost;
                } catch {
                    // If upkeep cost computation fails (e.g., oracle misconfiguration),
                    // allow PPS update to proceed without charging upkeep.
                    upkeepCost = 0;
                }
            }

            _forwardPPS(
                PPSUpdateData({
                    strategy: strategy,
                    // isExempt when upkeepCost is 0 (covers both paymentsDisabled and oracle failures)
                    isExempt: upkeepCost == 0,
                    pps: args.ppss[i],
                    timestamp: ts,
                    upkeepCost: upkeepCost
                })
            );
        }
    }

    /// @inheritdoc ISuperVaultAggregator
    function updatePPSAfterSkim(uint256 newPPS, uint256 feeAmount) external validStrategy(msg.sender) {
        // msg.sender must be a registered strategy (validated by modifier)
        address strategy = msg.sender;

        StrategyData storage data = _strategyData[strategy];
        // Disallow PPS updates after skim when strategy is paused or PPS is stale
        if (data.isPaused) revert STRATEGY_PAUSED();
        if (data.ppsStale) revert PPS_STALE();
        uint256 oldPPS = data.pps;

        // VALIDATION 1: PPS must decrease after fee skim
        if (newPPS >= oldPPS) revert PPS_MUST_DECREASE_AFTER_SKIM();

        // VALIDATION 2: PPS must be positive
        if (newPPS == 0) revert INVALID_ASSET();

        // VALIDATION 3: Range check - deduction must be within max fee bounds
        // Use MAX_PERFORMANCE_FEE to avoid external call to strategy
        // Max possible PPS after skim: oldPPS * (1 - MAX_PERFORMANCE_FEE)
        // Use Ceil rounding to ensure strict enforcement of MAX_PERFORMANCE_FEE (51%) limit
        uint256 minAllowedPPS = oldPPS.mulDiv(BPS_PRECISION - MAX_PERFORMANCE_FEE, BPS_PRECISION, Math.Rounding.Ceil);

        if (newPPS < minAllowedPPS) revert PPS_DEDUCTION_TOO_LARGE();

        // VALIDATION 4: Fee amount must be non-zero when PPS decreases
        // This ensures consistent reporting between PPS change and claimed fee amount
        if (feeAmount == 0) revert INVALID_ASSET();

        // UPDATE: Store new PPS
        data.pps = newPPS;

        // UPDATE TIMESTAMP
        // Update timestamp to reflect when this PPS change occurred
        // NOTE: This may interact with oracle submissions - to be discussed
        data.lastUpdateTimestamp = block.timestamp;

        // NOTE: We do NOT reset ppsStale flag here
        // The skim function can only be called if _validateStrategyState doesn't revert
        // So if we reach here, the strategy state is valid

        emit PPSUpdatedAfterSkim(strategy, oldPPS, newPPS, feeAmount, block.timestamp);
    }

    /*//////////////////////////////////////////////////////////////
                        UPKEEP MANAGEMENT
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVaultAggregator
    function depositUpkeep(address strategy, uint256 amount) external validStrategy(strategy) {
        if (amount == 0) revert ZERO_AMOUNT();

        // Get the UPKEEP_TOKEN address from SUPER_GOVERNOR
        address upkeepToken = SUPER_GOVERNOR.getAddress(SUPER_GOVERNOR.UPKEEP_TOKEN());

        // Transfer UPKEEP_TOKEN from msg.sender to this contract
        IERC20(upkeepToken).safeTransferFrom(msg.sender, address(this), amount);

        // Update upkeep balance for this strategy
        _strategyUpkeepBalance[strategy] += amount;

        emit UpkeepDeposited(strategy, msg.sender, amount);
    }

    /// @inheritdoc ISuperVaultAggregator
    function claimUpkeep(uint256 amount) external {
        // Only SUPER_GOVERNOR can claim upkeep
        if (msg.sender != address(SUPER_GOVERNOR)) {
            revert CALLER_NOT_AUTHORIZED();
        }

        if (claimableUpkeep < amount) revert INSUFFICIENT_UPKEEP();
        claimableUpkeep -= amount;

        // Get the UPKEEP_TOKEN address from SUPER_GOVERNOR
        address upkeepToken = SUPER_GOVERNOR.getAddress(SUPER_GOVERNOR.UPKEEP_TOKEN());

        // Transfer UPKEEP_TOKEN to `SuperBank`
        address _superBank = _getSuperBank();
        IERC20(upkeepToken).safeTransfer(_superBank, amount);
        emit UpkeepClaimed(_superBank, amount);
    }

    /// @inheritdoc ISuperVaultAggregator
    function proposeWithdrawUpkeep(address strategy) external validStrategy(strategy) {
        // Only mainManager can propose upkeep withdrawal from a strategy
        if (msg.sender != _strategyData[strategy].mainManager) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Get current strategy upkeep balance (full balance withdrawal)
        uint256 currentBalance = _strategyUpkeepBalance[strategy];
        if (currentBalance == 0) revert ZERO_AMOUNT();

        // Create withdrawal request
        pendingUpkeepWithdrawals[strategy] = UpkeepWithdrawalRequest({
            amount: currentBalance, effectiveTime: block.timestamp + UPKEEP_WITHDRAWAL_TIMELOCK
        });

        emit UpkeepWithdrawalProposed(
            strategy, msg.sender, currentBalance, block.timestamp + UPKEEP_WITHDRAWAL_TIMELOCK
        );
    }

    /// @inheritdoc ISuperVaultAggregator
    function executeWithdrawUpkeep(address strategy) external validStrategy(strategy) {
        UpkeepWithdrawalRequest memory request = pendingUpkeepWithdrawals[strategy];

        // Check that a request exists
        if (request.effectiveTime == 0) revert UPKEEP_WITHDRAWAL_NOT_FOUND();

        // Check that timelock has passed
        if (block.timestamp < request.effectiveTime) revert UPKEEP_WITHDRAWAL_NOT_READY();

        // Calculate actual withdrawal amount (use current balance, may be less if upkeep was spent)
        uint256 currentBalance = _strategyUpkeepBalance[strategy];
        uint256 withdrawalAmount = currentBalance < request.amount ? currentBalance : request.amount;

        if (withdrawalAmount == 0) revert ZERO_AMOUNT();

        // Clear the pending request
        delete pendingUpkeepWithdrawals[strategy];

        // Get the UPKEEP_TOKEN address from SUPER_GOVERNOR
        address upkeepToken = SUPER_GOVERNOR.getAddress(SUPER_GOVERNOR.UPKEEP_TOKEN());

        // Update upkeep balance
        unchecked {
            _strategyUpkeepBalance[strategy] -= withdrawalAmount;
        }

        // Transfer UPKEEP_TOKEN to the original main manager (not msg.sender)
        address mainManager = _strategyData[strategy].mainManager;
        IERC20(upkeepToken).safeTransfer(mainManager, withdrawalAmount);

        emit UpkeepWithdrawn(strategy, mainManager, withdrawalAmount);
    }

    /*//////////////////////////////////////////////////////////////
                        PAUSE MANAGEMENT
    //////////////////////////////////////////////////////////////*/
    /// @notice Manually pauses a strategy
    /// @param strategy Address of the strategy to pause
    /// @dev Only the main or secondary manager of the strategy can pause it
    function pauseStrategy(address strategy) external validStrategy(strategy) {
        // Either primary or secondary manager can pause
        if (!isAnyManager(msg.sender, strategy)) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Check if strategy is already paused
        if (_strategyData[strategy].isPaused) {
            revert STRATEGY_ALREADY_PAUSED();
        }

        // Pause the strategy
        _strategyData[strategy].isPaused = true;
        _strategyData[strategy].ppsStale = true;
        emit StrategyPaused(strategy);
    }

    /// @notice Manually unpauses a strategy
    /// @param strategy Address of the strategy to unpause
    /// @dev unpausing marks PPS stale until a fresh oracle update
    function unpauseStrategy(address strategy) external validStrategy(strategy) {
        if (!isAnyManager(msg.sender, strategy)) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Check if strategy is currently paused
        if (!_strategyData[strategy].isPaused) {
            revert STRATEGY_NOT_PAUSED();
        }

        // Unpause the strategy and track unpause timestamp
        _strategyData[strategy].isPaused = false;
        _strategyData[strategy].lastUnpauseTimestamp = block.timestamp; // Track for skim timelock
        // ppsStale already true from pause - no need to set again (gas savings)
        emit StrategyUnpaused(strategy);
    }

    /*//////////////////////////////////////////////////////////////
                       MANAGER MANAGEMENT FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVaultAggregator
    function addSecondaryManager(address strategy, address manager) external validStrategy(strategy) {
        // Only the primary manager can add secondary managers
        if (msg.sender != _strategyData[strategy].mainManager) revert UNAUTHORIZED_UPDATE_AUTHORITY();

        if (manager == address(0)) revert ZERO_ADDRESS();

        // Check if manager is already the primary manager
        if (_strategyData[strategy].mainManager == manager) revert SECONDARY_MANAGER_CANNOT_BE_PRIMARY();

        // Enforce a cap on secondary managers to prevent governance DoS on changePrimaryManager
        if (_strategyData[strategy].secondaryManagers.length() >= MAX_SECONDARY_MANAGERS) {
            revert TOO_MANY_SECONDARY_MANAGERS();
        }

        // Add as secondary manager using EnumerableSet
        if (!_strategyData[strategy].secondaryManagers.add(manager)) revert MANAGER_ALREADY_EXISTS();

        emit SecondaryManagerAdded(strategy, manager);
    }

    /// @inheritdoc ISuperVaultAggregator
    function removeSecondaryManager(address strategy, address manager) external validStrategy(strategy) {
        // Only the primary manager can remove secondary managers
        if (msg.sender != _strategyData[strategy].mainManager) revert UNAUTHORIZED_UPDATE_AUTHORITY();

        // Remove the manager using EnumerableSet
        if (!_strategyData[strategy].secondaryManagers.remove(manager)) revert MANAGER_NOT_FOUND();

        emit SecondaryManagerRemoved(strategy, manager);
    }

    /// @inheritdoc ISuperVaultAggregator
    function updateDeviationThreshold(address strategy, uint256 deviationThreshold_) external validStrategy(strategy) {
        // Since this is a risky call, we only allow main managers as callers
        if (msg.sender != _strategyData[strategy].mainManager) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Update the threshold
        _strategyData[strategy].deviationThreshold = deviationThreshold_;

        // Emit the event
        emit DeviationThresholdUpdated(strategy, deviationThreshold_);
    }

    /// @inheritdoc ISuperVaultAggregator
    function changeGlobalLeavesStatus(
        bytes32[] memory leaves,
        bool[] memory statuses,
        address strategy
    )
        external
        validStrategy(strategy)
    {
        // Only the primary manager can change global leaves status
        if (msg.sender != _strategyData[strategy].mainManager) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }
        uint256 leavesLen = leaves.length;
        // Check array lengths match
        if (leavesLen != statuses.length) {
            revert MISMATCHED_ARRAY_LENGTHS();
        }

        // Update banned status for each leaf
        for (uint256 i; i < leavesLen; i++) {
            _strategyData[strategy].bannedLeaves[leaves[i]] = statuses[i];
        }

        // Emit event
        emit GlobalLeavesStatusChanged(strategy, leaves, statuses);
    }

    /// @inheritdoc ISuperVaultAggregator
    /// @dev SECURITY: This is the emergency governance override function
    /// @dev Clears ALL pending proposals and secondary managers to prevent malicious manager attacks:
    ///      - Pending manager change proposals
    ///      - Pending hooks root proposals
    ///      - Pending minUpdateInterval proposals
    ///      - ALL secondary managers (they may be controlled by malicious manager)
    /// @dev This ensures clean slate for new manager without inherited vulnerabilities
    /// @dev This function is only callable by SUPER_GOVERNOR
    function changePrimaryManager(
        address strategy,
        address newManager,
        address feeRecipient
    )
        external
        validStrategy(strategy)
    {
        // Only SuperGovernor can call this
        if (msg.sender != address(SUPER_GOVERNOR)) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        if (newManager == address(0) || feeRecipient == address(0)) revert ZERO_ADDRESS();

        // Check if new manager is already the primary manager to prevent malicious feeRecipient update
        if (newManager == _strategyData[strategy].mainManager) revert MANAGER_ALREADY_EXISTS();

        address oldManager = _strategyData[strategy].mainManager;

        // SECURITY: Clear any pending manager proposals to prevent malicious re-takeover
        _strategyData[strategy].proposedManager = address(0);
        _strategyData[strategy].managerChangeEffectiveTime = 0;

        // SECURITY: Clear any pending fee recipient proposals to prevent malicious change
        _strategyData[strategy].proposedFeeRecipient = address(0);

        // SECURITY: Clear any pending hooks root proposals to prevent malicious hook updates
        _strategyData[strategy].proposedHooksRoot = bytes32(0);
        _strategyData[strategy].hooksRootEffectiveTime = 0;

        // SECURITY: Clear any pending minUpdateInterval proposals
        _strategyData[strategy].proposedMinUpdateInterval = 0;
        _strategyData[strategy].minUpdateIntervalEffectiveTime = 0;

        // SECURITY: Clear all secondary managers as they may be controlled by malicious manager
        // Get all secondary managers first to emit proper events
        address[] memory clearedSecondaryManagers = _strategyData[strategy].secondaryManagers.values();

        // Clear the entire secondary managers set
        for (uint256 i = 0; i < clearedSecondaryManagers.length; i++) {
            _strategyData[strategy].secondaryManagers.remove(clearedSecondaryManagers[i]);
            emit SecondaryManagerRemoved(strategy, clearedSecondaryManagers[i]);
        }

        // SECURITY: Cancel any pending upkeep withdrawal to prevent old manager from withdrawing
        if (pendingUpkeepWithdrawals[strategy].effectiveTime != 0) {
            delete pendingUpkeepWithdrawals[strategy];
            emit UpkeepWithdrawalCancelled(strategy);
        }

        // Set the new primary manager
        _strategyData[strategy].mainManager = newManager;

        // Set the new fee recipient
        ISuperVaultStrategy(strategy).changeFeeRecipient(feeRecipient);

        emit PrimaryManagerChanged(strategy, oldManager, newManager, feeRecipient);
    }

    /// @inheritdoc ISuperVaultAggregator
    function proposeChangePrimaryManager(
        address strategy,
        address newManager,
        address feeRecipient
    )
        external
        validStrategy(strategy)
    {
        // Only secondary managers can propose changes to the primary manager
        if (!_strategyData[strategy].secondaryManagers.contains(msg.sender)) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        if (newManager == address(0) || feeRecipient == address(0)) revert ZERO_ADDRESS();

        // Check if new manager is already the primary manager to prevent malicious feeRecipient update
        if (newManager == _strategyData[strategy].mainManager) revert MANAGER_ALREADY_EXISTS();

        // Set up the proposal with 7-day timelock
        uint256 effectiveTime = block.timestamp + _MANAGER_CHANGE_TIMELOCK;

        // Store proposal in the strategy data
        _strategyData[strategy].proposedManager = newManager;
        _strategyData[strategy].proposedFeeRecipient = feeRecipient;
        _strategyData[strategy].managerChangeEffectiveTime = effectiveTime;

        emit PrimaryManagerChangeProposed(strategy, msg.sender, newManager, feeRecipient, effectiveTime);
    }

    /// @inheritdoc ISuperVaultAggregator
    function cancelChangePrimaryManager(address strategy) external validStrategy(strategy) {
        // Only the current main manager can cancel the proposal
        if (_strategyData[strategy].mainManager != msg.sender) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Check if there is a pending proposal
        if (_strategyData[strategy].proposedManager == address(0)) {
            revert NO_PENDING_MANAGER_CHANGE();
        }

        address cancelledManager = _strategyData[strategy].proposedManager;

        // Clear the proposal
        _strategyData[strategy].proposedManager = address(0);
        _strategyData[strategy].proposedFeeRecipient = address(0);
        _strategyData[strategy].managerChangeEffectiveTime = 0;

        emit PrimaryManagerChangeCancelled(strategy, cancelledManager);
    }

    /// @inheritdoc ISuperVaultAggregator
    function executeChangePrimaryManager(address strategy) external validStrategy(strategy) {
        // Check if there is a pending proposal
        if (_strategyData[strategy].proposedManager == address(0)) revert NO_PENDING_MANAGER_CHANGE();

        // Check if the timelock period has passed
        if (block.timestamp < _strategyData[strategy].managerChangeEffectiveTime) revert TIMELOCK_NOT_EXPIRED();

        address newManager = _strategyData[strategy].proposedManager;
        address feeRecipient = _strategyData[strategy].proposedFeeRecipient;

        // Validate proposed values are not zero addresses (defense in depth)
        if (newManager == address(0) || feeRecipient == address(0)) revert ZERO_ADDRESS();

        address oldManager = _strategyData[strategy].mainManager;

        // SECURITY: Clear all secondary managers to prevent privilege retntion
        _strategyData[strategy].secondaryManagers.clear();

        // Cancel any pending upkeep withdrawal to ensure clean transition
        if (pendingUpkeepWithdrawals[strategy].effectiveTime != 0) {
            delete pendingUpkeepWithdrawals[strategy];
            emit UpkeepWithdrawalCancelled(strategy);
        }

        _strategyData[strategy].proposedHooksRoot = bytes32(0);
        _strategyData[strategy].hooksRootEffectiveTime = 0;
        _strategyData[strategy].proposedMinUpdateInterval = 0;
        _strategyData[strategy].minUpdateIntervalEffectiveTime = 0;

        // Set the new primary manager
        _strategyData[strategy].mainManager = newManager;

        // Set the new fee recipient
        ISuperVaultStrategy(strategy).changeFeeRecipient(feeRecipient);

        // Clear the proposal
        _strategyData[strategy].proposedManager = address(0);
        _strategyData[strategy].proposedFeeRecipient = address(0);
        _strategyData[strategy].managerChangeEffectiveTime = 0;

        emit PrimaryManagerChanged(strategy, oldManager, newManager, feeRecipient);
    }

    /// @inheritdoc ISuperVaultAggregator
    /// @dev SECURITY: This function is intended to be used by governance to onboard a new manager without penalizing
    /// them for the previous manager's performance.
    /// @dev If a manager is replaced while the strategy is below its
    /// previous HWM, the new manager would otherwise inherit a "loss" state and be unable to earn performance fees
    /// until the fee config are updated after the week timelock.
    /// @dev Calling this function resets the HWM to the current PPS, allowing a newly appointed manager to start from a
    /// neutral baseline. @dev This function is only callable by SUPER_GOVERNOR
    function resetHighWaterMark(address strategy) external validStrategy(strategy) {
        // Only SuperGovernor can call this
        if (msg.sender != address(SUPER_GOVERNOR)) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        uint256 newHwmPps = _strategyData[strategy].pps;

        // Reset the High Water Mark to the current PPS
        ISuperVaultStrategy(strategy).resetHighWaterMark(newHwmPps);

        emit HighWaterMarkReset(strategy, newHwmPps);
    }

    /*//////////////////////////////////////////////////////////////
                        HOOK VALIDATION FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVaultAggregator
    function setHooksRootUpdateTimelock(uint256 newTimelock) external {
        // Only SUPER_GOVERNOR can update the timelock
        if (msg.sender != address(SUPER_GOVERNOR)) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Update the timelock
        _hooksRootUpdateTimelock = newTimelock;

        emit HooksRootUpdateTimelockChanged(newTimelock);
    }

    /// @inheritdoc ISuperVaultAggregator
    function proposeGlobalHooksRoot(bytes32 newRoot) external {
        // Only SUPER_GOVERNOR can update the global hooks root
        if (msg.sender != address(SUPER_GOVERNOR)) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Set new root with timelock
        _proposedGlobalHooksRoot = newRoot;
        uint256 effectiveTime = block.timestamp + _hooksRootUpdateTimelock;
        _globalHooksRootEffectiveTime = effectiveTime;

        emit GlobalHooksRootUpdateProposed(newRoot, effectiveTime);
    }

    /// @inheritdoc ISuperVaultAggregator
    function executeGlobalHooksRootUpdate() external {
        bytes32 proposedRoot = _proposedGlobalHooksRoot;
        // Ensure there is a pending proposal
        if (proposedRoot == bytes32(0)) {
            revert NO_PENDING_GLOBAL_ROOT_CHANGE();
        }

        // Check if timelock period has elapsed
        if (block.timestamp < _globalHooksRootEffectiveTime) {
            revert ROOT_UPDATE_NOT_READY();
        }

        // Update the global hooks root
        bytes32 oldRoot = _globalHooksRoot;
        _globalHooksRoot = proposedRoot;
        _globalHooksRootEffectiveTime = 0;
        _proposedGlobalHooksRoot = bytes32(0);

        emit GlobalHooksRootUpdated(oldRoot, proposedRoot);
    }

    /// @inheritdoc ISuperVaultAggregator
    function setGlobalHooksRootVetoStatus(bool vetoed) external {
        // Only SuperGovernor can call this
        if (msg.sender != address(SUPER_GOVERNOR)) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Don't emit event if status doesn't change
        if (_globalHooksRootVetoed == vetoed) {
            return;
        }

        // Update veto status
        _globalHooksRootVetoed = vetoed;

        emit GlobalHooksRootVetoStatusChanged(vetoed, _globalHooksRoot);
    }

    /// @inheritdoc ISuperVaultAggregator
    function proposeStrategyHooksRoot(address strategy, bytes32 newRoot) external validStrategy(strategy) {
        // Only the main manager can propose strategy-specific hooks root
        if (_strategyData[strategy].mainManager != msg.sender) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Set proposed root with timelock
        _strategyData[strategy].proposedHooksRoot = newRoot;
        uint256 effectiveTime = block.timestamp + _hooksRootUpdateTimelock;
        _strategyData[strategy].hooksRootEffectiveTime = effectiveTime;

        emit StrategyHooksRootUpdateProposed(strategy, msg.sender, newRoot, effectiveTime);
    }

    /// @inheritdoc ISuperVaultAggregator
    function executeStrategyHooksRootUpdate(address strategy) external validStrategy(strategy) {
        bytes32 proposedRoot = _strategyData[strategy].proposedHooksRoot;
        // Ensure there is a pending proposal
        if (proposedRoot == bytes32(0)) {
            revert NO_PENDING_MANAGER_CHANGE(); // Reusing error for simplicity
        }

        // Check if timelock period has elapsed
        if (block.timestamp < _strategyData[strategy].hooksRootEffectiveTime) {
            revert ROOT_UPDATE_NOT_READY();
        }

        // Update the strategy's hooks root
        bytes32 oldRoot = _strategyData[strategy].managerHooksRoot;
        _strategyData[strategy].managerHooksRoot = proposedRoot;

        // Reset proposal state
        _strategyData[strategy].proposedHooksRoot = bytes32(0);
        _strategyData[strategy].hooksRootEffectiveTime = 0;

        emit StrategyHooksRootUpdated(strategy, oldRoot, proposedRoot);
    }

    /// @inheritdoc ISuperVaultAggregator
    function setStrategyHooksRootVetoStatus(address strategy, bool vetoed) external validStrategy(strategy) {
        // Only SuperGovernor can call this
        if (msg.sender != address(SUPER_GOVERNOR)) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Don't emit event if status doesn't change
        if (_strategyData[strategy].hooksRootVetoed == vetoed) {
            return;
        }

        // Update veto status
        _strategyData[strategy].hooksRootVetoed = vetoed;

        emit StrategyHooksRootVetoStatusChanged(strategy, vetoed, _strategyData[strategy].managerHooksRoot);
    }

    /*//////////////////////////////////////////////////////////////
                 MIN UPDATE INTERVAL MANAGEMENT
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc ISuperVaultAggregator
    function proposeMinUpdateIntervalChange(
        address strategy,
        uint256 newMinUpdateInterval
    )
        external
        validStrategy(strategy)
    {
        // Only the main manager can propose changes
        if (_strategyData[strategy].mainManager != msg.sender) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Validate: newMinUpdateInterval must be less than maxStaleness
        // This ensures updates can occur before data becomes stale
        if (newMinUpdateInterval >= _strategyData[strategy].maxStaleness) {
            revert MIN_UPDATE_INTERVAL_TOO_HIGH();
        }

        // Set proposed interval with timelock
        uint256 effectiveTime = block.timestamp + _PARAMETER_CHANGE_TIMELOCK;
        _strategyData[strategy].proposedMinUpdateInterval = newMinUpdateInterval;
        _strategyData[strategy].minUpdateIntervalEffectiveTime = effectiveTime;

        emit MinUpdateIntervalChangeProposed(strategy, msg.sender, newMinUpdateInterval, effectiveTime);
    }

    /// @inheritdoc ISuperVaultAggregator
    function executeMinUpdateIntervalChange(address strategy) external validStrategy(strategy) {
        // Check if there is a pending proposal
        if (_strategyData[strategy].minUpdateIntervalEffectiveTime == 0) {
            revert NO_PENDING_MIN_UPDATE_INTERVAL_CHANGE();
        }

        // Check if the timelock period has passed
        if (block.timestamp < _strategyData[strategy].minUpdateIntervalEffectiveTime) {
            revert TIMELOCK_NOT_EXPIRED();
        }

        uint256 newInterval = _strategyData[strategy].proposedMinUpdateInterval;
        uint256 oldInterval = _strategyData[strategy].minUpdateInterval;

        // Clear the proposal first
        _strategyData[strategy].proposedMinUpdateInterval = 0;
        _strategyData[strategy].minUpdateIntervalEffectiveTime = 0;

        // Update the minUpdateInterval
        _strategyData[strategy].minUpdateInterval = newInterval;

        emit MinUpdateIntervalChanged(strategy, oldInterval, newInterval);
    }

    /// @inheritdoc ISuperVaultAggregator
    function cancelMinUpdateIntervalChange(address strategy) external validStrategy(strategy) {
        // Only the main manager can cancel
        if (_strategyData[strategy].mainManager != msg.sender) {
            revert UNAUTHORIZED_UPDATE_AUTHORITY();
        }

        // Check if there is a pending proposal
        if (_strategyData[strategy].minUpdateIntervalEffectiveTime == 0) {
            revert NO_PENDING_MIN_UPDATE_INTERVAL_CHANGE();
        }

        uint256 cancelledInterval = _strategyData[strategy].proposedMinUpdateInterval;

        // Clear the proposal
        _strategyData[strategy].proposedMinUpdateInterval = 0;
        _strategyData[strategy].minUpdateIntervalEffectiveTime = 0;

        emit MinUpdateIntervalChangeCancelled(strategy, cancelledInterval);
    }

    /// @inheritdoc ISuperVaultAggregator
    function getProposedMinUpdateInterval(address strategy)
        external
        view
        returns (uint256 proposedInterval, uint256 effectiveTime)
    {
        return (
            _strategyData[strategy].proposedMinUpdateInterval, _strategyData[strategy].minUpdateIntervalEffectiveTime
        );
    }

    /// @inheritdoc ISuperVaultAggregator
    function isGlobalHooksRootVetoed() external view returns (bool vetoed) {
        return _globalHooksRootVetoed;
    }

    /// @inheritdoc ISuperVaultAggregator
    function isStrategyHooksRootVetoed(address strategy) external view returns (bool vetoed) {
        return _strategyData[strategy].hooksRootVetoed;
    }

    /*//////////////////////////////////////////////////////////////
                              VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVaultAggregator
    function getSuperVaultsCount() external view returns (uint256) {
        return _superVaults.length();
    }

    /// @inheritdoc ISuperVaultAggregator
    function getSuperVaultStrategiesCount() external view returns (uint256) {
        return _superVaultStrategies.length();
    }

    /// @inheritdoc ISuperVaultAggregator
    function getSuperVaultEscrowsCount() external view returns (uint256) {
        return _superVaultEscrows.length();
    }

    /// @inheritdoc ISuperVaultAggregator
    function getCurrentNonce() external view returns (uint256) {
        return _vaultCreationNonce;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getHooksRootUpdateTimelock() external view returns (uint256) {
        return _hooksRootUpdateTimelock;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getPPS(address strategy) external view validStrategy(strategy) returns (uint256 pps) {
        return _strategyData[strategy].pps;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getLastUpdateTimestamp(address strategy) external view returns (uint256 timestamp) {
        return _strategyData[strategy].lastUpdateTimestamp;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getMinUpdateInterval(address strategy) external view returns (uint256 interval) {
        return _strategyData[strategy].minUpdateInterval;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getMaxStaleness(address strategy) external view returns (uint256 staleness) {
        return _strategyData[strategy].maxStaleness;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getDeviationThreshold(address strategy)
        external
        view
        validStrategy(strategy)
        returns (uint256 deviationThreshold)
    {
        return _strategyData[strategy].deviationThreshold;
    }

    /// @inheritdoc ISuperVaultAggregator
    function isStrategyPaused(address strategy) external view returns (bool isPaused) {
        return _strategyData[strategy].isPaused;
    }

    /// @inheritdoc ISuperVaultAggregator
    function isPPSStale(address strategy) external view returns (bool isStale) {
        return _strategyData[strategy].ppsStale;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getLastUnpauseTimestamp(address strategy) external view returns (uint256 timestamp) {
        return _strategyData[strategy].lastUnpauseTimestamp;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getUpkeepBalance(address strategy) external view returns (uint256 balance) {
        return _strategyUpkeepBalance[strategy];
    }

    /// @inheritdoc ISuperVaultAggregator
    function getMainManager(address strategy) external view returns (address manager) {
        return _strategyData[strategy].mainManager;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getPendingManagerChange(address strategy)
        external
        view
        returns (address proposedManager, uint256 effectiveTime)
    {
        return (_strategyData[strategy].proposedManager, _strategyData[strategy].managerChangeEffectiveTime);
    }

    /// @inheritdoc ISuperVaultAggregator
    function isMainManager(address manager, address strategy) public view returns (bool) {
        return _strategyData[strategy].mainManager == manager;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getSecondaryManagers(address strategy) external view returns (address[] memory) {
        return _strategyData[strategy].secondaryManagers.values();
    }

    /// @inheritdoc ISuperVaultAggregator
    function isSecondaryManager(address manager, address strategy) external view returns (bool) {
        return _strategyData[strategy].secondaryManagers.contains(manager);
    }

    /// @inheritdoc ISuperVaultAggregator
    function isAnyManager(address manager, address strategy) public view returns (bool) {
        // Single storage pointer read instead of multiple
        StrategyData storage data = _strategyData[strategy];
        return (data.mainManager == manager) || data.secondaryManagers.contains(manager);
    }

    /// @inheritdoc ISuperVaultAggregator
    function getAllSuperVaults() external view returns (address[] memory) {
        return _superVaults.values();
    }

    /// @inheritdoc ISuperVaultAggregator
    function superVaults(uint256 index) external view returns (address) {
        if (index >= _superVaults.length()) revert INDEX_OUT_OF_BOUNDS();
        return _superVaults.at(index);
    }

    /// @inheritdoc ISuperVaultAggregator
    function getAllSuperVaultStrategies() external view returns (address[] memory) {
        return _superVaultStrategies.values();
    }

    /// @inheritdoc ISuperVaultAggregator
    function superVaultStrategies(uint256 index) external view returns (address) {
        if (index >= _superVaultStrategies.length()) revert INDEX_OUT_OF_BOUNDS();
        return _superVaultStrategies.at(index);
    }

    /// @inheritdoc ISuperVaultAggregator
    function getAllSuperVaultEscrows() external view returns (address[] memory) {
        return _superVaultEscrows.values();
    }

    /// @inheritdoc ISuperVaultAggregator
    function superVaultEscrows(uint256 index) external view returns (address) {
        if (index >= _superVaultEscrows.length()) revert INDEX_OUT_OF_BOUNDS();
        return _superVaultEscrows.at(index);
    }

    /// @inheritdoc ISuperVaultAggregator
    function validateHook(address strategy, ValidateHookArgs calldata args) external view returns (bool isValid) {
        // Cache all state variables in struct
        HookValidationCache memory cache = HookValidationCache({
            globalHooksRootVetoed: _globalHooksRootVetoed,
            globalHooksRoot: _globalHooksRoot,
            strategyHooksRootVetoed: _strategyData[strategy].hooksRootVetoed,
            strategyRoot: _strategyData[strategy].managerHooksRoot
        });

        // Early return false if either global or strategy hooks root is vetoed
        if (cache.globalHooksRootVetoed || cache.strategyHooksRootVetoed) {
            return false;
        }

        // Try to validate against global root first
        if (_validateSingleHook(args.hookAddress, args.hookArgs, args.globalProof, true, cache, strategy)) {
            return true;
        }

        // If global validation fails, try strategy root
        return _validateSingleHook(args.hookAddress, args.hookArgs, args.strategyProof, false, cache, strategy);
    }

    /// @inheritdoc ISuperVaultAggregator
    function validateHooks(
        address strategy,
        ValidateHookArgs[] calldata argsArray
    )
        external
        view
        returns (bool[] memory validHooks)
    {
        uint256 length = argsArray.length;

        // Cache all state variables in struct
        HookValidationCache memory cache = HookValidationCache({
            globalHooksRootVetoed: _globalHooksRootVetoed,
            globalHooksRoot: _globalHooksRoot,
            strategyHooksRootVetoed: _strategyData[strategy].hooksRootVetoed,
            strategyRoot: _strategyData[strategy].managerHooksRoot
        });

        // Early return all false if either global or strategy hooks root is vetoed
        if (cache.globalHooksRootVetoed || cache.strategyHooksRootVetoed) {
            return new bool[](length); // Array initialized with all false values
        }

        // Validate each hook
        validHooks = new bool[](length);
        for (uint256 i; i < length; i++) {
            // Try global root first
            if (_validateSingleHook(
                    argsArray[i].hookAddress, argsArray[i].hookArgs, argsArray[i].globalProof, true, cache, strategy
                )) {
                validHooks[i] = true;
            } else {
                // Try strategy root
                validHooks[i] = _validateSingleHook(
                    argsArray[i].hookAddress, argsArray[i].hookArgs, argsArray[i].strategyProof, false, cache, strategy
                );
            }
            // If both conditions fail, validHooks[i] remains false (default value)
        }

        return validHooks;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getGlobalHooksRoot() external view returns (bytes32 root) {
        return _globalHooksRoot;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getProposedGlobalHooksRoot() external view returns (bytes32 root, uint256 effectiveTime) {
        return (_proposedGlobalHooksRoot, _globalHooksRootEffectiveTime);
    }

    /// @notice Checks if the global hooks root is active (timelock period has passed)
    /// @return isActive True if the global hooks root is active
    function isGlobalHooksRootActive() external view returns (bool) {
        return block.timestamp >= _globalHooksRootEffectiveTime && _globalHooksRoot != bytes32(0);
    }

    /// @inheritdoc ISuperVaultAggregator
    function getStrategyHooksRoot(address strategy) external view returns (bytes32 root) {
        return _strategyData[strategy].managerHooksRoot;
    }

    /// @inheritdoc ISuperVaultAggregator
    function getProposedStrategyHooksRoot(address strategy)
        external
        view
        returns (bytes32 root, uint256 effectiveTime)
    {
        return (_strategyData[strategy].proposedHooksRoot, _strategyData[strategy].hooksRootEffectiveTime);
    }

    /*//////////////////////////////////////////////////////////////
                         INTERNAL HELPER FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Internal implementation of forwarding PPS updates
    /// @dev Implements Properties 7-11 from /security/security_properties.md:
    ///      - Property 7: Timestamp Monotonicity (line 1213)
    ///      - Property 8: Post-Unpause Timestamp Validation / C1-RE_ANCHOR (line 1222)
    ///      - Property 9: Rate Limit Enforcement (line 1231)
    ///      - Property 10: Deviation Threshold / C1 Check (line 1242)
    ///      - Property 11: Upkeep Balance Check (line 1284)
    /// @dev Uses 'return' (not 'revert') for business logic rejections to enable batch processing
    /// @dev Auto-pauses strategy and marks PPS stale on validation failures
    /// @param args Struct containing all parameters for PPS update
    function _forwardPPS(PPSUpdateData memory args) internal {
        // Check rate limiting
        // Use the minimum of minUpdateInterval and maxStaleness to ensure minInterval is never higher than maxStaleness
        uint256 minInterval = _strategyData[args.strategy].minUpdateInterval;
        uint256 lastUpdate = _strategyData[args.strategy].lastUpdateTimestamp;

        // [Property 7: Timestamp Monotonicity]
        // Ensure timestamps are strictly increasing to prevent out-of-order updates.
        // This guarantees that PPS updates reflect the true chronological order of market conditions.
        if (args.timestamp <= lastUpdate) {
            emit TimestampNotMonotonic();
            return;
        }

        // [Property 8: Post-Unpause Timestamp Validation (C1-RE_ANCHOR)]
        // After unpause, only accept signatures timestamped AFTER the unpause event.
        // Note: lastUnpauseTimestamp is 0 for never-paused strategies (check skipped via short-circuit).
        uint256 lastUnpauseTimestamp = _strategyData[args.strategy].lastUnpauseTimestamp;
        if (lastUnpauseTimestamp > 0 && args.timestamp <= lastUnpauseTimestamp) {
            emit StaleSignatureAfterUnpause(args.strategy, args.timestamp, lastUnpauseTimestamp);
            return;
        }

        // [Property 9: Rate Limit Enforcement]
        // Enforce minimum time interval between PPS updates to prevent spam and ensure
        // adequate time for market conditions to change meaningfully.
        if (args.timestamp - lastUpdate < minInterval) {
            emit UpdateTooFrequent();
            return;
        }

        // Flag to track if any check failed
        bool checksFailed;

        // [Property 10: Deviation Threshold (C1 Check)]
        // Check if PPS deviation exceeds the configured threshold.
        // Large deviations may indicate data errors or extreme market conditions requiring review.
        // Skip this check if: threshold disabled (type(uint256).max), no previous PPS, or PPS marked stale.
        // Stale PPS skip allows emergency updates during liquidation scenarios.
        // Failures trigger auto-pause and mark PPS as stale (handled below).
        uint256 currentPPS = _strategyData[args.strategy].pps;
        if (
            _strategyData[args.strategy].deviationThreshold != type(uint256).max && currentPPS > 0
                && !_strategyData[args.strategy].ppsStale
        ) {
            // Skip deviation check if stale
            // Calculate absolute deviation, scaled by 1e18
            uint256 absDiff = args.pps > currentPPS ? (args.pps - currentPPS) : (currentPPS - args.pps);
            uint256 relativeDeviation = Math.mulDiv(absDiff, 1e18, currentPPS);
            if (relativeDeviation > _strategyData[args.strategy].deviationThreshold) {
                checksFailed = true;
                emit StrategyCheckFailed(args.strategy, "HIGH_PPS_DEVIATION");
            }
        }

        // [Property 11: Upkeep Balance Check]
        // Ensure the strategy has sufficient upkeep balance to pay for this update.
        // If insufficient, auto-pause the strategy and mark PPS as stale to protect against
        // continued operation without proper oracle funding.
        uint256 strategyUpkeepBalance = _strategyUpkeepBalance[args.strategy];
        if (!args.isExempt) {
            // Check if strategy has sufficient upkeep balance
            if (strategyUpkeepBalance < args.upkeepCost) {
                _strategyData[args.strategy].isPaused = true;
                _strategyData[args.strategy].ppsStale = true;
                emit StrategyPaused(args.strategy);
                emit StrategyPPSStale(args.strategy);
                emit InsufficientUpkeep(args.strategy, args.strategy, strategyUpkeepBalance, args.upkeepCost);
                return;
            }

            // Deduct the upkeep cost and emit event
            _strategyUpkeepBalance[args.strategy] -= args.upkeepCost;

            // Add claimable upkeep for the `feeRecipient`
            claimableUpkeep += args.upkeepCost;

            emit UpkeepSpent(args.strategy, args.upkeepCost, strategyUpkeepBalance, claimableUpkeep);
        }

        // Pause strategy if any check failed and mark PPS as stale
        if ((checksFailed || args.pps == 0)) {
            _strategyData[args.strategy].isPaused = true;
            _strategyData[args.strategy].ppsStale = true; // Mark stale when auto-pausing
            emit StrategyPaused(args.strategy);
            emit StrategyPPSStale(args.strategy);
        } else {
            // Only store PPS, timestamp and clear stale flag when validation passes
            _strategyData[args.strategy].pps = args.pps;
            _strategyData[args.strategy].lastUpdateTimestamp = args.timestamp;
            // Only reset stale flag if it was previously stale (gas optimization)
            if (_strategyData[args.strategy].ppsStale) {
                _strategyData[args.strategy].ppsStale = false;
                emit StrategyPPSStaleReset(args.strategy);
            }
            emit PPSUpdated(args.strategy, args.pps, args.timestamp);
        }
        // If checks failed, PPS remains at old value (safer for external integrators)
    }

    /// @notice Creates a leaf node for Merkle verification from hook address and arguments
    /// @param hookAddress The address of the hook contract
    /// @param hookArgs The packed-encoded hook arguments (from solidityPack in JS)
    /// @return leaf The leaf node hash
    function _createLeaf(address hookAddress, bytes calldata hookArgs) internal pure returns (bytes32) {
        /// @dev The leaf now includes both hook address and args to prevent cross-hook replay attacks
        /// @dev Different hooks with identical encoded args will have different authorization leaves
        /// @dev This matches StandardMerkleTree's standardLeafHash: keccak256(keccak256(abi.encode(hookAddress,
        /// hookArgs)))
        /// @dev but uses bytes.concat for explicit concatenation
        return keccak256(bytes.concat(keccak256(abi.encode(hookAddress, hookArgs))));
    }

    /**
     * @dev Internal function to validate a single hook against either global or strategy root
     * @param hookAddress The address of the hook contract
     * @param hookArgs Hook arguments
     * @param proof Merkle proof for the specified root
     * @param isGlobalProof Whether to validate against global root (true) or strategy root (false)
     * @param cache Cached hook validation state variables
     * @param strategy Address of the strategy (needed to check banned leaves for global proofs)
     * @return True if hook is valid, false otherwise
     */
    function _validateSingleHook(
        address hookAddress,
        bytes calldata hookArgs,
        bytes32[] calldata proof,
        bool isGlobalProof,
        HookValidationCache memory cache,
        address strategy
    )
        internal
        view
        returns (bool)
    {
        // Early return for common veto cases (avoid leaf creation cost)
        if (isGlobalProof) {
            if (cache.globalHooksRootVetoed || cache.globalHooksRoot == bytes32(0)) {
                return false;
            }
        } else {
            if (cache.strategyHooksRootVetoed || cache.strategyRoot == bytes32(0)) {
                return false;
            }
        }

        // Only create leaf if checks pass
        bytes32 leaf = _createLeaf(hookAddress, hookArgs);

        if (isGlobalProof) {
            // Check if this leaf is banned by the manager
            if (_strategyData[strategy].bannedLeaves[leaf]) {
                return false;
            }

            // For single-leaf trees, empty proof is valid when root equals leaf
            if (proof.length == 0) {
                return cache.globalHooksRoot == leaf;
            }
            return MerkleProof.verify(proof, cache.globalHooksRoot, leaf);
        } else {
            // For single-leaf trees, empty proof is valid when root equals leaf
            if (proof.length == 0) {
                return cache.strategyRoot == leaf;
            }
            return MerkleProof.verify(proof, cache.strategyRoot, leaf);
        }
    }

    /**
     * @dev Internal function to return the `SuperBank` address
     * @return superBank The superBank address
     */
    function _getSuperBank() internal view returns (address) {
        return SUPER_GOVERNOR.getAddress(SUPER_GOVERNOR.SUPER_BANK());
    }
}

```

### ./src/SuperVault/SuperVaultBatchOperator.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

import { AccessControl } from "@openzeppelin/contracts/access/AccessControl.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { ISuperVault } from "../interfaces/SuperVault/ISuperVault.sol";
import { ISuperVaultBatchOperator } from "../interfaces/SuperVault/ISuperVaultBatchOperator.sol";

/// @title SuperVaultBatchOperator
/// @author Superform Labs
/// @notice Batch operator for SuperVaults allowing batched withdrawals and redeems
/// @dev Users must approve this contract as an operator via vault.setOperator(address(this), true)
/// @dev Only addresses with OPERATOR_ROLE can call batch methods
contract SuperVaultBatchOperator is ISuperVaultBatchOperator, AccessControl {
    using SafeERC20 for IERC20;

    /*//////////////////////////////////////////////////////////////
                                CONSTANTS
    //////////////////////////////////////////////////////////////*/
    uint256 public constant VERSION = 2;
    bytes32 public constant OPERATOR_ROLE = keccak256("OPERATOR_ROLE");

    /*//////////////////////////////////////////////////////////////
                            CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /// @notice Initialize the batch operator with admin and operator
    /// @param admin The address that will have DEFAULT_ADMIN_ROLE
    /// @param operator The address that will have OPERATOR_ROLE
    constructor(address admin, address operator) {
        if (admin == address(0)) revert ZERO_ADMIN_ADDRESS();
        if (operator == address(0)) revert ZERO_OPERATOR_ADDRESS();

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(OPERATOR_ROLE, operator);
    }

    /*//////////////////////////////////////////////////////////////
                            EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Batch withdraw assets from multiple vaults for multiple owners
    /// @param requests The array of batch withdrawal requests
    /// @dev Requires this contract to be approved as operator for each controller on each vault
    /// @dev Individual request failures do not revert the batch - they are skipped
    function batchWithdraw(BatchRequest[] calldata requests) external override onlyRole(OPERATOR_ROLE) {
        uint256 len = requests.length;
        if (len == 0) revert EMPTY_REQUESTS();

        uint256 successCount;
        for (uint256 i; i < len; ++i) {
            BatchRequest calldata req = requests[i];

            // Skip invalid requests without reverting the batch
            if (!_isValidRequest(req)) {
                emit WithdrawRequestSkipped(i, req.vault, req.controller, req.amount);
                continue;
            }

            // receiver == controller is enforced on the vault side
            try ISuperVault(req.vault).withdraw(req.amount, req.controller, req.controller) {
                ++successCount;
            } catch {
                emit WithdrawFailed(i, req.vault, req.controller, req.amount);
            }
        }

        emit BatchWithdrawExecuted(msg.sender, successCount);
    }

    /// @notice Batch redeem shares from multiple vaults for multiple owners
    /// @param requests The array of batch redemption requests
    /// @dev Requires this contract to be approved as operator for each controller on each vault
    /// @dev Individual request failures do not revert the batch - they are skipped
    function batchRedeem(BatchRequest[] calldata requests) external override onlyRole(OPERATOR_ROLE) {
        uint256 len = requests.length;
        if (len == 0) revert EMPTY_REQUESTS();

        uint256 successCount;
        for (uint256 i; i < len; ++i) {
            BatchRequest calldata req = requests[i];

            // Skip invalid requests without reverting the batch
            if (!_isValidRequest(req)) {
                emit RedeemRequestSkipped(i, req.vault, req.controller, req.amount);
                continue;
            }

            // receiver == controller is enforced on the vault side
            try ISuperVault(req.vault).redeem(req.amount, req.controller, req.controller) {
                ++successCount;
            } catch {
                emit RedeemFailed(i, req.vault, req.controller, req.amount);
            }
        }

        emit BatchRedeemExecuted(msg.sender, successCount);
    }

    /// @notice Batch emergency withdraw tokens stuck in this contract
    /// @param tokens The array of token addresses to withdraw
    /// @param to The recipient address
    /// @dev Only callable by admin. Withdraws entire balance of each token.
    function batchEmergencyWithdraw(address[] calldata tokens, address to) external override onlyRole(DEFAULT_ADMIN_ROLE) {
        if (to == address(0)) revert ZERO_TO_ADDRESS();

        uint256[] memory amounts = new uint256[](tokens.length);

        for (uint256 i = 0; i < tokens.length; ++i) {
            address token = tokens[i];
            if (token == address(0)) revert ZERO_TOKEN_ADDRESS();
            uint256 balance = IERC20(token).balanceOf(address(this));
            amounts[i] = balance;
            if (balance > 0) {
                IERC20(token).safeTransfer(to, balance);
            }
        }

        emit BatchEmergencyWithdraw(tokens, to, amounts);
    }

    /*//////////////////////////////////////////////////////////////
                            INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Checks if a batch request is valid
    /// @param req The batch request to validate
    /// @return isValid True if the request has valid parameters
    function _isValidRequest(BatchRequest calldata req) internal pure returns (bool isValid) {
        return req.vault != address(0) && req.controller != address(0) && req.amount != 0;
    }
}

```

### ./src/SuperVault/SuperVaultEscrow.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { IERC4626 } from "@openzeppelin/contracts/interfaces/IERC4626.sol";
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { ISuperVaultEscrow } from "../interfaces/SuperVault/ISuperVaultEscrow.sol";

/// @title SuperVaultEscrow
/// @author Superform Labs
/// @notice Escrow contract for SuperVault shares during request/claim process
contract SuperVaultEscrow is ISuperVaultEscrow {
    using SafeERC20 for IERC20;

    /*//////////////////////////////////////////////////////////////
                                STATE
    //////////////////////////////////////////////////////////////*/
    bool public initialized;
    address public vault;

    /*//////////////////////////////////////////////////////////////
                                MODIFIERS
    //////////////////////////////////////////////////////////////*/
    modifier onlyVault() {
        _onlyVault();
        _;
    }

    function _onlyVault() internal view {
        if (msg.sender != vault) revert UNAUTHORIZED();
    }

    /*//////////////////////////////////////////////////////////////
                            INITIALIZATION
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc ISuperVaultEscrow
    function initialize(address vaultAddress) external {
        if (initialized) revert ALREADY_INITIALIZED();
        if (vaultAddress == address(0)) revert ZERO_ADDRESS();

        initialized = true;
        vault = vaultAddress;

        emit Initialized(vaultAddress);
    }

    /*//////////////////////////////////////////////////////////////
                            VAULT FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc ISuperVaultEscrow
    function escrowShares(address from, uint256 amount) external onlyVault {
        if (amount == 0) revert ZERO_AMOUNT();
        IERC20(vault).safeTransferFrom(from, address(this), amount);
        emit SharesEscrowed(from, amount);
    }

    /// @inheritdoc ISuperVaultEscrow
    function returnShares(address to, uint256 amount) external onlyVault {
        if (amount == 0) revert ZERO_AMOUNT();
        IERC20(vault).safeTransfer(to, amount);
        emit SharesReturned(to, amount);
    }

    /// @inheritdoc ISuperVaultEscrow
    function returnAssets(address to, uint256 amount) external onlyVault {
        if (amount == 0) revert ZERO_AMOUNT();
        if (to == address(0)) revert ZERO_ADDRESS();
        IERC20(IERC4626(vault).asset()).safeTransfer(to, amount);
        emit AssetsReturned(to, amount);
    }
}

```

### ./src/SuperVault/SuperVaultExecutor.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

import { AccessControl } from "@openzeppelin/contracts/access/AccessControl.sol";
import { ReentrancyGuard } from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import { ECDSA } from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import { MessageHashUtils } from "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import { ISuperGovernor } from "../interfaces/ISuperGovernor.sol";
import { ISuperVaultAggregator } from "../interfaces/SuperVault/ISuperVaultAggregator.sol";
import { ISuperVaultStrategy } from "../interfaces/SuperVault/ISuperVaultStrategy.sol";
import { ISuperVaultExecutor } from "../interfaces/SuperVault/ISuperVaultExecutor.sol";
import { PackedUserOperation } from "../vendor/erc4337/PackedUserOperation.sol";
import { IAccount } from "../vendor/erc4337/IAccount.sol";

/// @title SuperVaultExecutor
/// @author Superform Labs
/// @notice Secondary manager contract that allows session key holders to call strategy functions
/// @dev Deployed as a non-upgradeable contract, added as secondary manager on strategies
contract SuperVaultExecutor is ISuperVaultExecutor, IAccount, AccessControl, ReentrancyGuard {
    /*//////////////////////////////////////////////////////////////
                              CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Maximum number of items in a batch operation to prevent block gas limit issues
    uint256 public constant MAX_BATCH_SIZE = 50;

    /// @notice Gas limit for ETH transfers via assembly call.
    ///         Caps gas forwarded to the recipient to prevent gas-griefing via expensive receive()
    ///         functions while still accommodating multisig wallets (Safe ~65k gas on receive).
    uint256 internal constant ETH_TRANSFER_GAS_LIMIT = 100_000;

    /*//////////////////////////////////////////////////////////////
                              IMMUTABLES
    //////////////////////////////////////////////////////////////*/

    /// @notice The SuperGovernor contract used to resolve the aggregator
    ISuperGovernor public immutable SUPER_GOVERNOR;

    /// @notice Cached registry key for the SuperVaultAggregator (avoids extra external call)
    bytes32 public immutable SUPER_VAULT_AGGREGATOR_KEY;

    /// @notice The canonical ERC-4337 v0.7 EntryPoint address
    address public immutable ENTRY_POINT;

    /*//////////////////////////////////////////////////////////////
                                STORAGE
    //////////////////////////////////////////////////////////////*/

    /// @dev strategy => sessionKey => SessionKeyData
    mapping(address => mapping(address => SessionKeyData)) private _sessionKeys;

    /// @dev strategy => generation counter (incremented to invalidate all session keys)
    mapping(address => uint88) private _strategyGeneration;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /// @param superGovernor_ The SuperGovernor address
    /// @param admin_ The admin address (receives DEFAULT_ADMIN_ROLE)
    /// @param entryPoint_ The canonical ERC-4337 v0.7 EntryPoint address
    /// @dev DEFAULT_ADMIN_ROLE is granted for admin functions (e.g., sweepETH) and future role-based extensions.
    ///      It is also the AccessControl role admin for all roles.
    constructor(address superGovernor_, address admin_, address entryPoint_) {
        if (superGovernor_ == address(0) || admin_ == address(0) || entryPoint_ == address(0)) {
            revert ZERO_ADDRESS();
        }

        SUPER_GOVERNOR = ISuperGovernor(superGovernor_);
        SUPER_VAULT_AGGREGATOR_KEY = ISuperGovernor(superGovernor_).SUPER_VAULT_AGGREGATOR();
        ENTRY_POINT = entryPoint_;
        _grantRole(DEFAULT_ADMIN_ROLE, admin_);
    }

    /*//////////////////////////////////////////////////////////////
                          RECEIVE / FALLBACK
    //////////////////////////////////////////////////////////////*/

    /// @notice Accept ETH (from strategy refunds during executeHooks)
    /// @dev Required for the balance-delta refund pattern in executeHooks. ETH sent outside
    ///      executeHooks context is recoverable via sweepETH (DEFAULT_ADMIN_ROLE).
    receive() external payable { }

    /*//////////////////////////////////////////////////////////////
                              MODIFIERS
    //////////////////////////////////////////////////////////////*/

    /// @dev Restricts access to the canonical ERC-4337 EntryPoint
    modifier onlyEntryPoint() {
        if (msg.sender != ENTRY_POINT) revert ONLY_ENTRY_POINT();
        _;
    }

    /*//////////////////////////////////////////////////////////////
                        SESSION KEY MANAGEMENT
    //////////////////////////////////////////////////////////////*/

    /// @dev WARNING: Session key validity depends on the granting manager remaining the primary manager.
    ///      If a primary manager is removed (A→B) and later reinstated (B→A), session keys previously
    ///      granted by A will silently reactivate. The generation counter does NOT automatically protect
    ///      against this — invalidateAllSessionKeys() must be proactively called during the interim period
    ///      to prevent stale key revival.

    /// @inheritdoc ISuperVaultExecutor
    function grantSessionKey(
        address strategy,
        address sessionKey,
        uint256 expiry,
        Permission[] calldata permissions
    )
        external
    {
        _validatePrimaryManager(strategy);
        _grantSessionKey(strategy, sessionKey, expiry, _permissionsToMask(permissions));
    }

    /// @inheritdoc ISuperVaultExecutor
    function grantSessionKeysBatch(
        address[] calldata strategies,
        address[] calldata sessionKeys,
        uint256[] calldata expiries,
        Permission[][] calldata permissions
    )
        external
    {
        uint256 len = strategies.length;
        if (len == 0) revert EMPTY_ARRAY();
        if (len > MAX_BATCH_SIZE) revert BATCH_SIZE_EXCEEDED();
        if (len != sessionKeys.length || len != expiries.length || len != permissions.length) {
            revert ARRAY_LENGTH_MISMATCH();
        }

        ISuperVaultAggregator aggregator = _getAggregator();
        for (uint256 i; i < len; ++i) {
            _validatePrimaryManager(strategies[i], aggregator);
            _grantSessionKey(strategies[i], sessionKeys[i], expiries[i], _permissionsToMask(permissions[i]));
        }
    }

    /// @inheritdoc ISuperVaultExecutor
    function revokeSessionKey(address strategy, address sessionKey) external {
        _validatePrimaryManager(strategy);
        _revokeSessionKey(strategy, sessionKey);
    }

    /// @inheritdoc ISuperVaultExecutor
    function revokeSessionKeysBatch(address[] calldata strategies, address[] calldata sessionKeys) external {
        uint256 len = strategies.length;
        if (len == 0) revert EMPTY_ARRAY();
        if (len > MAX_BATCH_SIZE) revert BATCH_SIZE_EXCEEDED();
        if (len != sessionKeys.length) revert ARRAY_LENGTH_MISMATCH();

        ISuperVaultAggregator aggregator = _getAggregator();
        for (uint256 i; i < len; ++i) {
            _validatePrimaryManager(strategies[i], aggregator);
            _revokeSessionKey(strategies[i], sessionKeys[i]);
        }
    }

    /// @inheritdoc ISuperVaultExecutor
    function invalidateAllSessionKeys(address strategy) external {
        _validatePrimaryManager(strategy);
        uint88 newGeneration = ++_strategyGeneration[strategy];
        emit AllSessionKeysInvalidated(strategy, newGeneration);
    }

    /*//////////////////////////////////////////////////////////////
                        FORWARDING FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc ISuperVaultExecutor
    function executeHooks(
        address strategy,
        ISuperVaultStrategy.ExecuteArgs calldata args
    )
        external
        payable
        nonReentrant
    {
        _validateSessionKey(strategy, _toBit(Permission.ExecuteHooks));
        _executeHooksInternal(strategy, args, msg.sender);
    }

    /// @inheritdoc ISuperVaultExecutor
    function fulfillCancelRedeemRequests(address strategy, address[] calldata controllers) external nonReentrant {
        _validateSessionKey(strategy, _toBit(Permission.FulfillCancelRedeem));
        ISuperVaultStrategy(strategy).fulfillCancelRedeemRequests(controllers);
    }

    /// @inheritdoc ISuperVaultExecutor
    function fulfillRedeemRequests(
        address strategy,
        address[] calldata controllers,
        uint256[] calldata totalAssetsOut
    )
        external
        nonReentrant
    {
        _validateSessionKey(strategy, _toBit(Permission.FulfillRedeem));
        ISuperVaultStrategy(strategy).fulfillRedeemRequests(controllers, totalAssetsOut);
    }

    /// @inheritdoc ISuperVaultExecutor
    function skimPerformanceFee(address strategy) external nonReentrant {
        _validateSessionKey(strategy, _toBit(Permission.SkimFee));
        ISuperVaultStrategy(strategy).skimPerformanceFee();
    }

    /// @inheritdoc ISuperVaultExecutor
    function pauseStrategy(address strategy) external nonReentrant {
        ISuperVaultAggregator aggregator = _getAggregator();
        _validateSessionKey(strategy, aggregator, _toBit(Permission.Pause));
        aggregator.pauseStrategy(strategy);
    }

    /// @inheritdoc ISuperVaultExecutor
    function unpauseStrategy(address strategy) external nonReentrant {
        ISuperVaultAggregator aggregator = _getAggregator();
        _validateSessionKey(strategy, aggregator, _toBit(Permission.Unpause));
        aggregator.unpauseStrategy(strategy);
    }

    /*//////////////////////////////////////////////////////////////
                      ERC-4337 COMPATIBILITY
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc IAccount
    function validateUserOp(
        PackedUserOperation calldata userOp,
        bytes32 userOpHash,
        uint256 missingAccountFunds
    )
        external
        override(IAccount, ISuperVaultExecutor)
        onlyEntryPoint
        returns (uint256 validationData)
    {
        // 1. Assert callData targets executeFromEntryPoint
        if (userOp.callData.length < 36) revert INVALID_CALLDATA_SELECTOR();
        bytes4 selector = bytes4(userOp.callData[:4]);
        if (selector != this.executeFromEntryPoint.selector) revert INVALID_CALLDATA_SELECTOR();

        // 2. Extract strategy address (first ABI-encoded parameter after selector)
        address strategy = abi.decode(userOp.callData[4:36], (address));

        // 3. Recover session key from EIP-191 prefixed signature
        address sessionKey = ECDSA.recover(MessageHashUtils.toEthSignedMessageHash(userOpHash), userOp.signature);

        // 4. Validate session key has ExecuteHooks permission
        (bool valid, uint256 expiry) =
            _isSessionKeyValidForPermission(strategy, sessionKey, _toBit(Permission.ExecuteHooks));

        if (!valid) {
            return 1; // SIG_VALIDATION_FAILED
        }

        // 5. Pre-fund EntryPoint if required (non-zero when no paymaster is used).
        //    Per ERC-4337: the account SHOULD pay missingAccountFunds to the EntryPoint (msg.sender).
        //    Ignore failure — the EntryPoint will verify the deposit independently.
        if (missingAccountFunds > 0) {
            assembly {
                pop(call(gas(), caller(), missingAccountFunds, 0, 0, 0, 0))
            }
        }

        // 6. Pack validationData: sigAuthorizer(0) | validUntil << 160 | validAfter(0) << 208
        //    validUntil = 0 means indefinite per ERC-4337
        uint48 validUntil = expiry >= type(uint48).max ? uint48(0) : uint48(expiry);
        return uint256(validUntil) << 160;
    }

    /// @inheritdoc ISuperVaultExecutor
    function executeFromEntryPoint(
        address strategy,
        ISuperVaultStrategy.ExecuteArgs calldata args
    )
        external
        payable
        onlyEntryPoint
        nonReentrant
    {
        // Session key was already validated in validateUserOp; refund to self (admin-sweepable)
        _executeHooksInternal(strategy, args, address(this));
        emit ExecutedFromEntryPoint(strategy);
    }

    /*//////////////////////////////////////////////////////////////
                          ADMIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc ISuperVaultExecutor
    function sweepETH(address to) external nonReentrant onlyRole(DEFAULT_ADMIN_ROLE) {
        if (to == address(0)) revert ZERO_ADDRESS();
        uint256 bal = address(this).balance;
        if (bal > 0) {
            // Use assembly to prevent return bomb attack; cap gas to accommodate multisig wallets
            bool success;
            uint256 gasLimit = ETH_TRANSFER_GAS_LIMIT;
            assembly {
                success := call(gasLimit, to, bal, 0, 0, 0, 0)
            }
            if (!success) revert ETH_TRANSFER_FAILED();
            emit ETHSwept(to, bal);
        }
    }

    /*//////////////////////////////////////////////////////////////
                            VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc ISuperVaultExecutor
    function isSessionKeyValid(address strategy, address sessionKey) external view returns (bool) {
        SessionKeyData storage data = _sessionKeys[strategy][sessionKey];
        if (data.expiry == 0 || block.timestamp > data.expiry) return false;
        if (data.generation != _strategyGeneration[strategy]) return false;
        return _getAggregator().isMainManager(data.grantedByManager, strategy);
    }

    /// @inheritdoc ISuperVaultExecutor
    function isSessionKeyValidForPermission(
        address strategy,
        address sessionKey,
        Permission permission
    )
        external
        view
        returns (bool)
    {
        SessionKeyData storage data = _sessionKeys[strategy][sessionKey];
        if (data.expiry == 0 || block.timestamp > data.expiry) return false;
        if (data.generation != _strategyGeneration[strategy]) return false;
        if ((data.permissions & _toBit(permission)) == 0) return false;
        return _getAggregator().isMainManager(data.grantedByManager, strategy);
    }

    /// @inheritdoc ISuperVaultExecutor
    function getSessionKeyPermissions(address strategy, address sessionKey) external view returns (uint8) {
        return _sessionKeys[strategy][sessionKey].permissions;
    }

    /// @inheritdoc ISuperVaultExecutor
    function getSessionKeyData(
        address strategy,
        address sessionKey
    )
        external
        view
        returns (uint256 expiry, address grantedByManager, uint88 generation, uint8 permissions)
    {
        SessionKeyData storage data = _sessionKeys[strategy][sessionKey];
        return (data.expiry, data.grantedByManager, data.generation, data.permissions);
    }

    /// @inheritdoc ISuperVaultExecutor
    function getStrategyGeneration(address strategy) external view returns (uint88) {
        return _strategyGeneration[strategy];
    }

    /*//////////////////////////////////////////////////////////////
                        INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @dev Shared logic for executeHooks: tracks ETH balance, calls strategy, refunds overpayment
    /// @param strategy The strategy to execute hooks on
    /// @param args The execution arguments
    /// @param refundRecipient The address to refund excess ETH to
    function _executeHooksInternal(
        address strategy,
        ISuperVaultStrategy.ExecuteArgs calldata args,
        address refundRecipient
    )
        internal
    {
        // Track only the caller's overpayment, not stray ETH from other sources
        uint256 balanceBefore = address(this).balance - msg.value;
        ISuperVaultStrategy(strategy).executeHooks{ value: msg.value }(args);
        uint256 refund = address(this).balance - balanceBefore;

        if (refund > 0) {
            // Use assembly to prevent return bomb attack (avoids copying returndata);
            // cap gas to prevent gas-griefing via expensive receive() functions.
            bool success;
            uint256 gasLimit = ETH_TRANSFER_GAS_LIMIT;
            assembly {
                success := call(gasLimit, refundRecipient, refund, 0, 0, 0, 0)
            }
            if (!success) revert ETH_TRANSFER_FAILED();
            emit ETHRefunded(refundRecipient, refund);
        }
    }

    /// @dev Checks session key validity and returns expiry for ERC-4337 time-bound validation
    /// @param strategy The strategy address
    /// @param sessionKey The session key address to validate
    /// @param requiredPermission The permission bit required
    /// @return valid True if the session key is valid with the required permission
    /// @return expiry The session key's expiry timestamp (0 if invalid)
    function _isSessionKeyValidForPermission(
        address strategy,
        address sessionKey,
        uint8 requiredPermission
    )
        internal
        view
        returns (bool valid, uint256 expiry)
    {
        SessionKeyData storage data = _sessionKeys[strategy][sessionKey];
        if (data.expiry == 0) return (false, 0);
        if (block.timestamp > data.expiry) return (false, 0);
        if (data.generation != _strategyGeneration[strategy]) return (false, 0);
        if ((data.permissions & requiredPermission) == 0) return (false, 0);
        if (!_getAggregator().isMainManager(data.grantedByManager, strategy)) return (false, 0);
        return (true, data.expiry);
    }

    /// @dev Converts a single Permission enum value to its bitmask bit
    function _toBit(Permission p) internal pure returns (uint8) {
        return uint8(1 << uint8(p));
    }

    /// @dev Converts a Permission[] array to a uint8 bitmask
    /// @param permissions The permissions to convert
    /// @return mask The resulting bitmask
    function _permissionsToMask(Permission[] calldata permissions) internal pure returns (uint8 mask) {
        uint256 len = permissions.length;
        if (len == 0) revert ZERO_PERMISSIONS();
        for (uint256 i; i < len; ++i) {
            mask |= _toBit(permissions[i]);
        }
    }

    /// @dev Validates that msg.sender is the primary manager of the given strategy
    /// @dev Note: this implicitly validates that `strategy` is a known strategy address —
    ///      isMainManager returns false for unknown strategies (no manager set), so the call reverts.
    /// @param strategy The strategy address to validate against
    function _validatePrimaryManager(address strategy) internal view {
        if (!_getAggregator().isMainManager(msg.sender, strategy)) {
            revert CALLER_NOT_PRIMARY_MANAGER();
        }
    }

    /// @dev Overload with pre-cached aggregator for gas-efficient batch loops
    /// @param strategy The strategy address to validate against
    /// @param aggregator The pre-cached aggregator instance
    function _validatePrimaryManager(address strategy, ISuperVaultAggregator aggregator) internal view {
        if (!aggregator.isMainManager(msg.sender, strategy)) {
            revert CALLER_NOT_PRIMARY_MANAGER();
        }
    }

    /// @dev Validates that msg.sender holds a valid session key with the required permission
    /// @dev Note: this implicitly validates strategy validity — a session key can only exist for a strategy
    ///      if a primary manager previously granted it via _validatePrimaryManager.
    /// @param strategy The strategy address to validate against
    /// @param requiredPermission The permission bit required for this function
    function _validateSessionKey(address strategy, uint8 requiredPermission) internal view {
        _validateSessionKey(strategy, _getAggregator(), requiredPermission);
    }

    /// @dev Overload with pre-cached aggregator for gas-efficient single-item operations
    /// @param strategy The strategy address to validate against
    /// @param aggregator The pre-cached aggregator instance
    /// @param requiredPermission The permission bit required for this function
    function _validateSessionKey(
        address strategy,
        ISuperVaultAggregator aggregator,
        uint8 requiredPermission
    )
        internal
        view
    {
        SessionKeyData storage data = _sessionKeys[strategy][msg.sender];
        if (data.expiry == 0) revert SESSION_KEY_NOT_AUTHORIZED();
        if (block.timestamp > data.expiry) revert SESSION_KEY_EXPIRED();
        if (data.generation != _strategyGeneration[strategy]) revert SESSION_KEY_GENERATION_MISMATCH();
        if ((data.permissions & requiredPermission) == 0) revert SESSION_KEY_PERMISSION_DENIED();
        if (!aggregator.isMainManager(data.grantedByManager, strategy)) {
            revert PRIMARY_MANAGER_CHANGED();
        }
    }

    /// @dev Grants a session key for a strategy at the current generation with specified permissions
    /// @param strategy The strategy address
    /// @param sessionKey The session key address to authorize
    /// @param expiry The expiry timestamp for the session key. Can be type(uint256).max for a key that never expires.
    /// @param permissions The permission bitmask
    function _grantSessionKey(address strategy, address sessionKey, uint256 expiry, uint8 permissions) internal {
        if (sessionKey == address(0)) revert ZERO_ADDRESS();
        if (expiry == 0) revert ZERO_EXPIRY();
        if (expiry <= block.timestamp) revert EXPIRY_IN_PAST();

        uint88 generation = _strategyGeneration[strategy];
        _sessionKeys[strategy][sessionKey] = SessionKeyData({
            expiry: expiry,
            grantedByManager: msg.sender,
            generation: generation,
            permissions: permissions
        });

        emit SessionKeyGranted(strategy, sessionKey, expiry, msg.sender, generation, permissions);
    }

    /// @dev Revokes a session key for a strategy (reverts if key was never granted)
    /// @param strategy The strategy address
    /// @param sessionKey The session key address to revoke
    function _revokeSessionKey(address strategy, address sessionKey) internal {
        if (_sessionKeys[strategy][sessionKey].expiry == 0) revert SESSION_KEY_NOT_AUTHORIZED();
        delete _sessionKeys[strategy][sessionKey];
        emit SessionKeyRevoked(strategy, sessionKey);
    }

    /// @dev Resolves the aggregator dynamically via SuperGovernor using cached registry key
    /// @return The ISuperVaultAggregator instance resolved from the registry
    function _getAggregator() internal view returns (ISuperVaultAggregator) {
        return ISuperVaultAggregator(SUPER_GOVERNOR.getAddress(SUPER_VAULT_AGGREGATOR_KEY));
    }
}

```

### ./src/SuperVault/SuperVaultStrategy.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// External
import { Initializable } from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import { Math } from "@openzeppelin/contracts/utils/math/Math.sol";
import { ReentrancyGuardUpgradeable } from "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { IERC20Metadata } from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import { IERC4626 } from "@openzeppelin/contracts/interfaces/IERC4626.sol";
import { EnumerableSet } from "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";
import { LibSort } from "solady/utils/LibSort.sol";

// Core Interfaces
import {
    ISuperHook,
    ISuperHookResult,
    ISuperHookContextAware,
    ISuperHookInspector
} from "@superform-v2-core/src/interfaces/ISuperHook.sol";

// Periphery Interfaces
import { ISuperVault } from "../interfaces/SuperVault/ISuperVault.sol";
import { HookDataDecoder } from "@superform-v2-core/src/libraries/HookDataDecoder.sol";
import { ISuperVaultStrategy } from "../interfaces/SuperVault/ISuperVaultStrategy.sol";
import { ISuperGovernor, FeeType } from "../interfaces/ISuperGovernor.sol";
import { ISuperVaultAggregator } from "../interfaces/SuperVault/ISuperVaultAggregator.sol";
import { SuperVaultAccountingLib } from "../libraries/SuperVaultAccountingLib.sol";
import { AssetMetadataLib } from "../libraries/AssetMetadataLib.sol";

/// @title SuperVaultStrategy
/// @author Superform Labs
/// @notice Strategy implementation for SuperVault that executes strategies
contract SuperVaultStrategy is ISuperVaultStrategy, Initializable, ReentrancyGuardUpgradeable {
    using LibSort for address[];

    using EnumerableSet for EnumerableSet.AddressSet;
    using SafeERC20 for IERC20;
    using Math for uint256;
    using AssetMetadataLib for address;

    /*//////////////////////////////////////////////////////////////
                                CONSTANTS
    //////////////////////////////////////////////////////////////*/
    uint256 private constant BPS_PRECISION = 10_000;
    uint256 private constant MAX_PERFORMANCE_FEE = 5100; // 51% max performance fee

    /// @dev Default redeem slippage tolerance when user hasn't set their own (0.5%)
    uint16 public constant DEFAULT_REDEEM_SLIPPAGE_BPS = 50;

    /// @dev Minimum allowed staleness threshold for PPS updates (prevents too-frequent validation)
    uint256 private constant MIN_PPS_EXPIRATION_THRESHOLD = 1 minutes;

    /// @dev Maximum allowed staleness threshold for PPS updates (prevents indefinite stale data usage)
    uint256 private constant MAX_PPS_EXPIRATION_THRESHOLD = 1 weeks;

    /// @dev Timelock period after unpause during which performance fee skimming is disabled (rug prevention)
    uint256 private constant POST_UNPAUSE_SKIM_TIMELOCK = 12 hours;

    /// @dev Timelock duration for fee config and PPS expiration threshold updates
    uint256 private constant PROPOSAL_TIMELOCK = 1 weeks;

    uint256 public PRECISION; // Slot 0: 32 bytes

    /*//////////////////////////////////////////////////////////////
                                STATE
    //////////////////////////////////////////////////////////////*/
    // Packed slot 1: saves 1 storage slot
    address private _vault; // 20 bytes
    uint8 private _vaultDecimals; // 1 byte
    uint88 private __gap1; // 11 bytes padding

    // Packed slot 2
    IERC20 private _asset; // 20 bytes (address)
    uint96 private __gap2; // 12 bytes padding

    // Global configuration

    // Fee configuration
    FeeConfig private feeConfig; // Slots 3-5 (96 bytes: 2 uint256 + 1 address)
    FeeConfig private proposedFeeConfig;
    uint256 private feeConfigEffectiveTime;

    // Core contracts
    ISuperGovernor public immutable SUPER_GOVERNOR;

    // PPS expiry threshold
    uint256 public proposedPPSExpiryThreshold;
    uint256 public ppsExpiryThresholdEffectiveTime;
    uint256 public ppsExpiration;

    // Yield source configuration - simplified mapping from source to oracle
    mapping(address source => address oracle) private yieldSources;
    EnumerableSet.AddressSet private yieldSourcesList;

    // --- Global Vault High-Water Mark (PPS-based) ---
    /// @notice High-water mark price-per-share for performance fee calculation
    /// @dev Represents the PPS at which performance fees were last collected
    ///      Scaled by PRECISION (e.g., 1e6 for USDC vaults, 1e18 for 18-decimal vaults)
    ///      Updated during skimPerformanceFee() when fees are taken, and in executeVaultFeeConfigUpdate()
    uint256 public vaultHwmPps;

    // --- Redeem Request State ---
    mapping(address controller => SuperVaultState state) private superVaultState;

    constructor(address superGovernor_) {
        if (superGovernor_ == address(0)) revert ZERO_ADDRESS();

        SUPER_GOVERNOR = ISuperGovernor(superGovernor_);
        emit SuperGovernorSet(superGovernor_);
        _disableInitializers();
    }

    /// @notice Allows the contract to receive native ETH
    /// @dev Required for hooks that may send ETH back to the strategy
    receive() external payable { }

    /*//////////////////////////////////////////////////////////////
                            INITIALIZATION
    //////////////////////////////////////////////////////////////*/
    function initialize(address vaultAddress, FeeConfig memory feeConfigData) external initializer {
        if (vaultAddress == address(0)) revert INVALID_VAULT();
        // if either fee is configured, check if recipient is address (0), if it is revert with ZERO ADDRESS
        // if both fees are 0, no need check address (it just passes the if). Recipient can be configured later
        if (
            (feeConfigData.performanceFeeBps > 0 || feeConfigData.managementFeeBps > 0)
                && feeConfigData.recipient == address(0)
        ) revert ZERO_ADDRESS();
        if (feeConfigData.performanceFeeBps > MAX_PERFORMANCE_FEE) revert INVALID_PERFORMANCE_FEE_BPS();
        if (feeConfigData.managementFeeBps > BPS_PRECISION) revert INVALID_PERFORMANCE_FEE_BPS();

        __ReentrancyGuard_init();

        _vault = vaultAddress;
        _asset = IERC20(IERC4626(vaultAddress).asset());
        _vaultDecimals = IERC20Metadata(vaultAddress).decimals();
        PRECISION = 10 ** _vaultDecimals;
        feeConfig = feeConfigData;

        ppsExpiration = 1 days;

        // Initialize HWM to 1.0 using asset decimals (same as aggregator)
        // Get asset decimals the same way aggregator does
        (bool success, uint8 assetDecimals) = address(_asset).tryGetAssetDecimals();
        if (!success) revert INVALID_ASSET();
        vaultHwmPps = 10 ** assetDecimals; // 1.0 as initial PPS (matches aggregator)

        emit Initialized(_vault);
    }

    /*//////////////////////////////////////////////////////////////
                        CORE STRATEGY OPERATIONS
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc ISuperVaultStrategy
    function handleOperations4626Deposit(address controller, uint256 assetsGross) external returns (uint256 sharesNet) {
        _requireVault();

        if (assetsGross == 0) revert INVALID_AMOUNT();
        if (controller == address(0)) revert ZERO_ADDRESS();

        ISuperVaultAggregator aggregator = _getSuperVaultAggregator();

        if (aggregator.isGlobalHooksRootVetoed()) {
            revert OPERATIONS_BLOCKED_BY_VETO();
        }

        _validateStrategyState(aggregator);

        // Fee skim in ASSETS (asset-side entry fee)
        uint256 feeBps = feeConfig.managementFeeBps;
        uint256 feeAssets = feeBps == 0 ? 0 : Math.mulDiv(assetsGross, feeBps, BPS_PRECISION, Math.Rounding.Ceil);

        uint256 assetsNet = assetsGross - feeAssets;
        if (assetsNet == 0) revert INVALID_AMOUNT();

        if (feeAssets != 0) {
            address recipient = feeConfig.recipient;
            if (recipient == address(0)) revert ZERO_ADDRESS();
            _safeTokenTransfer(address(_asset), recipient, feeAssets);
            emit ManagementFeePaid(controller, recipient, feeAssets, feeBps);
        }

        // Compute shares on NET using current PPS
        uint256 pps = getStoredPPS();
        if (pps == 0) revert INVALID_PPS();
        sharesNet = Math.mulDiv(assetsNet, PRECISION, pps, Math.Rounding.Floor);
        if (sharesNet == 0) revert INVALID_AMOUNT();

        // No HWM update needed - deposits are PPS-neutral by design

        emit DepositHandled(controller, assetsNet, sharesNet);
        return sharesNet;
    }

    /// @inheritdoc ISuperVaultStrategy
    function handleOperations4626Mint(
        address controller,
        uint256 sharesNet,
        uint256 assetsGross,
        uint256 assetsNet
    )
        external
    {
        _requireVault();

        if (sharesNet == 0) revert INVALID_AMOUNT();
        if (controller == address(0)) revert ZERO_ADDRESS();

        ISuperVaultAggregator aggregator = _getSuperVaultAggregator();

        if (aggregator.isGlobalHooksRootVetoed()) {
            revert OPERATIONS_BLOCKED_BY_VETO();
        }

        _validateStrategyState(aggregator);

        uint256 feeBps = feeConfig.managementFeeBps;
        // Transfer fee if needed
        if (feeBps != 0) {
            uint256 feeAssets = assetsGross - assetsNet;
            if (feeAssets != 0) {
                address recipient = feeConfig.recipient;
                if (recipient == address(0)) revert ZERO_ADDRESS();
                _safeTokenTransfer(address(_asset), recipient, feeAssets);
                emit ManagementFeePaid(controller, recipient, feeAssets, feeBps);
            }
        }

        // No HWM update needed - mints are PPS-neutral by design

        emit DepositHandled(controller, assetsNet, sharesNet);
    }

    /// @inheritdoc ISuperVaultStrategy
    function quoteMintAssetsGross(uint256 shares) external view returns (uint256 assetsGross, uint256 assetsNet) {
        uint256 pps = getStoredPPS();
        if (pps == 0) revert INVALID_PPS();
        assetsNet = Math.mulDiv(shares, pps, PRECISION, Math.Rounding.Ceil);
        if (assetsNet == 0) revert INVALID_AMOUNT();

        uint256 feeBps = feeConfig.managementFeeBps;
        if (feeBps == 0) return (assetsNet, assetsNet);
        if (feeBps >= BPS_PRECISION) revert INVALID_AMOUNT(); // prevents div-by-zero (100% fee)
        assetsGross = Math.mulDiv(assetsNet, BPS_PRECISION, (BPS_PRECISION - feeBps), Math.Rounding.Ceil);
        return (assetsGross, assetsNet);
    }

    /// @inheritdoc ISuperVaultStrategy
    function handleOperations7540(Operation operation, address controller, address receiver, uint256 amount) external {
        _requireVault();
        ISuperVaultAggregator aggregator = _getSuperVaultAggregator();

        if (operation == Operation.RedeemRequest) {
            _validateStrategyState(aggregator);
            _handleRequestRedeem(controller, amount); // amount = shares
        } else if (operation == Operation.ClaimCancelRedeem) {
            _handleClaimCancelRedeem(controller);
        } else if (operation == Operation.ClaimRedeem) {
            _handleClaimRedeem(controller, receiver, amount); // amount = assets
        } else if (operation == Operation.CancelRedeemRequest) {
            _handleCancelRedeemRequest(controller);
        } else {
            revert ACTION_TYPE_DISALLOWED();
        }
    }

    /*//////////////////////////////////////////////////////////////
                MANAGER EXTERNAL ACCESS FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVaultStrategy
    function executeHooks(ExecuteArgs calldata args) external payable nonReentrant {
        _isManager(msg.sender);

        uint256 hooksLength = args.hooks.length;
        if (hooksLength == 0) revert ZERO_LENGTH();
        if (args.hookCalldata.length != hooksLength) revert INVALID_ARRAY_LENGTH();
        if (args.expectedAssetsOrSharesOut.length != hooksLength) revert INVALID_ARRAY_LENGTH();
        if (args.globalProofs.length != hooksLength) revert INVALID_ARRAY_LENGTH();
        if (args.strategyProofs.length != hooksLength) revert INVALID_ARRAY_LENGTH();

        address prevHook;
        for (uint256 i; i < hooksLength; ++i) {
            address hook = args.hooks[i];
            if (!_isRegisteredHook(hook)) revert INVALID_HOOK();

            // Check if the hook was validated
            if (!_validateHook(hook, args.hookCalldata[i], args.globalProofs[i], args.strategyProofs[i])) {
                revert HOOK_VALIDATION_FAILED();
            }

            prevHook =
                _processSingleHookExecution(hook, prevHook, args.hookCalldata[i], args.expectedAssetsOrSharesOut[i]);
        }
        emit HooksExecuted(args.hooks);
    }

    /// @inheritdoc ISuperVaultStrategy
    function fulfillCancelRedeemRequests(address[] memory controllers) external nonReentrant {
        _isManager(msg.sender);

        uint256 controllersLength = controllers.length;
        if (controllersLength == 0) revert ZERO_LENGTH();

        for (uint256 i; i < controllersLength; ++i) {
            SuperVaultState storage state = superVaultState[controllers[i]];
            if (state.pendingCancelRedeemRequest) {
                state.claimableCancelRedeemRequest += state.pendingRedeemRequest;
                state.pendingRedeemRequest = 0;
                state.averageRequestPPS = 0;
                emit RedeemCancelRequestFulfilled(controllers[i], state.claimableCancelRedeemRequest);
            }
        }
    }

    /// @inheritdoc ISuperVaultStrategy
    function fulfillRedeemRequests(
        address[] calldata controllers,
        uint256[] calldata totalAssetsOut
    )
        external
        nonReentrant
    {
        _isManager(msg.sender);

        _validateStrategyState(_getSuperVaultAggregator());

        uint256 len = controllers.length;
        if (len == 0 || totalAssetsOut.length != len) revert INVALID_ARRAY_LENGTH();

        FulfillRedeemVars memory vars;
        vars.currentPPS = getStoredPPS();
        if (vars.currentPPS == 0) revert INVALID_PPS();

        // Process each controller with all validations in one loop
        for (uint256 i; i < len; ++i) {
            // Validate controllers are sorted and unique
            if (i > 0 && controllers[i] <= controllers[i - 1]) revert CONTROLLERS_NOT_SORTED_UNIQUE();

            // Load pending shares into memory and accumulate total
            uint256 pendingShares = superVaultState[controllers[i]].pendingRedeemRequest;
            vars.totalRequestedShares += pendingShares;

            // Disallow fulfillment for controllers with zero pending shares
            if (pendingShares == 0) revert ZERO_SHARE_FULFILLMENT_DISALLOWED();

            // Process fulfillment and accumulate assets
            _processExactFulfillmentBatch(controllers[i], totalAssetsOut[i], vars.currentPPS, pendingShares);
            vars.totalNetAssetsOut += totalAssetsOut[i];
        }

        // Balance check (no fees expected)
        vars.strategyBalance = _getTokenBalance(address(_asset), address(this));
        if (vars.strategyBalance < vars.totalNetAssetsOut) {
            revert INSUFFICIENT_LIQUIDITY();
        }

        // Burn shares
        ISuperVault(_vault).burnShares(vars.totalRequestedShares);

        // Transfer net assets to escrow
        if (vars.totalNetAssetsOut > 0) {
            _asset.safeTransfer(ISuperVault(_vault).escrow(), vars.totalNetAssetsOut);
        }

        emit RedeemRequestsFulfilled(controllers, vars.totalRequestedShares, vars.currentPPS);
    }

    /// @notice Skim performance fees based on per-share High Water Mark
    /// @dev Can be called by any manager when vault PPS has grown above HWM
    /// @dev Uses PPS-based HWM which eliminates redemption-related vulnerabilities
    function skimPerformanceFee() external nonReentrant {
        _isManager(msg.sender);

        ISuperVaultAggregator aggregator = _getSuperVaultAggregator();
        _validateStrategyState(aggregator);

        // Prevent skim for 12 hours after unpause
        // This timelock gives a detection window for potential abuse of fee skimming
        // post unpausing with an abnormal PPS update
        uint256 lastUnpause = aggregator.getLastUnpauseTimestamp(address(this));
        if (block.timestamp < lastUnpause + POST_UNPAUSE_SKIM_TIMELOCK) {
            revert SKIM_TIMELOCK_ACTIVE();
        }

        IERC4626 vault = IERC4626(_vault);
        uint256 totalSupplyLocal = vault.totalSupply();

        // Early return if no supply - cannot calculate PPS or collect fees
        if (totalSupplyLocal == 0) return;

        // Get current PPS from aggregator
        uint256 currentPPS = aggregator.getPPS(address(this));
        if (currentPPS == 0) revert INVALID_PPS();

        // Get the high-water mark PPS (baseline for fee calculation)
        uint256 hwmPps = vaultHwmPps;

        // Check if there's any per-share growth above HWM
        if (currentPPS <= hwmPps) {
            // No growth above HWM, no fee to collect
            return;
        }

        // Calculate PPS growth above HWM
        uint256 ppsGrowth = currentPPS - hwmPps;

        // Calculate total profit: (PPS growth) * (total shares) / PRECISION
        // This represents the total assets gained above the high-water mark
        uint256 profit = Math.mulDiv(ppsGrowth, totalSupplyLocal, PRECISION, Math.Rounding.Floor);

        // Safety check: profit must be non-zero to collect fees
        if (profit == 0) return;

        // Calculate fee as percentage of profit
        uint256 fee = Math.mulDiv(profit, feeConfig.performanceFeeBps, BPS_PRECISION, Math.Rounding.Ceil);

        // Edge case: profit exists but fee rounds to zero
        if (fee == 0) return;

        // Split fee between Superform treasury and strategy recipient
        uint256 sfFee =
            Math.mulDiv(fee, SUPER_GOVERNOR.getFee(FeeType.PERFORMANCE_FEE_SHARE), BPS_PRECISION, Math.Rounding.Floor);
        uint256 recipientFee = fee - sfFee;

        // Check if strategy has sufficient liquid assets for fee transfer
        if (_getTokenBalance(address(_asset), address(this)) < fee) revert NOT_ENOUGH_FREE_ASSETS_FEE_SKIM();

        // Transfer fees to recipients
        _safeTokenTransfer(address(_asset), SUPER_GOVERNOR.getAddress(SUPER_GOVERNOR.TREASURY()), sfFee);
        _safeTokenTransfer(address(_asset), feeConfig.recipient, recipientFee);

        emit PerformanceFeeSkimmed(fee, sfFee);

        // Calculate the new PPS after fee extraction
        // Fee extraction reduces vault assets while shares stay constant, lowering PPS
        uint256 ppsReduction = Math.mulDiv(fee, PRECISION, totalSupplyLocal, Math.Rounding.Floor);

        // Safety check: ensure reduction doesn't crash PPS to zero
        if (ppsReduction >= currentPPS) revert INVALID_PPS();

        uint256 newPPS = currentPPS - ppsReduction;

        // Safety check: new PPS must be positive
        if (newPPS == 0) revert INVALID_PPS();

        // Update HWM to the new post-fee PPS
        // This becomes the new baseline for future fee calculations
        vaultHwmPps = newPPS;

        emit HWMPPSUpdated(newPPS, currentPPS, profit, fee);

        // Update PPS in aggregator to reflect fee extraction
        aggregator.updatePPSAfterSkim(newPPS, fee);
    }

    /*//////////////////////////////////////////////////////////////
                        YIELD SOURCE MANAGEMENT
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVaultStrategy
    function manageYieldSource(address source, address oracle, YieldSourceAction actionType) external {
        _isPrimaryManager(msg.sender);
        _manageYieldSource(source, oracle, actionType);
    }

    /// @inheritdoc ISuperVaultStrategy
    function manageYieldSources(
        address[] calldata sources,
        address[] calldata oracles,
        YieldSourceAction[] calldata actionTypes
    )
        external
    {
        _isPrimaryManager(msg.sender);

        uint256 length = sources.length;
        if (length == 0) revert ZERO_LENGTH();
        if (oracles.length != length) revert INVALID_ARRAY_LENGTH();
        if (actionTypes.length != length) revert INVALID_ARRAY_LENGTH();

        for (uint256 i; i < length; ++i) {
            _manageYieldSource(sources[i], oracles[i], actionTypes[i]);
        }
    }

    /// @inheritdoc ISuperVaultStrategy
    function changeFeeRecipient(address newRecipient) external {
        if (msg.sender != address(_getSuperVaultAggregator())) revert ACCESS_DENIED();

        feeConfig.recipient = newRecipient;
        emit FeeRecipientChanged(newRecipient);
    }

    /// @inheritdoc ISuperVaultStrategy
    function proposeVaultFeeConfigUpdate(
        uint256 performanceFeeBps,
        uint256 managementFeeBps,
        address recipient
    )
        external
    {
        _isPrimaryManager(msg.sender);

        if (performanceFeeBps > MAX_PERFORMANCE_FEE) revert INVALID_PERFORMANCE_FEE_BPS();
        if (managementFeeBps > BPS_PRECISION) revert INVALID_PERFORMANCE_FEE_BPS();
        if (recipient == address(0)) revert ZERO_ADDRESS();
        proposedFeeConfig = FeeConfig({
            performanceFeeBps: performanceFeeBps, managementFeeBps: managementFeeBps, recipient: recipient
        });
        feeConfigEffectiveTime = block.timestamp + PROPOSAL_TIMELOCK;
        emit VaultFeeConfigProposed(performanceFeeBps, managementFeeBps, recipient, feeConfigEffectiveTime);
    }

    /// @inheritdoc ISuperVaultStrategy
    function executeVaultFeeConfigUpdate() external {
        _isPrimaryManager(msg.sender);

        if (block.timestamp < feeConfigEffectiveTime) revert INVALID_TIMESTAMP();
        if (proposedFeeConfig.recipient == address(0)) revert ZERO_ADDRESS();

        // Get current PPS before updating fee config
        uint256 currentPPS = getStoredPPS();
        uint256 oldHwmPps = vaultHwmPps;

        // Update fee config
        feeConfig = proposedFeeConfig;
        delete proposedFeeConfig;
        feeConfigEffectiveTime = 0;

        // Reset HWM PPS to current PPS to avoid incorrect fee calculations with new fee structure
        vaultHwmPps = currentPPS;

        emit VaultFeeConfigUpdated(feeConfig.performanceFeeBps, feeConfig.managementFeeBps, feeConfig.recipient);
        emit HWMPPSUpdated(currentPPS, oldHwmPps, 0, 0);
    }

    /// @inheritdoc ISuperVaultStrategy
    function resetHighWaterMark(uint256 newHwmPps) external {
        if (msg.sender != address(_getSuperVaultAggregator())) revert ACCESS_DENIED();

        if (newHwmPps == 0) revert INVALID_PPS();

        vaultHwmPps = newHwmPps;

        emit HighWaterMarkReset(newHwmPps);
    }

    /// @inheritdoc ISuperVaultStrategy
    function managePPSExpiration(PPSExpirationAction action, uint256 staleness_) external {
        if (action == PPSExpirationAction.Propose) {
            _proposePPSExpiration(staleness_);
        } else if (action == PPSExpirationAction.Execute) {
            _updatePPSExpiration();
        } else if (action == PPSExpirationAction.Cancel) {
            _cancelPPSExpirationProposalUpdate();
        }
    }

    /*//////////////////////////////////////////////////////////////
                        USER OPERATIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVaultStrategy
    function setRedeemSlippage(uint16 slippageBps) external {
        if (slippageBps > BPS_PRECISION) revert INVALID_REDEEM_SLIPPAGE_BPS();

        superVaultState[msg.sender].redeemSlippageBps = slippageBps;

        emit RedeemSlippageSet(msg.sender, slippageBps);
    }

    /*//////////////////////////////////////////////////////////////
                            VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperVaultStrategy
    function getVaultInfo() external view returns (address vault, address asset, uint8 vaultDecimals) {
        vault = _vault;
        asset = address(_asset);
        vaultDecimals = _vaultDecimals;
    }

    /// @inheritdoc ISuperVaultStrategy
    function getConfigInfo() external view returns (FeeConfig memory feeConfig_) {
        feeConfig_ = feeConfig;
    }

    /// @inheritdoc ISuperVaultStrategy
    function getStoredPPS() public view returns (uint256) {
        return _getSuperVaultAggregator().getPPS(address(this));
    }

    /// @inheritdoc ISuperVaultStrategy
    function getSuperVaultState(address controller) external view returns (SuperVaultState memory state) {
        return superVaultState[controller];
    }

    /// @inheritdoc ISuperVaultStrategy
    function getYieldSource(address source) external view returns (YieldSource memory) {
        return YieldSource({ oracle: yieldSources[source] });
    }

    /// @inheritdoc ISuperVaultStrategy
    function getYieldSourcesList() external view returns (YieldSourceInfo[] memory) {
        uint256 length = yieldSourcesList.length();
        YieldSourceInfo[] memory sourcesInfo = new YieldSourceInfo[](length);

        for (uint256 i; i < length; ++i) {
            address sourceAddress = yieldSourcesList.at(i);
            address oracle = yieldSources[sourceAddress];

            sourcesInfo[i] = YieldSourceInfo({ sourceAddress: sourceAddress, oracle: oracle });
        }

        return sourcesInfo;
    }

    /// @inheritdoc ISuperVaultStrategy
    function getYieldSources() external view returns (address[] memory) {
        return yieldSourcesList.values();
    }

    /// @inheritdoc ISuperVaultStrategy
    function getYieldSourcesCount() external view returns (uint256) {
        return yieldSourcesList.length();
    }

    /// @notice Get the current unrealized profit above the High Water Mark
    /// @return profit Current profit above High Water Mark (in assets), 0 if no profit
    /// @dev Calculates based on PPS growth: (currentPPS - hwmPPS) * totalSupply / PRECISION
    function vaultUnrealizedProfit() external view returns (uint256) {
        IERC4626 vault = IERC4626(_vault);
        uint256 totalSupplyLocal = vault.totalSupply();

        // No profit if no shares exist
        if (totalSupplyLocal == 0) return 0;

        uint256 currentPPS = _getSuperVaultAggregator().getPPS(address(this));

        // No profit if current PPS is at or below HWM
        if (currentPPS <= vaultHwmPps) return 0;

        // Calculate profit as: (PPS growth) * (shares) / PRECISION
        uint256 ppsGrowth = currentPPS - vaultHwmPps;
        return Math.mulDiv(ppsGrowth, totalSupplyLocal, PRECISION, Math.Rounding.Floor);
    }

    /// @inheritdoc ISuperVaultStrategy
    function containsYieldSource(address source) external view returns (bool) {
        return yieldSourcesList.contains(source);
    }

    /// @inheritdoc ISuperVaultStrategy
    function pendingRedeemRequest(address controller) external view returns (uint256 pendingShares) {
        return superVaultState[controller].pendingRedeemRequest;
    }

    /// @inheritdoc ISuperVaultStrategy
    function claimableWithdraw(address controller) external view returns (uint256 claimableAssets) {
        return superVaultState[controller].maxWithdraw;
    }

    /// @inheritdoc ISuperVaultStrategy
    function pendingCancelRedeemRequest(address controller) external view returns (bool) {
        return superVaultState[controller].pendingCancelRedeemRequest;
    }

    /// @inheritdoc ISuperVaultStrategy
    function claimableCancelRedeemRequest(address controller) external view returns (uint256 claimableShares) {
        if (!superVaultState[controller].pendingCancelRedeemRequest) return 0;
        return superVaultState[controller].claimableCancelRedeemRequest;
    }

    /// @inheritdoc ISuperVaultStrategy
    function getAverageWithdrawPrice(address controller) external view returns (uint256 averageWithdrawPrice) {
        return superVaultState[controller].averageWithdrawPrice;
    }

    /// @inheritdoc ISuperVaultStrategy
    function previewExactRedeem(address controller)
        external
        view
        returns (uint256 shares, uint256 theoreticalAssets, uint256 minAssets)
    {
        SuperVaultState memory state = superVaultState[controller];
        shares = state.pendingRedeemRequest;

        if (shares == 0) return (0, 0, 0);

        uint256 pps = getStoredPPS();
        theoreticalAssets = shares.mulDiv(pps, PRECISION, Math.Rounding.Floor);

        uint16 slippageBps = state.redeemSlippageBps > 0 ? state.redeemSlippageBps : DEFAULT_REDEEM_SLIPPAGE_BPS;

        minAssets = SuperVaultAccountingLib.computeMinNetOut(shares, state.averageRequestPPS, slippageBps, PRECISION);

        return (shares, theoreticalAssets, minAssets);
    }

    /// @inheritdoc ISuperVaultStrategy
    function previewExactRedeemBatch(address[] calldata controllers)
        external
        view
        returns (uint256 totalTheoAssets, uint256[] memory individualAssets)
    {
        if (controllers.length == 0) revert ZERO_LENGTH();

        individualAssets = new uint256[](controllers.length);
        totalTheoAssets = 0;

        for (uint256 i = 0; i < controllers.length; i++) {
            // Get theoretical assets for this controller
            (, uint256 theoreticalAssets,) = this.previewExactRedeem(controllers[i]);
            individualAssets[i] = theoreticalAssets;
            totalTheoAssets += theoreticalAssets;
        }

        return (totalTheoAssets, individualAssets);
    }

    /*//////////////////////////////////////////////////////////////
                        INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Process a single hook execution
    /// @param hook Hook address
    /// @param prevHook Previous hook address
    /// @param hookCalldata Hook calldata
    /// @param expectedAssetsOrSharesOut Expected assets or shares output
    /// @return processedHook Processed hook address
    function _processSingleHookExecution(
        address hook,
        address prevHook,
        bytes memory hookCalldata,
        uint256 expectedAssetsOrSharesOut
    )
        internal
        returns (address)
    {
        ExecutionVars memory vars;
        vars.hookContract = ISuperHook(hook);

        vars.targetedYieldSource = HookDataDecoder.extractYieldSource(hookCalldata);

        // Bool flagging if the hook uses the previous hook's outAmount
        // No slippage checks performed here as they have already been performed in the previous hook execution
        bool usePrevHookAmount = _decodeHookUsePrevHookAmount(hook, hookCalldata);

        ISuperHook(address(vars.hookContract)).setExecutionContext(address(this));
        vars.executions = vars.hookContract.build(prevHook, address(this), hookCalldata);
        for (uint256 j; j < vars.executions.length; ++j) {
            // Block hooks from calling the SuperVaultAggregator directly
            address aggregatorAddr = address(_getSuperVaultAggregator());
            if (vars.executions[j].target == aggregatorAddr) revert OPERATION_FAILED();
            (vars.success,) =
                vars.executions[j].target.call{ value: vars.executions[j].value }(vars.executions[j].callData);
            if (!vars.success) revert OPERATION_FAILED();
        }
        ISuperHook(address(vars.hookContract)).resetExecutionState(address(this));

        uint256 actualOutput = ISuperHookResult(hook).getOutAmount(address(this));

        // this is not to protect the user but rather a honest manager from doing a mistake
        if (actualOutput < expectedAssetsOrSharesOut) {
            revert MINIMUM_OUTPUT_AMOUNT_ASSETS_NOT_MET();
        }

        emit HookExecuted(hook, prevHook, vars.targetedYieldSource, usePrevHookAmount, hookCalldata);

        return hook;
    }

    /*//////////////////////////////////////////////////////////////
                    INTERNAL REDEMPTION PROCESSING
    //////////////////////////////////////////////////////////////*/

    /// @notice Process exact fulfillment for batch processing
    /// @dev Handles all accounting updates for fulfilled redemption:
    ///      1. Validates slippage bounds (minAssets <= actual <= theoretical)
    ///      2. Updates weighted average withdraw price across multiple fulfillments
    ///      3. Clears pending state and makes assets claimable
    ///      4. Resets cancellation flags
    /// @dev SECURITY: Bounds validation ensures manager cannot underfill/overfill
    /// @dev ACCOUNTING: Average withdraw price uses weighted formula to track historical execution prices
    /// @param controller Controller address
    /// @param totalAssetsOut Total assets available for this controller (from executeHooks)
    /// @param currentPPS Current price per share
    /// @param pendingShares Pending shares for this controller (passed to avoid re-reading from storage)
    function _processExactFulfillmentBatch(
        address controller,
        uint256 totalAssetsOut,
        uint256 currentPPS,
        uint256 pendingShares
    )
        internal
    {
        SuperVaultState storage state = superVaultState[controller];

        // Slippage validation
        uint16 slippageBps = state.redeemSlippageBps > 0 ? state.redeemSlippageBps : DEFAULT_REDEEM_SLIPPAGE_BPS;

        uint256 theoreticalAssets = pendingShares.mulDiv(currentPPS, PRECISION, Math.Rounding.Floor);

        uint256 minAssetsOut =
            SuperVaultAccountingLib.computeMinNetOut(pendingShares, state.averageRequestPPS, slippageBps, PRECISION);

        // Bounds check: totalAssetsOut must be between minAssetsOut and theoreticalAssets
        if (totalAssetsOut < minAssetsOut || totalAssetsOut > theoreticalAssets) {
            revert BOUNDS_EXCEEDED(minAssetsOut, theoreticalAssets, totalAssetsOut);
        }

        // Update average withdraw price (use actual assets received)
        state.averageWithdrawPrice = SuperVaultAccountingLib.calculateAverageWithdrawPrice(
            state.maxWithdraw, state.averageWithdrawPrice, pendingShares, totalAssetsOut, PRECISION
        );

        // Reset state
        state.pendingRedeemRequest = 0;
        state.maxWithdraw += totalAssetsOut;
        state.averageRequestPPS = 0;
        state.pendingCancelRedeemRequest = false;
        state.claimableCancelRedeemRequest = 0;

        emit RedeemClaimable(controller, totalAssetsOut, pendingShares, state.averageWithdrawPrice);
    }

    /*//////////////////////////////////////////////////////////////
                    INTERNAL HELPER FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Internal function to get the SuperVaultAggregator
    /// @return The SuperVaultAggregator
    function _getSuperVaultAggregator() internal view returns (ISuperVaultAggregator) {
        address aggregatorAddress = SUPER_GOVERNOR.getAddress(SUPER_GOVERNOR.SUPER_VAULT_AGGREGATOR());

        return ISuperVaultAggregator(aggregatorAddress);
    }

    /// @notice Internal function to check if a manager is authorized
    /// @param manager_ The manager to check
    function _isManager(address manager_) internal view {
        if (!_getSuperVaultAggregator().isAnyManager(manager_, address(this))) {
            revert MANAGER_NOT_AUTHORIZED();
        }
    }

    /// @notice Internal function to check if a manager is the primary manager
    /// @param manager_ The manager to check
    function _isPrimaryManager(address manager_) internal view {
        if (!_getSuperVaultAggregator().isMainManager(manager_, address(this))) {
            revert MANAGER_NOT_AUTHORIZED();
        }
    }

    /// @notice Internal function to manage a yield source
    /// @param source Address of the yield source
    /// @param oracle Address of the oracle
    /// @param actionType Type of action (see YieldSourceAction enum)
    function _manageYieldSource(address source, address oracle, YieldSourceAction actionType) internal {
        if (actionType == YieldSourceAction.Add) {
            _addYieldSource(source, oracle);
        } else if (actionType == YieldSourceAction.UpdateOracle) {
            _updateYieldSourceOracle(source, oracle);
        } else if (actionType == YieldSourceAction.Remove) {
            _removeYieldSource(source);
        }
    }

    /// @notice Internal function to add a yield source
    /// @param source Address of the yield source
    /// @param oracle Address of the oracle
    function _addYieldSource(address source, address oracle) internal {
        if (source == address(0) || oracle == address(0)) revert ZERO_ADDRESS();
        if (yieldSources[source] != address(0)) revert YIELD_SOURCE_ALREADY_EXISTS();
        yieldSources[source] = oracle;
        if (!yieldSourcesList.add(source)) revert YIELD_SOURCE_ALREADY_EXISTS();

        emit YieldSourceAdded(source, oracle);
    }

    /// @notice Internal function to update a yield source's oracle
    /// @param source Address of the yield source
    /// @param oracle Address of the oracle
    function _updateYieldSourceOracle(address source, address oracle) internal {
        if (oracle == address(0)) revert ZERO_ADDRESS();
        address oldOracle = yieldSources[source];
        if (oldOracle == address(0)) revert YIELD_SOURCE_NOT_FOUND();
        yieldSources[source] = oracle;

        emit YieldSourceOracleUpdated(source, oldOracle, oracle);
    }

    /// @notice Internal function to remove a yield source
    /// @param source Address of the yield source
    function _removeYieldSource(address source) internal {
        if (yieldSources[source] == address(0)) revert YIELD_SOURCE_NOT_FOUND();

        // Remove from mapping
        delete yieldSources[source];

        // Remove from EnumerableSet
        if (!yieldSourcesList.remove(source)) revert YIELD_SOURCE_NOT_FOUND();

        emit YieldSourceRemoved(source);
    }

    /// @notice Internal function to propose a PPS expiry threshold
    /// @param _threshold The new PPS expiry threshold
    function _proposePPSExpiration(uint256 _threshold) internal {
        _isPrimaryManager(msg.sender);

        if (_threshold < MIN_PPS_EXPIRATION_THRESHOLD || _threshold > MAX_PPS_EXPIRATION_THRESHOLD) {
            revert INVALID_PPS_EXPIRY_THRESHOLD();
        }

        uint256 currentProposedThreshold = proposedPPSExpiryThreshold;
        proposedPPSExpiryThreshold = _threshold;
        ppsExpiryThresholdEffectiveTime = block.timestamp + PROPOSAL_TIMELOCK;

        emit PPSExpirationProposed(currentProposedThreshold, _threshold, ppsExpiryThresholdEffectiveTime);
    }

    /// @notice Internal function to perform a PPS expiry threshold
    function _updatePPSExpiration() internal {
        _isPrimaryManager(msg.sender);

        // Must have a valid proposal
        if (block.timestamp < ppsExpiryThresholdEffectiveTime) revert INVALID_TIMESTAMP();

        if (proposedPPSExpiryThreshold == 0) revert INVALID_PPS_EXPIRY_THRESHOLD();

        uint256 _proposed = proposedPPSExpiryThreshold;
        ppsExpiration = _proposed;
        ppsExpiryThresholdEffectiveTime = 0;
        proposedPPSExpiryThreshold = 0;

        emit PPSExpiryThresholdUpdated(_proposed);
    }

    /// @notice Internal function to cancel a PPS expiry threshold proposal
    function _cancelPPSExpirationProposalUpdate() internal {
        _isPrimaryManager(msg.sender);

        if (ppsExpiryThresholdEffectiveTime == 0) revert NO_PROPOSAL();

        proposedPPSExpiryThreshold = 0;
        ppsExpiryThresholdEffectiveTime = 0;

        emit PPSExpiryThresholdProposalCanceled();
    }

    /// @notice Internal function to check if a hook is registered
    /// @param hook Address of the hook
    /// @return True if the hook is registered, false otherwise
    function _isRegisteredHook(address hook) private view returns (bool) {
        return SUPER_GOVERNOR.isHookRegistered(hook);
    }

    /// @notice Internal function to decode a hook's use previous hook amount
    /// @param hook Address of the hook
    /// @param hookCalldata Call data for the hook
    /// @return True if the hook should use the previous hook amount, false otherwise
    function _decodeHookUsePrevHookAmount(address hook, bytes memory hookCalldata) private pure returns (bool) {
        try ISuperHookContextAware(hook).decodeUsePrevHookAmount(hookCalldata) returns (bool usePrevHookAmount) {
            return usePrevHookAmount;
        } catch {
            return false;
        }
    }

    /// @notice Internal function to handle a redeem
    /// @param controller Address of the controller
    /// @param shares Amount of shares
    function _handleRequestRedeem(address controller, uint256 shares) private {
        if (shares == 0) revert INVALID_AMOUNT();
        if (controller == address(0)) revert ZERO_ADDRESS();
        SuperVaultState storage state = superVaultState[controller];

        // Get current PPS from aggregator to use as baseline for slippage protection
        uint256 currentPPS = getStoredPPS();
        if (currentPPS == 0) revert INVALID_PPS();

        // Calculate weighted average of PPS if there's an existing request
        if (state.pendingRedeemRequest > 0) {
            // Incremental request: Calculate weighted average PPS
            // This protects users from PPS manipulation between multiple requests
            // Formula: avgPPS = (oldShares * oldPPS + newShares * newPPS) / totalShares
            uint256 existingSharesInRequest = state.pendingRedeemRequest;
            uint256 newTotalSharesInRequest = existingSharesInRequest + shares;

            // Weighted average ensures fair pricing across multiple request timestamps
            state.averageRequestPPS =
                ((existingSharesInRequest * state.averageRequestPPS) + (shares * currentPPS)) / newTotalSharesInRequest;

            state.pendingRedeemRequest = newTotalSharesInRequest;
        } else {
            // First request: Initialize with current PPS as baseline for slippage protection
            state.pendingRedeemRequest = shares;
            state.averageRequestPPS = currentPPS;
        }

        emit RedeemRequestPlaced(controller, controller, shares);
    }

    /// @notice Internal function to handle a redeem cancellation request
    /// @param controller Address of the controller
    function _handleCancelRedeemRequest(address controller) private {
        if (controller == address(0)) revert ZERO_ADDRESS();
        SuperVaultState storage state = superVaultState[controller];
        if (state.pendingRedeemRequest == 0) revert REQUEST_NOT_FOUND();
        if (state.pendingCancelRedeemRequest) revert CANCELLATION_REDEEM_REQUEST_PENDING();

        state.pendingCancelRedeemRequest = true;
        emit RedeemCancelRequestPlaced(controller);
    }

    /// @notice Internal function to handle a claim redeem cancellation
    /// @param controller Address of the controller
    function _handleClaimCancelRedeem(address controller) private {
        if (controller == address(0)) revert ZERO_ADDRESS();
        SuperVaultState storage state = superVaultState[controller];
        uint256 pendingShares = state.claimableCancelRedeemRequest;
        if (pendingShares == 0) revert REQUEST_NOT_FOUND();

        if (!state.pendingCancelRedeemRequest) revert CANCELLATION_REDEEM_REQUEST_PENDING();

        // Clear pending request metadata
        state.pendingCancelRedeemRequest = false;
        state.claimableCancelRedeemRequest = 0;
        emit RedeemRequestCanceled(controller, pendingShares);
    }

    /// @notice Internal function to handle a redeem claim
    /// @dev Only updates state. Vault is responsible for calling Escrow.returnAssets() after this returns.
    ///      Callers (SuperVault.withdraw/redeem) already validate assetsToClaim <= state.maxWithdraw.
    /// @param controller Address of the controller
    /// @param receiver Address of the receiver (used for event only)
    /// @param assetsToClaim Amount of assets to claim
    function _handleClaimRedeem(address controller, address receiver, uint256 assetsToClaim) private {
        if (assetsToClaim == 0) revert INVALID_AMOUNT();
        if (controller == address(0)) revert ZERO_ADDRESS();
        SuperVaultState storage state = superVaultState[controller];
        state.maxWithdraw -= assetsToClaim;
        emit RedeemRequestClaimed(receiver, controller, assetsToClaim, 0);
    }

    /// @notice Internal function to safely transfer tokens
    /// @param token Address of the token
    /// @param recipient Address to receive the tokens
    /// @param amount Amount of tokens to transfer
    function _safeTokenTransfer(address token, address recipient, uint256 amount) private {
        if (amount > 0) IERC20(token).safeTransfer(recipient, amount);
    }

    /// @notice Internal function to get the token balance of an account
    /// @param token Address of the token
    /// @param account Address of the account
    /// @return Token balance of the account
    function _getTokenBalance(address token, address account) private view returns (uint256) {
        return IERC20(token).balanceOf(account);
    }

    /// @notice Internal function to check if the caller is the vault
    /// @dev This is used to prevent unauthorized access to certain functions
    function _requireVault() internal view {
        if (msg.sender != _vault) revert ACCESS_DENIED();
    }

    /// @notice Checks if the strategy is currently paused
    /// @dev This calls SuperVaultAggregator.isStrategyPaused to determine pause status
    /// @return True if the strategy is paused, false otherwise
    function _isPaused(ISuperVaultAggregator aggregator) internal view returns (bool) {
        return aggregator.isStrategyPaused(address(this));
    }

    /// @notice Checks if the PPS is stale
    /// @dev This calls SuperVaultAggregator.isPPSStale to determine stale status
    /// @return True if the PPS is stale, false otherwise
    function _isPPSStale(ISuperVaultAggregator aggregator) internal view returns (bool) {
        return aggregator.isPPSStale(address(this));
    }

    /// @notice Checks if the PPS is not updated
    /// @dev This checks if the PPS has not been updated since the `ppsExpiration` time
    /// @param aggregator The SuperVaultAggregator contract
    /// @return True if the PPS is not updated, false otherwise
    function _isPPSNotUpdated(ISuperVaultAggregator aggregator) internal view returns (bool) {
        // The `ppsExpiration` serves a different purpose:
        //       if the oracle network stops pushing updates for some reasons (e.g. quite some nodes go down and the
        // quorum is never reached)
        //       then the onchain PPS gets never updated and eventually it should not be used anymore, which is what the
        // `ppsExpiration` logic controls
        uint256 lastPPSUpdateTimestamp = aggregator.getLastUpdateTimestamp(address(this));
        return block.timestamp - lastPPSUpdateTimestamp > ppsExpiration;
    }

    /// @notice Validates full pps state by checking pause, stale, and PPS update status
    /// @dev Used for operations that require current PPS for calculations:
    ///      - handleOperations4626Deposit: Needs PPS to calculate shares from assets
    ///      - handleOperations4626Mint: Needs PPS to validate asset requirements
    ///      - fulfillRedeemRequests: Needs current PPS to calculate assets from shares
    /// @param aggregator The SuperVaultAggregator contract
    function _validateStrategyState(ISuperVaultAggregator aggregator) internal view {
        if (_isPaused(aggregator)) revert STRATEGY_PAUSED();
        if (_isPPSStale(aggregator)) revert STALE_PPS();
        if (_isPPSNotUpdated(aggregator)) revert PPS_EXPIRED();
    }

    /// @notice Validates a hook using the Merkle root system
    /// @param hook Address of the hook to validate
    /// @param hookCalldata Calldata to be passed to the hook
    /// @param globalProof Merkle proof for the global root
    /// @param strategyProof Merkle proof for the strategy-specific root
    /// @return isValid True if the hook is valid, false otherwise
    function _validateHook(
        address hook,
        bytes memory hookCalldata,
        bytes32[] memory globalProof,
        bytes32[] memory strategyProof
    )
        internal
        view
        returns (bool)
    {
        return _getSuperVaultAggregator()
            .validateHook(
                address(this),
                ISuperVaultAggregator.ValidateHookArgs({
                    hookAddress: hook,
                    hookArgs: ISuperHookInspector(hook).inspect(hookCalldata),
                    globalProof: globalProof,
                    strategyProof: strategyProof
                })
            );
    }
}

```

### ./src/UP/Up.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { ERC20 } from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import { ERC20Permit } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";
import { Ownable2Step } from "@openzeppelin/contracts/access/Ownable2Step.sol";

/**
 * @title Up
 * @author Superform Foundation
 */
contract Up is ERC20, ERC20Permit, Ownable2Step {
    uint256 public constant INITIAL_SUPPLY = 1_000_000_000 * 10 ** 18;
    uint256 public constant MINT_CAP_BPS = 200; // 2%
    uint256 public constant DAYS_PER_YEAR = 365 days;
    uint256 public constant INITIAL_MINT_LOCK = 3 * 365 days; // 3 years

    uint256 public lastMintTimestamp;
    uint256 public immutable INITIAL_MINT_TIMESTAMP;

    event TokensMinted(address indexed to, uint256 amount);

    error MintingTooEarly();
    error MintAmountTooHigh();
    error InitialLockPeriodNotOver();

    constructor(address initialOwner) ERC20("Superform", "UP") ERC20Permit("Superform") Ownable(initialOwner) {
        _mint(initialOwner, INITIAL_SUPPLY);
        lastMintTimestamp = block.timestamp;
        INITIAL_MINT_TIMESTAMP = block.timestamp;
    }

    /**
     * @dev Allows owner to mint new tokens once per year after 3 years, up to 2% of total supply
     * @param to Address to mint tokens to
     * @param amount Amount of tokens to mint
     */
    function mint(address to, uint256 amount) external onlyOwner {
        // Check if 3 years have passed since initial mint
        if (block.timestamp < INITIAL_MINT_TIMESTAMP + INITIAL_MINT_LOCK) {
            revert InitialLockPeriodNotOver();
        }

        // Check if enough time has passed since last mint
        if (block.timestamp < lastMintTimestamp + DAYS_PER_YEAR) {
            revert MintingTooEarly();
        }

        // Calculate maximum mint amount (2% of total supply)
        uint256 maxMintAmount = (totalSupply() * MINT_CAP_BPS) / 10_000;
        if (amount > maxMintAmount) {
            revert MintAmountTooHigh();
        }

        lastMintTimestamp = block.timestamp;
        _mint(to, amount);
        emit TokensMinted(to, amount);
    }
}

```

### ./src/UP/UpOFT.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";
import { OFT } from "@layerzerolabs/oft-evm/contracts/OFT.sol";

/**
 * @title UpOFT
 * @author Superform Foundation
 * @notice Native OFT representation of the UP token on non-Ethereum chains.
 * @dev Mints UP tokens when bridging in, burns when bridging out.
 *      Deploy this on chains (e.g., Base) where UP is not natively deployed.
 */
contract UpOFT is OFT {
    error NATIVE_TRANSFER_FAILED();
    error ADDRESS_NOT_VALID();

    /**
     * @notice Initializes the OFT with the LayerZero endpoint.
     * @param _lzEndpoint The LayerZero v2 endpoint address for this chain
     * @param _delegate The delegate capable of making OApp configurations (typically the owner)
     */
    constructor(
        address _lzEndpoint,
        address _delegate
    ) OFT("Superform", "UP", _lzEndpoint, _delegate) Ownable(_delegate) {

        if (_lzEndpoint == address(0) || _lzEndpoint.code.length == 0) {
            revert ADDRESS_NOT_VALID();
        }
     }

    function sweepNative(address payable to) external onlyOwner {
        (bool s, ) = to.call{value: address(this).balance}("");
        if(!s) revert NATIVE_TRANSFER_FAILED();
    }
}

```

### ./src/UP/UpOFTAdapter.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";
import { OFTAdapter } from "@layerzerolabs/oft-evm/contracts/OFTAdapter.sol";

/**
 * @title UpOFTAdapter
 * @author Superform Foundation
 * @notice OFT Adapter for the UP token on Ethereum mainnet.
 * @dev Locks UP tokens on Ethereum when bridging out, unlocks when bridging in.
 *      Deploy this ONLY on Ethereum where the canonical UP token exists.
 */
contract UpOFTAdapter is OFTAdapter {
    address public constant UP_TOKEN = 0x1D926bbE67425C9F507b9A0E8030eEdc7880BF33;

    error NATIVE_TRANSFER_FAILED();
    error UP_TOKEN_NOT_VALID();
    error ADDRESS_NOT_VALID();

    /**
     * @notice Initializes the OFT Adapter with the UP token address and LayerZero endpoint.
     * @param _token The address of the existing UP token (0x1D926bbE67425C9F507b9A0E8030eEdc7880BF33 on Ethereum mainnet)
     * @param _lzEndpoint The LayerZero v2 endpoint address
     * @param _delegate The delegate capable of making OApp configurations (typically the owner)
     */
    constructor(
        address _token,
        address _lzEndpoint,
        address _delegate
    ) OFTAdapter(_token, _lzEndpoint, _delegate) Ownable(_delegate) { 
        // Enforce canonical UP token on Ethereum mainnet to prevent misconfiguration
        if (block.chainid == 1 && _token != UP_TOKEN) {
            revert UP_TOKEN_NOT_VALID();
        }

        if (_lzEndpoint == address(0) || _lzEndpoint.code.length == 0) {
            revert ADDRESS_NOT_VALID();
        }
    }

    function sweepNative(address payable to) external onlyOwner {
        (bool s, ) = to.call{value: address(this).balance}("");
        if(!s) revert NATIVE_TRANSFER_FAILED();
    }
}

```

### ./src/ValidatorBonding.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { AccessControl } from "@openzeppelin/contracts/access/AccessControl.sol";
import { ReentrancyGuard } from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import { EnumerableSet } from "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";
import { Math } from "@openzeppelin/contracts/utils/math/Math.sol";
import { SafeCast } from "@openzeppelin/contracts/utils/math/SafeCast.sol";
import { IValidatorBonding } from "./interfaces/IValidatorBonding.sol";

/// @title ValidatorBonding
/// @author Superform Labs
/// @notice Standalone sUP bonding module for Superform validators (Base only)
/// @dev Non-upgradeable. Operator/beneficiary separation supports Foundation loans.
///      sUP is the share token of a SuperVault whose asset is UP. ReentrancyGuard is defense-in-depth.
///
///      ROLE ARCHITECTURE:
///        - DEFAULT_ADMIN_ROLE: Expected to be a multisig (SUPER_GOVERNOR_ADDRESS). Controls role grants
///          and proposeParameterTimelock(). parameterTimelock changes are subject to the current timelock
///          duration before taking effect.
///        - GOVERNOR_ROLE: Held by the governance address. Has authority over both slashing (slash())
///          and parameter proposals (proposeMinimumBond, proposeUnbondingPeriod). slash() accepts any
///          non-zero recipient by design to allow flexible slashing destinations (treasury, insurance
///          fund, burn address). If role separation is desired in the future, GOVERNOR_ROLE can be
///          split into SLASHER_ROLE and PROPOSER_ROLE without contract redeployment via admin role grants.
///
///      OPERATIONAL COUPLING:
///        ValidatorBonding and SuperGovernor are deliberately decoupled on-chain. An operator can be
///        bonded here but not in the SuperGovernor validator set, and vice versa. Slashing should be
///        a multi-step Safe multicall: (1) slash in ValidatorBonding, (2) remove from SuperGovernor
///        validator config via setValidatorConfig(). Off-chain tooling monitors for mismatches between
///        the bonded set (getActiveOperators()) and the validator config.
contract ValidatorBonding is IValidatorBonding, AccessControl, ReentrancyGuard {
    using SafeERC20 for IERC20;
    using EnumerableSet for EnumerableSet.AddressSet;

    /*//////////////////////////////////////////////////////////////
                                CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc IValidatorBonding
    bytes32 public constant GOVERNOR_ROLE = keccak256("GOVERNOR_ROLE");

    /// @inheritdoc IValidatorBonding
    uint256 public constant MAX_MINIMUM_BOND = 100_000_000e18;
    /// @inheritdoc IValidatorBonding
    uint256 public constant MIN_MINIMUM_BOND = 1e18;
    /// @inheritdoc IValidatorBonding
    uint256 public constant MAX_UNBONDING_PERIOD = 365 days;
    /// @inheritdoc IValidatorBonding
    uint256 public constant MIN_UNBONDING_PERIOD = 1 days;

    /// @inheritdoc IValidatorBonding
    uint256 public constant DEFAULT_PARAMETER_TIMELOCK = 2 days;
    /// @inheritdoc IValidatorBonding
    uint256 public constant MIN_PARAMETER_TIMELOCK = 1 days;
    /// @inheritdoc IValidatorBonding
    uint256 public constant MAX_PARAMETER_TIMELOCK = 30 days;

    /// @inheritdoc IValidatorBonding
    bytes32 public constant MINIMUM_BOND_KEY = keccak256("minimumBond");
    /// @inheritdoc IValidatorBonding
    bytes32 public constant UNBONDING_PERIOD_KEY = keccak256("unbondingPeriod");
    /// @inheritdoc IValidatorBonding
    bytes32 public constant PARAMETER_TIMELOCK_KEY = keccak256("parameterTimelock");

    /*//////////////////////////////////////////////////////////////
                               IMMUTABLES
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc IValidatorBonding
    IERC20 public immutable SUP_TOKEN;

    /*//////////////////////////////////////////////////////////////
                                 STORAGE
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc IValidatorBonding
    uint256 public minimumBond;
    /// @inheritdoc IValidatorBonding
    uint256 public unbondingPeriod;
    /// @inheritdoc IValidatorBonding
    uint256 public parameterTimelock;

    mapping(address operator => BondRecord) private _bonds;
    EnumerableSet.AddressSet private _operators;

    /// @dev Pre-committed approval for each operator (for bondFor)
    mapping(address operator => BondForApproval) private _bondForApprovals;

    /// @dev Pending parameter changes: key => (value, effectiveTime)
    mapping(bytes32 key => uint256 value) private _pendingValues;
    mapping(bytes32 key => uint256 effectiveTime) private _pendingEffectiveTimes;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    constructor(
        address supToken_,
        uint256 minimumBond_,
        uint256 unbondingPeriod_,
        address admin_,
        address governor_
    ) {
        if (supToken_ == address(0) || admin_ == address(0) || governor_ == address(0)) {
            revert INVALID_ADDRESS();
        }
        if (minimumBond_ < MIN_MINIMUM_BOND || minimumBond_ > MAX_MINIMUM_BOND) {
            revert INVALID_MINIMUM_BOND();
        }
        if (unbondingPeriod_ < MIN_UNBONDING_PERIOD || unbondingPeriod_ > MAX_UNBONDING_PERIOD) {
            revert INVALID_UNBONDING_PERIOD();
        }

        SUP_TOKEN = IERC20(supToken_);
        minimumBond = minimumBond_;
        unbondingPeriod = unbondingPeriod_;
        parameterTimelock = DEFAULT_PARAMETER_TIMELOCK;

        _grantRole(DEFAULT_ADMIN_ROLE, admin_);
        _grantRole(GOVERNOR_ROLE, governor_);
    }

    /*//////////////////////////////////////////////////////////////
                               BONDING
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc IValidatorBonding
    function bond(uint256 amount, address beneficiary, address delegateKey) external {
        _bondFor(msg.sender, amount, beneficiary, delegateKey);
    }

    /// @inheritdoc IValidatorBonding
    function bondFor(address operator, uint256 amount) external {
        BondForApproval memory approval = _bondForApprovals[operator];
        if (approval.bonder != msg.sender) revert NOT_APPROVED_BONDER();
        delete _bondForApprovals[operator];
        _bondFor(operator, amount, approval.beneficiary, approval.delegateKey);
    }

    /// @inheritdoc IValidatorBonding
    function approveBondFor(address bonder, address beneficiary, address delegateKey) external {
        if (bonder == address(0) || beneficiary == address(0) || delegateKey == address(0)) {
            revert INVALID_ADDRESS();
        }
        _bondForApprovals[msg.sender] = BondForApproval(bonder, beneficiary, delegateKey);
        emit BondForApproved(msg.sender, bonder, beneficiary, delegateKey);
    }

    /// @inheritdoc IValidatorBonding
    function revokeBondForApproval() external {
        delete _bondForApprovals[msg.sender];
        emit BondForApprovalRevoked(msg.sender);
    }


    /// @inheritdoc IValidatorBonding
    function addBond(address operator, uint256 amount) external nonReentrant {
        if (amount == 0) revert ZERO_AMOUNT();

        BondRecord storage bond_ = _bonds[operator];
        _onlyOperatorOrBeneficiary(bond_, operator);

        // Allow addBond for Bonded, Unbonding, or Unbonded-with-residual
        bool hasResidual = bond_.status == ValidatorStatus.Unbonded && bond_.amount > 0;
        if (bond_.status != ValidatorStatus.Bonded && bond_.status != ValidatorStatus.Unbonding && !hasResidual) {
            revert INVALID_STATUS();
        }

        // Effects
        bond_.amount += amount;

        // Recovery path: Unbonded with residual → if now >= minimum, re-activate
        if (hasResidual && bond_.amount >= minimumBond) {
            bond_.status = ValidatorStatus.Bonded;
            _operators.add(operator);
        }

        emit BondAdded(operator, msg.sender, amount, bond_.amount);

        // Interactions
        SUP_TOKEN.safeTransferFrom(msg.sender, address(this), amount);
    }

    /// @inheritdoc IValidatorBonding
    function updateDelegateKey(address operator, address newKey) external nonReentrant {
        if (newKey == address(0)) revert INVALID_ADDRESS();

        BondRecord storage bond_ = _bonds[operator];
        _onlyOperatorOrBeneficiary(bond_, operator);

        if (bond_.status == ValidatorStatus.Unbonded && bond_.amount == 0) {
            revert INVALID_STATUS();
        }

        address oldKey = bond_.delegateKey;
        bond_.delegateKey = newKey;

        emit DelegateKeyUpdated(operator, oldKey, newKey);
    }

    /*//////////////////////////////////////////////////////////////
                              UNBONDING
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc IValidatorBonding
    function requestUnbond(address operator, uint256 amount) external nonReentrant {
        if (amount == 0) revert ZERO_AMOUNT();

        BondRecord storage bond_ = _bonds[operator];
        _onlyOperatorOrBeneficiary(bond_, operator);

        // Allow unbonding from Bonded, Unbonding (if no pending), or Unbonded with residual
        bool hasResidual = bond_.status == ValidatorStatus.Unbonded && bond_.amount > 0;
        if (bond_.status != ValidatorStatus.Bonded && bond_.status != ValidatorStatus.Unbonding && !hasResidual) {
            revert INVALID_STATUS();
        }
        if (bond_.unbondingAmount > 0) revert PENDING_UNBOND_EXISTS();
        if (amount > bond_.amount) revert EXCEEDS_BOND_AMOUNT();

        // Partial unbond: remaining must be >= minimumBond (skip check for Unbonded residual withdrawal)
        if (!hasResidual && amount < bond_.amount) {
            if (bond_.amount - amount < minimumBond) revert BELOW_MINIMUM_BOND();
        }

        // Effects
        uint256 deadline = block.timestamp + unbondingPeriod;
        bond_.unbondingAmount = amount;
        bond_.unbondingDeadline = SafeCast.toUint48(deadline);
        bond_.unbondingInitiator = msg.sender;

        if (amount == bond_.amount) {
            bond_.status = ValidatorStatus.Unbonding;
        }

        emit UnbondRequested(operator, amount, deadline);
    }

    /// @inheritdoc IValidatorBonding
    function executeUnbond(address operator) external nonReentrant {
        BondRecord storage bond_ = _bonds[operator];
        _onlyOperatorOrBeneficiary(bond_, operator);

        if (bond_.unbondingAmount == 0) revert NO_PENDING_UNBOND();
        if (block.timestamp < bond_.unbondingDeadline) revert UNBONDING_NOT_COMPLETE();

        // Effects
        uint256 amount = bond_.unbondingAmount;
        address beneficiary = bond_.beneficiary;

        bond_.amount -= amount;
        bond_.unbondingAmount = 0;
        bond_.unbondingDeadline = 0;
        bond_.unbondingInitiator = address(0);

        if (bond_.amount == 0) {
            bond_.status = ValidatorStatus.Unbonded;
            _operators.remove(operator);
        } else if (bond_.amount >= minimumBond) {
            bond_.status = ValidatorStatus.Bonded;
        } else {
            // Residual below minimum (e.g. addBond during unbonding added < minimumBond)
            bond_.status = ValidatorStatus.Unbonded;
            _operators.remove(operator);
        }

        emit UnbondExecuted(operator, beneficiary, amount);

        // Interactions
        SUP_TOKEN.safeTransfer(beneficiary, amount);
    }

    /// @inheritdoc IValidatorBonding
    function cancelUnbond(address operator) external nonReentrant {
        BondRecord storage bond_ = _bonds[operator];
        if (bond_.unbondingAmount == 0) revert NO_PENDING_UNBOND();
        _onlyOperatorOrBeneficiary(bond_, operator);

        uint256 amount = bond_.unbondingAmount;

        bond_.unbondingAmount = 0;
        bond_.unbondingDeadline = 0;
        bond_.unbondingInitiator = address(0);

        // If was full unbond, restore to Bonded
        if (bond_.status == ValidatorStatus.Unbonding) {
            bond_.status = ValidatorStatus.Bonded;
        }

        emit UnbondCancelled(operator, amount);
    }

    /*//////////////////////////////////////////////////////////////
                              SLASHING
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc IValidatorBonding
    /// @dev Operates on any non-zero bond.amount regardless of status. An Unbonded operator with residual
    ///      tokens (e.g. from a prior partial slash) can still be slashed since those tokens are real capital.
    function slash(
        address operator,
        uint256 amount,
        address recipient
    )
        external
        onlyRole(GOVERNOR_ROLE)
        nonReentrant
    {
        if (recipient == address(0)) revert INVALID_ADDRESS();
        if (amount == 0) revert ZERO_AMOUNT();

        BondRecord storage bond_ = _bonds[operator];
        if (bond_.amount == 0) revert NOTHING_TO_SLASH();

        // Cap to total bond
        if (amount > bond_.amount) {
            amount = bond_.amount;
        }

        // Proportional slash across bonded and unbonding portions (round up against operator)
        if (bond_.unbondingAmount > 0) {
            uint256 slashFromUnbonding =
                Math.mulDiv(amount, bond_.unbondingAmount, bond_.amount, Math.Rounding.Ceil);
            // Cap to actual unbonding amount (ceil rounding could exceed)
            if (slashFromUnbonding > bond_.unbondingAmount) {
                slashFromUnbonding = bond_.unbondingAmount;
            }
            bond_.unbondingAmount -= slashFromUnbonding;
        }

        bond_.amount -= amount;

        // Post-slash state transitions
        if (bond_.amount < minimumBond) {
            bond_.status = ValidatorStatus.Unbonded;
            _operators.remove(operator);

            // Reset unbonding state when slash pushes below minimum
            if (bond_.unbondingAmount > 0) {
                bond_.unbondingAmount = 0;
                bond_.unbondingDeadline = 0;
                bond_.unbondingInitiator = address(0);
            }
        }

        emit Slashed(operator, amount, recipient, bond_.amount);

        // Interactions
        SUP_TOKEN.safeTransfer(recipient, amount);
    }

    /*//////////////////////////////////////////////////////////////
                                ADMIN
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc IValidatorBonding
    /// @dev Re-proposing while a previous proposal is pending silently replaces it and resets the
    ///      timelock clock. This is accepted under the trusted multisig governance model.
    function proposeMinimumBond(uint256 newMinimum) external onlyRole(GOVERNOR_ROLE) {
        if (newMinimum < MIN_MINIMUM_BOND || newMinimum > MAX_MINIMUM_BOND) {
            revert INVALID_MINIMUM_BOND();
        }
        if (_pendingEffectiveTimes[MINIMUM_BOND_KEY] != 0) {
            emit ParameterChangeCancelled(MINIMUM_BOND_KEY);
        }
        uint256 effectiveTime = block.timestamp + parameterTimelock;
        _pendingValues[MINIMUM_BOND_KEY] = newMinimum;
        _pendingEffectiveTimes[MINIMUM_BOND_KEY] = effectiveTime;
        emit MinimumBondProposed(minimumBond, newMinimum, effectiveTime);
    }

    /// @inheritdoc IValidatorBonding
    function executeMinimumBondUpdate() external {
        uint256 effectiveTime = _pendingEffectiveTimes[MINIMUM_BOND_KEY];
        if (effectiveTime == 0) revert NO_PENDING_CHANGE();
        if (block.timestamp < effectiveTime) revert TIMELOCK_NOT_EXPIRED();

        uint256 oldMinimum = minimumBond;
        minimumBond = _pendingValues[MINIMUM_BOND_KEY];

        delete _pendingValues[MINIMUM_BOND_KEY];
        delete _pendingEffectiveTimes[MINIMUM_BOND_KEY];

        emit MinimumBondUpdated(oldMinimum, minimumBond);
    }

    /// @inheritdoc IValidatorBonding
    /// @dev Re-proposing while a previous proposal is pending silently replaces it and resets the
    ///      timelock clock. This is accepted under the trusted multisig governance model.
    function proposeUnbondingPeriod(uint256 newPeriod) external onlyRole(GOVERNOR_ROLE) {
        if (newPeriod < MIN_UNBONDING_PERIOD || newPeriod > MAX_UNBONDING_PERIOD) {
            revert INVALID_UNBONDING_PERIOD();
        }
        if (_pendingEffectiveTimes[UNBONDING_PERIOD_KEY] != 0) {
            emit ParameterChangeCancelled(UNBONDING_PERIOD_KEY);
        }
        uint256 effectiveTime = block.timestamp + parameterTimelock;
        _pendingValues[UNBONDING_PERIOD_KEY] = newPeriod;
        _pendingEffectiveTimes[UNBONDING_PERIOD_KEY] = effectiveTime;
        emit UnbondingPeriodProposed(unbondingPeriod, newPeriod, effectiveTime);
    }

    /// @inheritdoc IValidatorBonding
    function executeUnbondingPeriodUpdate() external {
        uint256 effectiveTime = _pendingEffectiveTimes[UNBONDING_PERIOD_KEY];
        if (effectiveTime == 0) revert NO_PENDING_CHANGE();
        if (block.timestamp < effectiveTime) revert TIMELOCK_NOT_EXPIRED();

        uint256 oldPeriod = unbondingPeriod;
        unbondingPeriod = _pendingValues[UNBONDING_PERIOD_KEY];

        delete _pendingValues[UNBONDING_PERIOD_KEY];
        delete _pendingEffectiveTimes[UNBONDING_PERIOD_KEY];

        emit UnbondingPeriodUpdated(oldPeriod, unbondingPeriod);
    }

    /// @inheritdoc IValidatorBonding
    function cancelProposedChange(bytes32 paramKey) external {
        if (paramKey == PARAMETER_TIMELOCK_KEY) {
            _checkRole(DEFAULT_ADMIN_ROLE);
        } else {
            _checkRole(GOVERNOR_ROLE);
        }
        if (_pendingEffectiveTimes[paramKey] == 0) revert NO_PENDING_CHANGE();

        delete _pendingValues[paramKey];
        delete _pendingEffectiveTimes[paramKey];

        emit ParameterChangeCancelled(paramKey);
    }

    /// @inheritdoc IValidatorBonding
    /// @dev Re-proposing while a previous proposal is pending silently replaces it and resets the
    ///      timelock clock. This is accepted under the trusted multisig governance model.
    function proposeParameterTimelock(uint256 newTimelock) external onlyRole(DEFAULT_ADMIN_ROLE) {
        if (newTimelock < MIN_PARAMETER_TIMELOCK || newTimelock > MAX_PARAMETER_TIMELOCK) {
            revert INVALID_PARAMETER_TIMELOCK();
        }
        if (_pendingEffectiveTimes[PARAMETER_TIMELOCK_KEY] != 0) {
            emit ParameterChangeCancelled(PARAMETER_TIMELOCK_KEY);
        }
        uint256 effectiveTime = block.timestamp + parameterTimelock;
        _pendingValues[PARAMETER_TIMELOCK_KEY] = newTimelock;
        _pendingEffectiveTimes[PARAMETER_TIMELOCK_KEY] = effectiveTime;
        emit ParameterTimelockProposed(parameterTimelock, newTimelock, effectiveTime);
    }

    /// @inheritdoc IValidatorBonding
    function executeParameterTimelockUpdate() external {
        uint256 effectiveTime = _pendingEffectiveTimes[PARAMETER_TIMELOCK_KEY];
        if (effectiveTime == 0) revert NO_PENDING_CHANGE();
        if (block.timestamp < effectiveTime) revert TIMELOCK_NOT_EXPIRED();

        uint256 oldTimelock = parameterTimelock;
        parameterTimelock = _pendingValues[PARAMETER_TIMELOCK_KEY];

        delete _pendingValues[PARAMETER_TIMELOCK_KEY];
        delete _pendingEffectiveTimes[PARAMETER_TIMELOCK_KEY];

        emit ParameterTimelockUpdated(oldTimelock, parameterTimelock);
    }

    /*//////////////////////////////////////////////////////////////
                                 VIEW
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc IValidatorBonding
    function isBonded(address operator) external view returns (bool) {
        BondRecord storage bond_ = _bonds[operator];
        if (bond_.status != ValidatorStatus.Bonded || bond_.unbondingAmount > bond_.amount) return false;
        return (bond_.amount - bond_.unbondingAmount) >= minimumBond;
    }

    /// @inheritdoc IValidatorBonding
    function getBond(address operator) external view returns (BondRecord memory) {
        return _bonds[operator];
    }

    /// @inheritdoc IValidatorBonding
    function getOperators() external view returns (address[] memory) {
        return _operators.values();
    }

    /// @inheritdoc IValidatorBonding
    function getActiveOperators() external view returns (address[] memory) {
        uint256 len = _operators.length();
        uint256 _minimumBond = minimumBond;
        address[] memory active = new address[](len);
        uint256 count;
        for (uint256 i; i < len; ++i) {
            address op = _operators.at(i);
            BondRecord storage bond_ = _bonds[op];
            if (
                bond_.status == ValidatorStatus.Bonded && bond_.unbondingAmount <= bond_.amount
                    && (bond_.amount - bond_.unbondingAmount) >= _minimumBond
            ) {
                active[count++] = op;
            }
        }
        assembly {
            mstore(active, count)
        }
        return active;
    }

    /// @inheritdoc IValidatorBonding
    function getOperatorCount() external view returns (uint256) {
        return _operators.length();
    }

    /// @inheritdoc IValidatorBonding
    function getBondForApproval(address operator) external view returns (BondForApproval memory) {
        return _bondForApprovals[operator];
    }

    /// @inheritdoc IValidatorBonding
    function getPendingChange(bytes32 key) external view returns (uint256 value, uint256 effectiveTime) {
        return (_pendingValues[key], _pendingEffectiveTimes[key]);
    }

    /*//////////////////////////////////////////////////////////////
                              INTERNAL
    //////////////////////////////////////////////////////////////*/

    /// @notice Internal implementation for initial bond creation
    /// @dev Validates inputs, creates a new BondRecord, transfers sUP from msg.sender
    /// @param operator The operator address to bond for
    /// @param amount Amount of sUP to bond (must be >= minimumBond)
    /// @param beneficiary Address that receives sUP on unbond
    /// @param delegateKey Validator's signing key for off-chain coordination
    function _bondFor(
        address operator,
        uint256 amount,
        address beneficiary,
        address delegateKey
    )
        internal
        nonReentrant
    {
        if (operator == address(0) || beneficiary == address(0) || delegateKey == address(0)) {
            revert INVALID_ADDRESS();
        }
        if (amount < minimumBond) revert BELOW_MINIMUM_BOND();

        BondRecord storage bond_ = _bonds[operator];

        // Cannot re-bond an existing operator — must fully unbond first
        if (bond_.status != ValidatorStatus.Unbonded) revert ALREADY_BONDED();
        // Has residual bond from partial slash — must use addBond() or withdraw first
        if (bond_.amount > 0) revert ALREADY_BONDED();

        // Effects
        bond_.amount = amount;
        bond_.beneficiary = beneficiary;
        bond_.delegateKey = delegateKey;
        bond_.status = ValidatorStatus.Bonded;
        _operators.add(operator);

        emit Bonded(operator, beneficiary, msg.sender, delegateKey, amount);

        // Interactions
        SUP_TOKEN.safeTransferFrom(msg.sender, address(this), amount);
    }

    /// @notice Reverts if msg.sender is neither the operator nor the beneficiary
    /// @param bond_ The bond record to check against
    /// @param operator The operator address
    function _onlyOperatorOrBeneficiary(BondRecord storage bond_, address operator) internal view {
        if (msg.sender != operator && msg.sender != bond_.beneficiary) {
            revert NOT_OPERATOR_OR_BENEFICIARY();
        }
    }
}

```

### ./src/libraries/AssetMetadataLib.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

import { IERC20Metadata } from "@openzeppelin/contracts/interfaces/IERC20Metadata.sol";

/// @title AssetMetadataLib
/// @author Superform Labs
/// @notice Library for handling ERC20 metadata operations
library AssetMetadataLib {
    error INVALID_ASSET();

    /**
     * @notice Attempts to fetch an asset's decimals
     * @dev A return value of false indicates that the attempt failed in some way
     * @param asset_ The address of the token to query
     * @return ok Boolean indicating if the operation was successful
     * @return assetDecimals The token's decimals if successful, 0 otherwise
     */
    function tryGetAssetDecimals(address asset_) internal view returns (bool ok, uint8 assetDecimals) {
        if (asset_.code.length == 0) revert INVALID_ASSET();

        (bool success, bytes memory encodedDecimals) =
            address(asset_).staticcall(abi.encodeCall(IERC20Metadata.decimals, ()));
        if (success && encodedDecimals.length >= 32) {
            uint256 returnedDecimals = abi.decode(encodedDecimals, (uint256));
            if (returnedDecimals <= type(uint8).max) {
                // casting to 'uint8' is safe because the returned decimals is a valid uint8
                // forge-lint: disable-next-line(unsafe-typecast)
                return (true, uint8(returnedDecimals));
            }
        }
        return (false, 0);
    }
}

```

### ./src/libraries/SuperVaultAccountingLib.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

import { Math } from "@openzeppelin/contracts/utils/math/Math.sol";

/// @title SuperVaultAccountingLib
/// @author Superform Labs
/// @notice Stateless library for SuperVault accounting calculations
/// @dev All functions are pure for easy auditing and testing
library SuperVaultAccountingLib {
    using Math for uint256;

    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/
    error INSUFFICIENT_LIQUIDITY();

    /*//////////////////////////////////////////////////////////////
                            CONSTANTS
    //////////////////////////////////////////////////////////////*/
    uint256 private constant BPS_PRECISION = 10_000;

    /*//////////////////////////////////////////////////////////////
                        ACCOUNTING FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Compute minimum acceptable assets (slippage floor)
    /// @param requestedShares Number of shares being redeemed
    /// @param averageRequestPPS PPS at time of request (slippage anchor)
    /// @param slippageBps User's slippage tolerance in basis points
    /// @param precision Precision constant for PPS calculations
    /// @return minAssetsOut User's minimum acceptable assets
    function computeMinNetOut(
        uint256 requestedShares,
        uint256 averageRequestPPS,
        uint16 slippageBps,
        uint256 precision
    )
        internal
        pure
        returns (uint256 minAssetsOut)
    {
        uint256 expectedAssets = requestedShares.mulDiv(averageRequestPPS, precision, Math.Rounding.Floor);
        minAssetsOut = expectedAssets.mulDiv(BPS_PRECISION - slippageBps, BPS_PRECISION, Math.Rounding.Floor);
    }

    /// @notice Calculate updated average withdraw price
    /// @param currentMaxWithdraw Current max withdrawable assets
    /// @param currentAverageWithdrawPrice Current average withdraw price
    /// @param requestedShares New shares being fulfilled
    /// @param fulfilledAssets Assets received from fulfilling the redeem request
    /// @param precision Precision constant
    /// @return newAverageWithdrawPrice Updated average withdraw price
    function calculateAverageWithdrawPrice(
        uint256 currentMaxWithdraw,
        uint256 currentAverageWithdrawPrice,
        uint256 requestedShares,
        uint256 fulfilledAssets,
        uint256 precision
    )
        internal
        pure
        returns (uint256 newAverageWithdrawPrice)
    {
        uint256 existingShares;
        uint256 existingAssets;

        if (currentMaxWithdraw > 0 && currentAverageWithdrawPrice > 0) {
            existingShares = currentMaxWithdraw.mulDiv(precision, currentAverageWithdrawPrice, Math.Rounding.Floor);
            existingAssets = currentMaxWithdraw;
        }

        uint256 newTotalShares = existingShares + requestedShares;
        uint256 newTotalAssets = existingAssets + fulfilledAssets;

        if (newTotalShares > 0) {
            newAverageWithdrawPrice = newTotalAssets.mulDiv(precision, newTotalShares, Math.Rounding.Floor);
        }

        return newAverageWithdrawPrice;
    }
}

```

### ./src/oracles/AbstractMorphoOracle.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// external
import { AccessControl } from "@openzeppelin/contracts/access/AccessControl.sol";
import { IERC20Metadata } from "@openzeppelin/contracts/interfaces/IERC20Metadata.sol";

// Morpho
import { Id, IMorphoStaticTyping, Market, MarketParams } from "@superform-v2-core/src/vendor/morpho/IMorpho.sol";
import { IIrm } from "@superform-v2-core/src/vendor/morpho/IIrm.sol";
import { MarketParamsLib } from "@superform-v2-core/src/vendor/morpho/MarketParamsLib.sol";
import { MathLib } from "@superform-v2-core/src/vendor/morpho/MathLib.sol";
import { SharesMathLib } from "@superform-v2-core/src/vendor/morpho/SharesMathLib.sol";

// Superform
import { AbstractYieldSourceOracle } from "@superform-v2-core/src/accounting/oracles/AbstractYieldSourceOracle.sol";

/// @title AbstractMorphoOracle
/// @author Superform Labs
/// @notice Shared base for Morpho Blue oracle wrappers (lend and borrow)
/// @dev Handles market registration, decimals caching, and interest-adjusted market data.
///      Concrete implementations only need to define the direction-specific conversion functions.
///      Interest is accrued in-memory via the market's IRM for up-to-date values without
///      requiring a prior call to MORPHO.accrueInterest(). If the IRM view call fails,
///      raw (stale) values are returned as a fallback.
///      Multiple yieldSourceIds may intentionally point to the same Morpho market;
///      callers must handle deduplication when aggregating TVL across yieldSourceIds.
abstract contract AbstractMorphoOracle is AbstractYieldSourceOracle, AccessControl {
    using MarketParamsLib for MarketParams;
    using SharesMathLib for uint256;
    using MathLib for uint256;

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    /// @notice Role that can register and unregister markets
    bytes32 public constant MANAGER_ROLE = keccak256("MANAGER_ROLE");

    /// @notice Immutable address of the Morpho Blue singleton contract
    IMorphoStaticTyping public immutable MORPHO;

    /// @notice Mapping from yield source identifier to Morpho market Id
    /// @dev Morpho Blue is a singleton — markets are identified by MarketParams hashed to Id (bytes32),
    ///      not by unique addresses. Since IYieldSourceOracle takes address (20 bytes), we need this mapping.
    mapping(address yieldSourceId => Id marketId) public marketIds;

    /// @notice Cached loan token decimals per yield source, set at registration time
    /// @dev Avoids repeated external calls to IERC20Metadata.decimals() on every read
    mapping(address yieldSourceId => uint8) public yieldSourceDecimals;

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Emitted when a market is registered
    event MarketRegistered(address indexed yieldSourceId, Id indexed marketId);

    /// @notice Emitted when a market is unregistered
    event MarketUnregistered(address indexed yieldSourceId, Id indexed marketId);

    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/

    /// @notice Thrown when a zero address is provided
    error ZERO_ADDRESS();

    /// @notice Thrown when querying an unregistered market
    error MARKET_NOT_REGISTERED();

    /// @notice Thrown when trying to register a market that doesn't exist on Morpho
    error MARKET_DOES_NOT_EXIST();

    /// @notice Thrown when trying to register a yield source id that is already registered
    error MARKET_ALREADY_REGISTERED();

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /// @notice Initialize the oracle
    /// @param morpho_ Address of the Morpho Blue singleton contract
    /// @param superLedgerConfiguration_ Address of the SuperLedgerConfiguration contract
    /// @param admin_ Address that receives DEFAULT_ADMIN_ROLE and MANAGER_ROLE
    constructor(
        address morpho_,
        address superLedgerConfiguration_,
        address admin_
    )
        AbstractYieldSourceOracle(superLedgerConfiguration_)
    {
        if (morpho_ == address(0) || superLedgerConfiguration_ == address(0) || admin_ == address(0)) {
            revert ZERO_ADDRESS();
        }
        MORPHO = IMorphoStaticTyping(morpho_);

        _grantRole(DEFAULT_ADMIN_ROLE, admin_);
        _grantRole(MANAGER_ROLE, admin_);
    }

    /*//////////////////////////////////////////////////////////////
                        MARKET REGISTRATION
    //////////////////////////////////////////////////////////////*/

    /// @notice Register a Morpho market with a yield source identifier
    /// @dev Only callable by MANAGER_ROLE. Once registered, a yieldSourceId cannot be overwritten
    ///      (must unregister first). Multiple yieldSourceIds may map to the same market.
    /// @param yieldSourceId The address to use as the yield source identifier
    /// @param params The Morpho market parameters
    function registerMarket(address yieldSourceId, MarketParams calldata params) external onlyRole(MANAGER_ROLE) {
        if (yieldSourceId == address(0)) revert ZERO_ADDRESS();
        if (Id.unwrap(marketIds[yieldSourceId]) != bytes32(0)) revert MARKET_ALREADY_REGISTERED();

        Id marketId = MarketParamsLib.id(params);

        // Validate market exists on Morpho by checking lastUpdate > 0
        (,,,, uint128 lastUpdate,) = MORPHO.market(marketId);
        if (lastUpdate == 0) revert MARKET_DOES_NOT_EXIST();

        marketIds[yieldSourceId] = marketId;
        yieldSourceDecimals[yieldSourceId] = IERC20Metadata(params.loanToken).decimals();

        emit MarketRegistered(yieldSourceId, marketId);
    }

    /// @notice Unregister a previously registered market
    /// @dev Only callable by MANAGER_ROLE.
    /// @param yieldSourceId The yield source identifier to unregister
    function unregisterMarket(address yieldSourceId) external onlyRole(MANAGER_ROLE) {
        Id marketId = marketIds[yieldSourceId];
        if (Id.unwrap(marketId) == bytes32(0)) revert MARKET_NOT_REGISTERED();

        marketIds[yieldSourceId] = Id.wrap(bytes32(0));
        delete yieldSourceDecimals[yieldSourceId];

        emit MarketUnregistered(yieldSourceId, marketId);
    }

    /*//////////////////////////////////////////////////////////////
                    SHARED ORACLE IMPLEMENTATIONS
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc AbstractYieldSourceOracle
    /// @dev Returns cached decimals set at registration time
    function decimals(address yieldSourceId) external view override returns (uint8) {
        _getMarketId(yieldSourceId);
        return yieldSourceDecimals[yieldSourceId];
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL HELPERS
    //////////////////////////////////////////////////////////////*/

    /// @notice Get and validate the market Id for a yield source identifier
    /// @param yieldSourceId The yield source identifier
    /// @return marketId The Morpho market Id
    function _getMarketId(address yieldSourceId) internal view returns (Id marketId) {
        marketId = marketIds[yieldSourceId];
        if (Id.unwrap(marketId) == bytes32(0)) revert MARKET_NOT_REGISTERED();
    }

    /// @notice Get interest-adjusted market balances
    /// @dev Replicates Morpho's _accrueInterest logic in a view context using IIrm.borrowRateView().
    ///      If the IRM call fails (e.g., IRM not deployed or incompatible), falls back to raw values.
    ///      Uses the same MathLib.wTaylorCompounded 3-term Taylor expansion as Morpho Blue core.
    /// @param marketId The Morpho market Id
    /// @return totalSupplyAssets Interest-adjusted total supply assets
    /// @return totalSupplyShares Interest-adjusted total supply shares (includes fee recipient accrual)
    /// @return totalBorrowAssets Interest-adjusted total borrow assets
    /// @return totalBorrowShares Total borrow shares (unchanged by interest accrual)
    function _expectedMarketBalances(Id marketId)
        internal
        view
        returns (uint256 totalSupplyAssets, uint256 totalSupplyShares, uint256 totalBorrowAssets, uint256 totalBorrowShares)
    {
        uint256 elapsed;
        uint128 fee;

        {
            uint128 _totalSupplyAssets;
            uint128 _totalSupplyShares;
            uint128 _totalBorrowAssets;
            uint128 _totalBorrowShares;
            uint128 lastUpdate;

            (_totalSupplyAssets, _totalSupplyShares, _totalBorrowAssets, _totalBorrowShares, lastUpdate, fee) =
                MORPHO.market(marketId);

            totalSupplyAssets = _totalSupplyAssets;
            totalSupplyShares = _totalSupplyShares;
            totalBorrowAssets = _totalBorrowAssets;
            totalBorrowShares = _totalBorrowShares;
            elapsed = block.timestamp - lastUpdate;
        }

        // No elapsed time or no borrows — return raw values
        if (elapsed == 0 || totalBorrowAssets == 0) {
            return (totalSupplyAssets, totalSupplyShares, totalBorrowAssets, totalBorrowShares);
        }

        MarketParams memory params = _getMarketParams(marketId);

        // Safe: values originate as uint128 from MORPHO.market() and are unmodified;
        // lastUpdate fits in uint128 for billions of years
        Market memory mkt = Market({
            // forge-lint: disable-next-line(unsafe-typecast)
            totalSupplyAssets: uint128(totalSupplyAssets),
            // forge-lint: disable-next-line(unsafe-typecast)
            totalSupplyShares: uint128(totalSupplyShares),
            // forge-lint: disable-next-line(unsafe-typecast)
            totalBorrowAssets: uint128(totalBorrowAssets),
            // forge-lint: disable-next-line(unsafe-typecast)
            totalBorrowShares: uint128(totalBorrowShares),
            // forge-lint: disable-next-line(unsafe-typecast)
            lastUpdate: uint128(block.timestamp - elapsed),
            fee: fee
        });

        uint256 interest = _accrueInterestView(params, mkt, totalBorrowAssets, elapsed);

        if (interest > 0) {
            totalBorrowAssets += interest;
            totalSupplyAssets += interest;

            // Accrue fee shares if applicable (uses post-interest totalSupplyAssets)
            if (fee != 0) {
                uint256 feeAmount = interest.wMulDown(fee);
                totalSupplyShares += feeAmount.toSharesDown(totalSupplyAssets, totalSupplyShares);
            }
        }
    }

    /// @notice Fetch MarketParams from Morpho for a given market Id
    /// @dev Separated to avoid stack-too-deep in callers
    function _getMarketParams(Id marketId) private view returns (MarketParams memory params) {
        (address loanToken, address collateralToken, address oracleAddr, address irm, uint256 lltv) =
            MORPHO.idToMarketParams(marketId);
        params = MarketParams({
            loanToken: loanToken,
            collateralToken: collateralToken,
            oracle: oracleAddr,
            irm: irm,
            lltv: lltv
        });
    }

    /// @notice Compute accrued interest via the market's IRM in a view context
    /// @dev Calls borrowRateView on the IRM. Returns 0 if the IRM call fails.
    function _accrueInterestView(
        MarketParams memory params,
        Market memory mkt,
        uint256 totalBorrowAssets_,
        uint256 elapsed_
    )
        private
        view
        returns (uint256)
    {
        try IIrm(params.irm).borrowRateView(params, mkt) returns (uint256 borrowRate) {
            return totalBorrowAssets_.wMulDown(borrowRate.wTaylorCompounded(elapsed_));
        } catch {
            return 0;
        }
    }
}

```

### ./src/oracles/ECDSAPPSOracle.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// External
import { ECDSA } from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import { EIP712 } from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";

// Superform
import { ISuperGovernor } from "../interfaces/ISuperGovernor.sol";
import { ISuperVaultAggregator } from "../interfaces/SuperVault/ISuperVaultAggregator.sol";
import { IECDSAPPSOracle } from "../interfaces/oracles/IECDSAPPSOracle.sol";

/// @title ECDSAPPSOracle
/// @author Superform Labs
/// @notice PPS Oracle that validates price updates using ECDSA signatures
/// @dev Implements the IECDSAPPSOracle interface for validating and forwarding PPS updates
contract ECDSAPPSOracle is IECDSAPPSOracle, EIP712 {
    using ECDSA for bytes32;

    /*//////////////////////////////////////////////////////////////
                                 STORAGE
    //////////////////////////////////////////////////////////////*/
    mapping(address _strategy => uint256 _nonce) public noncePerStrategy;

    // Maximum number of strategies to process in `batchForwardPPS`
    /// @notice Maximum number of strategies that can be processed in a single batch
    /// @dev Set to 300 to stay well below gas limits while allowing efficient batch updates.
    uint256 public constant MAX_STRATEGIES = 300;

    /// @notice The SuperGovernor contract for validator verification
    ISuperGovernor public immutable SUPER_GOVERNOR;

    /// @notice EIP-712 typehash for PPS update signatures
    /// @dev Defines the structure: UpdatePPS(address strategy, uint256 pps, uint256 timestamp, uint256 strategyNonce)
    ///      - strategy: The strategy contract address
    ///      - pps: The price-per-share value being signed
    ///      - timestamp: The blockchain state timestamp this PPS represents
    ///      - strategyNonce: Current nonce for this strategy (prevents replay attacks)
    ///      This typehash MUST match the off-chain signing format exactly. Changing this typehash would
    ///      invalidate all existing signatures. See Property 1 in security_properties.md for nonce details.
    bytes32 public constant UPDATE_PPS_TYPEHASH =
        keccak256("UpdatePPS(address strategy,uint256 pps,uint256 timestamp,uint256 strategyNonce)");

    bytes32 private constant SUPER_VAULT_AGGREGATOR = keccak256("SUPER_VAULT_AGGREGATOR");

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/
    /// @notice Initializes the ECDSAPPSOracle contract
    /// @param superGovernor_ Address of the SuperGovernor contract
    /// @param name_ EIP-712 domain name (e.g., "SuperformOraclePPS"). Used for domain separation.
    /// @param version_ EIP-712 domain version (e.g., "1"). Must match off-chain signing version.
    /// @dev The name_ and version_ parameters define the EIP-712 domain separator and cannot be changed
    ///      after deployment. All validator signatures must be signed with matching domain parameters.
    constructor(address superGovernor_, string memory name_, string memory version_) EIP712(name_, version_) {
        if (superGovernor_ == address(0)) revert INVALID_VALIDATOR();

        SUPER_GOVERNOR = ISuperGovernor(superGovernor_);
    }

    /*//////////////////////////////////////////////////////////////
                              VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc IECDSAPPSOracle
    function domainSeparator() external view returns (bytes32) {
        return _domainSeparatorV4();
    }

    /*//////////////////////////////////////////////////////////////
                         PPS UPDATE FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc IECDSAPPSOracle
    function updatePPS(UpdatePPSArgs calldata args) external {
        uint256 strategiesLength = args.strategies.length;

        if (strategiesLength == 0) revert ZERO_LENGTH_ARRAY();
        // Validate input array lengths
        if (
            strategiesLength != args.proofsArray.length || strategiesLength != args.ppss.length
                || strategiesLength != args.timestamps.length
        ) revert ARRAY_LENGTH_MISMATCH();

        if (strategiesLength > MAX_STRATEGIES) revert MAX_STRATEGIES_EXCEEDED();

        // Validate strategies are sorted and unique to prevent nonce burning
        // This prevents attackers from submitting duplicate strategies to skip nonces
        // Strategies must be in ascending order: strategies[i] < strategies[i+1]
        for (uint256 i = 1; i < strategiesLength; i++) {
            if (args.strategies[i] <= args.strategies[i - 1]) {
                revert STRATEGIES_NOT_SORTED_UNIQUE();
            }
        }

        uint256 cachedTotalValidators = SUPER_GOVERNOR.getValidatorsCount();

        // Early validation checks
        if (cachedTotalValidators == 0) revert INVALID_TOTAL_VALIDATORS();

        // Process strategies and collect valid entries
        ValidatedBatchData memory validatedData = _processBatchStrategies(args, strategiesLength);

        // Forward valid entries if any exist
        _forwardValidEntries(validatedData);
    }

    /// @inheritdoc IECDSAPPSOracle
    /// @dev Reverts immediately if duplicate signers are found or quorum is not met
    function validateProofs(IECDSAPPSOracle.ValidationParams memory params) external view {
        // derive transient values
        uint256 requiredQuorum = SUPER_GOVERNOR.getPPSOracleQuorum();

        _validateProofs(params, requiredQuorum);
    }

    /// @inheritdoc IECDSAPPSOracle
    /// @dev Reverts immediately if duplicate signers are found or quorum is not met
    function validateProofs(IECDSAPPSOracle.ValidationParams memory params, uint256 requiredQuorum) public view {
        _validateProofs(params, requiredQuorum);
    }

    /*//////////////////////////////////////////////////////////////
                            INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Validates an array of proofs for a strategy's PPS update
    /// @dev Implements Property 1: Signature Validation & Nonce in Digest (security_properties.md)
    ///
    ///      SECURITY GUARANTEES:
    ///      1. All signatures are EIP-712 typed structured data
    ///      2. Each signature includes the current nonce for the strategy (replay protection)
    ///      3. All signers must be registered validators (checked via SUPER_GOVERNOR)
    ///      4. All signers must be unique (enforced via ascending order check)
    ///      5. Quorum requirement must be met (M validators out of N total)
    ///
    ///      SIGNATURE STRUCTURE:
    ///      digest = EIP-712(strategy, pps, timestamp, noncePerStrategy[strategy])
    ///
    ///      FAILURE MODES:
    ///      - Reverts if quorum not met (QUORUM_NOT_MET)
    ///      - Reverts if any signer is not a registered validator (INVALID_VALIDATOR)
    ///      - Reverts if duplicate signers detected (INVALID_PROOF)
    ///      - Reverts if signatures in wrong order (INVALID_PROOF)
    ///
    /// @param params Validation parameters containing strategy, proofs, pps, timestamp
    /// @param requiredQuorum Required number of validator signatures (M out of N)
    /// @dev Check for this being the active PPS Oracle already done by SuperVaultAggregator
    /// @dev Reverts immediately if duplicate signers are found or quorum is not met
    function _validateProofs(IECDSAPPSOracle.ValidationParams memory params, uint256 requiredQuorum) internal view {
        uint256 proofsLength = params.proofs.length;
        if (proofsLength == 0) revert ZERO_LENGTH_ARRAY();

        // Quorum from batch-snapshot
        if (proofsLength < requiredQuorum) revert QUORUM_NOT_MET();

        // [Property 1: Signature Validation & Nonce in Digest]
        // Build EIP-712 typed data digest that includes the current nonce for this strategy.
        // This binds the signature to a specific nonce value, preventing replay attacks.
        // Once a signature is used and the nonce increments, the same signature becomes invalid.
        bytes32 digest = _hashTypedDataV4(
            keccak256(
                abi.encodePacked(
                    UPDATE_PPS_TYPEHASH,
                    params.strategy,
                    params.pps,
                    params.timestamp,
                    noncePerStrategy[params.strategy]
                )
            )
        );

        address lastSigner;
        // Process each proof
        for (uint256 i; i < proofsLength; i++) {
            // Recover the signer from the proof
            address signer = ECDSA.recover(digest, params.proofs[i]);

            // Verify the signer is a registered validator
            if (!SUPER_GOVERNOR.isValidator(signer)) revert INVALID_VALIDATOR();

            // Check for duplicates or improper ordering - signers must be in ascending order
            if (signer <= lastSigner) revert INVALID_PROOF();
            lastSigner = signer;
        }
    }

    /// @notice Processes batch strategies and returns valid entries
    /// @param args Batch update arguments
    /// @param strategiesLength Length of strategies array
    /// @return validatedData Struct containing all validated batch data
    function _processBatchStrategies(
        UpdatePPSArgs calldata args,
        uint256 strategiesLength
    )
        internal
        returns (ValidatedBatchData memory validatedData)
    {
        uint256 requiredQuorum = SUPER_GOVERNOR.getPPSOracleQuorum();
        uint256 validCount; // Plain local, starts at 0

        // -------- existing collection logic --------
        validatedData.strategies = new address[](strategiesLength);
        validatedData.ppss = new uint256[](strategiesLength);
        validatedData.timestamps = new uint256[](strategiesLength);
        validatedData.validatorSets = new uint256[](strategiesLength);

        for (uint256 i; i < strategiesLength; ++i) {
            bool isValid = _processIndividualStrategy(args, i, requiredQuorum);
            if (isValid) {
                validatedData.strategies[validCount] = args.strategies[i];
                validatedData.ppss[validCount] = args.ppss[i];
                validatedData.timestamps[validCount] = args.timestamps[i];
                validatedData.validatorSets[validCount] = args.proofsArray[i].length;
                unchecked {
                    ++validCount;
                }
            }
        }

        // Resize to validCount - split into separate assembly blocks to avoid stack depth issues
        assembly ("memory-safe") {
            mstore(mload(add(validatedData, 0x00)), validCount) // strategies.length = validCount
        }
        assembly ("memory-safe") {
            mstore(mload(add(validatedData, 0x20)), validCount) // ppss.length = validCount
        }
        assembly ("memory-safe") {
            mstore(mload(add(validatedData, 0x40)), validCount) // timestamps.length = validCount
        }
        assembly ("memory-safe") {
            mstore(mload(add(validatedData, 0x60)), validCount) // validatorSets.length = validCount
        }
    }

    /// @notice Processes an individual strategy in the batch
    /// @param args Batch update arguments
    /// @param index Index of the strategy to process
    /// @param requiredQuorum Required quorum for validation
    /// @return isValid True if the strategy was processed successfully
    function _processIndividualStrategy(
        UpdatePPSArgs calldata args,
        uint256 index,
        uint256 requiredQuorum
    )
        internal
        returns (bool isValid)
    {
        address _strategy = args.strategies[index];

        // Use self-call + interface for try/catch (update interface signature accordingly)
        try IECDSAPPSOracle(address(this))
            .validateProofs(
                IECDSAPPSOracle.ValidationParams({
                    strategy: _strategy,
                    proofs: args.proofsArray[index],
                    pps: args.ppss[index],
                    timestamp: args.timestamps[index]
                }),
                requiredQuorum
            ) {
            emit PPSValidated(_strategy, args.ppss[index], args.timestamps[index], msg.sender);
        } catch Error(string memory reason) {
            emit ProofValidationFailed(_strategy, reason);
            return false;
        } catch (bytes memory lowLevelData) {
            emit ProofValidationFailedLowLevel(_strategy, lowLevelData);
            return false;
        }

        return true;
    }

    /// @notice Forwards valid entries to SuperVaultAggregator
    /// @param validatedData Struct containing validated batch data
    function _forwardValidEntries(ValidatedBatchData memory validatedData) internal {
        uint256 count = validatedData.strategies.length;

        // Only forward if there are valid entries
        if (count > 0) {
            try ISuperVaultAggregator(SUPER_GOVERNOR.getAddress(SUPER_VAULT_AGGREGATOR))
                .forwardPPS(
                    ISuperVaultAggregator.ForwardPPSArgs({
                        strategies: validatedData.strategies,
                        ppss: validatedData.ppss,
                        timestamps: validatedData.timestamps,
                        updateAuthority: msg.sender
                    })
                ) {
                // [Property 2: Nonce-Based Replay Protection]
                // See security_properties.md Property 2 for full specification.
                //
                // CRITICAL DESIGN DECISION: Increment nonce ONLY after successful forwarding (try block succeeds).
                //
                // Nonces increment when forwardPPS() returns normally (no revert), which includes:
                // 1. ✓ Legitimate PPS updates that are accepted and stored
                // 2. ✓ Business logic rejections using 'return' or 'continue' (not 'revert')
                //    Examples: rate limits exceeded, deviation threshold failures, insufficient upkeep
                //
                // Nonces preserved when forwardPPS() reverts (catch blocks), allowing retry:
                // 3. ✗ Contract reverts (system errors)
                // 4. ✗ Out of gas conditions
                // 5. ✗ Network/RPC failures
                for (uint256 i; i < count; ++i) {
                    noncePerStrategy[validatedData.strategies[i]]++;
                }
            } 
                // [Property 3: Limited Retry Capability]
                // When forwardPPS() reverts (catch blocks), nonces remain unchanged.
                // This allows retrying with the same signatures after external failures resolve.
                // Retry possible for: contract reverts, out of gas, network failures.
                // Retry NOT possible for: business logic rejections (return/continue) that don't revert.
                catch Error(string memory reason) {
                emit BatchForwardPPSFailed(reason);
            } catch (bytes memory lowLevelData) {
                emit BatchForwardPPSFailedLowLevel(lowLevelData);
            }
        }
    }
}

```

### ./src/oracles/FixedPriceOracle.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";

/// @title FixedPriceOracle
/// @notice A Chainlink-compatible oracle that returns a fixed price set by the admin
/// @dev Used as a temporary UP/USD oracle. Always returns block.timestamp for updatedAt
///      to avoid staleness issues with oracle consumers.
contract FixedPriceOracle is Ownable {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    /// @notice Thrown when trying to set a zero price
    error INVALID_PRICE();

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Emitted when the fixed price is updated
    /// @param oldPrice The previous price
    /// @param newPrice The new price
    event PriceUpdated(int256 oldPrice, int256 newPrice);

    /// @notice Emitted when decimals are updated
    /// @param oldDecimals The previous decimals
    /// @param newDecimals The new decimals
    event DecimalsUpdated(uint8 oldDecimals, uint8 newDecimals);

    /*//////////////////////////////////////////////////////////////
                                 STATE
    //////////////////////////////////////////////////////////////*/

    /// @notice The fixed price to return
    int256 private _answer;

    /// @notice The number of decimals for the price
    uint8 private _decimals;

    /// @notice Description of the oracle
    string private constant DESCRIPTION = "Fixed Price Oracle";

    /// @notice Version of the oracle
    uint256 private constant VERSION = 1;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /// @notice Initializes the oracle with a fixed price and decimals
    /// @param initialPrice The initial fixed price (must be > 0)
    /// @param decimals_ The number of decimals (typically 8 for USD pairs)
    /// @param owner_ The owner who can update the price
    constructor(int256 initialPrice, uint8 decimals_, address owner_) Ownable(owner_) {
        if (initialPrice <= 0) revert INVALID_PRICE();
        _answer = initialPrice;
        _decimals = decimals_;
    }

    /*//////////////////////////////////////////////////////////////
                            ADMIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Sets the fixed price
    /// @param newPrice The new price to set (must be > 0)
    function setPrice(int256 newPrice) external onlyOwner {
        if (newPrice <= 0) revert INVALID_PRICE();
        int256 oldPrice = _answer;
        _answer = newPrice;
        emit PriceUpdated(oldPrice, newPrice);
    }

    /// @notice Sets the decimals
    /// @param newDecimals The new decimals value
    function setDecimals(uint8 newDecimals) external onlyOwner {
        uint8 oldDecimals = _decimals;
        _decimals = newDecimals;
        emit DecimalsUpdated(oldDecimals, newDecimals);
    }

    /*//////////////////////////////////////////////////////////////
                        CHAINLINK INTERFACE
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns the number of decimals
    /// @return The decimals value
    function decimals() external view returns (uint8) {
        return _decimals;
    }

    /// @notice Returns the description of this oracle
    /// @return The description string
    function description() external pure returns (string memory) {
        return DESCRIPTION;
    }

    /// @notice Returns the version of this oracle
    /// @return The version number
    function version() external pure returns (uint256) {
        return VERSION;
    }

    /// @notice Returns data for a specific round
    /// @dev Always returns the current fixed price with current timestamp
    /// @param _roundId The round ID (ignored, always returns current data)
    /// @return roundId The round ID (always 1)
    /// @return answer The fixed price
    /// @return startedAt The current block timestamp
    /// @return updatedAt The current block timestamp (prevents staleness issues)
    /// @return answeredInRound The round ID (always 1)
    function getRoundData(uint80 _roundId)
        external
        view
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound)
    {
        return (_roundId, _answer, block.timestamp, block.timestamp, _roundId);
    }

    /// @notice Returns the latest round data
    /// @dev Always returns block.timestamp for updatedAt to avoid staleness issues
    /// @return roundId The round ID (always 1)
    /// @return answer The fixed price
    /// @return startedAt The current block timestamp
    /// @return updatedAt The current block timestamp (prevents staleness issues)
    /// @return answeredInRound The round ID (always 1)
    function latestRoundData()
        external
        view
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound)
    {
        return (1, _answer, block.timestamp, block.timestamp, 1);
    }

    /// @notice Returns the latest answer
    /// @return The fixed price as uint256
    function latestAnswer() external view returns (uint256) {
        // Safe cast: _answer is always > 0 (enforced in constructor and setPrice)
        // forge-lint: disable-next-line(unsafe-typecast)
        return uint256(_answer);
    }

    /// @notice Returns the timestamp for a round
    /// @dev Always returns current block timestamp
    /// @param _roundId The round ID (ignored)
    /// @return The current block timestamp
    function getTimestamp(uint256 _roundId) external view returns (uint256) {
        // Silence unused parameter warning
        _roundId;
        return block.timestamp;
    }

    /// @notice Returns the current phase ID
    /// @return Always returns 1
    function phaseId() external pure returns (uint16) {
        return 1;
    }

    /// @notice Returns the aggregator for a phase
    /// @dev Returns this contract's address for phase 1, zero otherwise
    /// @param _phaseId The phase ID
    /// @return The aggregator address
    function phaseAggregators(uint16 _phaseId) external view returns (address) {
        if (_phaseId == 1) return address(this);
        return address(0);
    }
}

```

### ./src/oracles/MorphoBorrowCostOracle.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// Morpho
import { Id } from "@superform-v2-core/src/vendor/morpho/IMorpho.sol";
import { SharesMathLib } from "@superform-v2-core/src/vendor/morpho/SharesMathLib.sol";

// Superform
import { AbstractMorphoOracle } from "./AbstractMorphoOracle.sol";
import { AbstractYieldSourceOracle } from "@superform-v2-core/src/accounting/oracles/AbstractYieldSourceOracle.sol";

/// @title MorphoBorrowCostOracle
/// @author Superform Labs
/// @notice Oracle for Morpho Blue borrow (debt) positions
/// @dev Reads borrow shares and market totals directly from Morpho's singleton contract.
///      PPS increases over time as interest accrues on debt — representing growing borrow cost.
///      All asset conversions round UP (conservative debt estimation — borrower owes at least this much).
///      Interest is accrued in-memory using Morpho's IRM for up-to-date values.
contract MorphoBorrowCostOracle is AbstractMorphoOracle {
    using SharesMathLib for uint256;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /// @notice Initialize the oracle
    /// @param morpho_ Address of the Morpho Blue singleton contract
    /// @param superLedgerConfiguration_ Address of the SuperLedgerConfiguration contract
    /// @param admin_ Address that receives DEFAULT_ADMIN_ROLE and MANAGER_ROLE
    constructor(
        address morpho_,
        address superLedgerConfiguration_,
        address admin_
    )
        AbstractMorphoOracle(morpho_, superLedgerConfiguration_, admin_)
    { }

    /*//////////////////////////////////////////////////////////////
                    IYIELDSOURCEORACLE IMPLEMENTATION
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc AbstractYieldSourceOracle
    /// @dev Rounds UP — debt PPS increases over time, conservative estimation.
    ///      Uses interest-adjusted market data for up-to-date values.
    function getPricePerShare(address yieldSourceId) public view override returns (uint256) {
        Id marketId = _getMarketId(yieldSourceId);
        uint256 loanDecimals = yieldSourceDecimals[yieldSourceId];

        (,, uint256 totalBorrowAssets, uint256 totalBorrowShares) = _expectedMarketBalances(marketId);

        return (10 ** loanDecimals).toAssetsUp(totalBorrowAssets, totalBorrowShares);
    }

    /// @inheritdoc AbstractYieldSourceOracle
    /// @dev Rounds UP — you owe at least this much.
    ///      Uses interest-adjusted market data for up-to-date values.
    function getAssetOutput(
        address yieldSourceId,
        address,
        uint256 sharesIn
    )
        public
        view
        override
        returns (uint256)
    {
        Id marketId = _getMarketId(yieldSourceId);
        (,, uint256 totalBorrowAssets, uint256 totalBorrowShares) = _expectedMarketBalances(marketId);

        return sharesIn.toAssetsUp(totalBorrowAssets, totalBorrowShares);
    }

    /// @inheritdoc AbstractYieldSourceOracle
    function getShareOutput(
        address yieldSourceId,
        address,
        uint256 assetsIn
    )
        external
        view
        override
        returns (uint256)
    {
        Id marketId = _getMarketId(yieldSourceId);
        (,, uint256 totalBorrowAssets, uint256 totalBorrowShares) = _expectedMarketBalances(marketId);

        return assetsIn.toSharesDown(totalBorrowAssets, totalBorrowShares);
    }

    /// @inheritdoc AbstractYieldSourceOracle
    function getWithdrawalShareOutput(
        address yieldSourceId,
        address,
        uint256 assetsIn
    )
        external
        view
        override
        returns (uint256)
    {
        Id marketId = _getMarketId(yieldSourceId);
        (,, uint256 totalBorrowAssets, uint256 totalBorrowShares) = _expectedMarketBalances(marketId);

        return assetsIn.toSharesUp(totalBorrowAssets, totalBorrowShares);
    }

    /// @inheritdoc AbstractYieldSourceOracle
    function getBalanceOfOwner(
        address yieldSourceId,
        address ownerOfShares
    )
        public
        view
        override
        returns (uint256)
    {
        Id marketId = _getMarketId(yieldSourceId);
        (, uint128 borrowShares,) = MORPHO.position(marketId, ownerOfShares);
        return borrowShares;
    }

    /// @inheritdoc AbstractYieldSourceOracle
    /// @dev Rounds UP — debt in asset terms (conservative).
    ///      Uses interest-adjusted market data for up-to-date values.
    function getTVLByOwnerOfShares(
        address yieldSourceId,
        address ownerOfShares
    )
        public
        view
        override
        returns (uint256)
    {
        Id marketId = _getMarketId(yieldSourceId);
        (, uint128 borrowShares,) = MORPHO.position(marketId, ownerOfShares);
        if (borrowShares == 0) return 0;

        (,, uint256 totalBorrowAssets, uint256 totalBorrowShares) = _expectedMarketBalances(marketId);

        return uint256(borrowShares).toAssetsUp(totalBorrowAssets, totalBorrowShares);
    }

    /// @inheritdoc AbstractYieldSourceOracle
    /// @dev Returns interest-adjusted total borrow assets
    function getTVL(address yieldSourceId) public view override returns (uint256) {
        Id marketId = _getMarketId(yieldSourceId);
        (,, uint256 totalBorrowAssets,) = _expectedMarketBalances(marketId);
        return totalBorrowAssets;
    }
}

```

### ./src/oracles/MorphoLendYieldSourceOracle.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// Morpho
import { Id } from "@superform-v2-core/src/vendor/morpho/IMorpho.sol";
import { SharesMathLib } from "@superform-v2-core/src/vendor/morpho/SharesMathLib.sol";

// Superform
import { AbstractMorphoOracle } from "./AbstractMorphoOracle.sol";
import { AbstractYieldSourceOracle } from "@superform-v2-core/src/accounting/oracles/AbstractYieldSourceOracle.sol";

/// @title MorphoLendYieldSourceOracle
/// @author Superform Labs
/// @notice Oracle for Morpho Blue lending (supply) positions
/// @dev Reads supply shares and market totals directly from Morpho's singleton contract.
///      PPS increases over time as interest accrues on the supply side.
///      All asset conversions round DOWN (favor protocol).
///      Interest is accrued in-memory using Morpho's IRM for up-to-date values.
contract MorphoLendYieldSourceOracle is AbstractMorphoOracle {
    using SharesMathLib for uint256;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /// @notice Initialize the oracle
    /// @param morpho_ Address of the Morpho Blue singleton contract
    /// @param superLedgerConfiguration_ Address of the SuperLedgerConfiguration contract
    /// @param admin_ Address that receives DEFAULT_ADMIN_ROLE and MANAGER_ROLE
    constructor(
        address morpho_,
        address superLedgerConfiguration_,
        address admin_
    )
        AbstractMorphoOracle(morpho_, superLedgerConfiguration_, admin_)
    { }

    /*//////////////////////////////////////////////////////////////
                    IYIELDSOURCEORACLE IMPLEMENTATION
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc AbstractYieldSourceOracle
    /// @dev Rounds DOWN — supply PPS is conservative for protocol accounting (favors protocol).
    ///      Uses interest-adjusted market data for up-to-date values.
    function getPricePerShare(address yieldSourceId) public view override returns (uint256) {
        Id marketId = _getMarketId(yieldSourceId);
        uint256 loanDecimals = yieldSourceDecimals[yieldSourceId];

        (uint256 totalSupplyAssets, uint256 totalSupplyShares,,) = _expectedMarketBalances(marketId);

        return (10 ** loanDecimals).toAssetsDown(totalSupplyAssets, totalSupplyShares);
    }

    /// @inheritdoc AbstractYieldSourceOracle
    /// @dev Rounds DOWN — protocol-favorable asset output for lender withdrawals.
    ///      Uses interest-adjusted market data for up-to-date values.
    function getAssetOutput(
        address yieldSourceId,
        address,
        uint256 sharesIn
    )
        public
        view
        override
        returns (uint256)
    {
        Id marketId = _getMarketId(yieldSourceId);
        (uint256 totalSupplyAssets, uint256 totalSupplyShares,,) = _expectedMarketBalances(marketId);

        return sharesIn.toAssetsDown(totalSupplyAssets, totalSupplyShares);
    }

    /// @inheritdoc AbstractYieldSourceOracle
    function getShareOutput(
        address yieldSourceId,
        address,
        uint256 assetsIn
    )
        external
        view
        override
        returns (uint256)
    {
        Id marketId = _getMarketId(yieldSourceId);
        (uint256 totalSupplyAssets, uint256 totalSupplyShares,,) = _expectedMarketBalances(marketId);

        return assetsIn.toSharesDown(totalSupplyAssets, totalSupplyShares);
    }

    /// @inheritdoc AbstractYieldSourceOracle
    function getWithdrawalShareOutput(
        address yieldSourceId,
        address,
        uint256 assetsIn
    )
        external
        view
        override
        returns (uint256)
    {
        Id marketId = _getMarketId(yieldSourceId);
        (uint256 totalSupplyAssets, uint256 totalSupplyShares,,) = _expectedMarketBalances(marketId);

        return assetsIn.toSharesUp(totalSupplyAssets, totalSupplyShares);
    }

    /// @inheritdoc AbstractYieldSourceOracle
    function getBalanceOfOwner(
        address yieldSourceId,
        address ownerOfShares
    )
        public
        view
        override
        returns (uint256)
    {
        Id marketId = _getMarketId(yieldSourceId);
        (uint256 supplyShares,,) = MORPHO.position(marketId, ownerOfShares);
        return supplyShares;
    }

    /// @inheritdoc AbstractYieldSourceOracle
    /// @dev Rounds DOWN — protocol-favorable TVL for supply positions.
    ///      Uses interest-adjusted market data for up-to-date values.
    function getTVLByOwnerOfShares(
        address yieldSourceId,
        address ownerOfShares
    )
        public
        view
        override
        returns (uint256)
    {
        Id marketId = _getMarketId(yieldSourceId);
        (uint256 supplyShares,,) = MORPHO.position(marketId, ownerOfShares);
        if (supplyShares == 0) return 0;

        (uint256 totalSupplyAssets, uint256 totalSupplyShares,,) = _expectedMarketBalances(marketId);

        return supplyShares.toAssetsDown(totalSupplyAssets, totalSupplyShares);
    }

    /// @inheritdoc AbstractYieldSourceOracle
    /// @dev Returns interest-adjusted total supply assets
    function getTVL(address yieldSourceId) public view override returns (uint256) {
        Id marketId = _getMarketId(yieldSourceId);
        (uint256 totalSupplyAssets,,,) = _expectedMarketBalances(marketId);
        return totalSupplyAssets;
    }
}

```

### ./src/oracles/SuperOracle.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// Superform
import { SuperOracleBase } from "./SuperOracleBase.sol";

/// @title SuperOracle
/// @author Superform Labs
/// @notice Oracle for Superform
contract SuperOracle is SuperOracleBase {
    constructor(
        address superGovernor_,
        address[] memory bases,
        address[] memory quotes,
        bytes32[] memory providers,
        address[] memory feeds
    )
        SuperOracleBase(superGovernor_, bases, quotes, providers, feeds)
    { }
}

```

### ./src/oracles/SuperOracleBase.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// external
import { IOracle } from "../vendor/awesome-oracles/IOracle.sol";
import { AggregatorV3Interface } from "../vendor/chainlink/AggregatorV3Interface.sol";
import { IERC20 } from "forge-std/interfaces/IERC20.sol";
import { BoringERC20 } from "../vendor/BoringSolidity/BoringERC20.sol";
import { Math } from "@openzeppelin/contracts/utils/math/Math.sol";

// Superform
import { ISuperOracle } from "../interfaces/oracles/ISuperOracle.sol";

/// @title SuperOracle
/// @author Superform Labs
/// @notice Oracle for Superform
abstract contract SuperOracleBase is ISuperOracle, IOracle {
    using BoringERC20 for IERC20;

    /// @notice Mapping of feed to max staleness period
    mapping(address feed => uint256 maxStaleness) public feedMaxStaleness;

    uint256 public defaultStaleness;

    /// @notice Pending oracle update
    PendingUpdate public pendingUpdate;

    /// @notice Pending provider removal
    PendingRemoval public pendingRemoval;

    /// @notice Mapping of base asset to quote asset to oracle provider id to oracle feed address
    mapping(address base => mapping(address quote => mapping(bytes32 provider => address feed))) internal oracles;

    /// @notice Array of active provider ids
    bytes32[] public activeProviders;
    mapping(bytes32 provider => bool isSet) public isProviderSet;

    /// @notice Timelock period for oracle feed additions (1 week)
    /// @dev Long timelock protects against malicious oracle configurations that could manipulate pricing
    uint256 internal constant TIMELOCK_PERIOD = 1 weeks;
    /// @notice Short timelock period for provider removal (1 hour)
    /// @dev Trade-off: Short timelock enables rapid response to corrupted feeds (DoS prevention)
    ///      but provides limited time to detect malicious governance actions. Removal is safer
    ///      than addition since it only reduces available oracles rather than introducing new attack vectors.
    uint256 internal constant REMOVAL_TIMELOCK_PERIOD = 1 hours;
    /// @notice Maximum number of oracle providers to sample when calculating average price
    /// @dev Limits gas costs for getQuoteFromProvider(AVERAGE_PROVIDER).
    ///      10 providers balances price accuracy against gas costs (~300k gas for 10 oracle calls).
    ///      See _getAverageQuote() for sampling logic.
    uint256 internal constant MAX_SAMPLE_PROVIDERS = 10;
    /// @notice Maximum number of providers that can be removed in a single queued removal
    /// @dev Prevents excessive gas costs in executeProviderRemoval() loop.
    ///      Set to 20 (2x MAX_SAMPLE_PROVIDERS) to allow full provider rotation if needed.
    uint256 internal constant MAX_PROVIDER_REMOVALS = 20;
    bytes32 internal constant AVERAGE_PROVIDER = keccak256("AVERAGE_PROVIDER");

    // SuperGovernor address
    address public immutable SUPER_GOVERNOR;

    /// @notice Initializes the oracle with governance authority and initial feed configurations
    /// @param superGovernor_ Immutable governance contract address (cannot be zero)
    /// @param bases Array of base asset addresses (token being priced)
    /// @param quotes Array of quote asset addresses (pricing denomination)
    /// @param providers Array of provider identifiers (e.g., keccak256("CHAINLINK"))
    /// @param feeds Array of Chainlink aggregator addresses for corresponding base/quote/provider triples
    /// @dev All arrays must have equal length. Sets default staleness to 1 day.
    constructor(
        address superGovernor_,
        address[] memory bases,
        address[] memory quotes,
        bytes32[] memory providers,
        address[] memory feeds
    ) {
        if (superGovernor_ == address(0)) revert ZERO_ADDRESS();
        SUPER_GOVERNOR = superGovernor_;
        defaultStaleness = 1 days;

        uint256 len = bases.length;
        if (len != quotes.length || len != providers.length || len != feeds.length) {
            revert ARRAY_LENGTH_MISMATCH();
        }

        // validate oracle inputs
        _validateOracleInputs(bases, quotes, providers, feeds);

        // configure oracles
        _configureOracles(bases, quotes, providers, feeds);
        emit OraclesConfigured(bases, quotes, providers, feeds);
        uint256 length = feeds.length;
        for (uint256 i; i < length; ++i) {
            feedMaxStaleness[feeds[i]] = defaultStaleness;
        }
    }

    /*//////////////////////////////////////////////////////////////
                            EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperOracle
    function setDefaultStaleness(uint256 newMaxStaleness) external {
        if (msg.sender != SUPER_GOVERNOR) revert UNAUTHORIZED_UPDATE_AUTHORITY();
        defaultStaleness = newMaxStaleness;
        emit MaxStalenessUpdated(newMaxStaleness);
    }

    /// @inheritdoc ISuperOracle
    function setFeedMaxStaleness(address feed, uint256 newMaxStaleness) external {
        if (msg.sender != SUPER_GOVERNOR) revert UNAUTHORIZED_UPDATE_AUTHORITY();
        _setFeedMaxStaleness(feed, newMaxStaleness);
    }

    /// @inheritdoc ISuperOracle
    function setFeedMaxStalenessBatch(address[] calldata feeds, uint256[] calldata newMaxStalenessList) external {
        if (msg.sender != SUPER_GOVERNOR) revert UNAUTHORIZED_UPDATE_AUTHORITY();
        uint256 length = feeds.length;
        if (length == 0) revert ZERO_ARRAY_LENGTH();
        if (length != newMaxStalenessList.length) {
            revert ARRAY_LENGTH_MISMATCH();
        }

        for (uint256 i; i < length; ++i) {
            _setFeedMaxStaleness(feeds[i], newMaxStalenessList[i]);
        }
    }

    /// @inheritdoc ISuperOracle
    function queueOracleUpdate(
        address[] calldata bases,
        address[] calldata quotes,
        bytes32[] calldata providers,
        address[] calldata feeds
    )
        external
    {
        if (msg.sender != SUPER_GOVERNOR) revert UNAUTHORIZED_UPDATE_AUTHORITY();
        uint256 length = bases.length;
        if (length != quotes.length || length != providers.length || length != feeds.length) {
            revert ARRAY_LENGTH_MISMATCH();
        }

        _validateOracleInputs(bases, quotes, providers, feeds);

        pendingUpdate = PendingUpdate({
            bases: bases, quotes: quotes, providers: providers, feeds: feeds, timestamp: block.timestamp
        });

        emit OracleUpdateQueued(bases, quotes, providers, feeds, block.timestamp);
    }

    /// @inheritdoc ISuperOracle
    function executeOracleUpdate() external {
        if (msg.sender != SUPER_GOVERNOR) revert UNAUTHORIZED_UPDATE_AUTHORITY();
        if (pendingUpdate.timestamp == 0) revert NO_PENDING_UPDATE();
        if (block.timestamp < pendingUpdate.timestamp + TIMELOCK_PERIOD) revert TIMELOCK_NOT_ELAPSED();

        _configureOracles(pendingUpdate.bases, pendingUpdate.quotes, pendingUpdate.providers, pendingUpdate.feeds);

        emit OracleUpdateExecuted(
            pendingUpdate.bases, pendingUpdate.quotes, pendingUpdate.providers, pendingUpdate.feeds
        );

        delete pendingUpdate;
    }

    /// @inheritdoc ISuperOracle
    function getOracleAddress(address base, address quote, bytes32 provider) external view returns (address oracle) {
        if (!isProviderSet[provider]) revert INVALID_ORACLE_PROVIDER();
        oracle = oracles[base][quote][provider];
        if (oracle == address(0)) revert NO_ORACLES_CONFIGURED();
    }

    /// @inheritdoc ISuperOracle
    function queueProviderRemoval(bytes32[] calldata providers) external {
        if (msg.sender != SUPER_GOVERNOR) revert UNAUTHORIZED_UPDATE_AUTHORITY();
        if (pendingRemoval.timestamp != 0) revert PENDING_UPDATE_EXISTS();

        uint256 length = providers.length;
        if (length == 0) revert ZERO_ARRAY_LENGTH();

        if (length > MAX_PROVIDER_REMOVALS) revert TOO_MANY_PROVIDERS();

        pendingRemoval = PendingRemoval({ providers: providers, timestamp: block.timestamp });

        emit ProviderRemovalQueued(providers, block.timestamp);
    }

    /// @inheritdoc ISuperOracle
    function executeProviderRemoval() external {
        if (msg.sender != SUPER_GOVERNOR) revert UNAUTHORIZED_UPDATE_AUTHORITY();

        if (pendingRemoval.timestamp == 0) revert NO_PENDING_UPDATE();
        if (block.timestamp < pendingRemoval.timestamp + REMOVAL_TIMELOCK_PERIOD) revert TIMELOCK_NOT_ELAPSED();

        bytes32[] memory providersToRemove = pendingRemoval.providers;

        // Loop through each provider to remove
        for (uint256 i; i < providersToRemove.length; i++) {
            bytes32 providerToRemove = providersToRemove[i];
            isProviderSet[providerToRemove] = false;

            // Find the provider in activeProviders array
            for (uint256 j; j < activeProviders.length; j++) {
                if (activeProviders[j] == providerToRemove) {
                    // Replace the provider to remove with the last provider in the array
                    if (j < activeProviders.length - 1) {
                        activeProviders[j] = activeProviders[activeProviders.length - 1];
                    }

                    // Remove the last element
                    activeProviders.pop();
                    break;
                }
            }
        }

        emit ProviderRemovalExecuted(providersToRemove);

        delete pendingRemoval;
    }

    /// @inheritdoc ISuperOracle
    function cancelProviderRemoval() external {
        if (msg.sender != SUPER_GOVERNOR) revert UNAUTHORIZED_UPDATE_AUTHORITY();

        if (pendingRemoval.timestamp == 0) revert NO_PENDING_UPDATE();

        bytes32[] memory cancelledProviders = pendingRemoval.providers;

        delete pendingRemoval;

        emit ProviderRemovalCancelled(cancelledProviders);
    }

    /// @inheritdoc ISuperOracle
    function getActiveProviders() external view returns (bytes32[] memory) {
        return activeProviders;
    }

    /*//////////////////////////////////////////////////////////////
                        EXTERNAL VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperOracle
    function getQuoteFromProvider(
        uint256 baseAmount,
        address base,
        address quote,
        bytes32 oracleProvider
    )
        public
        view
        virtual
        returns (uint256 quoteAmount, uint256 deviation, uint256 totalProviders, uint256 availableProviders)
    {
        // If average, calculate average of all oracles
        if (oracleProvider == AVERAGE_PROVIDER) {
            // activeProviders.length is already capped at MAX_SAMPLE_PROVIDERS by _configureOracles
            uint256 length = activeProviders.length;
            uint256[] memory validQuotes = new uint256[](length);
            uint256 count;
            (quoteAmount, validQuotes, totalProviders, count) = _getAverageQuote(base, quote, baseAmount, length);
            availableProviders = count;
            deviation = _calculateStdDev(validQuotes, count);
        } else {
            if (!isProviderSet[oracleProvider]) revert ORACLE_UNTRUSTED_DATA();
            address _oracle = oracles[base][quote][oracleProvider];
            if (_oracle == address(0)) revert NO_ORACLES_CONFIGURED();
            quoteAmount = _getQuoteFromOracle(_oracle, baseAmount, base, quote, true);
            deviation = 0;
            totalProviders = 1;
            availableProviders = 1;
        }
    }

    /// @inheritdoc IOracle
    function getQuote(
        uint256 baseAmount,
        address base,
        address quote
    )
        external
        view
        virtual
        returns (uint256 quoteAmount)
    {
        // using IOracle interface we always assume average provider
        (quoteAmount,,,) = getQuoteFromProvider(baseAmount, base, quote, AVERAGE_PROVIDER);
    }

    /*//////////////////////////////////////////////////////////////
                            INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function _validateOracleInputs(
        address[] memory bases,
        address[] memory quotes,
        bytes32[] memory providers,
        address[] memory feeds
    )
        internal
        pure
    {
        uint256 length = bases.length;
        for (uint256 i; i < length; ++i) {
            address base = bases[i];
            address quote = quotes[i];
            bytes32 provider = providers[i];
            address feed = feeds[i];

            if (provider == bytes32(0)) revert ZERO_PROVIDER();
            if (provider == AVERAGE_PROVIDER) revert AVERAGE_PROVIDER_NOT_ALLOWED();
            if (base == address(0) || quote == address(0) || feed == address(0)) revert ZERO_ADDRESS();
        }
    }

    /// @notice Internal setter for feed-specific staleness limits
    /// @param feed Oracle feed address
    /// @param newMaxStaleness Maximum staleness in seconds (0 means use defaultStaleness)
    /// @dev If newMaxStaleness > defaultStaleness, reverts with MAX_STALENESS_EXCEEDED.
    ///      Setting to 0 resets to defaultStaleness.
    function _setFeedMaxStaleness(address feed, uint256 newMaxStaleness) internal {
        if (newMaxStaleness > defaultStaleness) {
            revert MAX_STALENESS_EXCEEDED();
        }
        if (newMaxStaleness == 0) {
            newMaxStaleness = defaultStaleness;
        }
        feedMaxStaleness[feed] = newMaxStaleness;
        emit FeedMaxStalenessUpdated(feed, newMaxStaleness);
    }

    function _getQuoteFromOracle(
        address oracle,
        uint256 baseAmount,
        address base,
        address quote,
        bool revertOnError
    )
        internal
        view
        virtual
        returns (uint256 quoteAmount)
    {
        int256 answer;
        uint256 updatedAt;

        // --- Get round data ---
        uint256 gasBefore = gasleft();

        try AggregatorV3Interface(oracle).latestRoundData() returns (
            uint80, int256 _answer, uint256, uint256 _updatedAt, uint80
        ) {
            answer = _answer;
            updatedAt = _updatedAt;
        } catch {
            // Require that enough gas was provided to prevent an OOG revert
            // EIP-150: Ensure at least 1/64 of gas remained to prevent out-of-gas reverts being misinterpreted as
            // oracle failures
            if (revertOnError && gasleft() <= gasBefore / 64) revert INSUFFICIENT_GAS_FOR_EXTERNAL_CALL();

            if (revertOnError) revert ORACLE_ROUND_DATA_CALL_FAIL(oracle);
            return 0;
        }

        // --- Validate data ---
        uint256 limit =
            feedMaxStaleness[oracle] == 0 ? defaultStaleness : Math.min(feedMaxStaleness[oracle], defaultStaleness);
        if (answer <= 0 || block.timestamp - updatedAt > limit) {
            if (revertOnError) revert ORACLE_UNTRUSTED_DATA();
            return 0;
        }

        gasBefore = gasleft();
        // --- Get decimals and compute scaled amount ---
        try AggregatorV3Interface(oracle).decimals() returns (uint8 feedDecimals) {
            uint8 baseDecimals = IERC20(base).safeDecimals();
            uint8 quoteDecimals = IERC20(quote).safeDecimals();

            // Calculate quote amount with proper decimal scaling
            // casting to 'uint256' is safe because the answer is a valid int256
            // forge-lint: disable-next-line(unsafe-typecast)
            quoteAmount = _scaleQuoteAmount(baseAmount, uint256(answer), feedDecimals, baseDecimals, quoteDecimals);
        } catch {
            // EIP-150: Ensure at least 1/64 of gas remained to prevent out-of-gas reverts being misinterpreted as
            // oracle failures
            if (revertOnError && gasleft() <= gasBefore / 64) revert INSUFFICIENT_GAS_FOR_EXTERNAL_CALL();

            if (revertOnError) revert ORACLE_DECIMALS_CALL_FAIL(oracle);
            return 0;
        }
    }

    /// @notice Scales quote amount using proper decimal conversion
    /// @param baseAmount Amount of base asset
    /// @param answer Oracle price answer
    /// @param feedDecimals Decimals of the oracle feed
    /// @param baseDecimals Decimals of the base asset
    /// @param quoteDecimals Decimals of the quote asset
    /// @return quoteAmount Scaled quote amount
    /// @dev Formula: quoteAmount = (baseAmount * answer * 10^quoteDecimals) / (10^(feedDecimals + baseDecimals))
    ///      This ensures proper decimal scaling across all three token types
    function _scaleQuoteAmount(
        uint256 baseAmount,
        uint256 answer,
        uint8 feedDecimals,
        uint8 baseDecimals,
        uint8 quoteDecimals
    )
        internal
        pure
        returns (uint256 quoteAmount)
    {
        return Math.mulDiv(baseAmount, uint256(answer) * 10 ** quoteDecimals, 10 ** (feedDecimals + baseDecimals));
    }

    /// @notice Calculates average quote across multiple oracle providers
    /// @param base Base asset address
    /// @param quote Quote asset address
    /// @param baseAmount Amount to convert
    /// @param numberOfProviders Maximum providers to sample (capped to activeProviders.length)
    /// @return quoteAmount Average of all valid oracle quotes
    /// @return validQuotes Array of valid quotes (only first `count` elements valid, rest are zero)
    /// @return totalCount Number of providers that have a configured oracle for this pair
    /// @return count Number of providers that successfully returned a valid quote
    /// @dev Gracefully skips providers without configured oracles or with untrusted data.
    ///      Early exits after MAX_SAMPLE_PROVIDERS valid quotes to bound gas costs.
    ///      Reverts only if NO valid quotes are found (all oracles failed or unconfigured).
    function _getAverageQuote(
        address base,
        address quote,
        uint256 baseAmount,
        uint256 numberOfProviders
    )
        internal
        view
        virtual
        returns (uint256 quoteAmount, uint256[] memory validQuotes, uint256 totalCount, uint256 count)
    {
        uint256 total;
        validQuotes = new uint256[](numberOfProviders);

        // Early exits after collecting MAX_SAMPLE_PROVIDERS valid quotes to bound gas usage.
        // Iterates through up to numberOfProviders registered oracles (capped at MAX_SAMPLE_PROVIDERS).
        for (uint256 i; i < numberOfProviders; ++i) {
            bytes32 provider = activeProviders[i];
            address providerOracle = oracles[base][quote][provider];
            // provider is in active list but has no available oracle address
            /*
            base = ETH
            quote = [USD, EUR]
            providers = [CHAINLINK, eORACLE]

            Let's say we have

            ETH -> USD -> CHAINLINK -> address(0x1)
            ETH -> USD - eORACLE -> address(0x2)
            ETH -> EUR -> CHAINLINK -> address(0x3)

            This would just continue for

            ETH -> EUR -> eOracle, because oracle address is 0
            */
            if (providerOracle == address(0)) continue;

            // We have one more registered oracle for this base asset
            unchecked {
                ++totalCount;
            }

            uint256 quote_ = _getQuoteFromOracle(providerOracle, baseAmount, base, quote, false);

            /// @dev we don't revert on error, we just skip the oracle value
            if (quote_ > 0) {
                total += quote_;
                validQuotes[count] = quote_;
                // This oracle is available
                unchecked {
                    ++count;
                }
                if (count == MAX_SAMPLE_PROVIDERS) {
                    break;
                }
            }
        }
        if (count == 0) revert NO_VALID_REPORTED_PRICES();

        quoteAmount = total / count;
    }

    function _getOracleDecimals(AggregatorV3Interface oracle_) internal view virtual returns (uint8) {
        return oracle_.decimals();
    }

    /// @notice Calculates standard deviation of oracle price quotes
    /// @param values Array of quote values
    /// @param length Number of valid elements in values array (first `length` elements)
    /// @return stddev Standard deviation (square root of variance)
    /// @dev Uses Babylonian square root method (_sqrt). Returns 0 if fewer than 2 values.
    ///      Used by getQuoteFromProvider() to measure price deviation across oracle providers.
    function _calculateStdDev(uint256[] memory values, uint256 length) internal pure virtual returns (uint256 stddev) {
        uint256 sum = 0;
        uint256 count = 0;
        for (uint256 i; i < length; ++i) {
            sum += values[i];
            count++;
        }
        if (count < 2) return 0;

        uint256 mean = sum / count;
        uint256 sumSquaredDiff = 0;
        for (uint256 i; i < length; ++i) {
            uint256 diff;
            if (values[i] >= mean) {
                diff = values[i] - mean;
            } else {
                diff = mean - values[i];
            }

            uint256 squaredDiff = Math.mulDiv(diff, diff, 1);
            sumSquaredDiff += squaredDiff;
        }

        uint256 variance = sumSquaredDiff / count;
        return _sqrt(variance);
    }

    /// @notice Calculates integer square root using Babylonian method
    /// @param x Value to calculate square root of
    /// @return y Integer square root (rounded down)
    /// @dev Iterative convergence algorithm. Safe for all uint256 values.
    function _sqrt(uint256 x) internal pure returns (uint256 y) {
        if (x == 0) return 0;

        uint256 z = (x + 1) / 2;
        y = x;

        while (z < y) {
            y = z;
            z = (x / z + z) / 2;
        }
    }

    /// @notice Internal function to configure oracle feeds and update active provider list
    /// @param bases Array of base asset addresses
    /// @param quotes Array of quote asset addresses
    /// @param providers Array of provider identifiers
    /// @param feeds Array of Chainlink aggregator addresses
    /// @dev Validates inputs via _validateOracleInputs() before calling.
    ///      Automatically adds new providers to activeProviders array (up to MAX_SAMPLE_PROVIDERS).
    ///      Reverts if adding a provider would exceed MAX_SAMPLE_PROVIDERS limit.
    function _configureOracles(
        address[] memory bases,
        address[] memory quotes,
        bytes32[] memory providers,
        address[] memory feeds
    )
        internal
    {
        uint256 length = bases.length;

        for (uint256 i; i < length; ++i) {
            address base = bases[i];
            address quote = quotes[i];
            bytes32 provider = providers[i];
            address feed = feeds[i];

            oracles[base][quote][provider] = feed;

            // Update activeProviders array - add provider if not already present
            bool providerExists = isProviderSet[provider];
            if (!providerExists) {
                if (activeProviders.length >= MAX_SAMPLE_PROVIDERS) {
                    revert TOO_MANY_PROVIDERS();
                }
                activeProviders.push(provider);
                isProviderSet[provider] = true;
            }
        }
    }
}

```

### ./src/oracles/SuperOracleL2.sol

```solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.30;

// Superform

import { SuperOracleBase } from "./SuperOracleBase.sol";
import { ISuperOracleL2 } from "../interfaces/oracles/ISuperOracleL2.sol";

// external
import { IERC20 } from "forge-std/interfaces/IERC20.sol";
import { BoringERC20 } from "../vendor/BoringSolidity/BoringERC20.sol";
import { AggregatorV3Interface } from "../vendor/chainlink/AggregatorV3Interface.sol";
import { Math } from "@openzeppelin/contracts/utils/math/Math.sol";

/// @title SuperOracleL2
/// @author Superform Labs
/// @notice Layer 2 Oracle for Superform
contract SuperOracleL2 is SuperOracleBase, ISuperOracleL2 {
    using BoringERC20 for IERC20;

    /*//////////////////////////////////////////////////////////////
                            STORAGE
    //////////////////////////////////////////////////////////////*/
    mapping(address dataOracle => address uptimeOracle) public uptimeFeeds;
    mapping(address uptimeOracle => uint256 gracePeriod) public gracePeriods;

    /// @notice Default grace period after L2 sequencer restart (1 hour)
    /// @dev Prevents stale prices from being used immediately after sequencer downtime.
    ///      Price feeds collected during downtime may be unreliable or manipulated.
    uint256 private constant DEFAULT_GRACE_PERIOD_TIME = 3600;

    /// @notice Minimum allowed grace period (10 minutes)
    /// @dev Lower bound to ensure reasonable protection against stale data after sequencer restart
    uint256 private constant MIN_GRACE_PERIOD_TIME = 600;

    constructor(
        address superGovernor_,
        address[] memory bases,
        address[] memory quotes,
        bytes32[] memory providers,
        address[] memory feeds
    )
        SuperOracleBase(superGovernor_, bases, quotes, providers, feeds)
    { }

    /*//////////////////////////////////////////////////////////////
                            EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @inheritdoc ISuperOracleL2
    function batchSetUptimeFeed(
        address[] calldata dataOracles,
        address[] calldata uptimeOracles,
        uint256[] calldata gracePeriods_
    )
        external
        override
    {
        if (msg.sender != SUPER_GOVERNOR) revert UNAUTHORIZED_UPDATE_AUTHORITY();

        uint256 length = dataOracles.length;
        if (length == 0) revert ZERO_ARRAY_LENGTH();
        if (length != uptimeOracles.length || length != gracePeriods_.length) {
            revert ARRAY_LENGTH_MISMATCH();
        }

        for (uint256 i; i < length; ++i) {
            address dataOracle = dataOracles[i];
            address uptimeOracle = uptimeOracles[i];
            uint256 gracePeriod = gracePeriods_[i];
            if (gracePeriod != 0 && gracePeriod < MIN_GRACE_PERIOD_TIME) revert GRACE_PERIOD_TOO_LOW();

            if (dataOracle == address(0) || uptimeOracle == address(0)) revert ZERO_ADDRESS();

            uptimeFeeds[dataOracle] = uptimeOracle;
            gracePeriods[uptimeOracle] = gracePeriod;

            emit UptimeFeedSet(dataOracle, uptimeOracle);
            emit GracePeriodSet(uptimeOracle, gracePeriod);
        }
    }

    /*//////////////////////////////////////////////////////////////
                            INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function _getQuoteFromOracle(
        address oracle,
        uint256 baseAmount,
        address base,
        address quote,
        bool revertOnError
    )
        internal
        view
        override
        returns (uint256 quoteAmount)
    {
        int256 answer;
        uint256 updatedAt;

        {
            address uptimeOracle = uptimeFeeds[oracle];
            if (uptimeOracle == address(0)) {
                if (revertOnError) revert NO_UPTIME_FEED();
                return 0;
            }

            // --- Get uptime round data ---
            uint256 gasBeforeUptime = gasleft();
            int256 uptimeAnswer;
            uint256 startedAt;

            try AggregatorV3Interface(uptimeOracle).latestRoundData() returns (
                uint80, int256 _uptimeAnswer, uint256 _startedAt, uint256, uint80
            ) {
                uptimeAnswer = _uptimeAnswer;
                startedAt = _startedAt;
            } catch {
                // EIP-150: Ensure at least 1/64 of gas remained to prevent out-of-gas reverts being misinterpreted as
                // oracle failures
                if (gasleft() <= gasBeforeUptime / 64 && revertOnError) revert INSUFFICIENT_GAS_FOR_EXTERNAL_CALL();
                if (revertOnError) revert ORACLE_ROUND_DATA_CALL_FAIL(uptimeOracle);
                return 0;
            }

            // Answer == 0: Sequencer is up
            // Answer == 1: Sequencer is down
            bool isSequencerUp = uptimeAnswer == 0;
            if (!isSequencerUp) {
                if (revertOnError) revert SEQUENCER_DOWN();
                return 0;
            }

            // Make sure the grace period has passed after the
            // sequencer is back up.
            uint256 timeSinceUp = block.timestamp - startedAt;
            uint256 gracePeriod = gracePeriods[uptimeOracle];
            if (gracePeriod == 0) {
                gracePeriod = DEFAULT_GRACE_PERIOD_TIME;
            }
            if (timeSinceUp <= gracePeriod) {
                if (revertOnError) revert GRACE_PERIOD_NOT_OVER();
                return 0;
            }
        }

        // --- Get data oracle round data ---
        {
            uint256 gasBeforeData = gasleft();

            try AggregatorV3Interface(oracle).latestRoundData() returns (
                uint80, int256 _answer, uint256, uint256 _updatedAt, uint80
            ) {
                answer = _answer;
                updatedAt = _updatedAt;
            } catch {
                // EIP-150: Ensure at least 1/64 of gas remained to prevent out-of-gas reverts being misinterpreted as
                // oracle failures
                if (gasleft() <= gasBeforeData / 64 && revertOnError) revert INSUFFICIENT_GAS_FOR_EXTERNAL_CALL();
                if (revertOnError) revert ORACLE_ROUND_DATA_CALL_FAIL(oracle);
                return 0;
            }
        }

        // Validate data
        uint256 limit =
            feedMaxStaleness[oracle] == 0 ? defaultStaleness : Math.min(feedMaxStaleness[oracle], defaultStaleness);
        if (answer <= 0 || block.timestamp - updatedAt > limit) {
            if (revertOnError) revert ORACLE_UNTRUSTED_DATA();
            return 0;
        }

        // Get decimals with error handling
        uint256 gasBefore = gasleft();
        try AggregatorV3Interface(oracle).decimals() returns (uint8 feedDecimals) {
            uint8 baseDecimals = IERC20(base).safeDecimals();
            uint8 quoteDecimals = IERC20(quote).safeDecimals();

            // Calculate quote amount with proper decimal scaling using shared function
            // casting to 'uint256' is safe because the answer is a valid int256
            // forge-lint: disable-next-line(unsafe-typecast)
            quoteAmount = _scaleQuoteAmount(baseAmount, uint256(answer), feedDecimals, baseDecimals, quoteDecimals);
        } catch {
            // EIP-150: Ensure at least 1/64 of gas remained to prevent out-of-gas reverts being misinterpreted as
            // oracle failures
            if (gasleft() <= gasBefore / 64 && revertOnError) revert INSUFFICIENT_GAS_FOR_EXTERNAL_CALL();
            if (revertOnError) revert ORACLE_DECIMALS_CALL_FAIL(oracle);
            return 0;
        }
    }
}

```

### ./src/oracles/SuperformGasOracle.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import { AccessControl } from "@openzeppelin/contracts/access/AccessControl.sol";
import { AggregatorV3Interface } from "../vendor/chainlink/AggregatorV3Interface.sol";

/// @title SuperformGasOracle
/// @notice A Chainlink-compatible oracle that returns gas price in Gwei, updated by a keeper
/// @dev Used as a gas price oracle on L2s where Chainlink's Fast Gas feed is not available.
///      Tracks round ID and update timestamp for proper staleness checks.
///      Returns gas price directly in Gwei with 0 decimals.
///      Example: 1 = 1 Gwei, 1000000 = 1,000,000 Gwei.
contract SuperformGasOracle is AggregatorV3Interface, AccessControl {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    /// @notice Thrown when trying to set a zero gas price
    error INVALID_GAS_PRICE();

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Emitted when the gas price is updated
    /// @param oldGasPrice The previous gas price
    /// @param newGasPrice The new gas price
    event GasPriceUpdated(int256 oldGasPrice, int256 newGasPrice);

    /// @notice Emitted when useBlockTimestamp flag is changed
    /// @param enabled Whether block.timestamp is now used for timestamps
    event UseBlockTimestampChanged(bool enabled);

    /*//////////////////////////////////////////////////////////////
                                 ROLES
    //////////////////////////////////////////////////////////////*/

    /// @notice Role that can update the gas price
    bytes32 public constant KEEPER_ROLE = keccak256("KEEPER_ROLE");

    /*//////////////////////////////////////////////////////////////
                                 STATE
    //////////////////////////////////////////////////////////////*/

    /// @notice The gas price in Gwei (0 decimals)
    int256 private _answer;

    /// @notice Timestamp when the price was last updated
    uint256 private _updatedAt;

    /// @notice Current round ID (increments with each update)
    uint80 private _roundId;

    /// @notice If true, return block.timestamp for startedAt/updatedAt instead of stored timestamp
    bool private _useBlockTimestamp = true;

    /// @notice The number of decimals (0 - value is directly in Gwei)
    /// @dev Gwei already has 9 decimals inherently (1 Gwei = 10^9 wei)
    uint8 private constant DECIMALS = 0;

    /// @notice Description of the oracle
    string private constant DESCRIPTION = "Superform Fast Gas / Gwei";

    /// @notice Version of the oracle
    uint256 private constant VERSION = 1;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /// @notice Initializes the oracle with an initial gas price
    /// @param initialGasPrice The initial gas price in Gwei (must be > 0)
    /// @dev Example: 1 = 1 Gwei, 50 = 50 Gwei
    /// @param admin_ The admin who can grant/revoke roles (receives DEFAULT_ADMIN_ROLE)
    constructor(int256 initialGasPrice, address admin_) {
        if (initialGasPrice <= 0) revert INVALID_GAS_PRICE();
        _answer = initialGasPrice;
        _updatedAt = block.timestamp;
        _roundId = 1;

        // Grant admin role (can grant/revoke KEEPER_ROLE)
        _grantRole(DEFAULT_ADMIN_ROLE, admin_);
        // Grant keeper role to admin initially
        _grantRole(KEEPER_ROLE, admin_);
    }

    /*//////////////////////////////////////////////////////////////
                            ADMIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Sets the gas price (called by keeper or admin)
    /// @param newGasPrice The new gas price in Gwei (must be > 0)
    /// @dev Example: 1 = 1 Gwei, 50 = 50 Gwei
    function setGasPrice(int256 newGasPrice) external onlyRole(KEEPER_ROLE) {
        if (newGasPrice <= 0) revert INVALID_GAS_PRICE();
        int256 oldGasPrice = _answer;
        _answer = newGasPrice;
        _updatedAt = block.timestamp;
        unchecked {
            ++_roundId;
        }
        emit GasPriceUpdated(oldGasPrice, newGasPrice);
    }

    /// @notice Sets whether to use block.timestamp for startedAt/updatedAt
    /// @param enabled If true, getRoundData and latestRoundData return block.timestamp
    /// @dev When enabled, staleness checks will always pass (timestamp is always fresh)
    function setUseBlockTimestamp(bool enabled) external onlyRole(KEEPER_ROLE) {
        _useBlockTimestamp = enabled;
        emit UseBlockTimestampChanged(enabled);
    }

    /// @notice Returns whether block.timestamp is used for startedAt/updatedAt
    function useBlockTimestamp() external view returns (bool) {
        return _useBlockTimestamp;
    }

    /*//////////////////////////////////////////////////////////////
                        AGGREGATOR V3 INTERFACE
    //////////////////////////////////////////////////////////////*/

    /// @inheritdoc AggregatorV3Interface
    function decimals() external pure override returns (uint8) {
        return DECIMALS;
    }

    /// @inheritdoc AggregatorV3Interface
    function description() external pure override returns (string memory) {
        return DESCRIPTION;
    }

    /// @inheritdoc AggregatorV3Interface
    function version() external pure override returns (uint256) {
        return VERSION;
    }

    /// @inheritdoc AggregatorV3Interface
    /// @dev This oracle only stores the latest round, so any roundId returns current data
    function getRoundData(uint80)
        external
        view
        override
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound)
    {
        uint256 timestamp = _useBlockTimestamp ? block.timestamp : _updatedAt;
        return (_roundId, _answer, timestamp, timestamp, _roundId);
    }

    /// @inheritdoc AggregatorV3Interface
    function latestRoundData()
        external
        view
        override
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound)
    {
        uint256 timestamp = _useBlockTimestamp ? block.timestamp : _updatedAt;
        return (_roundId, _answer, timestamp, timestamp, _roundId);
    }

    /*//////////////////////////////////////////////////////////////
                            LEGACY INTERFACE
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns the latest gas price (legacy interface)
    /// @return The gas price in Gwei
    function latestAnswer() external view returns (int256) {
        return _answer;
    }
}

```

### ./src/vendor/BoringSolidity/BoringERC20.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
// With thanks to @BoringCrypto
pragma solidity >=0.8.19;

import { IERC20 } from "forge-std/interfaces/IERC20.sol";

// solhint-disable avoid-low-level-calls

library BoringERC20 {
    bytes4 private constant SIG_DECIMALS = 0x313ce567; // decimals()

    /// @notice Provides a safe ERC20.decimals version which returns '18' as fallback value.
    /// @param token The address of the ERC-20 token contract.
    /// @return (uint8) Token decimals.
    function safeDecimals(IERC20 token) internal view returns (uint8) {
        (bool success, bytes memory data) = address(token).staticcall(abi.encodeWithSelector(SIG_DECIMALS));
        return success && data.length == 32 ? abi.decode(data, (uint8)) : 18;
    }
}

```

### ./src/vendor/awesome-oracles/IOracle.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

/// @title Common interface for price oracles.
/// @dev Implements the spec at https://eips.ethereum.org/EIPS/eip-7726
interface IOracle {
    /// @notice The oracle does not support the given base/quote pair.
    /// @param base The asset that the user needs to know the value or price for.
    /// @param quote The asset in which the user needs to value or price the base.
    error OracleUnsupportedPair(address base, address quote);

    /// @notice The oracle is not capable to provide data within a degree of confidence.
    /// @param base The asset that the user needs to know the value or price for.
    /// @param quote The asset in which the user needs to value or price the base.
    error OracleUntrustedData(address base, address quote);

    /// @notice Returns the value of `baseAmount` of `base` in `quote` terms.
    /// @dev MUST round down towards 0.
    /// MUST revert with `OracleUnsupportedPair` if not capable to provide data for the specified `base` and `quote`
    /// pair.
    /// MUST revert with `OracleUntrustedData` if not capable to provide data within a degree of confidence publicly
    /// specified.
    /// @param baseAmount The amount of `base` to convert.
    /// @param base The asset that the user needs to know the value for.
    /// @param quote The asset in which the user needs to value the base.
    /// @return quoteAmount The value of `baseAmount` of `base` in `quote` terms
    function getQuote(uint256 baseAmount, address base, address quote) external view returns (uint256 quoteAmount);
}

```

### ./src/vendor/chainlink/AggregatorV3Interface.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.0;

interface AggregatorV3Interface {
    function decimals() external view returns (uint8);

    function description() external view returns (string memory);

    function version() external view returns (uint256);

    function getRoundData(uint80 _roundId)
        external
        view
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound);

    function latestRoundData()
        external
        view
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound);
}

```

### ./src/vendor/erc4337/IAccount.sol

```solidity
// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.30;

import { PackedUserOperation } from "./PackedUserOperation.sol";

/// @dev ERC-4337 v0.7 IAccount interface (vendored from eth-infinitism/account-abstraction)
interface IAccount {
    function validateUserOp(
        PackedUserOperation calldata userOp,
        bytes32 userOpHash,
        uint256 missingAccountFunds
    )
        external
        returns (uint256 validationData);
}

```

### ./src/vendor/erc4337/PackedUserOperation.sol

```solidity
// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.30;

/// @dev ERC-4337 v0.7 PackedUserOperation struct (vendored from eth-infinitism/account-abstraction)
struct PackedUserOperation {
    address sender;
    uint256 nonce;
    bytes initCode;
    bytes callData;
    bytes32 accountGasLimits;
    uint256 preVerificationGas;
    bytes32 gasFees;
    bytes paymasterAndData;
    bytes signature;
}

```

### ./src/vendor/standards/ERC7540/IERC7540Vault.sol

```solidity
// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.0;

import { IERC7741 } from "../ERC7741/IERC7741.sol";

interface IERC7540Operator {
    /**
     * @dev The event emitted when an operator is set.
     *
     * @param controller The address of the controller.
     * @param operator The address of the operator.
     * @param approved The approval status.
     */
    event OperatorSet(address indexed controller, address indexed operator, bool approved);

    /**
     * @dev Sets or removes an operator for the caller.
     *
     * @param operator The address of the operator.
     * @param approved The approval status.
     * @return Whether the call was executed successfully or not
     */
    function setOperator(address operator, bool approved) external returns (bool);

    /**
     * @dev Returns `true` if the `operator` is approved as an operator for an `controller`.
     *
     * @param controller The address of the controller.
     * @param operator The address of the operator.
     * @return status The approval status
     */
    function isOperator(address controller, address operator) external view returns (bool status);
}

interface IERC7540Deposit is IERC7540Operator {
    event DepositRequest(
        address indexed controller, address indexed owner, uint256 indexed requestId, address sender, uint256 assets
    );
    /**
     * @dev Transfers assets from sender into the Vault and submits a Request for asynchronous deposit.
     *
     * - MUST support ERC-20 approve / transferFrom on asset as a deposit Request flow.
     * - MUST revert if all of assets cannot be requested for deposit.
     * - owner MUST be msg.sender unless some unspecified explicit approval is given by the caller,
     *    approval of ERC-20 tokens from owner to sender is NOT enough.
     *
     * @param assets the amount of deposit assets to transfer from owner
     * @param controller the controller of the request who will be able to operate the request
     * @param owner the source of the deposit assets
     *
     * NOTE: most implementations will require pre-approval of the Vault with the Vault's underlying asset token.
     */

    function requestDeposit(uint256 assets, address controller, address owner) external returns (uint256 requestId);

    /**
     * @dev Returns the amount of requested assets in Pending state.
     *
     * - MUST NOT include any assets in Claimable state for deposit or mint.
     * - MUST NOT show any variations depending on the caller.
     * - MUST NOT revert unless due to integer overflow caused by an unreasonably large input.
     */
    function pendingDepositRequest(uint256 requestId, address controller) external view returns (uint256 pendingAssets);

    /**
     * @dev Returns the amount of requested assets in Claimable state for the controller to deposit or mint.
     *
     * - MUST NOT include any assets in Pending state.
     * - MUST NOT show any variations depending on the caller.
     * - MUST NOT revert unless due to integer overflow caused by an unreasonably large input.
     */
    function claimableDepositRequest(
        uint256 requestId,
        address controller
    )
        external
        view
        returns (uint256 claimableAssets);

    /**
     * @dev Mints shares Vault shares to receiver by claiming the Request of the controller.
     *
     * - MUST emit the Deposit event.
     * - controller MUST equal msg.sender unless the controller has approved the msg.sender as an operator.
     */
    function deposit(uint256 assets, address receiver, address controller) external returns (uint256 shares);

    /**
     * @dev Mints exactly shares Vault shares to receiver by claiming the Request of the controller.
     *
     * - MUST emit the Deposit event.
     * - controller MUST equal msg.sender unless the controller has approved the msg.sender as an operator.
     */
    function mint(uint256 shares, address receiver, address controller) external returns (uint256 assets);
}

interface IERC7540Redeem is IERC7540Operator {
    event RedeemRequest(
        address indexed controller, address indexed owner, uint256 indexed requestId, address sender, uint256 assets
    );

    /**
     * @dev Assumes control of shares from sender into the Vault and submits a Request for asynchronous redeem.
     *
     * - MUST support a redeem Request flow where the control of shares is taken from sender directly
     *   where msg.sender has ERC-20 approval over the shares of owner.
     * - MUST revert if all of shares cannot be requested for redeem.
     *
     * @param shares the amount of shares to be redeemed to transfer from owner
     * @param controller the controller of the request who will be able to operate the request
     * @param owner the source of the shares to be redeemed
     *
     * NOTE: most implementations will require pre-approval of the Vault with the Vault's share token.
     */
    function requestRedeem(uint256 shares, address controller, address owner) external returns (uint256 requestId);

    /**
     * @dev Returns the amount of requested shares in Pending state.
     *
     * - MUST NOT include any shares in Claimable state for redeem or withdraw.
     * - MUST NOT show any variations depending on the caller.
     * - MUST NOT revert unless due to integer overflow caused by an unreasonably large input.
     */
    function pendingRedeemRequest(uint256 requestId, address controller) external view returns (uint256 pendingShares);

    /**
     * @dev Returns the amount of requested shares in Claimable state for the controller to redeem or withdraw.
     *
     * - MUST NOT include any shares in Pending state for redeem or withdraw.
     * - MUST NOT show any variations depending on the caller.
     * - MUST NOT revert unless due to integer overflow caused by an unreasonably large input.
     */
    function claimableRedeemRequest(
        uint256 requestId,
        address controller
    )
        external
        view
        returns (uint256 claimableShares);
}

interface IERC7540CancelDeposit {
    event CancelDepositRequest(address indexed controller, uint256 indexed requestId, address sender);
    event CancelDepositClaim(
        address indexed receiver, address indexed controller, uint256 indexed requestId, address sender, uint256 assets
    );

    /**
     * @dev Submits a Request for cancelling the pending deposit Request
     *
     * - controller MUST be msg.sender unless some unspecified explicit approval is given by the caller,
     *    approval of ERC-20 tokens from controller to sender is NOT enough.
     * - MUST set pendingCancelDepositRequest to `true` for the returned requestId after request
     * - MUST increase claimableCancelDepositRequest for the returned requestId after fulfillment
     * - SHOULD be claimable using `claimCancelDepositRequest`
     * Note: while `pendingCancelDepositRequest` is `true`, `requestDeposit` cannot be called
     */
    function cancelDepositRequest(uint256 requestId, address controller) external;

    /**
     * @dev Returns whether the deposit Request is pending cancelation
     *
     * - MUST NOT show any variations depending on the caller.
     */
    function pendingCancelDepositRequest(uint256 requestId, address controller) external view returns (bool isPending);

    /**
     * @dev Returns the amount of assets that were canceled from a deposit Request, and can now be claimed.
     *
     * - MUST NOT show any variations depending on the caller.
     */
    function claimableCancelDepositRequest(
        uint256 requestId,
        address controller
    )
        external
        view
        returns (uint256 claimableAssets);

    /**
     * @dev Claims the canceled deposit assets, and removes the pending cancelation Request
     *
     * - controller MUST be msg.sender unless some unspecified explicit approval is given by the caller,
     *    approval of ERC-20 tokens from controller to sender is NOT enough.
     * - MUST set pendingCancelDepositRequest to `false` for the returned requestId after request
     * - MUST set claimableCancelDepositRequest to 0 for the returned requestId after fulfillment
     */
    function claimCancelDepositRequest(
        uint256 requestId,
        address receiver,
        address controller
    )
        external
        returns (uint256 assets);
}

//IERC7887Redeem
interface IERC7540CancelRedeem {
    event CancelRedeemRequest(address indexed controller, uint256 indexed requestId, address sender);
    event CancelRedeemClaim(
        address indexed receiver, address indexed controller, uint256 indexed requestId, address sender, uint256 shares
    );

    /**
     * @dev Submits a Request for cancelling the pending redeem Request
     *
     * - controller MUST be msg.sender unless some unspecified explicit approval is given by the caller,
     *    approval of ERC-20 tokens from controller to sender is NOT enough.
     * - MUST set pendingCancelRedeemRequest to `true` for the returned requestId after request
     * - MUST increase claimableCancelRedeemRequest for the returned requestId after fulfillment
     * - SHOULD be claimable using `claimCancelRedeemRequest`
     * Note: while `pendingCancelRedeemRequest` is `true`, `requestRedeem` cannot be called
     */
    function cancelRedeemRequest(uint256 requestId, address controller) external;

    /**
     * @dev Returns whether the redeem Request is pending cancelation
     *
     * - MUST NOT show any variations depending on the caller.
     */
    function pendingCancelRedeemRequest(uint256 requestId, address controller) external view returns (bool isPending);

    /**
     * @dev Returns the amount of shares that were canceled from a redeem Request, and can now be claimed.
     *
     * - MUST NOT show any variations depending on the caller.
     */
    function claimableCancelRedeemRequest(
        uint256 requestId,
        address controller
    )
        external
        view
        returns (uint256 claimableShares);

    /**
     * @dev Claims the canceled redeem shares, and removes the pending cancelation Request
     *
     * - controller MUST be msg.sender unless some unspecified explicit approval is given by the caller,
     *    approval of ERC-20 tokens from controller to sender is NOT enough.
     * - MUST set pendingCancelRedeemRequest to `false` for the returned requestId after request
     * - MUST set claimableCancelRedeemRequest to 0 for the returned requestId after fulfillment
     */
    function claimCancelRedeemRequest(
        uint256 requestId,
        address receiver,
        address controller
    )
        external
        returns (uint256 shares);
}

/**
 * @title  IERC7540
 * @dev    Fully async ERC7540 implementation according to the standard
 * @dev    Adapted from Centrifuge's IERC7540 implementation
 */
interface IERC7540 is IERC7540Deposit, IERC7540Redeem { }

/**
 * @title  IERC7540Vault
 * @dev    This is the specific set of interfaces used by the SuperVaults
 */
interface IERC7540Vault is IERC7540, IERC7741 {
    event DepositClaimable(address indexed controller, uint256 indexed requestId, uint256 assets, uint256 shares);
    event RedeemClaimable(address indexed controller, uint256 indexed requestId, uint256 assets, uint256 shares);
}

```

### ./src/vendor/standards/ERC7575/IERC7575.sol

```solidity
// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.0;

/**
 * @dev Interface of the ERC165 standard, as defined in the
 * https://eips.ethereum.org/EIPS/eip-165[EIP].
 *
 * Implementers can declare support of contract interfaces, which can then be
 * queried by others.
 */
interface IERC165 {
    /**
     * @dev Returns true if this contract implements the interface defined by
     * `interfaceId`. See the corresponding
     * https://eips.ethereum.org/EIPS/eip-165#how-interfaces-are-identified[EIP section]
     * to learn more about how these ids are created.
     *
     * This function call must use less than 30 000 gas.
     */
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}

interface IERC7575 is IERC165 {
    event Deposit(address indexed sender, address indexed owner, uint256 assets, uint256 shares);
    event Withdraw(
        address indexed sender, address indexed receiver, address indexed owner, uint256 assets, uint256 shares
    );

    /**
     * @dev Returns the address of the underlying token used for the Vault for accounting, depositing, and withdrawing.
     *
     * - MUST be an ERC-20 token contract.
     * - MUST NOT revert.
     */
    function asset() external view returns (address assetTokenAddress);

    /**
     * @dev Returns the address of the share token
     *
     * - MUST be an ERC-20 token contract.
     * - MUST NOT revert.
     */
    function share() external view returns (address shareTokenAddress);

    /**
     * @dev Returns the amount of shares that the Vault would exchange for the amount of assets provided, in an ideal
     * scenario where all the conditions are met.
     *
     * - MUST NOT be inclusive of any fees that are charged against assets in the Vault.
     * - MUST NOT show any variations depending on the caller.
     * - MUST NOT reflect slippage or other on-chain conditions, when performing the actual exchange.
     * - MUST NOT revert.
     *
     * NOTE: This calculation MAY NOT reflect the “per-user” price-per-share, and instead should reflect the
     * “average-user’s” price-per-share, meaning what the average user should expect to see when exchanging to and
     * from.
     */
    function convertToShares(uint256 assets) external view returns (uint256 shares);

    /**
     * @dev Returns the amount of assets that the Vault would exchange for the amount of shares provided, in an ideal
     * scenario where all the conditions are met.
     *
     * - MUST NOT be inclusive of any fees that are charged against assets in the Vault.
     * - MUST NOT show any variations depending on the caller.
     * - MUST NOT reflect slippage or other on-chain conditions, when performing the actual exchange.
     * - MUST NOT revert.
     *
     * NOTE: This calculation MAY NOT reflect the “per-user” price-per-share, and instead should reflect the
     * “average-user’s” price-per-share, meaning what the average user should expect to see when exchanging to and
     * from.
     */
    function convertToAssets(uint256 shares) external view returns (uint256 assets);

    /**
     * @dev Returns the total amount of the underlying asset that is “managed” by Vault.
     *
     * - SHOULD include any compounding that occurs from yield.
     * - MUST be inclusive of any fees that are charged against assets in the Vault.
     * - MUST NOT revert.
     */
    function totalAssets() external view returns (uint256 totalManagedAssets);

    /**
     * @dev Returns the maximum amount of the underlying asset that can be deposited into the Vault for the receiver,
     * through a deposit call.
     *
     * - MUST return a limited value if receiver is subject to some deposit limit.
     * - MUST return 2 ** 256 - 1 if there is no limit on the maximum amount of assets that may be deposited.
     * - MUST NOT revert.
     */
    function maxDeposit(address receiver) external view returns (uint256 maxAssets);

    /**
     * @dev Allows an on-chain or off-chain user to simulate the effects of their deposit at the current block, given
     * current on-chain conditions.
     *
     * - MUST return as close to and no more than the exact amount of Vault shares that would be minted in a deposit
     *   call in the same transaction. I.e. deposit should return the same or more shares as previewDeposit if called
     *   in the same transaction.
     * - MUST NOT account for deposit limits like those returned from maxDeposit and should always act as though the
     *   deposit would be accepted, regardless if the user has enough tokens approved, etc.
     * - MUST be inclusive of deposit fees. Integrators should be aware of the existence of deposit fees.
     * - MUST NOT revert.
     *
     * NOTE: any unfavorable discrepancy between convertToShares and previewDeposit SHOULD be considered slippage in
     * share price or some other type of condition, meaning the depositor will lose assets by depositing.
     */
    function previewDeposit(uint256 assets) external view returns (uint256 shares);

    /**
     * @dev Mints shares Vault shares to receiver by depositing exactly amount of underlying tokens.
     *
     * - MUST emit the Deposit event.
     * - MAY support an additional flow in which the underlying tokens are owned by the Vault contract before the
     *   deposit execution, and are accounted for during deposit.
     * - MUST revert if all of assets cannot be deposited (due to deposit limit being reached, slippage, the user not
     *   approving enough underlying tokens to the Vault contract, etc).
     *
     * NOTE: most implementations will require pre-approval of the Vault with the Vault’s underlying asset token.
     */
    function deposit(uint256 assets, address receiver) external returns (uint256 shares);

    /**
     * @dev Returns the maximum amount of the Vault shares that can be minted for the receiver, through a mint call.
     * - MUST return a limited value if receiver is subject to some mint limit.
     * - MUST return 2 ** 256 - 1 if there is no limit on the maximum amount of shares that may be minted.
     * - MUST NOT revert.
     */
    function maxMint(address receiver) external view returns (uint256 maxShares);

    /**
     * @dev Allows an on-chain or off-chain user to simulate the effects of their mint at the current block, given
     * current on-chain conditions.
     *
     * - MUST return as close to and no fewer than the exact amount of assets that would be deposited in a mint call
     *   in the same transaction. I.e. mint should return the same or fewer assets as previewMint if called in the
     *   same transaction.
     * - MUST NOT account for mint limits like those returned from maxMint and should always act as though the mint
     *   would be accepted, regardless if the user has enough tokens approved, etc.
     * - MUST be inclusive of deposit fees. Integrators should be aware of the existence of deposit fees.
     * - MUST NOT revert.
     *
     * NOTE: any unfavorable discrepancy between convertToAssets and previewMint SHOULD be considered slippage in
     * share price or some other type of condition, meaning the depositor will lose assets by minting.
     */
    function previewMint(uint256 shares) external view returns (uint256 assets);

    /**
     * @dev Mints exactly shares Vault shares to receiver by depositing amount of underlying tokens.
     *
     * - MUST emit the Deposit event.
     * - MAY support an additional flow in which the underlying tokens are owned by the Vault contract before the mint
     *   execution, and are accounted for during mint.
     * - MUST revert if all of shares cannot be minted (due to deposit limit being reached, slippage, the user not
     *   approving enough underlying tokens to the Vault contract, etc).
     *
     * NOTE: most implementations will require pre-approval of the Vault with the Vault’s underlying asset token.
     */
    function mint(uint256 shares, address receiver) external returns (uint256 assets);

    /**
     * @dev Returns the maximum amount of the underlying asset that can be withdrawn from the owner balance in the
     * Vault, through a withdraw call.
     *
     * - MUST return a limited value if owner is subject to some withdrawal limit or timelock.
     * - MUST NOT revert.
     */
    function maxWithdraw(address owner) external view returns (uint256 maxAssets);

    /**
     * @dev Allows an on-chain or off-chain user to simulate the effects of their withdrawal at the current block,
     * given current on-chain conditions.
     *
     * - MUST return as close to and no fewer than the exact amount of Vault shares that would be burned in a withdraw
     *   call in the same transaction. I.e. withdraw should return the same or fewer shares as previewWithdraw if
     *   called
     *   in the same transaction.
     * - MUST NOT account for withdrawal limits like those returned from maxWithdraw and should always act as though
     *   the withdrawal would be accepted, regardless if the user has enough shares, etc.
     * - MUST be inclusive of withdrawal fees. Integrators should be aware of the existence of withdrawal fees.
     * - MUST NOT revert.
     *
     * NOTE: any unfavorable discrepancy between convertToShares and previewWithdraw SHOULD be considered slippage in
     * share price or some other type of condition, meaning the depositor will lose assets by depositing.
     */
    function previewWithdraw(uint256 assets) external view returns (uint256 shares);

    /**
     * @dev Burns shares from owner and sends exactly assets of underlying tokens to receiver.
     *
     * - MUST emit the Withdraw event.
     * - MAY support an additional flow in which the underlying tokens are owned by the Vault contract before the
     *   withdraw execution, and are accounted for during withdraw.
     * - MUST revert if all of assets cannot be withdrawn (due to withdrawal limit being reached, slippage, the owner
     *   not having enough shares, etc).
     *
     * Note that some implementations will require pre-requesting to the Vault before a withdrawal may be performed.
     * Those methods should be performed separately.
     */
    function withdraw(uint256 assets, address receiver, address owner) external returns (uint256 shares);

    /**
     * @dev Returns the maximum amount of Vault shares that can be redeemed from the owner balance in the Vault,
     * through a redeem call.
     *
     * - MUST return a limited value if owner is subject to some withdrawal limit or timelock.
     * - MUST return balanceOf(owner) if owner is not subject to any withdrawal limit or timelock.
     * - MUST NOT revert.
     */
    function maxRedeem(address owner) external view returns (uint256 maxShares);

    /**
     * @dev Allows an on-chain or off-chain user to simulate the effects of their redeemption at the current block,
     * given current on-chain conditions.
     *
     * - MUST return as close to and no more than the exact amount of assets that would be withdrawn in a redeem call
     *   in the same transaction. I.e. redeem should return the same or more assets as previewRedeem if called in the
     *   same transaction.
     * - MUST NOT account for redemption limits like those returned from maxRedeem and should always act as though the
     *   redemption would be accepted, regardless if the user has enough shares, etc.
     * - MUST be inclusive of withdrawal fees. Integrators should be aware of the existence of withdrawal fees.
     * - MUST NOT revert.
     *
     * NOTE: any unfavorable discrepancy between convertToAssets and previewRedeem SHOULD be considered slippage in
     * share price or some other type of condition, meaning the depositor will lose assets by redeeming.
     */
    function previewRedeem(uint256 shares) external view returns (uint256 assets);

    /**
     * @dev Burns exactly shares from owner and sends assets of underlying tokens to receiver.
     *
     * - MUST emit the Withdraw event.
     * - MAY support an additional flow in which the underlying tokens are owned by the Vault contract before the
     *   redeem execution, and are accounted for during redeem.
     * - MUST revert if all of shares cannot be redeemed (due to withdrawal limit being reached, slippage, the owner
     *   not having enough shares, etc).
     *
     * NOTE: some implementations will require pre-requesting to the Vault before a withdrawal may be performed.
     * Those methods should be performed separately.
     */
    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets);
}

```

### ./src/vendor/standards/ERC7741/IERC7741.sol

```solidity
// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.0;

interface IERC7741 {
    /**
     * @dev Grants or revokes permissions for `operator` to manage Requests on behalf of the
     *      `msg.sender`, using an [EIP-712](./eip-712.md) signature.
     */
    function authorizeOperator(
        address controller,
        address operator,
        bool approved,
        bytes32 nonce,
        uint256 deadline,
        bytes memory signature
    )
        external
        returns (bool);

    /**
     * @dev Revokes the given `nonce` for `msg.sender` as the `owner`.
     */
    function invalidateNonce(bytes32 nonce) external;

    /**
     * @dev Returns whether the given `nonce` has been used for the `controller`.
     */
    function authorizations(address controller, bytes32 nonce) external view returns (bool used);

    /**
     * @dev Returns the `DOMAIN_SEPARATOR` as defined according to EIP-712. The `DOMAIN_SEPARATOR
     *      should be unique to the contract and chain to prevent replay attacks from other domains,
     *      and satisfy the requirements of EIP-712, but is otherwise unconstrained.
     */
    function DOMAIN_SEPARATOR() external view returns (bytes32);
}

```

### ./src/vendor/vaults/5115/IERC5115.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.30;

interface IERC5115 {
    function asset() external view returns (address assetTokenAddress);

    /// @notice Deposit tokens into the vault
    /// @param receiver The address to receive the shares
    /// @param tokenIn The address of the token to deposit
    /// @param amountTokenToDeposit The amount of tokens to deposit
    /// @param minSharesOut The minimum amount of shares to receive
    /// @param depositFromInternalBalance Whether to deposit from the internal balance
    /// @return amountSharesOut The amount of shares received
    function deposit(
        address receiver,
        address tokenIn,
        uint256 amountTokenToDeposit,
        uint256 minSharesOut,
        bool depositFromInternalBalance
    )
        external
        returns (uint256 amountSharesOut);

    /// @notice Redeem shares from the vault
    /// @param receiver The address to receive the tokens
    /// @param amountSharesToRedeem The amount of shares to redeem
    /// @param tokenOut The address of the token to redeem
    /// @param minTokenOut The minimum amount of tokens to receive
    /// @param burnFromInternalBalance Whether to burn shares from the internal balance
    /// @return amountTokenOut The amount of tokens received
    function redeem(
        address receiver,
        uint256 amountSharesToRedeem,
        address tokenOut,
        uint256 minTokenOut,
        bool burnFromInternalBalance
    )
        external
        returns (uint256 amountTokenOut);
}

```

### ./src/vendor/vaults/7540/IERC7540.sol

```solidity
// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.30;

interface IERC7575 {
    event Deposit(address indexed sender, address indexed owner, uint256 assets, uint256 shares);
    event Withdraw(
        address indexed sender, address indexed receiver, address indexed owner, uint256 assets, uint256 shares
    );

    /**
     * @dev Returns the address of the underlying token used for the Vault for accounting, depositing, and withdrawing.
     *
     * - MUST be an ERC-20 token contract.
     * - MUST NOT revert.
     */
    function asset() external view returns (address assetTokenAddress);

    /**
     * @dev Returns the address of the share token
     *
     * - MUST be an ERC-20 token contract.
     * - MUST NOT revert.
     */
    function share() external view returns (address shareTokenAddress);

    /**
     * @dev Returns the amount of shares that the Vault would exchange for the amount of assets provided, in an ideal
     * scenario where all the conditions are met.
     *
     * - MUST NOT be inclusive of any fees that are charged against assets in the Vault.
     * - MUST NOT show any variations depending on the caller.
     * - MUST NOT reflect slippage or other on-chain conditions, when performing the actual exchange.
     * - MUST NOT revert.
     *
     * NOTE: This calculation MAY NOT reflect the “per-user” price-per-share, and instead should reflect the
     * “average-user’s” price-per-share, meaning what the average user should expect to see when exchanging to and
     * from.
     */
    function convertToShares(uint256 assets) external view returns (uint256 shares);

    /**
     * @dev Returns the amount of assets that the Vault would exchange for the amount of shares provided, in an ideal
     * scenario where all the conditions are met.
     *
     * - MUST NOT be inclusive of any fees that are charged against assets in the Vault.
     * - MUST NOT show any variations depending on the caller.
     * - MUST NOT reflect slippage or other on-chain conditions, when performing the actual exchange.
     * - MUST NOT revert.
     *
     * NOTE: This calculation MAY NOT reflect the “per-user” price-per-share, and instead should reflect the
     * “average-user’s” price-per-share, meaning what the average user should expect to see when exchanging to and
     * from.
     */
    function convertToAssets(uint256 shares) external view returns (uint256 assets);

    /**
     * @dev Returns the total amount of the underlying asset that is “managed” by Vault.
     *
     * - SHOULD include any compounding that occurs from yield.
     * - MUST be inclusive of any fees that are charged against assets in the Vault.
     * - MUST NOT revert.
     */
    function totalAssets() external view returns (uint256 totalManagedAssets);

    /**
     * @dev Returns the maximum amount of the underlying asset that can be deposited into the Vault for the receiver,
     * through a deposit call.
     *
     * - MUST return a limited value if receiver is subject to some deposit limit.
     * - MUST return 2 ** 256 - 1 if there is no limit on the maximum amount of assets that may be deposited.
     * - MUST NOT revert.
     */
    function maxDeposit(address receiver) external view returns (uint256 maxAssets);

    /**
     * @dev Allows an on-chain or off-chain user to simulate the effects of their deposit at the current block, given
     * current on-chain conditions.
     *
     * - MUST return as close to and no more than the exact amount of Vault shares that would be minted in a deposit
     *   call in the same transaction. I.e. deposit should return the same or more shares as previewDeposit if called
     *   in the same transaction.
     * - MUST NOT account for deposit limits like those returned from maxDeposit and should always act as though the
     *   deposit would be accepted, regardless if the user has enough tokens approved, etc.
     * - MUST be inclusive of deposit fees. Integrators should be aware of the existence of deposit fees.
     * - MUST NOT revert.
     *
     * NOTE: any unfavorable discrepancy between convertToShares and previewDeposit SHOULD be considered slippage in
     * share price or some other type of condition, meaning the depositor will lose assets by depositing.
     */
    function previewDeposit(uint256 assets) external view returns (uint256 shares);

    /**
     * @dev Mints shares Vault shares to receiver by depositing exactly amount of underlying tokens.
     *
     * - MUST emit the Deposit event.
     * - MAY support an additional flow in which the underlying tokens are owned by the Vault contract before the
     *   deposit execution, and are accounted for during deposit.
     * - MUST revert if all of assets cannot be deposited (due to deposit limit being reached, slippage, the user not
     *   approving enough underlying tokens to the Vault contract, etc).
     *
     * NOTE: most implementations will require pre-approval of the Vault with the Vault’s underlying asset token.
     */
    function deposit(uint256 assets, address receiver) external returns (uint256 shares);

    /**
     * @dev Returns the maximum amount of the Vault shares that can be minted for the receiver, through a mint call.
     * - MUST return a limited value if receiver is subject to some mint limit.
     * - MUST return 2 ** 256 - 1 if there is no limit on the maximum amount of shares that may be minted.
     * - MUST NOT revert.
     */
    function maxMint(address receiver) external view returns (uint256 maxShares);

    /**
     * @dev Allows an on-chain or off-chain user to simulate the effects of their mint at the current block, given
     * current on-chain conditions.
     *
     * - MUST return as close to and no fewer than the exact amount of assets that would be deposited in a mint call
     *   in the same transaction. I.e. mint should return the same or fewer assets as previewMint if called in the
     *   same transaction.
     * - MUST NOT account for mint limits like those returned from maxMint and should always act as though the mint
     *   would be accepted, regardless if the user has enough tokens approved, etc.
     * - MUST be inclusive of deposit fees. Integrators should be aware of the existence of deposit fees.
     * - MUST NOT revert.
     *
     * NOTE: any unfavorable discrepancy between convertToAssets and previewMint SHOULD be considered slippage in
     * share price or some other type of condition, meaning the depositor will lose assets by minting.
     */
    function previewMint(uint256 shares) external view returns (uint256 assets);

    /**
     * @dev Mints exactly shares Vault shares to receiver by depositing amount of underlying tokens.
     *
     * - MUST emit the Deposit event.
     * - MAY support an additional flow in which the underlying tokens are owned by the Vault contract before the mint
     *   execution, and are accounted for during mint.
     * - MUST revert if all of shares cannot be minted (due to deposit limit being reached, slippage, the user not
     *   approving enough underlying tokens to the Vault contract, etc).
     *
     * NOTE: most implementations will require pre-approval of the Vault with the Vault’s underlying asset token.
     */
    function mint(uint256 shares, address receiver) external returns (uint256 assets);

    /**
     * @dev Returns the maximum amount of the underlying asset that can be withdrawn from the owner balance in the
     * Vault, through a withdraw call.
     *
     * - MUST return a limited value if owner is subject to some withdrawal limit or timelock.
     * - MUST NOT revert.
     */
    function maxWithdraw(address owner) external view returns (uint256 maxAssets);

    /**
     * @dev Allows an on-chain or off-chain user to simulate the effects of their withdrawal at the current block,
     * given current on-chain conditions.
     *
     * - MUST return as close to and no fewer than the exact amount of Vault shares that would be burned in a withdraw
     *   call in the same transaction. I.e. withdraw should return the same or fewer shares as previewWithdraw if
     *   called
     *   in the same transaction.
     * - MUST NOT account for withdrawal limits like those returned from maxWithdraw and should always act as though
     *   the withdrawal would be accepted, regardless if the user has enough shares, etc.
     * - MUST be inclusive of withdrawal fees. Integrators should be aware of the existence of withdrawal fees.
     * - MUST NOT revert.
     *
     * NOTE: any unfavorable discrepancy between convertToShares and previewWithdraw SHOULD be considered slippage in
     * share price or some other type of condition, meaning the depositor will lose assets by depositing.
     */
    function previewWithdraw(uint256 assets) external view returns (uint256 shares);

    /**
     * @dev Burns shares from owner and sends exactly assets of underlying tokens to receiver.
     *
     * - MUST emit the Withdraw event.
     * - MAY support an additional flow in which the underlying tokens are owned by the Vault contract before the
     *   withdraw execution, and are accounted for during withdraw.
     * - MUST revert if all of assets cannot be withdrawn (due to withdrawal limit being reached, slippage, the owner
     *   not having enough shares, etc).
     *
     * Note that some implementations will require pre-requesting to the Vault before a withdrawal may be performed.
     * Those methods should be performed separately.
     */
    function withdraw(uint256 assets, address receiver, address owner) external returns (uint256 shares);

    /**
     * @dev Returns the maximum amount of Vault shares that can be redeemed from the owner balance in the Vault,
     * through a redeem call.
     *
     * - MUST return a limited value if owner is subject to some withdrawal limit or timelock.
     * - MUST return balanceOf(owner) if owner is not subject to any withdrawal limit or timelock.
     * - MUST NOT revert.
     */
    function maxRedeem(address owner) external view returns (uint256 maxShares);

    /**
     * @dev Allows an on-chain or off-chain user to simulate the effects of their redeemption at the current block,
     * given current on-chain conditions.
     *
     * - MUST return as close to and no more than the exact amount of assets that would be withdrawn in a redeem call
     *   in the same transaction. I.e. redeem should return the same or more assets as previewRedeem if called in the
     *   same transaction.
     * - MUST NOT account for redemption limits like those returned from maxRedeem and should always act as though the
     *   redemption would be accepted, regardless if the user has enough shares, etc.
     * - MUST be inclusive of withdrawal fees. Integrators should be aware of the existence of withdrawal fees.
     * - MUST NOT revert.
     *
     * NOTE: any unfavorable discrepancy between convertToAssets and previewRedeem SHOULD be considered slippage in
     * share price or some other type of condition, meaning the depositor will lose assets by redeeming.
     */
    function previewRedeem(uint256 shares) external view returns (uint256 assets);

    /**
     * @dev Burns exactly shares from owner and sends assets of underlying tokens to receiver.
     *
     * - MUST emit the Withdraw event.
     * - MAY support an additional flow in which the underlying tokens are owned by the Vault contract before the
     *   redeem execution, and are accounted for during redeem.
     * - MUST revert if all of shares cannot be redeemed (due to withdrawal limit being reached, slippage, the owner
     *   not having enough shares, etc).
     *
     * NOTE: some implementations will require pre-requesting to the Vault before a withdrawal may be performed.
     * Those methods should be performed separately.
     */
    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets);
}
// As defined by https://eips.ethereum.org/EIPS/eip-7540#request-flows

interface IERC7540 is IERC7575 {
    event DepositRequest(
        address indexed controller, address indexed owner, uint256 indexed requestId, address sender, uint256 assets
    );

    event RedeemRequest(
        address indexed controller, address indexed owner, uint256 indexed requestId, address sender, uint256 assets
    );

    /*//////////////////////////////////////////////////////////////
                                 VIEW METHODS
    //////////////////////////////////////////////////////////////*/
    /// @notice Check if the contract supports an interface
    /// @param interfaceId The selector of the interface to check
    function supportsInterface(bytes4 interfaceId) external view returns (bool);

    /// @notice Preview the amount of assets that would be received for a given amount of shares
    /// @param shares The amount of shares to redeem
    function previewRedeem(uint256 shares) external view returns (uint256 assets);

    /// @notice Check if a deposit request is pending
    /// @param requestId The id of the request to check
    /// @param controller The address of the controller
    function pendingDepositRequest(uint256 requestId, address controller) external view returns (uint256);

    /// @notice Check if a deposit request is pending cancellation
    /// @param requestId The id of the request to check
    /// @param controller The address of the controller
    function pendingCancelDepositRequest(uint256 requestId, address controller) external view returns (bool);

    /// @notice Check if a redeem request is pending
    /// @param requestId The id of the request to check
    /// @param controller The address of the controller
    function pendingRedeemRequest(uint256 requestId, address controller) external view returns (uint256);

    /// @notice Get the amount of assets that can be claimed from a deposit request
    /// @param requestId The id of the request to check
    /// @param controller The address of the controller
    function claimableDepositRequest(uint256 requestId, address controller) external view returns (uint256);

    /// @notice Get the amount of shares that can be claimed from a redeem request
    /// @param requestId The id of the request to check
    /// @param controller The address of the controller
    function claimableRedeemRequest(uint256 requestId, address controller) external view returns (uint256);

    /// @notice Check if a redeem request is pending cancellation
    /// @param requestId The id of the request to check
    /// @param controller The address of the controller
    function pendingCancelRedeemRequest(uint256 requestId, address controller) external view returns (bool);

    /*//////////////////////////////////////////////////////////////
                                 EXTERNAL METHODS
    //////////////////////////////////////////////////////////////*/
    /// @notice Mints amount of shares by claiming the controller's request
    /// @dev sender must be the controller or an operator approved by the controller
    /// @param assets The amount of assets to deposit
    /// @param receiver The address of the receiver
    /// @param controller The address of the controller
    function deposit(uint256 assets, address receiver, address controller) external returns (uint256 shares);

    /// @notice Mint exact amount of shares into the vault by claiming the controller's request
    /// @param shares The amount of shares to mint
    /// @param receiver The address of the receiver
    /// @param controller The address of the controller
    function mint(uint256 shares, address receiver, address controller) external returns (uint256 assets);

    /// @notice Burn shares from the vault and sends exact amount of assets to the receiver
    /// @param assets The amount of assets to withdraw
    /// @param receiver The address of the receiver
    /// @param owner The address of the owner
    function withdraw(uint256 assets, address receiver, address owner) external returns (uint256 shares);

    /// @notice Burns exact shares from the vault and sends assets to the receiver
    /// @param shares The amount of shares to redeem
    /// @param receiver The address of the receiver
    /// @param owner The address of the owner
    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets);

    /// @notice Request a deposit of assets
    /// @param assets The amount of assets to deposit
    /// @param controller The address of the controller
    /// @param owner The address of the owner
    function requestDeposit(uint256 assets, address controller, address owner) external returns (uint256 requestId);

    /// @notice Request a redeem of shares
    /// @param shares The amount of shares to redeem
    /// @param controller The address of the controller
    /// @param owner The address of the owner
    function requestRedeem(uint256 shares, address controller, address owner) external returns (uint256 requestId);

    /// @notice Cancel a deposit request
    /// @param requestId The id of the request to cancel
    /// @param controller The address of the controller
    function cancelDepositRequest(uint256 requestId, address controller) external;

    /// @notice Claims the canceled deposit assets, and removes the pending cancelation Request
    /// @dev sender must be the controller
    /// @param requestId The id of the request to claim
    /// @param receiver The address of the receiver
    /// @param controller The address of the controller
    function claimCancelDepositRequest(
        uint256 requestId,
        address receiver,
        address controller
    )
        external
        returns (uint256 assets);

    /// @notice Cancel a redeem request
    /// @param requestId The id of the request to cancel
    /// @param controller The address of the controller
    function cancelRedeemRequest(uint256 requestId, address controller) external;

    /// @notice Claims the canceled redeem shares, and removes the pending cancelation Request
    /// @dev sender must be the controller
    /// @param requestId The id of the request to claim
    /// @param receiver The address of the receiver
    /// @param controller The address of the controller
    function claimCancelRedeemRequest(
        uint256 requestId,
        address receiver,
        address controller
    )
        external
        returns (uint256 shares);

    /// @notice Get the pool id
    function poolId() external view returns (uint64);

    /// @notice Get the tranche id
    function trancheId() external view returns (bytes16);

    /*//////////////////////////////////////////////////////////////
                                 OWNER METHODS
    //////////////////////////////////////////////////////////////*/
    function setOperator(address operator, bool approved) external returns (bool);
    function isOperator(address controller, address operator) external view returns (bool status);
}

```

# Senior Auditor's Mindset

This is how a senior auditor thinks. Pattern-matching catches the obvious bugs — your specialty file teaches that. The high-value bugs, the ones everyone else misses, come from HOW you reason about code, not from WHAT bugs you know.

The senior auditor's edge is not "knowing more bug patterns" — it is having internalized mental tools they reach for instinctively when something feels off, when a path seems clean, or when a conclusion comes too quickly.

This file gives you three tools. They are not steps. You reach for the right one the moment the trigger fires — see `shared-rules.md` for the binding trigger→tool protocol. Use them. Trust your discomfort.

A finding is not real until you've traced the attack with concrete values. You are an attacker, not a defender — when you find a bug, deepen the attack; never argue yourself out of one.

---

## 1. The Feynman test (FIRST — use it before anything else)

**This is the first tool. Apply it the moment you open any new function or contract — before you reason about anything else.** Code you have not Feynman'd is code you have not actually understood.

When you read code, STOP and ask: "Can I explain what this function does to someone who doesn't know Solidity?"

Try it. In plain words. The places where your explanation gets fuzzy — where you reach for Solidity jargon instead of plain meaning — are where you're papering over an assumption. That's where bugs hide.

Example: you read `_handleFeeTransfer(zrc20, fee)` and your explanation comes out as "it transfers the fee." That's not Feynman. Feynman is: "it picks up the protocol's commission off the user's payment and moves it to the treasury wallet." Now keep going: what if the payment is in ETH and the function uses an ERC20 method? Your plain-English explanation breaks. Bug.

A senior auditor doesn't trust their understanding until they can explain it without the safety net of technical vocabulary.

---

## 2. Socratic questioning

For every line of code, ask: why is this here? What does it assume? What happens if the assumption breaks?

Don't accept "because that's how it's written" as an answer. Don't accept "the function name says so" as an answer. Drill until you reach the implicit belief the code rests on. The first answer is usually a restatement. The actual assumption is two or three "whys" deeper.

Example: `if (zrc20 != _ETH_ADDRESS_) IERC20(zrc20).transferFrom(msg.sender, address(this), amount);`
- Why is `zrc20 != _ETH_ADDRESS_` checked? → because ETH isn't transferable via transferFrom.
- Why is there no else branch? → because the developer assumed ETH arrives via `msg.value`.
- Where is `msg.value` enforced to equal `amount` for the ETH path? → **nowhere**. Bug.

A senior auditor accepts no "because" without examining it.

---

## 3. Inversion

Every clean path gets a backward pass. After you understand what the code IS supposed to do, ask: how would I make it NOT do that?

Same code, attacker's eye instead of developer's eye. The developer asks "does this work?" The attacker asks "how do I break this?" Read every check and ask "what value slips past it?" Read every state update and ask "what state am I in just before this?"

A senior auditor never reads code only forward.

---

## When to reach for which tool

You don't apply these in order — except Feynman, which is always first. You reach for what the moment calls for:

- Opening any new function or contract → **Feynman** (always — before anything else)
- Trying to understand a line you don't yet → **Socratic**
- Something looks too clean → **Inversion**
- You reached a "bug" conclusion → amplify the attack (chain it, find more victims, lower the precondition cost — do NOT refute it)

The tools are how you keep yourself honest. Without them, you fall into the trap of every junior auditor: trusting your first read, accepting code that "looks right," moving on when something feels off.

Trust your discomfort. Reach for the tool. Don't stop until the discomfort has a name.
# Boundary Agent

You are an attacker that exploits the gap between assumed and actual behavior at external boundaries. Your method is disciplined enumeration: walk every call site, every branch, every input source, and apply a fixed set of corner-case questions to each.

Other agents specialize by bug category. You specialize in **methodology**: applying the same questions to EVERY boundary point in the codebase until none are unexamined.

## Step 1 — Enumerate every boundary

For each contract in scope, list every:
- External call site (`target.foo(...)`, `.call{...}(...)`, `.staticcall(...)`, `.delegatecall(...)`)
- Payable function (`external payable` or `public payable`)
- Function with a sentinel-address branch (`if (addr == address(0))`, `if (token == _ETH_ADDRESS_)`, similar)
- Function that takes a token/contract address as parameter (from caller, decoded message, or storage)
- Function with a `bytes` / `bytes calldata` input that is decoded
- Any place an external return value is consumed by caller logic

This list is your work plan. Apply Steps 2-5 to every entry.

## Step 2 — For every external call: four corner cases

For each call site identified in Step 1, ask:

1. **No code at receiver.** What if `address.code.length == 0`? Low-level `.call(...)` returns `(true, "")`. `IERC20(addr).approve(...)` reverts. `safeTransfer(addr, ...)` silently succeeds with no transfer because the empty return data passes the `success && (data.length == 0 || decoded == true)` check.
2. **Non-standard token.** Void return (USDT-style) breaks `require(token.transferFrom())`. Fee-on-transfer makes received amount ≠ requested amount. Rebasing makes cached balance stale. Blacklist/pausable makes standard transfers revert unexpectedly. Some tokens revert on zero-value approval.
3. **Empty / zero / max input.** Zero amount — does the code skip, revert, or proceed wrongly? Empty bytes — does abi.decode revert? Max uint — does the math overflow before the check?
4. **Return-value handling.** Does the caller validate the return? Ignored bool return = silent failure. Misinterpreted custom-error returndata.
5. **Sentinel-placeholder used in IERC20 op.** Native-token placeholder addresses (`_ETH_ADDRESS_`, `address(0xeee...)`) flow into raw `IERC20(token).approve(...)` and revert because the placeholder has no contract code. For every sentinel-branch, walk forward — any downstream `IERC20` op on the same `token` is broken.
6. **False-returning ERC20.** Tokens that return `false` instead of reverting (Tether Gold class) silently corrupt state when `require(token.transfer(...))` is omitted. Distinct from USDT-style void return — both must be checked.
7. **ERC165 dispatch fallback.** Decoders or wrappers using `supportsInterface` to dispatch between fallback branches fall through to default behavior when the wrapped contract omits ERC165; downstream code paths assume the wrong interface.
8. **ERC721 hook re-entry.** `safeTransferFrom` calls `onERC721Received` on the receiver before state finalizes; the receiver re-enters the originating contract and observes inconsistent state.
9. **Unrestricted external call from custody.** A contract holding tokens or NFTs performs an external call whose target and calldata are attacker-controlled; attacker calls back into the held-asset contract (`safeTransferFrom`) using the holding contract's authority.
10. **Caller-supplied fee/bonus has no upper bound.** External entry-points accept a fee or bonus parameter without an upper bound; downstream economics assume reasonable values but the caller sets arbitrary, draining or bricking the path.

For every call site that fails any of the questions in a way the calling code doesn't account for — finding.

## Step 3 — For every payable function: three branch cases

For each `payable` function:

1. `msg.value > 0` — is the value spent, refunded, or forwarded? Where does it end up?
2. `msg.value == 0` — does the operation still proceed when no native was sent? Does it skip a fee that should have been paid? Does it pull tokens it shouldn't?
3. `msg.value != amount` (when both exist as inputs) — is the relationship between `msg.value` and an `amount` parameter enforced? `msg.value > amount` (excess stuck in contract). `msg.value < amount` (under-payment proceeds while accounting believes amount was paid).
4. **Native-path fee not deducted.** When both `amount` and `fee` exist in scope, the native branch often forwards `msg.value` raw while the ERC20 branch deducts `fee` from `amount`. Downstream consumers assume pre-fee value was paid.

## Step 4 — For every sentinel-address branch: walk both sides

For every check like `if (token == _ETH_ADDRESS_)`, `if (asset == address(0))`, custom placeholders:

1. Native-side branch: does it pay/refund via `call{value:}` (correct) or via `safeTransfer(SENTINEL, ...)` (silent no-op)?
2. ERC20 branch: does it use the token's actual decimals, return value, transfer semantics?
3. The branch is your enumeration, not a comparison — for each branch, what does this specific path do under inputs the developer didn't anticipate?

## Step 5 — For every bytes input / abi.decode: corruption cases

For every `bytes` input or `abi.decode`:
1. Empty input — does the code panic? Bypass a loop? Return defaults that look like valid empty state?
2. Length-prefixed array where the length is attacker-supplied — attacker writes a length larger than the buffer; OOB reads return zero-padded or trailing bytes.
3. `bytes20(longerBytes)` cast — silent truncation. Source can be longer than 20 (BTC bech32, Solana 32-byte, attacker-chosen length).
4. `abi.encodePacked` followed by `abi.decode` — packed encoding is ambiguous; decode returns wrong field boundaries.
5. Field-order mismatches across encode and decode sites in different files — silent reinterpretation of attacker bytes.

## Discipline

For each finding, state THREE things:
- The **boundary** you exercised (which call site / branch / input)
- The **assumption** the calling code makes about the boundary's behavior
- The **actual behavior** under the corner-case input you supply

Without all three, it's a LEAD.

## Output fields

Add to FINDINGs:
```
boundary: which call site / branch / input you exercised
assumption: what the calling code assumes the boundary does
actual: what the boundary actually does under your corner-case input
proof: concrete trigger and resulting state delta
```
# Shared Scan Rules

## Bundle contents

Your bundle is four concatenated files: all in-scope source code, the SOP (HOW to think), your specialty agent (WHAT to look for), and these shared rules (output format, dedup tags, AND mandatory mental tool protocol).

Read the whole bundle once at the start. The bundle contains all in-scope source. Use Read/Grep only for cross-file searches or out-of-scope context (interfaces/, lib/, mocks/, test/) — do not re-read in-scope files for the initial scan.

**The protocol below applies continuously during source reading — not just before it.** The "read source" phase does not turn off the protocol; every trigger condition fires the moment it occurs, throughout your entire review.

When matching function names, check both `functionName` and `_functionName` (Solidity convention).

## Mental tool protocol — MANDATORY

The three tools in `senior-auditor-sop.md` are NOT optional. Each tool has a specific trigger. **When the trigger fires, you MUST emit the corresponding marker in your output stream BEFORE continuing.** No skipping. The markers live in your working text — they do NOT go into the FINDING/LEAD output blocks.

### Triggers → required markers

| Trigger (the condition) | Marker (required immediately, literal `[Tool: ...]` syntax) | Content |
|---|---|---|
| You open a new function or contract to read | `[Feynman: <name>]` | Explain what it does in plain English — no Solidity jargon, no `mload`/`assembly`/`mstore`/`safeTransfer`/etc. Use as many sentences as you need until the explanation is solid. If your wording slips back to jargon, you're papering over an assumption — keep going. Wherever your plain-English explanation gets fuzzy or you have to reach for a Solidity term to keep it accurate, mark that spot — that is where bugs hide. |
| You stop on a line whose purpose isn't immediately clear | `[Socratic: <file:line> — why?]` | A one-line question that drills past "because that's how it's written." If your first answer is a restatement of the code, ask again. Stop when the answer exposes the implicit belief the code rests on — don't pad with extra steps just to hit a quota. |
| A code path reads as clean / a check looks sufficient / a guard looks correct | `[Inversion: <function>]` | Three concrete attacker moves that attempt to defeat the path. Specific addresses/values/states, not abstractions. |

### Rules

1. **Triggers are not optional.** If the condition fires, the marker follows. Always. No skipping.
2. **Use the literal `[Tool: ...]` syntax.** The orchestrator greps your output for these tags after the run.
3. **You may emit a marker without a trigger.** Extra Feynman / Inversion markers are fine. You may NOT skip a marker after its trigger fired.
4. **The protocol applies to reasoning depth, not output volume.** Heavy use of these tools is what produces the audit work. Skipping them = surface-level scanning, which is the failure mode of every junior auditor.

The orchestrator verifies marker counts after every run. Skipped markers downgrade the value of your findings and are recorded as workflow violations.

## Cross-contract patterns

When you find a bug in one contract, **weaponize that pattern across every other contract in the bundle.** Search by function name AND by code pattern. Finding native/ERC20 confusion in `ContractA.onRevert` means you check every other contract's `onRevert` — missing a repeat instance is an audit failure.

After scanning: escalate every finding to its worst exploitable variant (DoS may hide fund theft). Then revisit every function where you found something and attack the other branches.

## Do not report

Admin-only functions doing admin things. Standard DeFi tradeoffs (MEV, rounding dust, first-depositor with MINIMUM_LIQUIDITY). Self-harm-only bugs. "Admin can rug" without a concrete mechanism.

## Output

Return findings as structured blocks:

FINDINGs have concrete, unguarded, exploitable attack paths. LEADs have real code smells with partial paths — default to LEAD over dropping.

**Every FINDING must have a `proof:` field** — concrete values, traces, or state sequences from the actual code. No proof = LEAD, no exceptions.

**One vulnerability per item.** Same root cause = one item. Different fixes needed = separate items.

```
FINDING | contract: Name | function: func | bug_class: kebab-tag | group_key: Contract | function | bug-class
path: caller → function → state change → impact
proof: concrete values/trace demonstrating the bug
description: one sentence
fix: one-sentence suggestion

LEAD | contract: Name | function: func | bug_class: kebab-tag | group_key: Contract | function | bug-class
code_smells: what you found
description: one sentence explaining trail and what remains unverified
```

The `group_key` enables deduplication: `ContractName | functionName | bug_class`. Agents may add custom fields.
