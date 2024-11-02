// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.19;

import {IRouterClient} from "@chainlink/contracts-ccip/src/v0.8/ccip/interfaces/IRouterClient.sol";
import {Client} from "@chainlink/contracts-ccip/src/v0.8/ccip/libraries/Client.sol";
import {CCIPReceiver} from "@chainlink/contracts-ccip/src/v0.8/ccip/applications/CCIPReceiver.sol";
import {IERC20} from "@chainlink/contracts-ccip/src/v0.8/vendor/openzeppelin-solidity/v4.8.0/contracts/token/ERC20/IERC20.sol";
// import {OwnerIsCreator} from "@chainlink/contracts-ccip/src/v0.8/shared/access/OwnerIsCreator.sol";
import {Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import "../BaseRelayRecipient.sol";

import {IJewels} from "../interfaces/IJewels.sol";

contract DestSwap is CCIPReceiver, Ownable2Step, BaseRelayRecipient {
    enum PayFeesIn {
        Native,
        LINK
    }

    IERC20 public s_linkToken;
    uint64 _sourceChainSelector;
    IJewels public jewels;
    address public receiver;

    event BuyMessageReceived(
        bytes32 indexed messageId,
        address buyer,
        uint jewelsAmt
    );
    event SellMessageSent(
        bytes32 indexed messageId,
        address feeToken,
        uint fees,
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
        address _jewels
    ) CCIPReceiver(_router) {
        s_linkToken = IERC20(_link);
        _sourceChainSelector = _chainSelector;
        jewels = IJewels(_jewels);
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


    function sendSellMessage(uint _amount, PayFeesIn payFeesIn) public returns (bytes32 messageId) {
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

        uint fees = router.getFee(_sourceChainSelector, evm2AnyMessage);

        uint balance = payFeesIn == PayFeesIn.LINK
            ? s_linkToken.balanceOf(address(this))
            : address(this).balance;

        require(balance >= fees, "DestSwap: No enough balance");

        // jewels.burn(_msgSender(), _amount);

        if (payFeesIn == PayFeesIn.LINK) {
            s_linkToken.approve(address(router), fees);
            messageId = router.ccipSend(
                _sourceChainSelector,
                evm2AnyMessage
            );
        } else {
            messageId = router.ccipSend{value: fees}(
                _sourceChainSelector,
                evm2AnyMessage
            );
        }

        emit SellMessageSent(messageId, feeToken, fees, _msgSender(), _amount);
    }

    /// handle a received message
    function _ccipReceive(
        Client.Any2EVMMessage memory any2EvmMessage
    ) internal override {
        require(
            any2EvmMessage.sourceChainSelector == _sourceChainSelector,
            "DestSwap: Unauth source chain"
        );
        (address buyer, uint jewelsAmt) = abi.decode(
            any2EvmMessage.data,
            (address, uint)
        ); // abi-decoding of the sent data
        require(
            buyer != address(0) && jewelsAmt > 0,
            "DestSwap: Invalid data received from Ethereum"
        );

        jewels.mint(buyer, jewelsAmt);

        emit BuyMessageReceived(
            any2EvmMessage.messageId,
            buyer, // abi-decoding of the sender address,
            jewelsAmt
        );
    }

    // setters
    function setTrustedForwarder(address _forwarder) public onlyOwner {
        trustedForwarder = _forwarder;
    }
}
