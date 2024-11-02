// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {IERC20} from "@openzeppelin/contracts/interfaces/IERC20.sol";

interface IBawk is IERC20 {
    function mint(uint _amount, bytes calldata signature) external;

    function mintByOperator(address _account, uint _amount) external;

    function setBawkEscrow(address _bawkEscrow) external;
}
