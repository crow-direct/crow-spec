// SPDX-License-Identifier: AGPL-3.0-only
// Stand-in for solmate's ERC20 type, for tests only: Permit2's SignatureTransfer and AllowanceTransfer use it only as a
// token type for SafeTransferLib. The real solmate is not vendored here.
pragma solidity >=0.8.0;

abstract contract ERC20 {}
