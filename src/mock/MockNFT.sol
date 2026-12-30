// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;
import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721Burnable} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721Burnable.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";

contract MockNFT is ERC721, ERC721Burnable {
    using Strings for uint256;

    uint256 currentTokenId;

    uint256 totalSupply;

    string public baseUri;

    event MintNFT(address userAddress_, uint256 tokenId_);

    constructor(string memory name_, string memory symbol_, uint256 totalSupply_, string memory baseUri_)
        ERC721(name_, symbol_)
    {
        totalSupply = totalSupply_;
        baseUri = baseUri_;
    }

    function mint() external {
        require(totalSupply > currentTokenId, "limit");
        _safeMint(msg.sender, currentTokenId);
        uint256 tokenId_ = currentTokenId;
        currentTokenId++;
        emit MintNFT(msg.sender, tokenId_);
    }

    function tokenURI(uint256 tokenId) public view virtual override returns (string memory) {
        _requireOwned(tokenId);

        string memory baseURI = _baseURI();

        return bytes(baseURI).length > 0 ? string.concat(baseURI, tokenId.toString(), ".json") : "";
    }

    function _baseURI() internal view virtual override returns (string memory) {
        return baseUri;
    }
}
