// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;
import {IERC20} from "@openzeppelin/contracts/interfaces/IERC20.sol";

interface IJewels is IERC20 {
    function mint(address, uint) external;

    function burn(uint) external;
}
