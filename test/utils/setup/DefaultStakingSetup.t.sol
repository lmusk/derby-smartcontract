// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {TestHelpers} from "../helpers/TestHelpers.t.sol";
import {DeploySystem} from "../../../script/Deploy.s.sol";
import {Bawk} from "../../../src/Bawk.sol";
import {BawkStakingRewards} from "../../../src/BawkStakingRewards.sol";
import {ChickenStakingRewards} from "../../../src/ChickenStakingRewards.sol";
import {Payout} from "../../../src/Payout.sol";
import {BawkEscrow} from "../../../src/BawkEscrow.sol";

contract DefaultStakingSetup is TestHelpers {
    Bawk public bawk;
    DeploySystem public deploySystem;
    BawkStakingRewards public bawkStakingRewards;
    ChickenStakingRewards public chickenStakingRewards;
    Payout public payout;
    BawkEscrow public bawkEscrow;

    function setUp() public virtual {
        deploySystem = new DeploySystem();
        // Deploy Bawk token and BawkStakingRewards contract
        (bool deploymentSuccess, bytes memory deploymentData) = address(
            deploySystem
        ).delegatecall(
                abi.encodeWithSelector(
                    deploySystem.deployBawkStakingRewards.selector
                )
            );
        require(
            deploymentSuccess,
            "DeploySystem.deployBawkStakingRewards failed"
        );
        (bawk, bawkStakingRewards, ) = abi.decode(
            deploymentData,
            (Bawk, BawkStakingRewards, address)
        );

        // Deploy ChickenStakingRewards contract
        (deploymentSuccess, deploymentData) = address(deploySystem)
            .delegatecall(
                abi.encodeWithSelector(
                    deploySystem.deployChickenStakingRewards.selector
                )
            );
        require(
            deploymentSuccess,
            "DeploySystem.deployChickenStakingRewards failed"
        );
        (chickenStakingRewards, ) = abi.decode(
            deploymentData,
            (ChickenStakingRewards, address)
        );

        // Deploy Payout contract
        (deploymentSuccess, deploymentData) = address(deploySystem)
            .delegatecall(
                abi.encodeWithSelector(
                    deploySystem.deployPayout.selector,
                    address(bawkStakingRewards)
                )
            );
        require(deploymentSuccess, "DeploySystem.deployPayout failed");
        (payout, ) = abi.decode(deploymentData, (Payout, address));
        // Deploy BawkEscrow contract
        (deploymentSuccess, deploymentData) = address(deploySystem)
            .delegatecall(
                abi.encodeWithSelector(
                    deploySystem.deployBawkEscrow.selector,
                    address(bawk),
                    address(chickenStakingRewards),
                    address(payout),
                    address(bawkStakingRewards)
                )
            );
        require(deploymentSuccess, "DeploySystem.deployBawkEscrow failed");
        (bawkEscrow, ) = abi.decode(deploymentData, (BawkEscrow, address));
        bawkStakingRewards.setPayout(address(payout));
        bawk.setBawkEscrow(address(bawkEscrow));
        chickenStakingRewards.setBawkEscrow(
            address(bawkEscrow)
        );
        bawkStakingRewards.setBawkEscrow(
            address(bawkEscrow)
        );
        payout.setBawkEscrow(address(bawkEscrow));
    }
}
