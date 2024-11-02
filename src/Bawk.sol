// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable2Step.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "./BaseRelayRecipient.sol";
import "./BawkEscrow.sol";

contract Bawk is ERC20, Ownable2Step, BaseRelayRecipient {
    BawkEscrow public bawkEscrow;
    address public admin;
    address public treasury;
    uint public maxSupply = 2_000_000_000 * 1e18;

    modifier onlyEscrow() {
        require(_msgSender() == address(bawkEscrow), "Bawk: not the Escrow");
        _;
    }

    modifier onlyAdmin() {
        require(_msgSender() == admin, "Bawk: not the admin");
        _;
    }

    event TokenPurchased(address, uint);
    event TokenMintedByOperator(address, uint);

    constructor() ERC20("BAWK", "BAWK") {
        admin = 0x99e9A99aD5EF5ACd685ccd4a7Be70056A78868b4;
        treasury = 0x9Fc24eB00D297A690Afe1AE178073D928134d9F5;
        trustedForwarder = 0x86C80a8aa58e0A4fa09A69624c31Ab2a6CAD56b8;
        _mint(treasury, (maxSupply * 800) / 10000);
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

    function appendEscrowEntry(
        address _account,
        uint _amount
    ) external onlyAdmin {
        bawkEscrow.appendEscrowEntry(_account, _amount);

        emit TokenPurchased(_account, _amount);
    }

    function mintByOperator(
        address _account,
        uint _amount
    ) external onlyEscrow {
        require(totalSupply() + _amount <= maxSupply, "Bawk: Exceeds max supply");
        _mint(_account, _amount);
        emit TokenMintedByOperator(_account, _amount);
    }

    // setters
    function setTrustedForwarder(address _forwarder) public onlyOwner {
        trustedForwarder = _forwarder;
    }

    function setBawkEscrow(address _bawkEscrow) public onlyOwner {
        bawkEscrow = BawkEscrow(_bawkEscrow);
    }

    function setAdmin(address _admin) public onlyOwner {
        admin = _admin;
    }

    function setTreasury(address _wallet) public onlyOwner {
        treasury = _wallet;
    }
}
