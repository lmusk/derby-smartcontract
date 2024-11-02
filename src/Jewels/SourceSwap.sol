// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {IRouterClient} from "@chainlink/contracts-ccip/src/v0.8/ccip/interfaces/IRouterClient.sol";
import {Client} from "@chainlink/contracts-ccip/src/v0.8/ccip/libraries/Client.sol";
import {CCIPReceiver} from "@chainlink/contracts-ccip/src/v0.8/ccip/applications/CCIPReceiver.sol";
import {IERC20} from "@chainlink/contracts-ccip/src/v0.8/vendor/openzeppelin-solidity/v4.8.0/contracts/token/ERC20/IERC20.sol";
// import {OwnerIsCreator} from "@chainlink/contracts-ccip/src/v0.8/shared/access/OwnerIsCreator.sol";
import {Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";

// import "../interfaces/IUSDT.sol";

contract SourceSwap is CCIPReceiver, Ownable2Step {
    enum PayFeesIn {
        Native,
        LINK
    }

    IERC20 public s_linkToken;
    uint64 _destinationChainSelector;
    address public receiver;
    IERC20 public immutable usdt;

    event BuyMessageSent(
        bytes32 indexed messageId,
        address feeToken,
        uint fees,
        address buyer,
        uint jewelsAmt
    );
    event SellMessageReceived(
        bytes32 indexed messageId,
        address seller,
        uint jewelsAmt
    );

    /// @notice Constructor initializes the contract with the router address.
    /// @param _router The address of the router contract.
    /// @param _link The address of the link contract.
    constructor(
        address _router,
        address _link,
        uint64 _chainSelector,
        address _usdt
    ) CCIPReceiver(_router) {
        s_linkToken = IERC20(_link);
        _destinationChainSelector = _chainSelector;
        usdt = IERC20(_usdt);
    }

    function calcUsdtAmount(uint _amount) public pure returns (uint) {
        return ((_amount / 70) / 1e12);
    }

    function sendBuyMessage(uint _amount, PayFeesIn payFeesIn) public returns (bytes32 messageId) {
        address feeToken = payFeesIn == PayFeesIn.LINK
            ? address(s_linkToken)
            : address(0);
        Client.EVM2AnyMessage memory evm2AnyMessage = Client.EVM2AnyMessage({
            receiver: abi.encode(receiver),
            data: abi.encode(_msgSender(), _amount),
            tokenAmounts: new Client.EVMTokenAmount[](0),
            extraArgs: "",
            feeToken: feeToken
        });

        IRouterClient router = IRouterClient(this.getRouter());

        uint fees = router.getFee(_destinationChainSelector, evm2AnyMessage);

        uint balance = payFeesIn == PayFeesIn.LINK
            ? s_linkToken.balanceOf(address(this))
            : address(this).balance;

        require(balance >= fees, "SourceSwap: No enough balance");

        uint usdtAmt = calcUsdtAmount(_amount);

        usdt.transferFrom(_msgSender(), address(this), usdtAmt);

        if (payFeesIn == PayFeesIn.LINK) {
            s_linkToken.approve(address(router), fees);
            messageId = router.ccipSend(
                _destinationChainSelector,
                evm2AnyMessage
            );
        } else {
            messageId = router.ccipSend{value: fees}(
                _destinationChainSelector,
                evm2AnyMessage
            );
        }

        emit BuyMessageSent(messageId, feeToken, fees, _msgSender(), _amount);
    }

    /// handle a received message
    function _ccipReceive(
        Client.Any2EVMMessage memory any2EvmMessage
    ) internal override {
        require(
            any2EvmMessage.sourceChainSelector == _destinationChainSelector,
            "SourceSwap: Unauth source chain"
        );
        (address seller, uint jewelsAmt) = abi.decode(
            any2EvmMessage.data,
            (address, uint)
        ); // abi-decoding of the sent text
        require(
            seller != address(0) && jewelsAmt > 0,
            "SourceSwap: Invalid data received from Polygon"
        );

        uint usdtAmt = calcUsdtAmount(jewelsAmt);

        usdt.transfer(seller, usdtAmt);

        emit SellMessageReceived(
            any2EvmMessage.messageId,
            seller, // abi-decoding of the sender address,
            jewelsAmt
        );
    }

    // setters
    function setMessageReceiver(address _receiver) public onlyOwner {
        receiver = _receiver;
    }
}
