// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.28;

/// @title The part of Uniswap's Permit2 `ISignatureTransfer` the funding adapter calls
/// @notice A minimal copy of Permit2's types and its witness transfer, so the adapter does not depend on Permit2's
///         source. Field names and order match Permit2's.
interface IPermit2Witness {
    /// @notice The token and the largest amount a permit allows.
    struct TokenPermissions {
        address token;
        uint256 amount;
    }

    /// @notice A signed, one-time transfer permit.
    struct PermitTransferFrom {
        TokenPermissions permitted;
        uint256 nonce;
        uint256 deadline;
    }

    /// @notice Where the tokens go and how many.
    struct SignatureTransferDetails {
        address to;
        uint256 requestedAmount;
    }

    /// @notice Transfers tokens from `owner` by a signed permit that also signs `witness`, under `witnessTypeString`.
    function permitWitnessTransferFrom(
        PermitTransferFrom calldata permit,
        SignatureTransferDetails calldata transferDetails,
        address owner,
        bytes32 witness,
        string calldata witnessTypeString,
        bytes calldata signature
    ) external;
}
