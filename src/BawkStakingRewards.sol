// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {IERC20} from "@openzeppelin/contracts/interfaces/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import {Ownable2StepUpgradeable} from "@openzeppelin/contracts-upgradeable/access/Ownable2StepUpgradeable.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "./interfaces/IBawk.sol";
import "./BaseRelayRecipient.sol";
import "./Structs.sol";

contract BawkStakingRewards is
    UUPSUpgradeable,
    ReentrancyGuardUpgradeable,
    Ownable2StepUpgradeable,
    BaseRelayRecipient
{
    using ECDSA for bytes32;
    using SafeERC20 for IERC20;

    enum Company {
        AvianRacingSocity,
        FowlInnovations,
        BlueRoosterEnterprise,
        GoldenNestEggInvestments,
        KansasFineCourses
    }

    uint public currentEpoch;
    uint public startTs;
    address public payout;
    address public bawkEscrow;
    address public admin;

    IERC20 public bawk;
    IERC20 public jewels;
    uint public duration;

    // staker => company id => amount
    mapping(address => mapping(Company => uint)) public balances;
    mapping(address => mapping(Company => uint)) public escrowedBalances;
    // staker => company id => epoch => amount
    mapping(address => mapping(Company => mapping(uint => uint)))
        public balancesForEpoch;
    // company id => epoch => amount
    mapping(Company => mapping(uint => uint))
        public totalEpochStakedAmountByCid;
    // epoch => company id => jewels amount earned
    mapping(uint => mapping(Company => uint)) public earningJewels;
    mapping(address => mapping(Company => uint)) public lastUpdatedEpoch;

    event BawkStaked(address account, Company cid, uint epoch, uint amount);
    event BawkUnstaked(address account, Company cid, uint epoch, uint amount);
    event RewardsClaimed(address account, Company cid, uint epoch, uint amount);
    event RewardsAppended(Company cid, uint epoch, uint amount);

    // Modifier to check that the caller is the payout contract.
    modifier onlyPayout() {
        require(
            _msgSender() == payout,
            "Bawk Staking: not the approved operator"
        );
        _;
    }

    modifier updateEpoch(Company _cid, address _account) {
        uint epoch = (block.timestamp - startTs) / duration;
        if (epoch > currentEpoch) {
            totalEpochStakedAmountByCid[Company.AvianRacingSocity][
                epoch
            ] = totalEpochStakedAmountByCid[Company.AvianRacingSocity][
                currentEpoch
            ];
            totalEpochStakedAmountByCid[Company.FowlInnovations][
                epoch
            ] = totalEpochStakedAmountByCid[Company.FowlInnovations][
                currentEpoch
            ];
            totalEpochStakedAmountByCid[Company.BlueRoosterEnterprise][
                epoch
            ] = totalEpochStakedAmountByCid[Company.BlueRoosterEnterprise][
                currentEpoch
            ];
            totalEpochStakedAmountByCid[Company.GoldenNestEggInvestments][
                epoch
            ] = totalEpochStakedAmountByCid[Company.GoldenNestEggInvestments][
                currentEpoch
            ];
            totalEpochStakedAmountByCid[Company.KansasFineCourses][
                epoch
            ] = totalEpochStakedAmountByCid[Company.KansasFineCourses][
                currentEpoch
            ];

            currentEpoch = epoch;
        }
        if (_account != address(0)) {
            uint lastEpoch = lastUpdatedEpoch[_account][_cid];
            uint balancesForLastUpdatedEpoch = balancesForEpoch[_account][_cid][
                lastEpoch
            ];
            for (uint i = lastEpoch + 1; i <= currentEpoch; i++) {
                balancesForEpoch[_account][_cid][
                    i
                ] = balancesForLastUpdatedEpoch;
            }
            lastUpdatedEpoch[_account][_cid] = currentEpoch;
        }
        _;
    }

    modifier onlyEscrow() {
        require(
            _msgSender() == bawkEscrow,
            "Bawk Staking: not the approved operator"
        );
        _;
    }

    // Modifier to check that the caller is the backend.
    modifier onlyAdmin() {
        require(_msgSender() == admin, "Bawk Staking: not admin");
        _;
    }

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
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

    function initialize(address _bawk, address _jewels) public initializer {
        __Ownable2Step_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        trustedForwarder = 0x86C80a8aa58e0A4fa09A69624c31Ab2a6CAD56b8;
        admin = 0x99e9A99aD5EF5ACd685ccd4a7Be70056A78868b4;
        duration = 4 weeks;
        bawk = IERC20(_bawk);
        jewels = IERC20(_jewels);
    }

    function start(uint _startTs) public onlyAdmin {
        require(startTs == 0, "Bawk Staking: already started");
        require(_startTs > 0, "Bawk Staking: invalid timestamp");
        startTs = _startTs;
        currentEpoch = 0;
    }

    function getBalanceOfByCompanyId(
        address _account,
        Company _cid
    ) public view returns (uint) {
        return balances[_account][_cid];
    }

    function getEscrowedBalanceOfByCompanyId(
        address _account,
        Company _cid
    ) public view returns (uint) {
        return escrowedBalances[_account][_cid];
    }

    function getNonEscrowedBalanceOfByCompanyId(
        address _account,
        Company _cid
    ) public view returns (uint) {
        return balances[_account][_cid] - escrowedBalances[_account][_cid];
    }

    function stake(
        Company _cid,
        uint _amount,
        Coupon memory coupon
    ) external updateEpoch(_cid, _msgSender()) {
        require(startTs > 0, "Bawk Staking: not started");
        require(_amount > 0, "Bawk Staking: incorrect staking amount");
        require(
            (block.timestamp - startTs) % duration <= 10 days,
            "Bawk Staking: unable to stake"
        );
        require(
            _checkValidity(_msgSender(), _cid, _amount, coupon),
            "Bawk Staking: invalid signature"
        );
        bawk.safeTransferFrom(_msgSender(), address(this), _amount);
        balances[_msgSender()][_cid] += _amount;
        totalEpochStakedAmountByCid[_cid][currentEpoch] += _amount;
        balancesForEpoch[_msgSender()][_cid][
            currentEpoch
        ] = getBalanceOfByCompanyId(_msgSender(), _cid);

        emit BawkStaked(_msgSender(), _cid, currentEpoch, _amount);
    }

    function unstake(
        Company _cid,
        uint _amount,
        Coupon memory coupon
    ) external updateEpoch(_cid, _msgSender()) nonReentrant {
        require(startTs > 0, "Bawk Staking: not started");
        require(_amount > 0, "Bawk Staking: incorrect unstaking amount");
        uint balance = getBalanceOfByCompanyId(_msgSender(), _cid);
        require(
            balance >= _amount,
            "Bawk Staking: insufficient staked balance"
        );
        require(
            _checkValidity(_msgSender(), _cid, _amount, coupon),
            "Bawk Staking: invalid signature"
        );
        bawk.safeTransfer(_msgSender(), _amount);
        balances[_msgSender()][_cid] -= _amount;
        totalEpochStakedAmountByCid[_cid][currentEpoch] -= _amount;
        balancesForEpoch[_msgSender()][_cid][
            currentEpoch
        ] = getBalanceOfByCompanyId(_msgSender(), _cid);
        emit BawkUnstaked(_msgSender(), _cid, currentEpoch, _amount);
    }

    function stakeEscrow(
        address _account,
        Company _cid,
        uint _amount
    ) external updateEpoch(_cid, _account) onlyEscrow {
        require(startTs > 0, "Bawk Staking: not started");
        require(_amount > 0, "Bawk Staking: incorrect staking amount");
        require(
            (block.timestamp - startTs) % duration <= 10 days,
            "Bawk Staking: unable to stake"
        );
        balances[_account][_cid] += _amount;
        escrowedBalances[_account][_cid] += _amount;
        totalEpochStakedAmountByCid[_cid][currentEpoch] += _amount;
        balancesForEpoch[_account][_cid][
            currentEpoch
        ] = getBalanceOfByCompanyId(_account, _cid);
        emit BawkStaked(_account, _cid, currentEpoch, _amount);
    }

    function unstakeEscrow(
        address _account,
        Company _cid,
        uint _amount
    ) external updateEpoch(_cid, _account) onlyEscrow {
        require(startTs > 0, "Bawk Staking: not started");
        require(_amount > 0, "Bawk Staking: incorrect unstaking amount");
        uint balance = getBalanceOfByCompanyId(_account, _cid);
        require(
            balance >= _amount,
            "Bawk Staking: insufficient staked balance"
        );
        balances[_account][_cid] -= _amount;
        escrowedBalances[_account][_cid] -= _amount;
        totalEpochStakedAmountByCid[_cid][currentEpoch] -= _amount;
        balancesForEpoch[_account][_cid][
            currentEpoch
        ] = getBalanceOfByCompanyId(_account, _cid);
        emit BawkUnstaked(_account, _cid, currentEpoch, _amount);
    }

    function claimRewardsFromCompanyByEpoch(
        Company _cid,
        uint _epoch,
        Coupon memory coupon
    ) public updateEpoch(_cid, _msgSender()) nonReentrant {
        uint earning = calculateRewards(_msgSender(), _cid, _epoch);
        require(earning > 0, "Bawk Staking: no rewards to claim");
        require(
            _checkValidity(_msgSender(), _cid, _epoch, coupon),
            "Bawk Staking: invalid signature"
        );
        jewels.safeTransfer(_msgSender(), earning);

        balancesForEpoch[_msgSender()][_cid][_epoch] = 0;
        emit RewardsClaimed(_msgSender(), _cid, _epoch, earning);
    }

    function batchClaimRewardsFromCompany(
        Company _cid,
        uint[] memory _epochs
    ) external updateEpoch(_cid, _msgSender()) nonReentrant {
        for (uint i = 0; i < _epochs.length; i++) {
            uint earning = calculateRewards(_msgSender(), _cid, _epochs[i]);
            if (earning == 0) continue;

            jewels.safeTransfer(_msgSender(), earning);

            balancesForEpoch[_msgSender()][_cid][_epochs[i]] = 0;
            emit RewardsClaimed(_msgSender(), _cid, _epochs[i], earning);
        }
    }

    function calculateRewards(
        address _account,
        Company _cid,
        uint _epoch
    ) public view returns (uint earning) {
        if (_epoch >= (block.timestamp - startTs) / duration) return 0;
        uint balanceEpoch = _epoch > lastUpdatedEpoch[_account][_cid]
            ? lastUpdatedEpoch[_account][_cid]
            : _epoch;

        uint nominator = balancesForEpoch[_account][_cid][balanceEpoch];
        uint denominator = totalEpochStakedAmountByCid[_cid][_epoch];
        if (nominator == 0 || denominator == 0) {
            return 0;
        }
        earning = (earningJewels[_epoch][_cid] * nominator) / denominator;
    }

    function appendEarningEntry(
        Company _cid,
        uint _amount
    ) external onlyPayout updateEpoch(_cid, address(0)) {
        earningJewels[currentEpoch][_cid] += _amount;

        emit RewardsAppended(_cid, currentEpoch, _amount);
    }

    // setters
    function setTrustedForwarder(address _forwarder) public onlyOwner {
        trustedForwarder = _forwarder;
    }

    function setPayout(address _payout) public onlyOwner {
        payout = _payout;
    }

    function setBawk(address _bawk) public onlyOwner {
        bawk = IBawk(_bawk);
    }

    function setBawkEscrow(address _bawkEscrow) public onlyOwner {
        bawkEscrow = _bawkEscrow;
    }

    function setAdmin(address _admin) public onlyOwner {
        admin = _admin;
    }

    function setDuration(uint _duration) public onlyOwner {
        duration = _duration;
    }
    
    function setJewels(address _jewels) external onlyOwner {
        jewels = IERC20(_jewels);
    }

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
        bytes memory signature = abi.encodePacked(coupon.r, coupon.s, coupon.v);

        return hashVal.recover(signature) == admin;
    }

    uint[48] private __gap;
}
