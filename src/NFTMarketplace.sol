// SPDX-License-Identifier: MIT
pragma solidity 0.8.27;
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract NFTMarketplace is Ownable, ReentrancyGuard {
    struct Listing {
        address seller;
        address nftAddress;
        uint256 tokenId;
        uint256 price;
    }

    uint256 applyFee;

    uint256 public fee;

    uint256 feeProp;

    uint256 public constant MAX_FEE = 8;

    uint256 public constant DELAY_FEE = 2 days;

    uint256 public feeAccumulate;

    mapping(address => mapping(uint256 => Listing)) public listing;

    event NFTListed(address indexed seller, address nftAddress, uint256 indexed tokenId, uint256 price);

    event NFTCanceled(address indexed seller, address nftAddress, uint256 indexed tokenId);

    event NFTSold(
        address indexed buyer, address indexed seller, address indexed nftAddress, uint256 tokenId, uint256 price
    );

    error feeCannotBe0(uint256 setFee_, address);
    error claimCannotBe0(uint256 amount_, address);
    error valueExceededMaximum(uint256 prop_, address);
    error passedApprovalTime(address msgSender, uint256 time);
    error listingDoesNotExist(address, address nftAddress_, uint256 tokenId_);
    error incorrectPrice(uint256, address);
    error transferFailed(bool, address);
    error amountIsTooHigh(uint256 amount, uint256 feeAccumulate);

    constructor(uint256 setFee_) Ownable(msg.sender) {
        if (setFee_ == 0) revert feeCannotBe0(setFee_, msg.sender);
        if (setFee_ > MAX_FEE) revert valueExceededMaximum(setFee_, msg.sender);
        fee = setFee_;
    }

    function setFee() external onlyOwner {
        if (block.timestamp < applyFee) revert passedApprovalTime(msg.sender, block.timestamp);
        fee = feeProp;
    }

    function proposeFee(uint256 prop_) external onlyOwner {
        if (prop_ == 0) revert feeCannotBe0(prop_, msg.sender);
        if (prop_ > MAX_FEE) revert valueExceededMaximum(prop_, msg.sender);
        applyFee = block.timestamp + DELAY_FEE;
        feeProp = prop_;
    }

    // list an NFT for sale
    function listNFT(address nftAddress_, uint256 tokenId_, uint256 price_) external {
        require(price_ > 0, "Price cannot be 0");
        address owner_ = IERC721(nftAddress_).ownerOf(tokenId_);
        require(owner_ == msg.sender, "You are not the owner of the NFT");
        Listing memory listing_ =
            Listing({seller: msg.sender, nftAddress: nftAddress_, tokenId: tokenId_, price: price_});
        listing[nftAddress_][tokenId_] = listing_;
        emit NFTListed(msg.sender, nftAddress_, tokenId_, price_);
    }

    // buy a listed NFT
    function buyNFT(address nftAddress_, uint256 tokenId_) external payable nonReentrant {
        Listing memory listing_ = listing[nftAddress_][tokenId_];
        if (listing_.seller == address(0)) revert listingDoesNotExist(msg.sender, nftAddress_, tokenId_);
        // the buyer must pay the exact listed price
        if (msg.value != listing_.price) revert incorrectPrice(listing_.price, msg.sender);
        delete listing[nftAddress_][tokenId_];

        IERC721(nftAddress_).safeTransferFrom(listing_.seller, msg.sender, listing_.tokenId);
        uint256 fee_in = feeCalculate(msg.value);
        feeAccumulate += fee_in;
        uint256 total = msg.value - fee_in;
        (bool success,) = listing_.seller.call{value: total}("");
        if (success == false) revert transferFailed(success, msg.sender);
        emit NFTSold(msg.sender, listing_.seller, listing_.nftAddress, listing_.tokenId, listing_.price);
    }

    // cancel an active listing
    function cancelList(address nftAddress_, uint256 tokenId_) external nonReentrant {
        Listing memory listing_ = listing[nftAddress_][tokenId_];
        require(listing_.seller == msg.sender, "You are not the listing owner");
        delete listing[nftAddress_][tokenId_];
        emit NFTCanceled(msg.sender, nftAddress_, tokenId_);
    }

    function claimFee(uint256 amount_) public onlyOwner {
        if (amount_ == 0) revert claimCannotBe0(amount_, msg.sender);
        if (amount_ > feeAccumulate) revert amountIsTooHigh(amount_, feeAccumulate);
        feeAccumulate -= amount_;
        (bool success,) = msg.sender.call{value: amount_}("");
        if (success == false) revert transferFailed(success, msg.sender);
    }

    function feeCalculate(uint256 amount_) internal view returns (uint256) {
        return (amount_ * fee) / 100;
    }
}
