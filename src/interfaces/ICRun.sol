// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;
import "@openzeppelin/contracts/token/ERC721/extensions/IERC721Enumerable.sol";

interface ICRun is IERC721Enumerable {
    function allowMinter(address minter) external;

    function disallowMinter(address minter) external;

    function mint(address to, uint256 tokenId) external;

    function ownerOf(uint256 tokenId) external view returns (address owner);
}