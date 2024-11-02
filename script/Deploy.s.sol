// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {Script, console2} from "forge-std/Script.sol";
import {Jewels} from "../src/Jewels/Jewels.sol";
import {DestSwap} from "../src/Jewels/DestSwap.sol";
import {SourceSwap} from "../src/Jewels/SourceSwap.sol";
import {Bawk} from "../src/Bawk.sol";
import {Payout} from "../src/Payout.sol";
import {ChickenStakingRewards} from "../src/ChickenStakingRewards.sol";
import {BawkStakingRewards} from "../src/BawkStakingRewards.sol";
import {BawkEscrow} from "../src/BawkEscrow.sol";
import {BawkPresale} from "../src/BawkPresale.sol";
import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract Deploy {
    address public constant USDC = 0x3c499c542cEF5E3811e1192ce70d8cC03d5c3359;
    address public constant CRUN = 0x8634666bA15AdA4bbC83B9DbF285F73D9e46e4C2;
    address public constant TREASURY =
        0x826Da12c53387CA5c54Fe69C3Eee4013386F2F3F;

    // function deployDestSwapAndJewels() public returns (address destSwap, address jewels) {
    //     console2.log(
    //         "********* JEWELS AND DESTSWAP DEPLOYMENT STARTING... *********"
    //     );
    //     jewels = address(new Jewels());
    //     uint64 chainSelectorPolygon = 4051577828743386545;
    //     address link = 0xb0897686c545045aFc77CF20eC7A532E3120E0F1;
    //     address router = 0x3C3D92629A02a8D95D5CB9650fe49C3544f69B43;
    //     destSwap = address(new DestSwap(router, link, chainSelectorPolygon, jewels));
    //     Jewels(jewels).setDestinationMinter(destSwap);
    // }

    // function deploySourceSwap() public returns (address sourceSwap) {
    //     console2.log(
    //         "********* SOURCESWAP DEPLOYMENT STARTING... *********"
    //     );
    //     uint64 chainSelectorEthereum = 5009297550715157269;
    //     address link = 0x514910771AF9Ca656af840dff83E8264EcF986CA;
    //     address router = 0xE561d5E02207fb5eB32cca20a699E0d8919a1476;
    //     sourceSwap = address(new SourceSwap(router, link, chainSelectorEthereum, USDT));
    // }

    function deployJewels()
        public
        returns (address jewels, address jewelsImplementation)
    {
        console2.log("********* JEWELS DEPLOYMENT STARTING... *********");
        jewelsImplementation = address(new Jewels());
        console2.log(
            "Deployed Jewels token Implementation at %s",
            jewelsImplementation
        );
        jewels = address(
            new ERC1967Proxy(
                jewelsImplementation,
                abi.encodeWithSelector(
                    bytes4(0x90657147),
                    USDC,
                    "JEWELS stable pegged token",
                    "JEWELS"
                )
            )
        );
        console2.log("Deployed Jewels token proxy at %s", jewels);
    }

    function upgradeJewels(
        address jewelsProxy
    ) public returns (address jewelsImpl) {
        console2.log("********* 1. JEWELS UPGRADE STARTING... *********");
        jewelsImpl = address(new Jewels());
        console2.log("Deployed Jewels Implementation at %s", jewelsImpl);
        Jewels(jewelsProxy).upgradeTo(jewelsImpl);
    }

    function deployPayout(
        address _bawkStakingRewards
    ) public returns (Payout payout, address payoutImplementation) {
        address jewels = 0xC5c40ef75F3Dda4feF8610E8d3b83464ED7cfd8d;

        payoutImplementation = address(new Payout());
        console2.log(
            "Deployed Payout Implementation at %s",
            payoutImplementation
        );
        payout = Payout(
            address(
                new ERC1967Proxy(
                    payoutImplementation,
                    abi.encodeWithSelector(
                        bytes4(0x485cc955),
                        jewels,
                        _bawkStakingRewards
                    )
                )
            )
        );
        console2.log("Deployed Payout Proxy at %s", address(payout));
    }

    function upgradePayout(
        address payoutProxy
    ) public returns (address payoutImpl) {
        console2.log("********* 1. PAYOUT UPGRADE STARTING... *********");
        payoutImpl = address(new Payout());
        console2.log("Deployed Payout Implementation at %s", payoutImpl);
        Payout(payoutProxy).upgradeTo(payoutImpl);
    }

    function deployChickenStakingRewards()
        public
        returns (
            ChickenStakingRewards chickenStakingRewards,
            address chickenStakingRewardsImpl
        )
    {
        chickenStakingRewardsImpl = address(new ChickenStakingRewards());
        console2.log(
            "Deployed ChickenStakingRewards Implementation at %s",
            chickenStakingRewardsImpl
        );
        chickenStakingRewards = ChickenStakingRewards(
            address(
                new ERC1967Proxy(
                    chickenStakingRewardsImpl,
                    abi.encodeWithSelector(bytes4(0x485cc955), CRUN, TREASURY)
                )
            )
        );
        console2.log(
            "Deployed ChickenStakingRewards Proxy at %s",
            address(chickenStakingRewards)
        );
    }

    function upgradeChickenStakingRewards(
        address chickenStakingRewardsProxy
    ) public returns (address chickenStakingRewardsImpl) {
        console2.log(
            "********* 1. STAKING REWARDS SYSTEM UPGRADE STARTING... *********"
        );
        chickenStakingRewardsImpl = address(new ChickenStakingRewards());
        console2.log(
            "Deployed ChickenStakingRewards Implementation at %s",
            chickenStakingRewardsImpl
        );
        ChickenStakingRewards(chickenStakingRewardsProxy).upgradeTo(
            chickenStakingRewardsImpl
        );
    }

    function deployBawkStakingRewards()
        public
        returns (
            Bawk bawk,
            BawkStakingRewards bawkStakingRewards,
            address bawkStakingRewardsImpl
        )
    {
        console2.log(
            "********* BAWK STAKING REWARDS SYSTEM DEPLOYMENT STARTING... *********"
        );
        bawk = new Bawk();
        console2.log("Deployed Bawk token at %s", address(bawk));
        address jewels = 0xC5c40ef75F3Dda4feF8610E8d3b83464ED7cfd8d;
        bawkStakingRewardsImpl = address(new BawkStakingRewards());
        console2.log(
            "Deployed BawkStakingRewards Implementation at %s",
            bawkStakingRewardsImpl
        );
        bawkStakingRewards = BawkStakingRewards(
            address(
                new ERC1967Proxy(
                    bawkStakingRewardsImpl,
                    abi.encodeWithSelector(
                        bytes4(0x485cc955),
                        address(bawk),
                        jewels
                    )
                )
            )
        );
        console2.log(
            "Deployed BawkStakingRewards Proxy at %s",
            address(bawkStakingRewards)
        );
    }

    function upgradeBawkStakingRewards(
        address bawkStakingRewardsProxy
    ) public returns (address bawkStakingRewardsImpl) {
        console2.log(
            "********* 1. STAKING REWARDS SYSTEM UPGRADE STARTING... *********"
        );
        bawkStakingRewardsImpl = address(new BawkStakingRewards());
        console2.log(
            "Deployed BawkStakingRewards Implementation at %s",
            bawkStakingRewardsImpl
        );
        BawkStakingRewards(bawkStakingRewardsProxy).upgradeTo(
            bawkStakingRewardsImpl
        );
    }

    function deployBawkEscrow(
        address _bawk,
        address _chickenStakingRewards,
        address _payout,
        address _bawkStakingRewards
    ) public returns (BawkEscrow bawkEscrow, address bawkEscrowImpl) {
        bawkEscrowImpl = address(new BawkEscrow());
        console2.log(
            "Deployed BawkEscrow Implementation at %s",
            bawkEscrowImpl
        );
        bawkEscrow = BawkEscrow(
            address(
                new ERC1967Proxy(
                    bawkEscrowImpl,
                    abi.encodeWithSelector(
                        bytes4(0xf8c8765e),
                        _bawk,
                        _chickenStakingRewards,
                        _payout,
                        _bawkStakingRewards
                    )
                )
            )
        );
        console2.log("Deployed BawkEscrow Proxy at %s", address(bawkEscrow));
    }

    function upgradeBawkEscrow(
        address bawkEscrowProxy
    ) public returns (address bawkEscrowImpl) {
        console2.log("********* 1. PRESALE UPGRADE STARTING... *********");
        bawkEscrowImpl = address(new BawkEscrow());
        console2.log(
            "Deployed Bawk Escrow Implementation at %s",
            bawkEscrowImpl
        );
        BawkEscrow(bawkEscrowProxy).upgradeTo(bawkEscrowImpl);
    }

    function deployBawkPresale()
        public
        returns (BawkPresale bawkPresale, address bawkPresaleImpl)
    {
        bawkPresaleImpl = address(new BawkPresale());
        console2.log(
            "Deployed BawkPresale Implementation at %s",
            bawkPresaleImpl
        );
        // sepolia testnet
        // address agreegatorInterface = 0x694AA1769357215DE4FAC081bf1f309aDC325306;
        // address usdtInterface = 0x7169D38820dfd117C3FA1f22a697dBA58d90BA06;
        
        // mainnet
        address agreegatorInterface = 0x5f4eC3Df9cbd43714FE2740f5E3616155c5b8419;
        address usdtInterface = 0xdAC17F958D2ee523a2206206994597C13D831ec7;
        uint[21] memory tokenAmounts = [
            uint(5000000),
            11000000,
            18000000,
            26000000,
            35000000,
            45000000,
            56000000,
            68000000,
            81000000,
            95000000,
            115000000,
            140000000,
            170000000,
            205000000,
            245000000,
            290000000,
            340000000,
            395000000,
            455000000,
            520000000,
            599000000
        ];
        uint[21] memory tokenPrices = [
            uint(0.005 ether),
            0.0075 ether,
            0.008 ether,
            0.0085 ether,
            0.0095 ether,
            0.01 ether,
            0.011 ether,
            0.012 ether,
            0.013 ether,
            0.014 ether,
            0.015 ether,
            0.016 ether,
            0.017 ether,
            0.018 ether,
            0.0185 ether,
            0.019 ether,
            0.0195 ether,
            0.02 ether,
            0.0225 ether,
            0.025 ether,
            0.0275 ether
        ];
        bawkPresale = BawkPresale(
            address(
                new ERC1967Proxy(
                    bawkPresaleImpl,
                    abi.encodeWithSelector(
                        bytes4(0x7fac9687),
                        agreegatorInterface,
                        usdtInterface,
                        tokenAmounts,
                        tokenPrices
                    )
                )
            )
        );
        console2.log("Deployed BawkPresale Proxy at %s", address(bawkPresale));
    }

    function upgradeBawkPresale(
        address bawkPresaleProxy
    ) public returns (address bawkPresaleImpl) {
        console2.log("********* 1. PRESALE UPGRADE STARTING... *********");
        bawkPresaleImpl = address(new BawkPresale());
        console2.log("Deployed Presale Implementation at %s", bawkPresaleImpl);
        BawkPresale(bawkPresaleProxy).upgradeTo(bawkPresaleImpl);
    }
}

