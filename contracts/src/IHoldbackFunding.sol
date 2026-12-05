// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.28;

/// @title The funding adapter of a Holdback settlement program
/// @notice Pulls the amount a deal owes from the buyer's payment account into the settlement program
///         (`protocol.md` 5.7, 11.1). It supports two signed authorizations, so tokens without ERC-3009 can fund a deal.
/// @dev The settlement program creates this contract in its own constructor and is the only caller it accepts. It has no
///      owner and holds nothing between calls.
///      - **Method 0, ERC-3009.** The payment account signs `ReceiveWithAuthorization` with `to` set to this adapter,
///        `value` the amount owed, and `nonce` the commitment ID. The adapter receives the tokens and forwards them to the
///        settlement program in the same call. It uses `receiveWithAuthorization`, never `transferWithAuthorization`, so
///        no one can submit the authorization straight to the token and strand the funds outside any deal.
///      - **Method 1, Permit2.** The payment account approves the canonical Permit2 contract once, then signs a
///        `PermitWitnessTransferFrom` with `spender` set to this adapter, the token and the amount owed as `permitted`,
///        `nonce` the commitment ID as a `uint256`, `deadline` the funding's `validBefore`, and the witness
///        `HoldbackFunding(bytes32 commitmentId)`. Permit2 sends the tokens straight to the settlement program. The
///        funding's `validAfter` is not used by Permit2 and is ignored.
interface IHoldbackFunding {
    /// @notice A signed authorization to move the amount owed.
    /// @param method 0 for ERC-3009, 1 for Permit2.
    /// @param validAfter ERC-3009 only: the authorization's start.
    /// @param validBefore The authorization's end: ERC-3009's `validBefore`, or Permit2's `deadline`.
    /// @param signature The payment account's signature, checked by the token or by Permit2.
    struct Funding {
        uint8 method;
        uint256 validAfter;
        uint256 validBefore;
        bytes signature;
    }

    /// @notice The caller is not the settlement program that created this adapter.
    error NotSettlement();
    /// @notice The funding method is unknown, or Permit2 is not configured for this deployment.
    error UnknownMethod();

    /// @notice Moves `amount` of the settlement token from `payer` into the settlement program.
    /// @dev Callable only by the settlement program. Reverts if the token or Permit2 refuses the authorization.
    /// @param payer The buyer's payment account.
    /// @param amount The amount owed, in base units.
    /// @param commitmentId The deal, used as the authorization's nonce and in Permit2's witness.
    /// @param funding The signed authorization.
    function pull(address payer, uint256 amount, bytes32 commitmentId, Funding calldata funding) external;

    /// @notice The settlement program, the only caller this adapter accepts.
    function SETTLEMENT() external view returns (address);

    /// @notice The settlement token.
    function TOKEN() external view returns (address);

    /// @notice The canonical Permit2 contract, or zero when this deployment does not accept Permit2.
    function PERMIT2() external view returns (address);
}
