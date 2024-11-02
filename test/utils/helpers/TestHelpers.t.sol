// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {Test, console, Vm} from "forge-std/Test.sol";

contract TestHelpers is Test {
    uint256 internal _userNonce;

    /// @dev create a new user address
    function _createUser() internal returns (address) {
        _userNonce++;
        return vm.addr(_userNonce);
    }

    function _createWallet() internal returns (Vm.Wallet memory) {
        _userNonce++;
        return vm.createWallet(_userNonce);
    }
}
