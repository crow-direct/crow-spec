// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.28;

import {ERC20} from "solady/tokens/ERC20.sol";
import {EIP712} from "solady/utils/EIP712.sol";
import {SignatureCheckerLib} from "solady/utils/SignatureCheckerLib.sol";
import {IHoldbackBeacon} from "../src/IHoldbackBeacon.sol";

contract MockToken is ERC20, EIP712 {
    bytes32 public constant RECEIVE_TYPEHASH = keccak256(
        "ReceiveWithAuthorization(address from,address to,uint256 value,uint256 validAfter,uint256 validBefore,bytes32 nonce)"
    );
    mapping(address => mapping(bytes32 => bool)) public used;

    function name() public pure override returns (string memory) {
        return "Test USD";
    }

    function symbol() public pure override returns (string memory) {
        return "tUSD";
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }

    function digest(bytes32 structHash) external view returns (bytes32) {
        return _hashTypedData(structHash);
    }

    function receiveWithAuthorization(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce,
        bytes memory signature
    ) external {
        require(to == msg.sender, "payee");
        require(block.timestamp > validAfter && block.timestamp < validBefore, "window");
        require(!used[from][nonce], "used");
        bytes32 h = _hashTypedData(keccak256(abi.encode(RECEIVE_TYPEHASH, from, to, value, validAfter, validBefore, nonce)));
        require(SignatureCheckerLib.isValidSignatureNow(from, h, signature), "signature");
        used[from][nonce] = true;
        _transfer(from, to, value);
    }

    function _domainNameAndVersion() internal pure override returns (string memory, string memory) {
        return ("Test USD", "1");
    }
}

contract MockBeacon is IHoldbackBeacon {
    function roundAt(uint256 t) external pure returns (uint64) {
        return uint64(t / 3);
    }

    function beaconValue(uint64 round, bytes calldata proof) external pure returns (bytes32) {
        require(keccak256(proof) == keccak256(abi.encode(round)), "proof");
        return keccak256(abi.encode("value", round));
    }
}

contract MockMulticall {
    function aggregate(address target, bytes[] calldata calls) external {
        for (uint256 i; i < calls.length; ++i) {
            (bool ok, bytes memory ret) = target.call(calls[i]);
            if (!ok) {
                assembly {
                    revert(add(ret, 32), mload(ret))
                }
            }
        }
    }
}
