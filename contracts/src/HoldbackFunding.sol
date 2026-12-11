// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.28;

import {SafeTransferLib} from "solady/utils/SafeTransferLib.sol";
import {IHoldbackFunding} from "./IHoldbackFunding.sol";
import {IPermit2Witness} from "./IPermit2Witness.sol";

interface IERC3009 {
    function receiveWithAuthorization(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce,
        bytes memory signature
    ) external;
}

contract HoldbackFunding is IHoldbackFunding {
    uint8 internal constant ERC3009 = 0;
    uint8 internal constant PERMIT2_METHOD = 1;
    bytes32 internal constant WITNESS_TYPEHASH = keccak256("HoldbackFunding(bytes32 commitmentId)");
    string internal constant WITNESS_TYPE =
        "HoldbackFunding witness)HoldbackFunding(bytes32 commitmentId)TokenPermissions(address token,uint256 amount)";

    address public immutable SETTLEMENT;
    address public immutable TOKEN;
    address public immutable PERMIT2;

    constructor(address token, address permit2) {
        SETTLEMENT = msg.sender;
        TOKEN = token;
        PERMIT2 = permit2;
    }

    function pull(address payer, uint256 amount, bytes32 commitmentId, Funding calldata f) external {
        if (msg.sender != SETTLEMENT) revert NotSettlement();
        if (f.method == ERC3009) {
            IERC3009(TOKEN).receiveWithAuthorization(
                payer, address(this), amount, f.validAfter, f.validBefore, commitmentId, f.signature
            );
            SafeTransferLib.safeTransfer(TOKEN, SETTLEMENT, amount);
        } else if (f.method == PERMIT2_METHOD && PERMIT2 != address(0)) {
            IPermit2Witness(PERMIT2).permitWitnessTransferFrom(
                IPermit2Witness.PermitTransferFrom(
                    IPermit2Witness.TokenPermissions(TOKEN, amount), uint256(commitmentId), f.validBefore
                ),
                IPermit2Witness.SignatureTransferDetails(SETTLEMENT, amount),
                payer,
                keccak256(abi.encode(WITNESS_TYPEHASH, commitmentId)),
                WITNESS_TYPE,
                f.signature
            );
        } else {
            revert UnknownMethod();
        }
    }
}
