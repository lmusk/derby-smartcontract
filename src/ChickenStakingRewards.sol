// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {IERC20} from "@openzeppelin/contracts/interfaces/IERC20.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import {Ownable2StepUpgradeable} from "@openzeppelin/contracts-upgradeable/access/Ownable2StepUpgradeable.sol";
import {ERC721HolderUpgradeable} from "@openzeppelin/contracts-upgradeable/token/ERC721/utils/ERC721HolderUpgradeable.sol";
import "./interfaces/ICRun.sol";
import "./BaseRelayRecipient.sol";
import "./BawkEscrow.sol";

contract ChickenStakingRewards is
    ERC721HolderUpgradeable,
    UUPSUpgradeable,
    Ownable2StepUpgradeable,
    ReentrancyGuardUpgradeable,
    BaseRelayRecipient
{
    struct ChickenInfo {
        uint index;
        address staker;
    }

    ICRun public crun;
    uint public rewardRate;
    uint public rewardsDuration;
    uint public periodFinish;
    uint public lastUpdateTime;
    uint public totalChickenSupply;
    uint public rewardPerChickenStored;
    uint public rewardAmountForDuration;
    address public admin;
    address public treasury;
    uint public takeback;
    uint public takebackChickenCount;
    uint public takebackRewardPerChickenPaid;

    mapping(address => uint256) public rewards;
    mapping(address => uint[]) public chickensStaked;
    mapping(address => uint) public userRewardPerChickenPaid;
    mapping(uint => ChickenInfo) public chickenIdToInfo;
    mapping(address => uint) public totalClaimedAccountBalance;
    BawkEscrow public bawkEscrow;

    event Staked(address, uint[]);
    event Unstaked(address, uint[]);
    event RewardPaid(address, uint);
    event EscrowRewardUpdated(address);

    // Modifier to check that the caller is the backend.
    modifier onlyAdmin() {
        require(_msgSender() == admin, "Chicken Staking: not admin");
        _;
    }
    
    modifier onlyEscrow() {
        require(
            _msgSender() == address(bawkEscrow),
            "Chicken Staking: not the approved operator"
        );
        _;
    }

    /// @notice modifier used to keep track of the dynamic rewards for user each time a staking or unstaking is made
    modifier updateReward(address account) {
        rewardPerChickenStored = rewardPerChicken();
        lastUpdateTime = lastTimeRewardApplicable();
        if (account != address(0)) {
            uint amount = calculateRewards(account);
            userRewardPerChickenPaid[account] = rewardPerChickenStored;
            rewards[account] += amount;
            bawkEscrow.appendEscrowEntry(account, amount);
        }
        takeback = calculateTakeback();
        takebackRewardPerChickenPaid = rewardPerChickenStored;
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

    function initialize(address _crun, address _treasury) public initializer {
        __Ownable2Step_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        rewardsDuration = 28 days;
        trustedForwarder = 0x86C80a8aa58e0A4fa09A69624c31Ab2a6CAD56b8;
        admin = 0x99e9A99aD5EF5ACd685ccd4a7Be70056A78868b4;
        crun = ICRun(_crun);
        treasury = _treasury;
        rewardAmountForDuration = 20_512_820_512_820_512_820_512_820;
    }

    /// @notice function called by the backend to start every staking period
    function startStakingPeriod(
        uint _startTimeStamp
    ) external updateReward(address(0)) onlyAdmin {
        require(
            _startTimeStamp >= periodFinish,
            "Chicken Staking: Previous rewards period must be complete before starting a new period"
        );

        if (takeback > 0) {
            bawkEscrow.appendEscrowEntry(treasury, takeback);
        }
        takeback = 0;
        rewardRate = rewardAmountForDuration / rewardsDuration;
        periodFinish = _startTimeStamp + rewardsDuration;
        lastUpdateTime = _startTimeStamp;

        uint totalStakedCount = totalChickenSupply - takebackChickenCount;
        totalChickenSupply = crun.totalSupply();
        takebackChickenCount = totalChickenSupply - totalStakedCount;
    }

    /// @return _lastRewardsApplicable the last time the rewards were applicable,
    /// returns block.timestamp if the rewards period is not ended
    function lastTimeRewardApplicable()
        public
        view
        returns (uint _lastRewardsApplicable)
    {
        return block.timestamp < periodFinish ? block.timestamp : periodFinish;
    }

    function rewardPerChicken() public view returns (uint) {
        if (totalChickenSupply == 0) {
            return rewardPerChickenStored;
        }
        return
            rewardPerChickenStored +
            (((lastTimeRewardApplicable() - lastUpdateTime) * rewardRate) /
                totalChickenSupply);
    }

    function calculateRewards(
        address _user
    ) public view returns (uint _rewards) {
        return (chickensStaked[_user].length *
            (rewardPerChicken() - userRewardPerChickenPaid[_user]));
    }

    function calculateTakeback() public view returns (uint) {
        return
            (
                (takebackChickenCount *
                    (rewardPerChicken() - takebackRewardPerChickenPaid))
            ) + takeback;
    }

    /// @notice functon called by the users to Stake Chickens
    /// @param _chickenIds array of chicken ids to be staked
    function stake(
        uint[] memory _chickenIds
    ) external updateReward(_msgSender()) {
        uint count = _chickenIds.length;
        require(count != 0, "Chicken Staking: No chicken ids provided");
        address account = _msgSender();

        for (uint i = 0; i < count; i++) {
            crun.safeTransferFrom(account, address(this), _chickenIds[i]);
            chickensStaked[account].push(_chickenIds[i]);
            chickenIdToInfo[_chickenIds[i]] = ChickenInfo(
                chickensStaked[account].length - 1,
                account
            );
        }

        takebackChickenCount -= count;

        emit Staked(account, _chickenIds);
    }

    /// @notice function called by the user to unstake chickens from staking
    /// @param _chickenIds array of Chicken IDs to unstake
    function unstake(
        uint[] memory _chickenIds
    ) external nonReentrant updateReward(_msgSender()) {
        uint count = _chickenIds.length;
        require(count != 0, "Chicken Staking: No chicken ids provided");

        address account = _msgSender();
        for (uint i = 0; i < count; i++) {
            require(
                chickenIdToInfo[_chickenIds[i]].staker == account,
                "Chicken Staking: Not the staker of the token"
            );

            crun.safeTransferFrom(address(this), account, _chickenIds[i]);
            chickenIdToInfo[_chickenIds[i]].staker = address(0);

            uint[] storage userChickens = chickensStaked[account];

            uint index = chickenIdToInfo[_chickenIds[i]].index;
            uint lastChickenIdIndex = userChickens.length - 1;
            if (index != lastChickenIdIndex) {
                uint lastChickenId = userChickens[lastChickenIdIndex];
                userChickens[index] = lastChickenId;
                chickenIdToInfo[lastChickenId].index = index;
            }
            userChickens.pop();
        }
        takebackChickenCount += count;

        emit Unstaked(account, _chickenIds);
    }

    /// @notice function called by the BawkEscrow contract to clear his accumulated rewards
    function claimRewards(address _account) public updateReward(_account) onlyEscrow {
        uint256 reward = rewards[_account];
        if (reward > 0) {
            delete rewards[_account];
            emit RewardPaid(_account, reward);
        }
    }

    function updateEscrowRewardEntry(
        address _account
    ) public updateReward(_account) {
        emit EscrowRewardUpdated(_account);
    }

    /// @notice function useful for Front End to see the stake and rewards for users
    /// @param _user the address of the user to get informations for
    /// @return _chickensStaked an array of chicken IDs that are staked by the user
    /// @return _availableRewards the rewards accumulated by the user
    function userStakeInfo(
        address _user
    )
        public
        view
        returns (
            uint[] memory _chickensStaked,
            uint _availableRewards
        )
    {
        _chickensStaked = chickensStaked[_user];
        _availableRewards = rewards[_user] + calculateRewards(_user);
    }

    // setters
    function setTrustedForwarder(address _forwarder) public onlyOwner {
        trustedForwarder = _forwarder;
    }

    function setAdmin(address _admin) public onlyOwner {
        admin = _admin;
    }

    function setBawkEscrow(address _bawkEscrow) public onlyOwner {
        bawkEscrow = BawkEscrow(_bawkEscrow);
    }

    function setRewardsDuration(uint _duration) public onlyOwner {
        rewardsDuration = _duration;
    }

    // owner functions
    function _authorizeUpgrade(
        address _newImplementation
    ) internal override onlyOwner {}

    uint[49] private __gap;
}