/*//////////////////////////////////////////////////////////////
                        POLYGON SCRIPT
//////////////////////////////////////////////////////////////*/

/// @dev steps to deploy, setup and verify on Polygon:
/// (1) ensure the .env file contains the following variables:
///     - PRIVATE_KEY - the private key of the deployer
///     - POLYGONSCAN_API_KEY - the API key of the Polygon Etherscan account
///     - POLYGON_RPC_URL - the RPC URL of the Polygon network
/// (2) load the variables in the .env file via `source .env`
/// (3) run `forge script script/Deploy.s.sol:DeploySystem --rpc-url $POLYGON_RPC_URL --broadcast --verify -vvv --etherscan-api-key $POLYGONSCAN_API_KEY`
contract DeploySystem is Script, Deploy {
    function setUp() public {}

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        address deployer = vm.addr(deployerPrivateKey);
        console2.log("Deployer address %s", deployer);
        (Bawk bawk, BawkStakingRewards bawkStakingRewards, ) = Deploy
            .deployBawkStakingRewards();
        (ChickenStakingRewards chickenStakingRewards, ) = Deploy
            .deployChickenStakingRewards();
        (Payout payout, ) = Deploy.deployPayout(address(bawkStakingRewards));
        (BawkEscrow bawkEscrow, ) = Deploy.deployBawkEscrow(
            address(bawk),
            address(chickenStakingRewards),
            address(payout),
            address(bawkStakingRewards)
        );
        bawkStakingRewards.setPayout(address(payout));
        bawk.setBawkEscrow(address(bawkEscrow));
        chickenStakingRewards.setBawkEscrow(address(bawkEscrow));
        bawkStakingRewards.setBawkEscrow(address(bawkEscrow));
        payout.setBawkEscrow(address(bawkEscrow));
        vm.stopBroadcast();
    }
}

