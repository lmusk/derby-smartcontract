// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {DefaultStakingSetup} from "./utils/setup/DefaultStakingSetup.t.sol";
import {Bawk} from "../src/Bawk.sol";

contract BawkTest is DefaultStakingSetup {
    address public admin;
    address public user1;
    address public user2;
    address public user3;
    
    function setUp() public override {
        super.setUp();
        admin = 0x99e9A99aD5EF5ACd685ccd4a7Be70056A78868b4;
        user1 = _createUser();
        user2 = _createUser();
        user3 = _createUser();
    }

    function testEscrowMint() public {
        vm.startPrank(address(bawkEscrow));
        bawk.mintByOperator(user1, 1 ether);
        uint user1Balance = bawk.balanceOf(user1);
        assertEq(user1Balance, 1 ether);
        bawk.mintByOperator(user2, 1 ether);
        uint user2Balance = bawk.balanceOf(user1);
        assertEq(user2Balance, 1 ether);
        bawk.mintByOperator(user3, 1 ether);
        uint user3Balance = bawk.balanceOf(user1);
        assertEq(user3Balance, 1 ether);
    }

    function testAppendEscrowEntry() public {
        vm.startPrank(admin);
        bawk.appendEscrowEntry(user1, 1 ether);

        uint user1EscrowedBalance = bawkEscrow.totalEscrowedAccountBalance(user1);
        assertEq(user1EscrowedBalance, 1 ether);
    }
}
