# AST Facts (Compiler-Verified)

MODE: regex-fallback

> Extraction mode: regex-fallback
> Project root: /Volumes/Dumebi-SSD/Bounty/superform-v2-periphery/v2-periphery
> Scope directory: /Volumes/Dumebi-SSD/Bounty/superform-v2-periphery/v2-periphery/src
> Extraction timestamp: 2026-06-21T19:04:49Z

## Inheritance Tree
| Contract | File | Inherits From |
|----------|------|---------------|
| Bank | src/Bank.sol | ReentrancyGuard |
| SuperBank | src/SuperBank.sol | ISuperBank,Bank |
| SuperGovernor | src/SuperGovernor.sol | ISuperGovernor,AccessControl |
| SuperVault | src/SuperVault/SuperVault.sol | Initializable,ERC20Upgradeable,ISuperVault,ReentrancyGuardUpgradeable,EIP712Upgradeable |
| SuperVaultAggregator | src/SuperVault/SuperVaultAggregator.sol | ISuperVaultAggregator |
| SuperVaultBatchOperator | src/SuperVault/SuperVaultBatchOperator.sol | ISuperVaultBatchOperator,AccessControl |
| SuperVaultEscrow | src/SuperVault/SuperVaultEscrow.sol | ISuperVaultEscrow |
| SuperVaultExecutor | src/SuperVault/SuperVaultExecutor.sol | ISuperVaultExecutor,IAccount,AccessControl,ReentrancyGuard |
| SuperVaultStrategy | src/SuperVault/SuperVaultStrategy.sol | ISuperVaultStrategy,Initializable,ReentrancyGuardUpgradeable |
| Up | src/UP/Up.sol | ERC20,ERC20Permit,Ownable2Step |
| UpOFT | src/UP/UpOFT.sol | OFT |
| UpOFTAdapter | src/UP/UpOFTAdapter.sol | OFTAdapter |
| ValidatorBonding | src/ValidatorBonding.sol | IValidatorBonding,AccessControl,ReentrancyGuard |
| AbstractMorphoOracle | src/oracles/AbstractMorphoOracle.sol | AbstractYieldSourceOracle,AccessControl |
| ECDSAPPSOracle | src/oracles/ECDSAPPSOracle.sol | IECDSAPPSOracle,EIP712 |
| FixedPriceOracle | src/oracles/FixedPriceOracle.sol | Ownable |
| MorphoBorrowCostOracle | src/oracles/MorphoBorrowCostOracle.sol | AbstractMorphoOracle |
| MorphoLendYieldSourceOracle | src/oracles/MorphoLendYieldSourceOracle.sol | AbstractMorphoOracle |
| SuperOracle | src/oracles/SuperOracle.sol | SuperOracleBase |
| SuperOracleBase | src/oracles/SuperOracleBase.sol | ISuperOracle,IOracle |
| SuperOracleL2 | src/oracles/SuperOracleL2.sol | SuperOracleBase,ISuperOracleL2 |
| SuperformGasOracle | src/oracles/SuperformGasOracle.sol | AggregatorV3Interface,AccessControl |

## Function Registry
### SuperBank (src/SuperBank.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| _onlyBankManager | internal | view |  |
| distribute | external | nonpayable | onlyBankManager |
| executeHooks | external | payable | onlyBankManager |
| _getMerkleRootForHook | internal | view |  |
| _isHookRegistered | internal | view |  |

