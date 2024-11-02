// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {console, Vm} from "forge-std/Test.sol";
import {Jewels} from "../src/Jewels/Jewels.sol";
import {Bawk} from "../src/Bawk.sol";
import {IUSDC} from "../src/interfaces/IUSDC.sol";
import {Payout, BawkStakingRewards, DefaultStakingSetup} from "./utils/setup/DefaultStakingSetup.t.sol";
import "../src/Structs.sol";

contract PayoutTest is DefaultStakingSetup {
    uint256 public userNonce;
    address public binanceHotWallet =
        0xe7804c37c13166fF0b37F5aE0BB07A3aEbb6e245;
    address public user1;
    Jewels public jewels;
    address public signer = 0xBd551610e54e0af9327b03E9C471145A651fd54C;
    address public usdc = 0x3c499c542cEF5E3811e1192ce70d8cC03d5c3359;
    Vm.Wallet public escrowSigner;

    struct RaceData {
        uint256 amount;
        uint256 raceId;
        uint256 chickenId;
        uint256 raceCapacity;
        address userWalletId;
        bytes32 r;
        bytes32 s;
        uint8 v;
    }

    function setUp() public override {
        super.setUp();
        jewels = Jewels(0xACde0153a05be20eEe9c2771EFcf4918E367f25c);
        payout.setSigner(signer);
        bawkEscrow.setSigner(escrowSigner.addr);
    }

    // function testPayoutEnterRace() public {
    //     uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
    //     bytes32 digest = keccak256(
    //         abi.encode(
    //             1 ether,
    //             1,
    //             40013,
    //             5,
    //             0x1aaBF8E1eE549A64996c05283078DED3a611b723
    //         )
    //     );
    //     (uint8 v, bytes32 r, bytes32 s) = vm.sign(deployerPrivateKey, digest);
    //     RaceData memory data0 = RaceData(
    //         1 ether,
    //         1,
    //         40013,
    //         5,
    //         0x1aaBF8E1eE549A64996c05283078DED3a611b723,
    //         r,
    //         s,
    //         v
    //     );
    //     digest = keccak256(
    //         abi.encode(
    //             1 ether,
    //             1,
    //             7248,
    //             5,
    //             0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17
    //         )
    //     );
    //     (v, r, s) = vm.sign(deployerPrivateKey, digest);
    //     RaceData memory data1 = RaceData(
    //         1 ether,
    //         1,
    //         7248,
    //         5,
    //         0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17,
    //         r,
    //         s,
    //         v
    //     );
    //     digest = keccak256(
    //         abi.encode(
    //             1 ether,
    //             1,
    //             7249,
    //             5,
    //             0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17
    //         )
    //     );
    //     (v, r, s) = vm.sign(deployerPrivateKey, digest);
    //     RaceData memory data2 = RaceData(
    //         1 ether,
    //         1,
    //         7249,
    //         5,
    //         0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17,
    //         r,
    //         s,
    //         v
    //     );
    //     digest = keccak256(
    //         abi.encode(
    //             1 ether,
    //             1,
    //             7250,
    //             5,
    //             0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17
    //         )
    //     );
    //     (v, r, s) = vm.sign(deployerPrivateKey, digest);
    //     RaceData memory data3 = RaceData(
    //         1 ether,
    //         1,
    //         7250,
    //         5,
    //         0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17,
    //         r,
    //         s,
    //         v
    //     );
    //     digest = keccak256(
    //         abi.encode(
    //             1 ether,
    //             1,
    //             1054,
    //             5,
    //             0x1aaBF8E1eE549A64996c05283078DED3a611b723
    //         )
    //     );
    //     (v, r, s) = vm.sign(deployerPrivateKey, digest);
    //     RaceData memory data4 = RaceData(
    //         1 ether,
    //         1,
    //         1054,
    //         5,
    //         0x1aaBF8E1eE549A64996c05283078DED3a611b723,
    //         r,
    //         s,
    //         v
    //     );
    //     RaceData[5] memory data = [data0, data1, data2, data3, data4];
    //     vm.startPrank(binanceHotWallet);
    //     uint jewelsAmount = 70 ether;
    //     uint usdcAmount = 100 * 1e6;
    //     IUSDC(usdc).transfer(
    //         0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17,
    //         usdcAmount
    //     );
    //     IUSDC(usdc).transfer(
    //         0x1aaBF8E1eE549A64996c05283078DED3a611b723,
    //         usdcAmount
    //     );

    //     for (uint i = 0; i < data.length; i++) {
    //         vm.startPrank(data[i].userWalletId);
    //         IUSDC(usdc).approve(address(jewels), usdcAmount);
    //         jewels.mint(data[i].userWalletId, jewelsAmount);
    //         jewels.approve(address(payout), data[i].amount);
    //         payout.enter(
    //             data[i].amount,
    //             data[i].raceId,
    //             data[i].chickenId,
    //             data[i].raceCapacity,
    //             Coupon(data[i].r, data[i].s, data[i].v)
    //         );
    //     }
    //     vm.stopPrank();

    //     vm.startPrank(signer);
    //     address[] memory players = new address[](5);
    //     players[0] = 0x1aaBF8E1eE549A64996c05283078DED3a611b723;
    //     players[1] = 0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17;
    //     players[2] = 0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17;
    //     players[3] = 0xe8348F1D9dF85B9A30dF28B27B4221bD0Eac0A17;
    //     players[4] = 0x1aaBF8E1eE549A64996c05283078DED3a611b723;
    //     (uint fund, , ) = payout.races(1);
    //     // emit log_uint(fund);

    //     uint bawkStakingRewardsBalanceBefore = jewels.balanceOf(
    //         address(bawkStakingRewards)
    //     );
    //     uint[] memory amounts = new uint[](3);
    //     amounts[0] = 1 ether;
    //     amounts[1] = 1.5 ether;
    //     amounts[2] = 0.5 ether;
    //     payout.payout(players, amounts, BawkStakingRewards.Company.AvianRacingSocity, 1);
    //     uint bawkStakingRewardsBalanceAfter = jewels.balanceOf(address(bawkStakingRewards));
    //     assertEq(
    //         bawkStakingRewardsBalanceAfter - bawkStakingRewardsBalanceBefore,
    //         fund - (fund * payout.prizePercentage()) / 100
    //     );
    //     emit log_uint(bawkEscrow.totalEscrowedAccountBalance(players[0]));
    //     emit log_uint(bawkEscrow.totalEscrowedAccountBalance(players[1]));

    //     vm.startPrank(players[0]);
    //     uint player0RewardAmount = bawkEscrow.totalEscrowedAccountBalance(players[0]);
    //     vm.expectRevert("Escrow: bawks are not claimable yet");
    //     digest = keccak256(abi.encode(players[0]));
    //     (v, r, s) = vm.sign(escrowSigner, digest);
    //     bawkEscrow.claim(Coupon(r, s, v));

    //     vm.stopPrank();
    //     vm.startPrank(0x99e9A99aD5EF5ACd685ccd4a7Be70056A78868b4);
    //     bawkStakingRewards.start(block.timestamp);
    //     vm.startPrank(players[0]);
    //     // bawkEscrow.stakeEscrow(BawkStakingRewards.Company.AvianRacingSocity, player0RewardAmount);
    //     uint player0StakedAmount = bawkStakingRewards.getBalanceOfByCompanyId(players[0], BawkStakingRewards.Company.AvianRacingSocity);
    //     assertEq(player0RewardAmount, player0StakedAmount);

    //     // bawkEscrow.unstakeEscrow(BawkStakingRewards.Company.AvianRacingSocity, player0RewardAmount);
    //     uint player0RewardAmountAfter = bawkEscrow.totalEscrowedAccountBalance(players[0]);
    //     assertEq(player0RewardAmount, player0RewardAmountAfter);
    //     uint player0EscrowedBalance = bawkStakingRewards.getEscrowedBalanceOfByCompanyId(players[0], BawkStakingRewards.Company.AvianRacingSocity);
    //     assertEq(player0EscrowedBalance, 0);

    //     vm.stopPrank();
    //     bawkEscrow.setClaimable(true);

    //     vm.startPrank(players[1]);
    //     uint player1RewardAmount = bawkEscrow.totalEscrowedAccountBalance(players[1]);
    //     digest = keccak256(abi.encode(players[1]));
    //     (v, r, s) = vm.sign(escrowSigner, digest);
    //     bawkEscrow.claim(Coupon(r, s, v));
    //     uint player1Balance = bawk.balanceOf(players[1]);
    //     assertEq(player1Balance, player1RewardAmount);
    // }
}
