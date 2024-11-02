// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {console, Vm} from "forge-std/Test.sol";
import {ICRun} from "../src/interfaces/ICRun.sol";
import {BawkStakingRewards, DefaultStakingSetup} from "./utils/setup/DefaultStakingSetup.t.sol";
import "../src/Structs.sol";

contract ChickenStakingRewardsTest is DefaultStakingSetup {
    address public treasury = 0x826Da12c53387CA5c54Fe69C3Eee4013386F2F3F;
    address public admin = 0x99e9A99aD5EF5ACd685ccd4a7Be70056A78868b4;
    Vm.Wallet public escrowSigner;
    ICRun public crun = ICRun(0x8634666bA15AdA4bbC83B9DbF285F73D9e46e4C2);
    address public staker1;
    address public staker2;
    address public staker3;

    function setUp() public override {
        super.setUp();
        bawkEscrow.setSigner(escrowSigner.addr);
        vm.startPrank(admin);
        bawkStakingRewards.start(block.timestamp);

        staker1 = _createUser();
        staker2 = _createUser();
        staker3 = _createUser();

        vm.startPrank(0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17);
        crun.allowMinter(staker1);
        vm.startPrank(staker1);
        crun.mint(staker1, 10000);
        crun.mint(staker1, 10001);
        crun.mint(staker1, 10002);
        crun.mint(staker1, 10003);
        crun.mint(staker2, 10004);
        crun.mint(staker3, 10005);
    }

    function testStartStakingPeriod() public {
        vm.startPrank(admin);
        uint startTimeStamp = block.timestamp;
        chickenStakingRewards.startStakingPeriod(startTimeStamp);
        assertEq(
            chickenStakingRewards.periodFinish() - block.timestamp,
            1 days
        );
        assertEq(
            chickenStakingRewards.totalChickenSupply(),
            chickenStakingRewards.takebackChickenCount()
        );
        emit log_uint(chickenStakingRewards.takebackChickenCount());

        uint lastTimeRewardApplicable = chickenStakingRewards
            .lastTimeRewardApplicable();
        assertEq(lastTimeRewardApplicable, block.timestamp);
        uint periodFinish = startTimeStamp +
            chickenStakingRewards.rewardsDuration();
        assertEq(periodFinish, chickenStakingRewards.periodFinish());
    }

    function testStakeChicken() public {
        // start staking period 1
        vm.startPrank(admin);
        uint startTimeStamp = block.timestamp;
        chickenStakingRewards.startStakingPeriod(startTimeStamp);

        // staker 1 stakes chickens
        vm.startPrank(staker1);
        uint[] memory _chickenIds = new uint[](4);
        _chickenIds[0] = 10000;
        _chickenIds[1] = 10001;
        _chickenIds[2] = 10002;
        _chickenIds[3] = 10003;
        for (uint i = 0; i < _chickenIds.length; i++) {
            crun.approve(address(chickenStakingRewards), _chickenIds[i]);
        }
        chickenStakingRewards.stake(_chickenIds);
        (uint index, address staker) = chickenStakingRewards.chickenIdToInfo(
            10001
        );
        assertEq(index, 1);
        assertEq(staker, staker1);

        uint rewardPerChickenBefore = chickenStakingRewards.rewardPerChicken();
        vm.warp(startTimeStamp + 1 days);
        uint rewardPerChickenAfter = chickenStakingRewards.rewardPerChicken();
        assertEq(
            rewardPerChickenAfter,
            rewardPerChickenBefore +
                (1 days * chickenStakingRewards.rewardRate()) /
                chickenStakingRewards.totalChickenSupply()
        );
        uint balanceOfStaker1 = chickenStakingRewards.calculateRewards(staker1);
        console.log("Reward of staker 1 after 1 day");
        emit log_uint(balanceOfStaker1 / 1e18);
        uint takebackFirstDay = chickenStakingRewards.calculateTakeback();
        uint takebackChickenCountFirstDay = chickenStakingRewards
            .takebackChickenCount();
        console.log("Takeback after 1 day");
        emit log_uint(takebackFirstDay / 1e18);
        assertEq(takebackChickenCountFirstDay, crun.totalSupply() - 4);

        // staker 2 staking chickens
        vm.startPrank(staker2);
        crun.approve(address(chickenStakingRewards), 10004);
        _chickenIds = new uint[](1);
        _chickenIds[0] = 10004;
        chickenStakingRewards.stake(_chickenIds);
        vm.warp(startTimeStamp + 2 days);
        balanceOfStaker1 = chickenStakingRewards.calculateRewards(staker1);
        console.log("Reward of staker 1 after 2 days");
        emit log_uint(balanceOfStaker1 / 1e18);
        uint takebackSecondDay = chickenStakingRewards.calculateTakeback();
        uint takebackChickenCountSecondDay = chickenStakingRewards
            .takebackChickenCount();
        console.log("Takeback after 2 days");
        emit log_uint(takebackSecondDay / 1e18);
        assertEq(takebackChickenCountSecondDay, crun.totalSupply() - 5);

        startTimeStamp = chickenStakingRewards.periodFinish() + 1;
        vm.warp(startTimeStamp);

        // calculate takeback amount at the end of period 1
        uint takebackEndPeriod = chickenStakingRewards.calculateTakeback();
        console.log("Takeback end of period 1");
        emit log_uint(takebackEndPeriod / 1e18);

        balanceOfStaker1 = chickenStakingRewards.calculateRewards(staker1);
        uint rewardOfStaker2 = chickenStakingRewards.calculateRewards(staker2);
        console.log("Reward of staker 1 at the end of period 1");
        emit log_uint(balanceOfStaker1 / 1e18);
        console.log("Reward of staker 2 at the end of period 1");
        emit log_uint(rewardOfStaker2 / 1e18);

        // start period 2
        vm.startPrank(admin);
        chickenStakingRewards.startStakingPeriod(startTimeStamp);

        // staker 1 unstakes
        vm.startPrank(staker1);
        _chickenIds = new uint[](1);
        _chickenIds[0] = 10002;
        chickenStakingRewards.unstake(_chickenIds);
        uint takebackChickenCount = chickenStakingRewards
            .takebackChickenCount();
        assertEq(takebackChickenCount, takebackChickenCountSecondDay + 1);
        vm.warp(startTimeStamp + 1 days);
    }

    function testClaimRewards() public {
        // start staking period 1
        vm.startPrank(admin);
        uint startTimeStamp = block.timestamp;
        chickenStakingRewards.startStakingPeriod(startTimeStamp);

        // staker 1 stakes chickens
        vm.startPrank(staker1);
        uint[] memory _chickenIds = new uint[](4);
        _chickenIds[0] = 10000;
        _chickenIds[1] = 10001;
        _chickenIds[2] = 10002;
        _chickenIds[3] = 10003;
        for (uint i = 0; i < _chickenIds.length; i++) {
            crun.approve(address(chickenStakingRewards), _chickenIds[i]);
        }
        chickenStakingRewards.stake(_chickenIds);

        vm.warp(startTimeStamp + 10 days);
        chickenStakingRewards.updateEscrowRewardEntry(staker1);
        uint balanceOfStaker1 = bawkEscrow.totalEscrowedAccountBalance(staker1);
        vm.expectRevert("Escrow: bawks are not claimable yet");
        bytes32 digest = keccak256(abi.encode(staker1));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(escrowSigner, digest);
        bawkEscrow.claim(Coupon(r, s, v));

        vm.stopPrank();
        bawkEscrow.setClaimable(true);

        vm.startPrank(staker1);
        bawkEscrow.claim(Coupon(r, s, v));
        uint balanceOfStaker1After = bawk.balanceOf(staker1);
        assertEq(balanceOfStaker1, balanceOfStaker1After);
        uint claimedRewards = bawkEscrow.totalClaimedAccountBalance(staker1);
        assertEq(claimedRewards, balanceOfStaker1After);
        uint availableRewards = bawkEscrow.totalEscrowedAccountBalance(staker1);
        assertEq(availableRewards, 0);
    }

    function testStakeUnclaimedBawkRewards() public {
        // start staking period 1
        vm.startPrank(admin);
        uint startTimeStamp = block.timestamp;
        chickenStakingRewards.startStakingPeriod(startTimeStamp);

        // staker 1 stakes chickens
        vm.startPrank(staker1);
        uint[] memory _chickenIds = new uint[](4);
        _chickenIds[0] = 10000;
        _chickenIds[1] = 10001;
        _chickenIds[2] = 10002;
        _chickenIds[3] = 10003;
        for (uint i = 0; i < _chickenIds.length; i++) {
            crun.approve(address(chickenStakingRewards), _chickenIds[i]);
        }
        chickenStakingRewards.stake(_chickenIds);

        vm.warp(startTimeStamp + 10 days);
        chickenStakingRewards.updateEscrowRewardEntry(staker1);
        uint rewardAmount = bawkEscrow.totalEscrowedAccountBalance(staker1);
        emit log_uint(rewardAmount);
        // bawkEscrow.stakeEscrow(
        //     BawkStakingRewards.Company.AvianRacingSocity,
        //     rewardAmount
        // );
        uint staker1StakedAmount = bawkStakingRewards.balances(
            staker1,
            BawkStakingRewards.Company.AvianRacingSocity
        );
        assertEq(rewardAmount, staker1StakedAmount);
    }
}