### SuperGovernor (src/SuperGovernor.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| setAddress | external | nonpayable |  |
| changePrimaryManager | internal | nonpayable | function,changePrimaryManager( |
| resetHighWaterMark | external | nonpayable |  |
| freezeManagerTakeover | external | nonpayable |  |
| changeHooksRootUpdateTimelock | external | nonpayable |  |
| proposeGlobalHooksRoot | external | nonpayable |  |
| setGlobalHooksRootVetoStatus | external | nonpayable |  |
| setStrategyHooksRootVetoStatus | external | nonpayable |  |
| setOracleMaxStaleness | external | nonpayable |  |
| setOracleFeedMaxStaleness | external | nonpayable |  |
| setOracleFeedMaxStalenessBatch | internal | nonpayable | function,setOracleFeedMaxStalenessBatch( |
| queueOracleUpdate | internal | nonpayable | function,queueOracleUpdate( |
| executeOracleUpdate | external | nonpayable |  |
| queueOracleProviderRemoval | external | nonpayable |  |
| batchSetOracleUptimeFeed | internal | nonpayable | function,batchSetOracleUptimeFeed( |
| registerHook | external | nonpayable |  |
| unregisterHook | external | nonpayable |  |
| setValidatorConfig | internal | nonpayable | function,setValidatorConfig( |
| setActivePPSOracle | external | nonpayable |  |
| proposeActivePPSOracle | external | nonpayable |  |
| executeActivePPSOracleChange | external | nonpayable |  |
| cancelOracleProviderRemoval | external | nonpayable |  |
| executeOracleProviderRemoval | external | nonpayable |  |
| proposeFee | external | nonpayable |  |
| executeFeeUpdate | external | nonpayable |  |
| executeUpkeepClaim | external | nonpayable |  |
| setGasInfo | external | nonpayable |  |
| proposeUpkeepPaymentsChange | external | nonpayable |  |
| executeUpkeepPaymentsChange | external | nonpayable |  |
| proposeMinStaleness | external | nonpayable |  |
| executeMinStalenessChange | external | nonpayable |  |
| proposeSuperBankHookMerkleRoot | external | nonpayable |  |
| executeSuperBankHookMerkleRootUpdate | external | nonpayable |  |
| SUPER_GOVERNOR_ROLE | external | pure |  |
| GOVERNOR_ROLE | external | pure |  |
| BANK_MANAGER_ROLE | external | pure |  |
| GAS_MANAGER_ROLE | external | pure |  |
| ORACLE_MANAGER_ROLE | external | pure |  |
| GUARDIAN_ROLE | external | pure |  |
| getAddress | external | view |  |
| isManagerTakeoverFrozen | external | view |  |
| isHookRegistered | external | view |  |
| getRegisteredHooks | external | view |  |
| getValidatorConfig | internal | nonpayable |  |
| isValidator | external | view |  |
| isGuardian | external | view |  |
| getValidators | external | view |  |
| getValidatorsCount | external | view |  |
| getValidatorAt | external | view |  |
| getProposedActivePPSOracle | external | view |  |
| getPPSOracleQuorum | external | view |  |
| getActivePPSOracle | external | view |  |
| isActivePPSOracle | external | view |  |
| getFee | external | view |  |
| getGasInfo | external | view |  |
| getUpkeepCostPerSingleUpdate | external | view |  |
| getMinStaleness | external | view |  |
| getProposedMinStaleness | external | view |  |
| getSuperBankHookMerkleRoot | external | view |  |
| getProposedSuperBankHookMerkleRoot | internal | nonpayable |  |
| isUpkeepPaymentsEnabled | external | view |  |
| getProposedUpkeepPaymentsStatus | external | view |  |
| supportsInterface | public | view |  |
| _convertGasToUpkeepToken | internal | view |  |

### SuperVault (src/SuperVault/SuperVault.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| initialize | internal | nonpayable | function,initialize( |
| deposit | public | nonpayable |  |
| mint | public | nonpayable |  |
| requestRedeem | external | nonpayable |  |
| cancelRedeemRequest | internal | nonpayable | function,cancelRedeemRequest( |
| claimCancelRedeemRequest | internal | nonpayable | function,claimCancelRedeemRequest( |
| setOperator | external | nonpayable |  |
| authorizeOperator | internal | nonpayable | function,authorizeOperator( |
| getEscrowedAssets | external | view |  |
| pendingRedeemRequest | internal | nonpayable | function,pendingRedeemRequest( |
| claimableRedeemRequest | internal | nonpayable | function,claimableRedeemRequest( |
| pendingCancelRedeemRequest | internal | nonpayable | function,pendingCancelRedeemRequest( |
| claimableCancelRedeemRequest | internal | nonpayable | function,claimableCancelRedeemRequest( |
| authorizations | external | view |  |
| DOMAIN_SEPARATOR | public | view |  |
| invalidateNonce | external | nonpayable |  |
| decimals | public | view |  |
| asset | public | view |  |
| totalAssets | external | view |  |
| convertToShares | public | view |  |
| convertToAssets | public | view |  |
| maxDeposit | public | view |  |
| maxMint | external | view |  |
| maxWithdraw | public | view |  |
| maxRedeem | public | view |  |
| previewDeposit | public | view |  |
| previewMint | public | view |  |
| previewWithdraw | internal | nonpayable | function,previewWithdraw( |
| previewRedeem | internal | nonpayable | function,previewRedeem( |
| withdraw | internal | nonpayable | function,withdraw( |
| redeem | internal | nonpayable | function,redeem( |
| burnShares | external | nonpayable |  |
| supportsInterface | public | pure |  |
| _validateController | internal | view |  |
| _validateControllerAndReceiver | internal | view |  |
| _isOperator | internal | view |  |
| _isValidSignature | internal | pure |  |
| _getStoredPPS | internal | view |  |
| _canAcceptDeposits | internal | view |  |
| _getAggregatorAddress | internal | view |  |
| _getManagementFeeConfig | internal | view |  |

### SuperVaultAggregator (src/SuperVault/SuperVaultAggregator.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| _onlyPPSOracle | internal | view |  |
| _validStrategy | internal | view |  |
| createVault | internal | nonpayable |  |
| forwardPPS | external | nonpayable | onlyPPSOracle |
| updatePPSAfterSkim | external | nonpayable |  |
| depositUpkeep | external | nonpayable |  |
| claimUpkeep | external | nonpayable |  |
| proposeWithdrawUpkeep | external | nonpayable |  |
| executeWithdrawUpkeep | external | nonpayable |  |
| pauseStrategy | external | nonpayable |  |
| unpauseStrategy | external | nonpayable |  |
| addSecondaryManager | external | nonpayable |  |
| removeSecondaryManager | external | nonpayable |  |
| updateDeviationThreshold | external | nonpayable |  |
| changeGlobalLeavesStatus | internal | nonpayable | function,changeGlobalLeavesStatus( |
| changePrimaryManager | internal | nonpayable | function,changePrimaryManager( |
| proposeChangePrimaryManager | internal | nonpayable | function,proposeChangePrimaryManager( |
| cancelChangePrimaryManager | external | nonpayable |  |
| executeChangePrimaryManager | external | nonpayable |  |
| resetHighWaterMark | external | nonpayable |  |
| setHooksRootUpdateTimelock | external | nonpayable |  |
| proposeGlobalHooksRoot | external | nonpayable |  |
| executeGlobalHooksRootUpdate | external | nonpayable |  |
| setGlobalHooksRootVetoStatus | external | nonpayable |  |
| proposeStrategyHooksRoot | external | nonpayable |  |
| executeStrategyHooksRootUpdate | external | nonpayable |  |
| setStrategyHooksRootVetoStatus | external | nonpayable |  |
| proposeMinUpdateIntervalChange | internal | nonpayable | function,proposeMinUpdateIntervalChange( |
| executeMinUpdateIntervalChange | external | nonpayable |  |
| cancelMinUpdateIntervalChange | external | nonpayable |  |
| getProposedMinUpdateInterval | internal | nonpayable |  |
| isGlobalHooksRootVetoed | external | view |  |
| isStrategyHooksRootVetoed | external | view |  |
| getSuperVaultsCount | external | view |  |
| getSuperVaultStrategiesCount | external | view |  |
| getSuperVaultEscrowsCount | external | view |  |
| getCurrentNonce | external | view |  |
| getHooksRootUpdateTimelock | external | view |  |
| getPPS | external | view |  |
| getLastUpdateTimestamp | external | view |  |
| getMinUpdateInterval | external | view |  |
| getMaxStaleness | external | view |  |
| getDeviationThreshold | internal | nonpayable |  |
| isStrategyPaused | external | view |  |
| isPPSStale | external | view |  |
| getLastUnpauseTimestamp | external | view |  |
| getUpkeepBalance | external | view |  |
| getMainManager | external | view |  |
| getPendingManagerChange | internal | nonpayable |  |
| isMainManager | public | view |  |
| getSecondaryManagers | external | view |  |
| isSecondaryManager | external | view |  |
| isAnyManager | public | view |  |
| getAllSuperVaults | external | view |  |
| superVaults | external | view |  |
| getAllSuperVaultStrategies | external | view |  |
| superVaultStrategies | external | view |  |
| getAllSuperVaultEscrows | external | view |  |
| superVaultEscrows | external | view |  |
| validateHook | external | view |  |
| validateHooks | internal | nonpayable | function,validateHooks( |
| getGlobalHooksRoot | external | view |  |
| getProposedGlobalHooksRoot | external | view |  |
| isGlobalHooksRootActive | external | view |  |
| getStrategyHooksRoot | external | view |  |
| getProposedStrategyHooksRoot | internal | nonpayable |  |
| _forwardPPS | internal | nonpayable |  |
| _createLeaf | internal | pure |  |
| _validateSingleHook | internal | nonpayable | function |
| _getSuperBank | internal | view |  |

### SuperVaultBatchOperator (src/SuperVault/SuperVaultBatchOperator.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| batchWithdraw | external | nonpayable |  |
| batchRedeem | external | nonpayable |  |
| batchEmergencyWithdraw | external | nonpayable |  |
| _isValidRequest | internal | pure |  |

### SuperVaultEscrow (src/SuperVault/SuperVaultEscrow.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| _onlyVault | internal | view |  |
| initialize | external | nonpayable |  |
| escrowShares | external | nonpayable | onlyVault |
| returnShares | external | nonpayable | onlyVault |
| returnAssets | external | nonpayable | onlyVault |

### SuperVaultExecutor (src/SuperVault/SuperVaultExecutor.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| grantSessionKey | internal | nonpayable | function,grantSessionKey( |
| grantSessionKeysBatch | internal | nonpayable | function,grantSessionKeysBatch( |
| revokeSessionKey | external | nonpayable |  |
| revokeSessionKeysBatch | external | nonpayable |  |
| invalidateAllSessionKeys | external | nonpayable |  |
| executeHooks | internal | nonpayable | function,executeHooks( |
| fulfillCancelRedeemRequests | external | nonpayable | nonReentrant |
| fulfillRedeemRequests | internal | nonpayable | function,fulfillRedeemRequests( |
| skimPerformanceFee | external | nonpayable | nonReentrant |
| pauseStrategy | external | nonpayable | nonReentrant |
| unpauseStrategy | external | nonpayable | nonReentrant |
| validateUserOp | internal | nonpayable | function,validateUserOp( |
| executeFromEntryPoint | internal | nonpayable | function,executeFromEntryPoint( |
| sweepETH | external | nonpayable |  |
| isSessionKeyValid | external | view |  |
| isSessionKeyValidForPermission | internal | nonpayable | function,isSessionKeyValidForPermission( |
| getSessionKeyPermissions | external | view |  |
| getSessionKeyData | internal | nonpayable | function,getSessionKeyData( |
| getStrategyGeneration | external | view |  |
| _executeHooksInternal | internal | nonpayable | function |
| _isSessionKeyValidForPermission | internal | nonpayable | function |
| _toBit | internal | pure |  |
| _permissionsToMask | internal | pure |  |
| _validatePrimaryManager | internal | view |  |
| _validatePrimaryManager | internal | view |  |
| _validateSessionKey | internal | view |  |
| _validateSessionKey | internal | nonpayable | function |
| _grantSessionKey | internal | nonpayable |  |
| _revokeSessionKey | internal | nonpayable |  |
| _getAggregator | internal | view |  |

### SuperVaultStrategy (src/SuperVault/SuperVaultStrategy.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| initialize | external | nonpayable | initializer |
| handleOperations4626Deposit | external | nonpayable |  |
| handleOperations4626Mint | internal | nonpayable | function,handleOperations4626Mint( |
| quoteMintAssetsGross | external | view |  |
| handleOperations7540 | external | nonpayable |  |
| executeHooks | external | payable | nonReentrant |
| fulfillCancelRedeemRequests | external | nonpayable | nonReentrant |
| fulfillRedeemRequests | internal | nonpayable | function,fulfillRedeemRequests( |
| skimPerformanceFee | external | nonpayable | nonReentrant |
| manageYieldSource | external | nonpayable |  |
| manageYieldSources | internal | nonpayable | function,manageYieldSources( |
| changeFeeRecipient | external | nonpayable |  |
| proposeVaultFeeConfigUpdate | internal | nonpayable | function,proposeVaultFeeConfigUpdate( |
| executeVaultFeeConfigUpdate | external | nonpayable |  |
| resetHighWaterMark | external | nonpayable |  |
| managePPSExpiration | external | nonpayable |  |
| setRedeemSlippage | external | nonpayable |  |
| getVaultInfo | external | view |  |
| getConfigInfo | external | view |  |
| getStoredPPS | public | view |  |
| getSuperVaultState | external | view |  |
| getYieldSource | external | view |  |
| getYieldSourcesList | external | view |  |
| getYieldSources | external | view |  |
| getYieldSourcesCount | external | view |  |
| vaultUnrealizedProfit | external | view |  |
| containsYieldSource | external | view |  |
| pendingRedeemRequest | external | view |  |
| claimableWithdraw | external | view |  |
| pendingCancelRedeemRequest | external | view |  |
| claimableCancelRedeemRequest | external | view |  |
| getAverageWithdrawPrice | external | view |  |
| previewExactRedeem | internal | nonpayable |  |
| previewExactRedeemBatch | internal | nonpayable |  |
| _processSingleHookExecution | internal | nonpayable | function |
| _processExactFulfillmentBatch | internal | nonpayable | function |
| _getSuperVaultAggregator | internal | view |  |
| _isManager | internal | view |  |
| _isPrimaryManager | internal | view |  |
| _manageYieldSource | internal | nonpayable |  |
| _addYieldSource | internal | nonpayable |  |
| _updateYieldSourceOracle | internal | nonpayable |  |
| _removeYieldSource | internal | nonpayable |  |
| _proposePPSExpiration | internal | nonpayable |  |
| _updatePPSExpiration | internal | nonpayable |  |
| _cancelPPSExpirationProposalUpdate | internal | nonpayable |  |
| _isRegisteredHook | private | view |  |
| _decodeHookUsePrevHookAmount | private | pure |  |
| _handleRequestRedeem | private | nonpayable |  |
| _handleCancelRedeemRequest | private | nonpayable |  |
| _handleClaimCancelRedeem | private | nonpayable |  |
| _handleClaimRedeem | private | nonpayable |  |
| _safeTokenTransfer | private | nonpayable |  |
| _getTokenBalance | private | view |  |
| _requireVault | internal | view |  |
| _isPaused | internal | view |  |
| _isPPSStale | internal | view |  |
| _isPPSNotUpdated | internal | view |  |
| _validateStrategyState | internal | view |  |
| _validateHook | internal | nonpayable | function |

### Up (src/UP/Up.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| mint | external | nonpayable | onlyOwner |

### UpOFT (src/UP/UpOFT.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| sweepNative | external | payable | onlyOwner |

### UpOFTAdapter (src/UP/UpOFTAdapter.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| sweepNative | external | payable | onlyOwner |

### ValidatorBonding (src/ValidatorBonding.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| bond | external | nonpayable |  |
| bondFor | external | nonpayable |  |
| approveBondFor | external | nonpayable |  |
| revokeBondForApproval | external | nonpayable |  |
| addBond | external | nonpayable | nonReentrant |
| updateDelegateKey | external | nonpayable | nonReentrant |
| requestUnbond | external | nonpayable | nonReentrant |
| executeUnbond | external | nonpayable | nonReentrant |
| cancelUnbond | external | nonpayable | nonReentrant |
| slash | internal | nonpayable | function,slash( |
| proposeMinimumBond | external | nonpayable |  |
| executeMinimumBondUpdate | external | nonpayable |  |
| proposeUnbondingPeriod | external | nonpayable |  |
| executeUnbondingPeriodUpdate | external | nonpayable |  |
| cancelProposedChange | external | nonpayable |  |
| proposeParameterTimelock | external | nonpayable |  |
| executeParameterTimelockUpdate | external | nonpayable |  |
| isBonded | external | view |  |
| getBond | external | view |  |
| getOperators | external | view |  |
| getActiveOperators | external | view |  |
| getOperatorCount | external | view |  |
| getBondForApproval | external | view |  |
| getPendingChange | external | view |  |
| _bondFor | internal | nonpayable | function |
| _onlyOperatorOrBeneficiary | internal | view |  |

### ECDSAPPSOracle (src/oracles/ECDSAPPSOracle.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| domainSeparator | external | view |  |
| updatePPS | external | nonpayable |  |
| validateProofs | external | view |  |
| validateProofs | public | view |  |
| _validateProofs | internal | view |  |
| _processBatchStrategies | internal | nonpayable | function |
| _processIndividualStrategy | internal | nonpayable | function |
| _forwardValidEntries | internal | nonpayable |  |

### FixedPriceOracle (src/oracles/FixedPriceOracle.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| setPrice | external | nonpayable | onlyOwner |
| setDecimals | external | nonpayable | onlyOwner |
| decimals | external | view |  |
| description | external | pure |  |
| version | external | pure |  |
| getRoundData | internal | nonpayable |  |
| latestRoundData | internal | nonpayable |  |
| latestAnswer | external | view |  |
| getTimestamp | external | view |  |
| phaseId | external | pure |  |
| phaseAggregators | external | view |  |

### MorphoBorrowCostOracle (src/oracles/MorphoBorrowCostOracle.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| getPricePerShare | public | view |  |
| getAssetOutput | internal | nonpayable | function,getAssetOutput( |
| getShareOutput | internal | nonpayable | function,getShareOutput( |
| getWithdrawalShareOutput | internal | nonpayable | function,getWithdrawalShareOutput( |
| getBalanceOfOwner | internal | nonpayable | function,getBalanceOfOwner( |
| getTVLByOwnerOfShares | internal | nonpayable | function,getTVLByOwnerOfShares( |
| getTVL | public | view |  |

### MorphoLendYieldSourceOracle (src/oracles/MorphoLendYieldSourceOracle.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| getPricePerShare | public | view |  |
| getAssetOutput | internal | nonpayable | function,getAssetOutput( |
| getShareOutput | internal | nonpayable | function,getShareOutput( |
| getWithdrawalShareOutput | internal | nonpayable | function,getWithdrawalShareOutput( |
| getBalanceOfOwner | internal | nonpayable | function,getBalanceOfOwner( |
| getTVLByOwnerOfShares | internal | nonpayable | function,getTVLByOwnerOfShares( |
| getTVL | public | view |  |

### SuperOracleL2 (src/oracles/SuperOracleL2.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| batchSetUptimeFeed | internal | nonpayable | function,batchSetUptimeFeed( |
| _getQuoteFromOracle | internal | nonpayable | function |

### SuperformGasOracle (src/oracles/SuperformGasOracle.sol)
| Function | Visibility | Mutability | Modifiers |
|----------|-----------|------------|-----------|
| setGasPrice | external | nonpayable |  |
| setUseBlockTimestamp | external | nonpayable |  |
| useBlockTimestamp | external | view |  |
| decimals | external | pure |  |
| description | external | pure |  |
| version | external | pure |  |
| getRoundData | internal | nonpayable |  |
| latestRoundData | internal | nonpayable |  |
| latestAnswer | external | view |  |

## Call Graph (External Calls)
| Source File | Line | Call Pattern |
|-----------|------|-------------|
| src/SuperBank.sol | 77 | `IERC20(upToken).safeTransfer(supStrategyVault, supAmount);` |
| src/SuperBank.sol | 81 | `IERC20(upToken).safeTransfer(treasury, treasuryAmount);` |
| src/SuperVault/SuperVault.sol | 150 | `_asset.safeTransferFrom(msg.sender, address(strategy), assets);` |
| src/SuperVault/SuperVault.sol | 171 | `_asset.safeTransferFrom(msg.sender, address(strategy), assets);` |
| src/SuperVault/SuperVaultAggregator.sol | 364 | `IERC20(upkeepToken).safeTransferFrom(msg.sender, address(this), amount);` |
| src/SuperVault/SuperVaultAggregator.sol | 387 | `IERC20(upkeepToken).safeTransfer(_superBank, amount);` |
| src/SuperVault/SuperVaultAggregator.sol | 441 | `IERC20(upkeepToken).safeTransfer(mainManager, withdrawalAmount);` |
| src/SuperVault/SuperVaultBatchOperator.sol | 116 | `IERC20(token).safeTransfer(to, balance);` |
| src/SuperVault/SuperVaultEscrow.sol | 55 | `IERC20(vault).safeTransferFrom(from, address(this), amount);` |
| src/SuperVault/SuperVaultEscrow.sol | 62 | `IERC20(vault).safeTransfer(to, amount);` |
| src/SuperVault/SuperVaultEscrow.sol | 70 | `IERC20(IERC4626(vault).asset()).safeTransfer(to, amount);` |
| src/SuperVault/SuperVaultStrategy.sol | 364 | `_asset.safeTransfer(ISuperVault(_vault).escrow(), vars.totalNetAssetsOut);` |
| src/SuperVault/SuperVaultStrategy.sol | 1051 | `if (amount > 0) IERC20(token).safeTransfer(recipient, amount);` |
| src/ValidatorBonding.sol | 185 | `SUP_TOKEN.safeTransferFrom(msg.sender, address(this), amount);` |
| src/ValidatorBonding.sol | 273 | `SUP_TOKEN.safeTransfer(beneficiary, amount);` |
| src/ValidatorBonding.sol | 352 | `SUP_TOKEN.safeTransfer(recipient, amount);` |
| src/ValidatorBonding.sol | 566 | `SUP_TOKEN.safeTransferFrom(msg.sender, address(this), amount);` |

## Modifier Definitions
| Contract | Modifier |
|----------|----------|
| SuperBank | onlyBankManager |
| SuperVaultAggregator | onlyPPSOracle |
| SuperVaultAggregator | validStrategy |
| SuperVaultEscrow | onlyVault |
| SuperVaultExecutor | onlyEntryPoint |

## Risk Score Inputs (Exact Counts)
| File | LOC | External Calls | State Writers | Payable Fns | Assembly Blocks | Unchecked Blocks |
|------|-----|---------------|---------------|-------------|----------------|-----------------|
| src/Bank.sol | 215 | 0 | 0 | 0 | 1 | 0 |
| src/SuperBank.sol | 102 | 2 | 2 | 1 | 0 | 0 |
| src/SuperGovernor.sol | 847 | 0 | 56 | 0 | 0 | 0 |
| src/SuperVault/SuperVault.sol | 633 | 2 | 21 | 0 | 0 | 0 |
| src/SuperVault/SuperVaultAggregator.sol | 1413 | 3 | 54 | 0 | 0 | 1 |
| src/SuperVault/SuperVaultBatchOperator.sol | 133 | 1 | 3 | 0 | 0 | 0 |
| src/SuperVault/SuperVaultEscrow.sol | 73 | 3 | 4 | 0 | 0 | 0 |
| src/SuperVault/SuperVaultExecutor.sol | 517 | 0 | 11 | 0 | 3 | 0 |
| src/SuperVault/SuperVaultStrategy.sol | 1135 | 2 | 28 | 1 | 0 | 0 |
| src/UP/Up.sol | 60 | 0 | 1 | 0 | 0 | 0 |
| src/UP/UpOFT.sol | 37 | 0 | 1 | 1 | 0 | 0 |
| src/UP/UpOFTAdapter.sol | 46 | 0 | 1 | 1 | 0 | 0 |
| src/ValidatorBonding.sol | 577 | 4 | 23 | 0 | 1 | 0 |
| src/interfaces/IHookExecutionData.sol | 16 | 0 | 0 | 0 | 0 | 0 |
| src/interfaces/ISuperBank.sol | 55 | 0 | 2 | 1 | 0 | 0 |
| src/interfaces/ISuperGovernor.sol | 542 | 0 | 65 | 0 | 0 | 0 |
| src/interfaces/IValidatorBonding.sol | 389 | 0 | 39 | 0 | 0 | 0 |
| src/interfaces/SuperVault/ISuperVault.sol | 56 | 0 | 3 | 0 | 0 | 0 |
| src/interfaces/SuperVault/ISuperVaultAggregator.sol | 838 | 0 | 60 | 0 | 0 | 0 |
| src/interfaces/SuperVault/ISuperVaultBatchOperator.sol | 97 | 0 | 3 | 0 | 0 | 0 |
| src/interfaces/SuperVault/ISuperVaultEscrow.sol | 64 | 0 | 4 | 0 | 0 | 0 |
| src/interfaces/SuperVault/ISuperVaultExecutor.sol | 301 | 0 | 17 | 2 | 0 | 0 |
| src/interfaces/SuperVault/ISuperVaultStrategy.sol | 418 | 0 | 29 | 1 | 0 | 0 |
| src/interfaces/oracles/IECDSAPPSOracle.sol | 138 | 0 | 6 | 0 | 0 | 0 |
| src/interfaces/oracles/ISuperOracle.sol | 204 | 0 | 9 | 0 | 0 | 0 |
| src/interfaces/oracles/ISuperOracleL2.sol | 49 | 0 | 0 | 0 | 0 | 0 |
| src/libraries/AssetMetadataLib.sol | 34 | 0 | 0 | 0 | 0 | 0 |
| src/libraries/SuperVaultAccountingLib.sol | 82 | 0 | 0 | 0 | 0 | 0 |
| src/oracles/AbstractMorphoOracle.sol | 266 | 0 | 3 | 0 | 0 | 0 |
| src/oracles/ECDSAPPSOracle.sol | 317 | 0 | 4 | 0 | 0 | 1 |
| src/oracles/FixedPriceOracle.sol | 168 | 0 | 9 | 0 | 0 | 0 |
| src/oracles/MorphoBorrowCostOracle.sol | 150 | 0 | 2 | 0 | 0 | 0 |
| src/oracles/MorphoLendYieldSourceOracle.sol | 150 | 0 | 2 | 0 | 0 | 0 |
| src/oracles/SuperOracle.sol | 20 | 0 | 0 | 0 | 0 | 0 |
| src/oracles/SuperOracleBase.sol | 577 | 0 | 9 | 0 | 0 | 2 |
| src/oracles/SuperOracleL2.sol | 190 | 0 | 0 | 0 | 0 | 0 |
| src/oracles/SuperformGasOracle.sol | 169 | 0 | 7 | 0 | 0 | 1 |
| src/vendor/BoringSolidity/BoringERC20.sol | 19 | 0 | 0 | 0 | 0 | 0 |
| src/vendor/awesome-oracles/IOracle.sol | 28 | 0 | 1 | 0 | 0 | 0 |
| src/vendor/chainlink/AggregatorV3Interface.sol | 20 | 0 | 3 | 0 | 0 | 0 |
| src/vendor/erc4337/IAccount.sol | 15 | 0 | 0 | 0 | 0 | 0 |
| src/vendor/erc4337/PackedUserOperation.sol | 15 | 0 | 0 | 0 | 0 | 0 |
| src/vendor/standards/ERC7540/IERC7540Vault.sol | 267 | 0 | 12 | 0 | 0 | 0 |
| src/vendor/standards/ERC7575/IERC7575.sol | 243 | 0 | 18 | 0 | 0 | 0 |
| src/vendor/standards/ERC7741/IERC7741.sol | 36 | 0 | 3 | 0 | 0 | 0 |
| src/vendor/vaults/5115/IERC5115.sol | 40 | 0 | 1 | 0 | 0 | 0 |
| src/vendor/vaults/7540/IERC7540.sol | 364 | 0 | 37 | 0 | 0 | 0 |
