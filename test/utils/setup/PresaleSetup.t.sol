// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {TestHelpers} from "../helpers/TestHelpers.t.sol";
import {BawkPresale} from "../../../src/BawkPresale.sol";
import {DeploySystem} from "../../../script/Deploy.s.sol";

contract PresaleSetup is TestHelpers {
    DeploySystem public deploySystem;
    BawkPresale public bawkPresale;

    function setUp() public virtual {
        deploySystem = new DeploySystem();
        (bool deploymentSuccess, bytes memory deploymentData) = address(
            deploySystem
        ).delegatecall(
                abi.encodeWithSelector(
                    deploySystem.deployBawkPresale.selector
                )
            );
        require(
            deploymentSuccess,
            "DeploySystem.deployBawkPresale failed"
        );
        (bawkPresale, ) = abi.decode(deploymentData, (BawkPresale, address));
    }
}
