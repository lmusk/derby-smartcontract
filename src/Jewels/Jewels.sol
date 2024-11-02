// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {ERC20Upgradeable} from "@openzeppelin/contracts-upgradeable/token/ERC20/ERC20Upgradeable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Ownable2StepUpgradeable} from "@openzeppelin/contracts-upgradeable/access/Ownable2StepUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "../BaseRelayRecipient.sol";

contract Jewels is
    ERC20Upgradeable,
    BaseRelayRecipient,
    Ownable2StepUpgradeable,
    UUPSUpgradeable
{
    address public usdc;

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(
        address _usdc,
        string memory name,
        string memory symbol
    ) public initializer {
        __Ownable2Step_init();
        __UUPSUpgradeable_init();
        __ERC20_init(name, symbol);
        trustedForwarder = 0x86C80a8aa58e0A4fa09A69624c31Ab2a6CAD56b8;
        usdc = _usdc;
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

    function mint(address _account, uint _amount) public {
        require(_account != address(0), "Jewels: mint to zero address");
        require(_amount > 0, "Jewels: Invalid token amount");
        uint usdcAmount = calcUsdcAmount(_amount);
        require(usdcAmount > 0, "Jewels: Invalid token amount");
        IERC20(usdc).transferFrom(_msgSender(), address(this), usdcAmount);
        _mint(_account, _amount);
    }

    function burn(uint _amount) public {
        require(_amount > 0, "Jewels: Invalid token amount");
        uint usdcAmount = calcUsdcAmount(_amount);
        require(usdcAmount > 0, "Jewels: Invalid token amount");
        _burn(_msgSender(), _amount);
        IERC20(usdc).transfer(_msgSender(), usdcAmount);
    }

    function calcUsdcAmount(uint _amount) public pure returns (uint) {
        return ((_amount / 70) / 1e12);
    }

    // setters
    function setTrustedForwarder(address _forwarder) public onlyOwner {
        trustedForwarder = _forwarder;
    }

    function setUsdc(address _usdc) public onlyOwner {
        usdc = _usdc;
    }
    
    function _authorizeUpgrade(
        address _newImplementation
    ) internal override onlyOwner {}
    
    uint256[49] private __gap;
}
