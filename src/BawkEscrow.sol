// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import {Ownable2StepUpgradeable} from "@openzeppelin/contracts-upgradeable/access/Ownable2StepUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "./interfaces/IBawk.sol";
import "./BawkStakingRewards.sol";
import "./ChickenStakingRewards.sol";
import "./Payout.sol";
import "./BaseRelayRecipient.sol";
import "./Structs.sol";

contract BawkEscrow is
    UUPSUpgradeable,
    Ownable2StepUpgradeable,
    ReentrancyGuardUpgradeable,
    BaseRelayRecipient
{
    using ECDSA for bytes32;

    IBawk public bawk;
    ChickenStakingRewards public chickenStakingRewards;
    Payout public payout;
    bool public isClaimable;
    BawkStakingRewards public bawkStakingRewards;

    mapping(address => uint) public totalEscrowedAccountBalance;
    mapping(address => uint) public totalClaimedAccountBalance;
    mapping(address => bool) public operatorApprovals;
    address public signer;

    event EscrowStaked(address, BawkStakingRewards.Company, uint);
    event EscrowUnstaked(address, BawkStakingRewards.Company, uint);
    event BalanceAppended(address, uint);
    event EscrowPaid(address, uint);
    event ClaimableChanged(bool);
    event OperatorApproved(address operator, bool approved);

    modifier onlyApprovedOperator() {
        require(
            operatorApprovals[_msgSender()],
            "Escrow: not the approved operator"
        );
        _;
    }

    modifier updateRewards(address _account) {
        chickenStakingRewards.updateEscrowRewardEntry(_msgSender());
        _;
    }

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(
        address _bawk,
        address _chickenStakingRewards,
        address _payout,
        address _bawkStakingRewards
    ) public initializer {
        __Ownable2Step_init();
        __UUPSUpgradeable_init();

        bawk = IBawk(_bawk);
        chickenStakingRewards = ChickenStakingRewards(_chickenStakingRewards);
        payout = Payout(_payout);
        bawkStakingRewards = BawkStakingRewards(_bawkStakingRewards);
        operatorApprovals[_chickenStakingRewards] = true;
        operatorApprovals[_payout] = true;
        operatorApprovals[_bawk] = true;
        trustedForwarder = 0x86C80a8aa58e0A4fa09A69624c31Ab2a6CAD56b8;
        signer = 0x99e9A99aD5EF5ACd685ccd4a7Be70056A78868b4;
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

    /// @notice function called by the user to stake his unclaimed(accumulated) totalEscrowedAccountBalance
    function stakeEscrow(
        BawkStakingRewards.Company _cid,
        uint _amount,
        Coupon memory coupon
    ) public nonReentrant updateRewards(_msgSender()) {
        uint balance = totalEscrowedAccountBalance[_msgSender()];
        require(_amount > 0, "Escrow: invalid amount");
        require(balance >= _amount, "Escrow: amount exceeds balance");
        require(
            _checkValidity(_msgSender(), _cid, _amount, coupon),
            "Escrow: invalid signature"
        );
        totalEscrowedAccountBalance[_msgSender()] -= _amount;
        bawkStakingRewards.stakeEscrow(_msgSender(), _cid, _amount);

        emit EscrowStaked(_msgSender(), _cid, _amount);
    }

    /// @notice function called by the user to unstake his unclaimed(accumulated) balances staked by stakeEscrow
    function unstakeEscrow(
        BawkStakingRewards.Company _cid,
        uint _amount,
        Coupon memory coupon
    ) public nonReentrant updateRewards(_msgSender()) {
        require(_amount > 0, "Escrow: invalid amount");
        require(
            _checkValidity(_msgSender(), _cid, _amount, coupon),
            "Escrow: invalid signature"
        );
        totalEscrowedAccountBalance[_msgSender()] += _amount;
        bawkStakingRewards.unstakeEscrow(_msgSender(), _cid, _amount);

        emit EscrowUnstaked(_msgSender(), _cid, _amount);
    }

    /// @notice function called by the user to claim his accumulated totalEscrowedAccountBalance
    function claim(Coupon memory coupon) public nonReentrant updateRewards(_msgSender()) {
        bytes32 digest = keccak256(abi.encode(_msgSender()));
        require(_isVerifiedCoupon(coupon, digest), "Escrow: invalid signature");
        require(isClaimable, "Escrow: bawks are not claimable yet");
        uint balance = totalEscrowedAccountBalance[_msgSender()];
        require(balance > 0, "Escrow: insufficient balance");
        totalEscrowedAccountBalance[_msgSender()] = 0;
        totalClaimedAccountBalance[_msgSender()] += balance;
        chickenStakingRewards.claimRewards(_msgSender());
        payout.claimRewards(_msgSender());
        bawk.mintByOperator(_msgSender(), balance);

        emit EscrowPaid(_msgSender(), balance);
    }

    function appendEscrowEntry(
        address _account,
        uint _quantity
    ) external onlyApprovedOperator {
        totalEscrowedAccountBalance[_account] += _quantity;

        emit BalanceAppended(_account, _quantity);
    }

    function setClaimable(bool _isClaimable) public onlyOwner {
        isClaimable = _isClaimable;

        emit ClaimableChanged(_isClaimable);
    }

    function setPayout(address _payout) public onlyOwner {
        payout = Payout(_payout);
    }

    function setBawk(address _bawk) public onlyOwner {
        bawk = IBawk(_bawk);
    }

    function setChickenStakingRewards(
        address _chickenStakingRewards
    ) public onlyOwner {
        chickenStakingRewards = ChickenStakingRewards(_chickenStakingRewards);
    }

    function setBawkStakingRewards(
        address _bawkStakingRewards
    ) public onlyOwner {
        bawkStakingRewards = BawkStakingRewards(_bawkStakingRewards);
    }

    function setTrustedForwarder(address _forwarder) public onlyOwner {
        trustedForwarder = _forwarder;
    }

    function setSigner(address _signer) public onlyOwner {
        signer = _signer;
    }

    function approveOperator(
        address _operator,
        bool _approved
    ) external onlyOwner {
        operatorApprovals[_operator] = _approved;

        emit OperatorApproved(_operator, _approved);
    }

    // owner functions
    function _authorizeUpgrade(
        address _newImplementation
    ) internal override onlyOwner {}

    function _checkValidity(
        address _requester,
        BawkStakingRewards.Company _cid,
        uint _amount,
        Coupon memory coupon
    ) private view returns (bool) {
        bytes32 hashVal = keccak256(abi.encode(_requester, _cid, _amount));
        return _isVerifiedCoupon(coupon, hashVal);
    }

    function _isVerifiedCoupon(Coupon memory coupon, bytes32 digest) private view returns (bool) {
        bytes memory signature = abi.encodePacked(coupon.r, coupon.s, coupon.v);
        return digest.recover(signature) == signer;
    }

    uint[48] private __gap;
}