/// (3) run `forge script script/Deploy.s.sol:DeployPresale --rpc-url $MAINNET_RPC_URL --broadcast --verify -vvv`
contract DeployPresale is Script, Deploy {
    function setUp() public {}

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        address deployer = vm.addr(deployerPrivateKey);
        console2.log("Deployer address %s", deployer);
        Deploy.deployBawkPresale();
        vm.stopBroadcast();
    }
}

/// (3) run `forge script script/Deploy.s.sol:UpgradePresale --rpc-url $MAINNET_RPC_URL --broadcast --verify -vvv`
contract UpgradePresale is Script, Deploy {
    address public presaleProxy;

    function setUp() public {
        // mainnet
        presaleProxy = 0x9167922051C82b989E3488594F6CB2Eb7ce1b3a4;
        // // sepolia
        // presaleProxy = 0x2EFc55BF6852825357880610351a466935ccFf00;
    }

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        address deployer = vm.addr(deployerPrivateKey);
        console2.log("Deployer address %s", deployer);
        Deploy.upgradeBawkPresale(presaleProxy);
        vm.stopBroadcast();
    }
}

/// (3) run `forge script script/Deploy.s.sol:DeployJewels --rpc-url $POLYGON_RPC_URL --broadcast --verify -vvv --etherscan-api-key $POLYGONSCAN_API_KEY`
contract DeployJewels is Script, Deploy {
    function setUp() public {}

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        address deployer = vm.addr(deployerPrivateKey);
        console2.log("Deployer address %s", deployer);
        Deploy.deployJewels();
        vm.stopBroadcast();
    }
}

