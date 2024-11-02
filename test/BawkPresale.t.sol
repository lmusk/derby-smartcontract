// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {console, Vm} from "forge-std/Test.sol";
import {PresaleSetup} from "./utils/setup/PresaleSetup.t.sol";
import {BawkPresale} from "../src/BawkPresale.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "../src/Structs.sol";

contract BawkPresaleTest is PresaleSetup {
    using SafeERC20 for IERC20;

    address public user1;
    address public user2;
    address public user3;

    IERC20 public constant usdt = IERC20(0xdAC17F958D2ee523a2206206994597C13D831ec7);
    address public constant binance8 =
        0xF977814e90dA44bFA03b6295A0616a897441aceC;

    receive() external payable {}

    function setUp() public override {
        super.setUp();
        user1 = _createUser();
        user2 = _createUser();
        user3 = _createUser();

        payable(user1).transfer(100 ether);
        payable(user2).transfer(100 ether);
        payable(user3).transfer(100 ether);
    }

    function testBuyWithETH() public {
        vm.startPrank(user1);
        uint ethAmnt = bawkPresale.ethBuyHelper(50000);
        bawkPresale.buyWithEth{value: ethAmnt}(50000);

        address[] memory partOfPresaleUsers = bawkPresale.getPresaleUsers(0, 1);
        emit log_address(partOfPresaleUsers[0]);

        uint deposit = bawkPresale.userDeposits(user1);
        assertEq(deposit, 50000 ether);
        uint currentStep = bawkPresale.currentStep();
        assertEq(currentStep, 0);

        vm.startPrank(user2);
        ethAmnt = bawkPresale.ethBuyHelper(5000000);
        bawkPresale.buyWithEth{value: ethAmnt}(5000000);
        currentStep = bawkPresale.currentStep();
        assertEq(currentStep, 1);
        deposit = bawkPresale.userDeposits(user2);
        assertEq(deposit, 5000000 ether);
        partOfPresaleUsers = bawkPresale.getPresaleUsers(0, 2);
        emit log_address(partOfPresaleUsers[0]);
        emit log_address(partOfPresaleUsers[1]);
    }

    function testBuyWithUsd() public {
        vm.startPrank(binance8);
        IERC20(usdt).safeTransfer(user1, 10000 * 1e6);
        IERC20(usdt).safeTransfer(user2, 10000 * 1e6);
        IERC20(usdt).safeTransfer(user3, 10000 * 1e6);

        vm.startPrank(user1);
        usdt.approve(address(bawkPresale), 10000 * 1e6);
        bawkPresale.buyWithUSDT(50000);
        // uint deposit = bawkPresale.userDeposits(user1);
        // assertEq(deposit, 50000 ether);
        // uint currentStep = bawkPresale.currentStep();
        // assertEq(currentStep, 0);
    }
}
