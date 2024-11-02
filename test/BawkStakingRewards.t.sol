// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {console, Vm} from "forge-std/Test.sol";
import {DeploySystem} from "../script/Deploy.s.sol";
import {Bawk} from "../src/Bawk.sol";
import {BawkStakingRewards} from "../src/BawkStakingRewards.sol";
import {IJewels} from "../src/interfaces/IJewels.sol";
import {DefaultStakingSetup} from "./utils/setup/DefaultStakingSetup.t.sol";
import "../src/Structs.sol";

contract BawkStakingRewardsTest is DefaultStakingSetup {
    address public staker1;
    address public staker2;
    address public staker3;
    Vm.Wallet public admin;
    uint public startTs;

    function setUp() public override {
        super.setUp();
        staker1 = _createUser();
        staker2 = _createUser();
        staker3 = _createUser();
        admin = _createWallet();

        startTs = block.timestamp;

        bawkStakingRewards.setAdmin(admin.addr);

        vm.startPrank(admin.addr);
        bawkStakingRewards.start(startTs);

        vm.startPrank(address(bawkEscrow));
        bawk.mintByOperator(staker1, 1000 ether);
        bawk.mintByOperator(staker2, 1000 ether);
        bawk.mintByOperator(staker3, 1000 ether);
        vm.stopPrank();
    }

    // function testGeneralStaking() public {
    //     emit log_address(admin.addr);
    //     // staker 1,2,3 stake amounts
    //     vm.startPrank(staker1);
    //     bawk.approve(address(bawkStakingRewards), 100 ether);
    //     bytes32 digest = keccak256(
    //         abi.encode(
    //             staker1,
    //             BawkStakingRewards.Company.AvianRacingSocity,
    //             1 ether
    //         )
    //     );
    //     (uint8 v, bytes32 r, bytes32 s) = vm.sign(admin, digest);
    //     bawkStakingRewards.stake(
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         1 ether,
    //         Coupon(r, s, v)
    //     );

    //     vm.startPrank(staker2);
    //     bawk.approve(address(bawkStakingRewards), 100 ether);
    //     digest = keccak256(
    //         abi.encode(
    //             staker2,
    //             BawkStakingRewards.Company.AvianRacingSocity,
    //             2 ether
    //         )
    //     );
    //     (v, r, s) = vm.sign(admin, digest);
    //     bawkStakingRewards.stake(
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         2 ether,
    //         Coupon(r, s, v)
    //     );

    //     vm.startPrank(staker3);
    //     bawk.approve(address(bawkStakingRewards), 100 ether);
    //     digest = keccak256(
    //         abi.encode(
    //             staker2,
    //             BawkStakingRewards.Company.AvianRacingSocity,
    //             2 ether
    //         )
    //     );
    //     (v, r, s) = vm.sign(admin, digest);
    //     bawkStakingRewards.stake(
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         2 ether,
    //         Coupon(r, s, v)
    //     );

    //     // append reward entry to the staking contract for epoch 0
    //     vm.startPrank(0xBd551610e54e0af9327b03E9C471145A651fd54C);
    //     uint jewelsRewardsAmount = 10 ether;
    //     bawkStakingRewards.jewels().transfer(
    //         address(bawkStakingRewards),
    //         jewelsRewardsAmount
    //     );
    //     vm.startPrank(bawkStakingRewards.payout());
    //     bawkStakingRewards.appendEarningEntry(
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         jewelsRewardsAmount
    //     );

    //     // cannot stake for epoch 0
    //     uint cannotStakeTs = startTs + 11 days;
    //     vm.warp(cannotStakeTs);
    //     vm.expectRevert("Bawk Staking: unable to stake");
    //     vm.startPrank(staker1);
    //     digest = keccak256(
    //         abi.encode(
    //             staker1,
    //             BawkStakingRewards.Company.AvianRacingSocity,
    //             1 ether
    //         )
    //     );
    //     (v, r, s) = vm.sign(admin, digest);
    //     bawkStakingRewards.stake(
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         1 ether,
    //         Coupon(r, s, v)
    //     );

    //     // rewards unclaimable during the epoch 0
    //     uint unclaimableEpoch0Ts = startTs +
    //         bawkStakingRewards.duration() -
    //         1 seconds;
    //     vm.warp(unclaimableEpoch0Ts);
    //     uint staker2RewardAmountForEpoch0 = bawkStakingRewards.calculateRewards(
    //         staker2,
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         0
    //     );
    //     assertEq(staker2RewardAmountForEpoch0, 0);

    //     // claim rewards when the epoch 0 ends
    //     uint claimEpoch0Ts = startTs + bawkStakingRewards.duration();
    //     vm.warp(claimEpoch0Ts);
    //     vm.startPrank(staker2);
    //     staker2RewardAmountForEpoch0 = bawkStakingRewards.calculateRewards(
    //         staker2,
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         0
    //     );
    //     digest = keccak256(
    //         abi.encode(
    //             staker2,
    //             BawkStakingRewards.Company.AvianRacingSocity,
    //             0
    //         )
    //     );
    //     (v, r, s) = vm.sign(admin, digest);
    //     bawkStakingRewards.claimRewardsFromCompanyByEpoch(
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         0,
    //         Coupon(r, s, v)
    //     );
    //     uint balance2 = bawkStakingRewards.jewels().balanceOf(staker2);
    //     assertEq(balance2, staker2RewardAmountForEpoch0);

    //     // confirm rewards for epoch 1 without staking
    //     uint epoch1Ts = startTs + bawkStakingRewards.duration() + 5 days;
    //     vm.warp(epoch1Ts);
    //     vm.startPrank(bawkStakingRewards.payout());
    //     bawkStakingRewards.appendEarningEntry(
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         jewelsRewardsAmount
    //     );
    //     uint earningJewelsForEpoch1 = bawkStakingRewards.earningJewels(
    //         1,
    //         BawkStakingRewards.Company.AvianRacingSocity
    //     );
    //     assertEq(earningJewelsForEpoch1, jewelsRewardsAmount);

    //     vm.startPrank(staker1);
    //     uint staker1RewardAmountForEpoch0 = bawkStakingRewards.calculateRewards(
    //         staker1,
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         0
    //     );
    //     uint epoch1EndTs = startTs + bawkStakingRewards.duration() * 2;
    //     vm.warp(epoch1EndTs);
    //     uint staker1RewardAmountForEpoch1 = bawkStakingRewards.calculateRewards(
    //         staker1,
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         1
    //     );
    //     assertEq(staker1RewardAmountForEpoch0, staker1RewardAmountForEpoch1);

    //     // test if totalEpochStakedAmountByCid is updated properly
    //     uint epoch2Ts = startTs + bawkStakingRewards.duration() * 2 + 5 days;
    //     vm.warp(epoch2Ts);
    //     vm.startPrank(bawkStakingRewards.payout());
    //     bawkStakingRewards.appendEarningEntry(
    //         BawkStakingRewards.Company.BlueRoosterEnterprise,
    //         jewelsRewardsAmount * 2
    //     );

    //     vm.startPrank(staker3);
    //     digest = keccak256(
    //         abi.encode(
    //             staker3,
    //             BawkStakingRewards.Company.BlueRoosterEnterprise,
    //             2 ether
    //         )
    //     );
    //     (v, r, s) = vm.sign(admin, digest);
    //     bawkStakingRewards.stake(
    //         BawkStakingRewards.Company.BlueRoosterEnterprise,
    //         2 ether,
    //         Coupon(r, s, v)
    //     );

    //     uint totalEpochStakedAmountByCid0ForEpoch1 = bawkStakingRewards
    //         .totalEpochStakedAmountByCid(
    //             BawkStakingRewards.Company.AvianRacingSocity,
    //             1
    //         );
    //     assertEq(
    //         totalEpochStakedAmountByCid0ForEpoch1,
    //         1 ether + 2 ether + 2 ether
    //     );

    //     vm.startPrank(staker1);
    //     uint staker1lastUpdatedEpoch = bawkStakingRewards.lastUpdatedEpoch(
    //         staker1,
    //         BawkStakingRewards.Company.AvianRacingSocity
    //     );
    //     assertEq(staker1lastUpdatedEpoch, 0);

    //     staker1RewardAmountForEpoch1 = bawkStakingRewards.calculateRewards(
    //         staker1,
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         1
    //     );

    //     uint staker1BalanceForEpoch0 = bawkStakingRewards.balancesForEpoch(
    //         staker1,
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         0
    //     );

    //     assertEq(staker1BalanceForEpoch0, 1 ether);

    //     uint staker1BalanceForEpoch1 = bawkStakingRewards.balancesForEpoch(
    //         staker1,
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         1
    //     );
    //     assertEq(staker1BalanceForEpoch1, 0);

    //     digest = keccak256(
    //         abi.encode(
    //             staker1,
    //             BawkStakingRewards.Company.AvianRacingSocity,
    //             1
    //         )
    //     );
    //     (v, r, s) = vm.sign(admin, digest);
    //     bawkStakingRewards.claimRewardsFromCompanyByEpoch(
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         1,
    //         Coupon(r, s, v)
    //     );
    //     staker1BalanceForEpoch1 = bawkStakingRewards.balancesForEpoch(
    //         staker1,
    //         BawkStakingRewards.Company.AvianRacingSocity,
    //         1
    //     );
    //     assertEq(staker1BalanceForEpoch1, 0 ether);

    //     uint staker1JewelsBalanceForEpoch1 = bawkStakingRewards
    //         .jewels()
    //         .balanceOf(staker1);
    //     assertEq(staker1JewelsBalanceForEpoch1, staker1RewardAmountForEpoch1);
    // }

    function testClaimSkippingEpoch() public {
        // stakers staking their bawks
        vm.startPrank(staker1);
        bawk.approve(address(bawkStakingRewards), 100 ether);
        bytes32 digest = keccak256(
            abi.encode(
                staker1,
                BawkStakingRewards.Company.AvianRacingSocity,
                1 ether
            )
        );
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(admin, digest);
        bawkStakingRewards.stake(
            BawkStakingRewards.Company.AvianRacingSocity,
            1 ether,
            Coupon(r, s, v)
        );

        vm.startPrank(staker2);
        bawk.approve(address(bawkStakingRewards), 100 ether);
        digest = keccak256(
            abi.encode(
                staker2,
                BawkStakingRewards.Company.AvianRacingSocity,
                2 ether
            )
        );
        (v, r, s) = vm.sign(admin, digest);
        bawkStakingRewards.stake(
            BawkStakingRewards.Company.AvianRacingSocity,
            2 ether,
            Coupon(r, s, v)
        );

        vm.startPrank(staker3);
        bawk.approve(address(bawkStakingRewards), 100 ether);
        digest = keccak256(
            abi.encode(
                staker3,
                BawkStakingRewards.Company.AvianRacingSocity,
                2 ether
            )
        );
        (v, r, s) = vm.sign(admin, digest);
        bawkStakingRewards.stake(
            BawkStakingRewards.Company.AvianRacingSocity,
            2 ether,
            Coupon(r, s, v)
        );

        // charge jewels rewards for epoch 0
        vm.startPrank(0xBd551610e54e0af9327b03E9C471145A651fd54C);
        uint jewelsRewardsAmount = 10 ether;
        bawkStakingRewards.jewels().transfer(
            address(bawkStakingRewards),
            jewelsRewardsAmount
        );
        vm.startPrank(bawkStakingRewards.payout());
        bawkStakingRewards.appendEarningEntry(
            BawkStakingRewards.Company.AvianRacingSocity,
            jewelsRewardsAmount
        );

        // skipped epoch 1
        uint epoch2Ts = startTs + bawkStakingRewards.duration() * 2;
        vm.warp(epoch2Ts);
        // charge jewels rewards for epoch 2
        vm.startPrank(0xBd551610e54e0af9327b03E9C471145A651fd54C);
        bawkStakingRewards.jewels().transfer(
            address(bawkStakingRewards),
            jewelsRewardsAmount
        );
        vm.startPrank(bawkStakingRewards.payout());
        bawkStakingRewards.appendEarningEntry(
            BawkStakingRewards.Company.AvianRacingSocity,
            jewelsRewardsAmount
        );

        vm.startPrank(staker1);
        digest = keccak256(
            abi.encode(
                staker1,
                BawkStakingRewards.Company.AvianRacingSocity,
                1 ether
            )
        );
        (v, r, s) = vm.sign(admin, digest);
        bawkStakingRewards.stake(
            BawkStakingRewards.Company.AvianRacingSocity,
            1 ether,
            Coupon(r, s, v)
        );

        // staker 1: balance for epoch 1 shoule be 1 ether
        uint staker1BalanceEpoch1 = bawkStakingRewards.balancesForEpoch(
            staker1,
            BawkStakingRewards.Company.AvianRacingSocity,
            1
        );
        assertEq(staker1BalanceEpoch1, 1 ether);

        // staker 1: rewards for epoch 1 should be zero
        uint staker1RewardAmountEpoch1 = bawkStakingRewards.calculateRewards(
            staker1,
            BawkStakingRewards.Company.AvianRacingSocity,
            1
        );
        assertEq(staker1RewardAmountEpoch1, 0);
        // staker 1: rewards for the current epoch should be zero
        uint staker1RewardAmountCurrentEpoch = bawkStakingRewards
            .calculateRewards(
                staker1,
                BawkStakingRewards.Company.AvianRacingSocity,
                2
            );
        assertEq(staker1RewardAmountCurrentEpoch, 0);
        uint epoch2EndedTs = startTs + bawkStakingRewards.duration() * 3;
        vm.warp(epoch2EndedTs);
        uint staker1RewardAmountEpoch2 = bawkStakingRewards.calculateRewards(
            staker1,
            BawkStakingRewards.Company.AvianRacingSocity,
            2
        );
        assertGt(staker1RewardAmountEpoch2, 0);
    }

    function testUnstake() public {
        vm.startPrank(staker1);
        bawk.approve(address(bawkStakingRewards), 100 ether);
        bytes32 digest = keccak256(
            abi.encode(
                staker1,
                BawkStakingRewards.Company.AvianRacingSocity,
                1 ether
            )
        );
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(admin, digest);
        bawkStakingRewards.stake(
            BawkStakingRewards.Company.AvianRacingSocity,
            1 ether,
            Coupon(r, s, v)
        );
        digest = keccak256(
            abi.encode(
                staker1,
                BawkStakingRewards.Company.AvianRacingSocity,
                0.5 ether
            )
        );
        (v, r, s) = vm.sign(admin, digest);
        bawkStakingRewards.unstake(
            BawkStakingRewards.Company.AvianRacingSocity,
            0.5 ether,
            Coupon(r, s, v)
        );
        uint balanceOfStaker1 = bawkStakingRewards.getBalanceOfByCompanyId(
            staker1,
            BawkStakingRewards.Company.AvianRacingSocity
        );
        assertEq(balanceOfStaker1, 0.5 ether);
    }
}