/// (3) run `forge script script/Deploy.s.sol:UpgradeJewels --rpc-url $POLYGON_RPC_URL --broadcast --verify -vvv --etherscan-api-key $POLYGONSCAN_API_KEY`
contract UpgradeJewels is Script, Deploy {
    address public jewelsProxy;

    function setUp() public {
        jewelsProxy = 0xACde0153a05be20eEe9c2771EFcf4918E367f25c;
    }

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        address deployer = vm.addr(deployerPrivateKey);
        console2.log("Deployer address %s", deployer);
        Deploy.upgradeJewels(jewelsProxy);
        vm.stopBroadcast();
    }
}

/// (3) run `forge script script/Deploy.s.sol:UpgradeChickenStakingRewards --rpc-url $POLYGON_RPC_URL --broadcast --verify -vvv --etherscan-api-key $POLYGONSCAN_API_KEY`
contract UpgradeChickenStakingRewards is Script, Deploy {
    address public chickenStakingRewardsProxy;

    function setUp() public {
        chickenStakingRewardsProxy = 0x82a6334D207D8dA188F6B98fE829caC503F2C076;
    }

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        address deployer = vm.addr(deployerPrivateKey);
        console2.log("Deployer address %s", deployer);
        Deploy.upgradeChickenStakingRewards(chickenStakingRewardsProxy);
        vm.stopBroadcast();
    }
}

/// (3) run `forge script script/Deploy.s.sol:UpgradeBawkStakingRewards --rpc-url $POLYGON_RPC_URL --broadcast --verify -vvv --etherscan-api-key $POLYGONSCAN_API_KEY`
contract UpgradeBawkStakingRewards is Script, Deploy {
    address public bawkStakingRewardsProxy;

    function setUp() public {
        bawkStakingRewardsProxy = 0x9c63AFa1097D1531a735043b01558A150D0D0469;
    }

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        address deployer = vm.addr(deployerPrivateKey);
        console2.log("Deployer address %s", deployer);
        Deploy.upgradeBawkStakingRewards(bawkStakingRewardsProxy);
        vm.stopBroadcast();
    }
}

/// (3) run `forge script script/Deploy.s.sol:UpgradePayout --rpc-url $POLYGON_RPC_URL --broadcast --verify -vvv --etherscan-api-key $POLYGONSCAN_API_KEY`
contract UpgradePayout is Script, Deploy {
    address public payoutProxy;

    function setUp() public {
        payoutProxy = 0xbfc1f0Bdb08b3Aa3aDaBE6EEE53e1C7feE56b3D1;
    }

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        address deployer = vm.addr(deployerPrivateKey);
        console2.log("Deployer address %s", deployer);
        Deploy.upgradePayout(payoutProxy);
        vm.stopBroadcast();
    }
}

/// (3) run `forge script script/Deploy.s.sol:UpgradeBawkEscrow --rpc-url $POLYGON_RPC_URL --broadcast --verify -vvv --etherscan-api-key $POLYGONSCAN_API_KEY`
contract UpgradeBawkEscrow is Script, Deploy {
    address public escrowProxy;

    function setUp() public {
        escrowProxy = 0x77e73953687D0583e8A0B3263a6110A7A6F37221;
    }

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        address deployer = vm.addr(deployerPrivateKey);
        console2.log("Deployer address %s", deployer);
        Deploy.upgradeBawkEscrow(escrowProxy);
        vm.stopBroadcast();
    }
}
