// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {IERC20} from "@openzeppelin/contracts/interfaces/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import {Ownable2StepUpgradeable} from "@openzeppelin/contracts-upgradeable/access/Ownable2StepUpgradeable.sol";
import {BaseRelayRecipient} from "./BaseRelayRecipient.sol";
import {ICRun} from "./interfaces/ICRun.sol";
import {BawkEscrow} from "./BawkEscrow.sol";
import {BawkStakingRewards} from "./BawkStakingRewards.sol";
import "./Structs.sol";

contract Payout is
    UUPSUpgradeable,
    PausableUpgradeable,
    Ownable2StepUpgradeable,
    BaseRelayRecipient
{
    using SafeERC20 for IERC20;

    struct Race {
        uint fund;
        uint capacity;
        bool isPaid;
        uint[] chickenIds;
    }

    uint public constant BPJ_DENOMINATOR = 10000;
    mapping(uint => Race) public races;
    uint public prizePercentage;
    uint public bawkPerJewel;
    uint public maxPoolSize;
    address public jewels;
    address public signer;
    ICRun public crun;
    BawkEscrow public bawkEscrow;
    BawkStakingRewards public bawkStakingRewards;
    mapping(address => uint) public bawkRewards;

    event EnteredRace(uint raceId, uint chickenId, address);
    event RacePayout(uint raceId);
    event RaceReward(uint raceId);
    event RewardPaid(address, uint);

    // Modifier to check that the caller is the admin.
    modifier onlyAdmin() {
        require(_msgSender() == signer, "Payout: Invalid signer.");
        _;
    }

    modifier onlyEscrow() {
        require(
            _msgSender() == address(bawkEscrow),
            "Payout: not the approved operator"
        );
        _;
    }

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(
        address _jewels,
        address _bawkStakingRewards
    ) public initializer {
        __Ownable2Step_init();
        __Pausable_init();
        __UUPSUpgradeable_init();

        trustedForwarder = 0x86C80a8aa58e0A4fa09A69624c31Ab2a6CAD56b8;
        prizePercentage = 80;
        maxPoolSize = 500 ether;
        bawkPerJewel = 4285;
        signer = 0x99e9A99aD5EF5ACd685ccd4a7Be70056A78868b4;
        crun = ICRun(0x8634666bA15AdA4bbC83B9DbF285F73D9e46e4C2);

        jewels = _jewels;
        bawkStakingRewards = BawkStakingRewards(_bawkStakingRewards);
    }

    function _msgSender() internal view virtual override returns (address ret) {
        if (msg.data.length >= 24 && isTrustedForwarder(msg.sender)) {
            // At this point we know that the sender is a trusted forwarder,
            // so we trust that the last bytes of msg.data are the verified sender address.
            // extract sender address from the end of msg.data
            assembly {
                ret := shr(96, calldataload(sub(calldatasize(), 20)))
            }
        } else {
            return msg.sender;
        }
    }

    function versionRecipient() external pure override returns (string memory) {
        return "1.0.0";
    }

    function enter(
        uint amount,
        uint raceId,
        uint chickenId,
        uint raceCapacity,
        Coupon memory coupon
    ) external whenNotPaused {
        uint numInRace = races[raceId].chickenIds.length;
        // initial entry
        if (numInRace == 0) {
            races[raceId].capacity = raceCapacity;
        }
        require(
            raceCapacity == races[raceId].capacity,
            "Payout: Invalid race capacity"
        );
        if (_msgSender() != signer) {
            bytes32 digest = keccak256(
                abi.encode(
                    amount,
                    raceId,
                    chickenId,
                    raceCapacity,
                    _msgSender()
                )
            );
            require(
                _isVerifiedCoupon(digest, coupon),
                "Payout: Invalid coupon"
            );
            // require(
            //     crun.ownerOf(chickenId) == _msgSender(),
            //     "Payout: not the chicken owner"
            // );
            IERC20(jewels).safeTransferFrom(
                _msgSender(),
                address(this),
                amount
            );
        }
        require(numInRace < raceCapacity, "Payout: capacity overflow");
        for (uint i = 0; i < numInRace; i++) {
            require(
                races[raceId].chickenIds[i] != chickenId,
                "Payout: chicken already entered."
            );
        }

        races[raceId].fund += amount;
        races[raceId].chickenIds.push(chickenId);
        emit EnteredRace(raceId, chickenId, _msgSender());
    }

    function payout(
        address[] calldata addresses,
        uint[] calldata amounts,
        BawkStakingRewards.Company cid,
        uint raceId
    ) external onlyAdmin {
        require(!races[raceId].isPaid, "Payout: Already paid.");
        require(
            addresses.length >= amounts.length,
            "Payout: invalid addresses length"
        );
        uint prizeAmount;
        uint feeAmount;
        if (races[raceId].fund > 0) {
            prizeAmount = (races[raceId].fund * prizePercentage) / 100;
            feeAmount = races[raceId].fund - prizeAmount;
        } else {
            prizeAmount = maxPoolSize;
        }
        if (feeAmount > 0) {
            IERC20(jewels).safeTransfer(address(bawkStakingRewards), feeAmount);
            bawkStakingRewards.appendEarningEntry(cid, feeAmount);
        }
        uint totalAmount;
        for (uint i = 0; i < amounts.length; i++) {
            totalAmount += amounts[i];
            IERC20(jewels).safeTransfer(addresses[i], amounts[i]);
        }
        require(
            prizeAmount >= totalAmount,
            "Payout: payout exceeds prize amount"
        );
        races[raceId].isPaid = true;
        _rewardBawks(addresses, raceId);
        emit RacePayout(raceId);
    }

    /// @notice function called by the BawkEscrow contract to clear his accumulated rewards
    function claimRewards(address _account) public onlyEscrow {
        uint256 reward = bawkRewards[_account];
        if (reward > 0) {
            delete bawkRewards[_account];
            emit RewardPaid(_account, reward);
        }
    }

    // setters
    function setTrustedForwarder(address _forwarder) public onlyOwner {
        trustedForwarder = _forwarder;
    }

    function setJewels(address _jewels) external onlyOwner {
        jewels = _jewels;
    }

    function setPrizePercentage(uint _percentage) external onlyOwner {
        prizePercentage = _percentage;
    }

    function setBawkPerJewel(uint _bpj) external onlyOwner {
        bawkPerJewel = _bpj;
    }

    function setMaxPoolSize(uint _maxPoolSize) external onlyOwner {
        maxPoolSize = _maxPoolSize;
    }

    function setSigner(address _signer) external onlyOwner {
        signer = _signer;
    }

    function setBawkEscrow(address _bawkEscrow) public onlyOwner {
        bawkEscrow = BawkEscrow(_bawkEscrow);
    }

    function setBawkStakingRewards(
        address _bawkStakingRewards
    ) public onlyOwner {
        bawkStakingRewards = BawkStakingRewards(_bawkStakingRewards);
    }

    function emergencyWithdraw(address token) external onlyOwner {
        IERC20(token).safeTransfer(
            _msgSender(),
            IERC20(token).balanceOf(address(this))
        );
    }

    /**view */
    function getChickenIds(uint raceId) external view returns (uint[] memory) {
        return races[raceId].chickenIds;
    }

    /** internal */
    function _isVerifiedCoupon(
        bytes32 digest,
        Coupon memory coupon
    ) internal view returns (bool) {
        return ecrecover(digest, coupon.v, coupon.r, coupon.s) == signer;
    }

    function _rewardBawks(address[] memory addresses, uint raceId) internal {
        uint numberChickensEntered = races[raceId].chickenIds.length;
        require(
            addresses.length == numberChickensEntered,
            "Payout: Invalid rewarders length"
        );
        uint fund = races[raceId].fund;
        uint entryFee = fund / numberChickensEntered;
        uint maxCapacity = races[raceId].capacity;
        uint bawkEarned = (entryFee * maxCapacity * bawkPerJewel) /
            (BPJ_DENOMINATOR * numberChickensEntered);
        for (uint i = 0; i < numberChickensEntered; i++) {
            bawkEscrow.appendEscrowEntry(addresses[i], bawkEarned);
            bawkRewards[addresses[i]] += bawkEarned;
        }
        emit RaceReward(raceId);
    }

    function _authorizeUpgrade(
        address _newImplementation
    ) internal override onlyOwner {}

    uint[49] private __gap;
}
