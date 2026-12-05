// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.28;

/// @title A public randomness beacon the settlement program can verify
/// @notice The fallback adjudicator and the appeal adjudicator take their panel seeds from a beacon round fixed by a
///         deadline, so neither can choose its panel after reading the work (`protocol.md` 5.10, 7.3).
interface IHoldbackBeacon {
    /// @notice The beacon round for a time.
    /// @param t A Unix time in seconds.
    /// @return The round whose value is the first published at or after `t`.
    function roundAt(uint256 t) external view returns (uint64);

    /// @notice Verifies a round's proof and returns its value.
    /// @dev Reverts when the proof does not verify for `round`.
    /// @param round The round.
    /// @param proof The beacon's proof for the round, such as a threshold signature.
    /// @return The round's random value.
    function beaconValue(uint64 round, bytes calldata proof) external view returns (bytes32);
}
