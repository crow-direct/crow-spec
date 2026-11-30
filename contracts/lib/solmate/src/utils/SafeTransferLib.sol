// SPDX-License-Identifier: AGPL-3.0-only
// Stand-in for solmate's SafeTransferLib, for tests only: the three calls Permit2 makes, each requiring the call to
// succeed and return nothing or true. The real solmate is not vendored here.
pragma solidity >=0.8.0;

import {ERC20} from "../tokens/ERC20.sol";

library SafeTransferLib {
    function safeTransferFrom(ERC20 token, address from, address to, uint256 amount) internal {
        _call(address(token), abi.encodeWithSignature("transferFrom(address,address,uint256)", from, to, amount));
    }

    function safeTransfer(ERC20 token, address to, uint256 amount) internal {
        _call(address(token), abi.encodeWithSignature("transfer(address,uint256)", to, amount));
    }

    function safeApprove(ERC20 token, address to, uint256 amount) internal {
        _call(address(token), abi.encodeWithSignature("approve(address,uint256)", to, amount));
    }

    function _call(address token, bytes memory data) private {
        (bool ok, bytes memory ret) = token.call(data);
        require(ok && (ret.length == 0 || abi.decode(ret, (bool))), "TRANSFER_FAILED");
    }
}
