// SPDX-License-Identifier: MIT
pragma solidity 0.8.27;

import "../lib/forge-std/src/Test.sol";
import "../src/NFTMarketplace.sol";
import "../src/mock/MockNFT.sol";

import {NFTMarketplace} from "../src/NFTMarketplace.sol";

contract testMarketplace is Test {
    MockNFT public mockNFT;
    NFTMarketplace public nftMarketplace;
    address public nftAddress;

    address user = makeAddr("user");
    address user2 = makeAddr("user2");
    address buyer = makeAddr("buyer");
    address zero = address(0);
    address owner = makeAddr("owner");
    string name_ = "Mock";
    string symbol_ = "MOC";
    uint256 totalSupply_ = 1;
    string baseUri_ = "ipfs";
    uint256 setFee = 5;

    function setUp() public {
        mockNFT = new MockNFT(name_, symbol_, totalSupply_, baseUri_);

        nftAddress = address(mockNFT);
        vm.prank(user);
        mockNFT.mint();

        vm.startPrank(owner);
        nftMarketplace = new NFTMarketplace(setFee);
        vm.stopPrank();
    }
    // TEST CONSTRUCTOR

    function testConstructorfeeCannotBe0() public {
        uint256 setFee_ = 0;
        NFTMarketplace nftTestMarketplace;
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.feeCannotBe0.selector, setFee_, owner));
        nftTestMarketplace = new NFTMarketplace(setFee_);
    }

    function testValueExceededMaximum(uint256 setFee_) public {
        NFTMarketplace nftTestMarketplace;
        uint256 maxFee = nftMarketplace.MAX_FEE();
        uint256 fee = nftMarketplace.fee();
        setFee_ = bound(setFee_, maxFee + 1, type(uint256).max / fee);
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.valueExceededMaximum.selector, setFee_, owner));
        nftTestMarketplace = new NFTMarketplace(setFee_);
    }

    function testPositiveConstructor(uint256 setFee_) public {
        NFTMarketplace nftTestMarketplace;
        uint256 maxFee = nftMarketplace.MAX_FEE();
        setFee_ = bound(setFee_, 1, maxFee);
        vm.prank(owner);
        nftTestMarketplace = new NFTMarketplace(setFee_);
        assertEq(nftTestMarketplace.fee(), setFee_);
    }

    // ==========================//
    //========ListingNFT==========//
    //==========================//
    function testListingNFTCorrectlyWithUser() public {
        uint256 price = 100 ether;
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;
        address checkOwner = mockNFT.ownerOf(tokenId);
        assertEq(user, checkOwner);

        vm.expectEmit(true, true, true, true, address(nftMarketplace));
        emit NFTMarketplace.NFTListed(user, nftAddress, tokenId, price);
        nftMarketplace.listNFT(nftAddress, tokenId, price);
        (address seller_, address nftAddress_, uint256 tokenId_, uint256 price_) =
            nftMarketplace.listing(nftAddress, tokenId);
        assertEq(user, seller_);
        assertEq(nftAddress, nftAddress_);
        assertEq(tokenId, tokenId_);
        assertEq(price, price_);
        vm.stopPrank();
    }

    function testListingNFTZeroPrice() public {
        uint256 price = 0 ether;
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;
        address checkOwner = mockNFT.ownerOf(tokenId);
        assertEq(user, checkOwner);

        vm.expectRevert("Price cannot be 0");
        nftMarketplace.listNFT(nftAddress, tokenId, price);
        vm.stopPrank();
    }

    function testListingNFTNotOwner() public {
        uint256 price = 100 ether;
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;
        address checkOwner = mockNFT.ownerOf(tokenId);
        assertEq(user, checkOwner);

        vm.stopPrank();
        vm.startPrank(user2);
        vm.expectRevert("You are not the owner of the NFT");
        nftMarketplace.listNFT(nftAddress, tokenId, price);
        vm.stopPrank();
    }

    // ==========================//
    //========CancelList==========//
    //==========================//
    function testCancelListCorrectly() public {
        uint256 price = 100 ether;
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;
        address checkOwner = mockNFT.ownerOf(tokenId);
        assertEq(user, checkOwner);

        vm.expectEmit(true, true, true, true, address(nftMarketplace));
        emit NFTMarketplace.NFTListed(user, nftAddress, tokenId, price);
        nftMarketplace.listNFT(nftAddress, tokenId, price);
        (address seller_, address nftAddress_, uint256 tokenId_, uint256 price_) =
            nftMarketplace.listing(nftAddress, tokenId);
        assertEq(user, seller_);
        assertEq(nftAddress, nftAddress_);
        assertEq(tokenId, tokenId_);
        assertEq(price, price_);

        nftMarketplace.cancelList(nftAddress_, tokenId_);
        (address sellerNull_, address nftAddressNull_,, uint256 priceNull_) =
            nftMarketplace.listing(nftAddress, tokenId);

        assertEq(zero, sellerNull_);
        assertEq(zero, nftAddressNull_);
        assertEq(0, priceNull_);
        vm.stopPrank();
    }

    function testCancelListNotOwner() public {
        uint256 price = 100 ether;
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;
        address checkOwner = mockNFT.ownerOf(tokenId);
        assertEq(user, checkOwner);
        vm.expectEmit(true, true, true, true, address(nftMarketplace));
        emit NFTMarketplace.NFTListed(user, nftAddress, tokenId, price);
        nftMarketplace.listNFT(nftAddress, tokenId, price);
        (address seller_, address nftAddress_, uint256 tokenId_, uint256 price_) =
            nftMarketplace.listing(nftAddress, tokenId);
        assertEq(user, seller_);
        assertEq(nftAddress, nftAddress_);
        assertEq(tokenId, tokenId_);
        assertEq(price, price_);
        vm.stopPrank();

        vm.startPrank(user2);
        vm.expectRevert("You are not the listing owner");
        nftMarketplace.cancelList(nftAddress_, tokenId_);
        vm.stopPrank();
    }

    // ==========================//
    //========BuyNFT==========//
    //==========================//
    function testBuyNFTNotListed(uint256 tokenId) public {
        vm.startPrank(buyer);
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.listingDoesNotExist.selector, buyer, nftAddress, tokenId));
        nftMarketplace.buyNFT(nftAddress, tokenId);
    }

    function testBuyNFTWrongPrice(uint256 price, uint256 wrongPrice) public {
        price = bound(price, 1, type(uint256).max);
        vm.assume(wrongPrice != price);
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;
        address checkOwner = mockNFT.ownerOf(tokenId);
        assertEq(user, checkOwner);
        mockNFT.approve(address(nftMarketplace), 0);
        nftMarketplace.listNFT(nftAddress, tokenId, price);

        vm.stopPrank();
        vm.deal(buyer, wrongPrice);
        vm.startPrank(buyer);
        (,,, uint256 price_) = nftMarketplace.listing(nftAddress, tokenId);
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.incorrectPrice.selector, price_, buyer));
        nftMarketplace.buyNFT{value: wrongPrice}(nftAddress, tokenId);
        vm.stopPrank();
    }

    function testBuyNFTNotTransfer(uint256 price) public {
        // price * fee must be <= type(uint256).max
        // this gets the max price we can use
        // max price = type(uint256).max / fee
        uint256 fee = nftMarketplace.fee();
        price = bound(price, 1 ether, type(uint256).max / fee);
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;
        address checkOwner = mockNFT.ownerOf(tokenId);
        assertEq(user, checkOwner);
        mockNFT.approve(address(nftMarketplace), 0);
        nftMarketplace.listNFT(nftAddress, tokenId, price);
        (address seller_, address nftAddress_, uint256 tokenId_, uint256 price_) =
            nftMarketplace.listing(nftAddress, tokenId);
        assertEq(user, seller_);
        assertEq(nftAddress, nftAddress_);
        assertEq(tokenId, tokenId_);
        assertEq(price, price_);
        vm.stopPrank();
        vm.deal(buyer, price);
        vm.startPrank(buyer);
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.incorrectPrice.selector, price_, buyer));
        nftMarketplace.buyNFT(nftAddress, tokenId);

        vm.stopPrank();
    }

    function testBuyNFTListedCorrectPrice(uint256 price) public {
        // price * fee must be <= type(uint256).max
        // this gets the max price we can use
        // max price = type(uint256).max / fee
        uint256 fee = nftMarketplace.fee();
        price = bound(price, 1 ether, type(uint256).max / fee);
        uint256 expectedFee = (price * setFee) / 100;
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;

        mockNFT.approve(address(nftMarketplace), 0);
        vm.expectEmit(true, true, true, true, address(nftMarketplace));
        emit NFTMarketplace.NFTListed(user, nftAddress, tokenId, price);
        nftMarketplace.listNFT(nftAddress, tokenId, price);

        vm.stopPrank();
        vm.deal(buyer, price);
        vm.startPrank(buyer);

        uint256 beforeFee = nftMarketplace.feeAccumulate();
        uint256 beforeBalanceContract = address(nftMarketplace).balance;
        uint256 beforeSellerBalance = user.balance;

        nftMarketplace.buyNFT{value: price}(nftAddress, tokenId);
        (address sellerAfter_,,,) = nftMarketplace.listing(nftAddress, tokenId);
        assertEq(sellerAfter_, address(0));
        uint256 afterSellerBalance = user.balance;
        uint256 afterFee = nftMarketplace.feeAccumulate();
        uint256 AfterBalanceContract = address(nftMarketplace).balance;
        uint256 feeGain = afterFee - beforeFee;
        uint256 balanceGain = AfterBalanceContract - beforeBalanceContract;
        uint256 sellerReceived = afterSellerBalance - beforeSellerBalance;
        uint256 totalPrice = price - expectedFee;
        address checkOwner = mockNFT.ownerOf(tokenId);
        assertEq(checkOwner, buyer);
        assertEq(sellerReceived, totalPrice);
        assertEq(feeGain, balanceGain);
        vm.stopPrank();
    }

    function testBuyNFTtRansferFaild(uint256 price) public {
        // price * fee must be <= type(uint256).max
        // this gets the max price we can use
        // max price = type(uint256).max / fee
        uint256 fee = nftMarketplace.fee();
        price = bound(price, 1 ether, type(uint256).max / fee);
        uint256 expectedFee = (price * fee) / 100;
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;

        mockNFT.approve(address(nftMarketplace), 0);
        vm.expectEmit(true, true, true, true, address(nftMarketplace));
        emit NFTMarketplace.NFTListed(user, nftAddress, tokenId, price);
        nftMarketplace.listNFT(nftAddress, tokenId, price);
        (address sellerBefore_,,,) = nftMarketplace.listing(nftAddress, tokenId);
        assertEq(sellerBefore_, user);

        vm.stopPrank();
        vm.deal(buyer, price);
        vm.startPrank(buyer);

        uint256 beforeFee = nftMarketplace.feeAccumulate();
        uint256 beforeBalanceContract = address(nftMarketplace).balance;
        uint256 beforeSellerBalance = user.balance;

        vm.mockCallRevert(sellerBefore_, bytes(""), bytes("Fail"));
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.transferFailed.selector, false, buyer));
        nftMarketplace.buyNFT{value: price}(nftAddress, tokenId);

        vm.stopPrank();
    }

    // ==========================//
    //========OWNER==========//
    //==========================//
    // ProposeFee

    // Positive

    function testProposeFeeCorrectly(uint256 prop_) public {
        vm.startPrank(owner);
        uint256 MAX_FEE = nftMarketplace.MAX_FEE();
        prop_ = bound(prop_, 1, MAX_FEE);
        nftMarketplace.proposeFee(prop_);
        vm.stopPrank();
    }

    // Negative
    function testProposeNotOwner(uint256 prop_) public {
        vm.startPrank(user);
        uint256 MAX_FEE = nftMarketplace.MAX_FEE();
        prop_ = bound(prop_, 1, MAX_FEE);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, user));
        nftMarketplace.proposeFee(prop_);
        vm.stopPrank();
    }

    function testProposeFeeRevertCannotBe0() public {
        uint256 prop_ = 0;
        vm.startPrank(owner);
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.feeCannotBe0.selector, prop_, owner));
        nftMarketplace.proposeFee(prop_);
        vm.stopPrank();
    }

    function testProposevalueExceededMaximum(uint256 prop_) public {
        uint256 MAX_FEE = nftMarketplace.MAX_FEE();
        prop_ = bound(prop_, MAX_FEE + 1, type(uint256).max);
        vm.startPrank(owner);
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.valueExceededMaximum.selector, prop_, owner));
        nftMarketplace.proposeFee(prop_);
        vm.stopPrank();
    }

    // Set Fee

    function testFeeOnlyOwner(uint256 prop_) public {
        prop_ = bound(prop_, 1, 8);
        vm.startPrank(owner);

        nftMarketplace.proposeFee(prop_);
        vm.warp(block.timestamp + 2 days + 2);
        nftMarketplace.setFee();
        uint256 feeAfter = nftMarketplace.fee();
        assertEq(prop_, feeAfter);
    }

    function testFeeNotOwner(uint256 prop_) public {
        prop_ = bound(prop_, 1, 8);
        vm.startPrank(owner);
        nftMarketplace.proposeFee(prop_);
        vm.stopPrank();
        vm.startPrank(user);
        uint256 time = block.timestamp + 2 days + 2;
        vm.warp(time);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, user));
        nftMarketplace.setFee();
        vm.stopPrank();
    }

    function testTimeShorterThanFeePeriod(uint256 prop_) public {
        prop_ = bound(prop_, 1, 8);
        vm.startPrank(owner);

        nftMarketplace.proposeFee(prop_);
        vm.warp(block.timestamp + 1 days);

        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.passedApprovalTime.selector, owner, block.timestamp));
        nftMarketplace.setFee();
    }

    function testClaimFeeCorrect(uint256 price) public {
        // price * fee must be <= type(uint256).max
        // this gets the max price we can use
        // max price = type(uint256).max / fee
        uint256 fee = nftMarketplace.fee();
        price = bound(price, 1 ether, type(uint256).max / fee);
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;

        mockNFT.approve(address(nftMarketplace), 0);
        vm.expectEmit(true, true, true, true, address(nftMarketplace));
        emit NFTMarketplace.NFTListed(user, nftAddress, tokenId, price);
        nftMarketplace.listNFT(nftAddress, tokenId, price);

        vm.stopPrank();
        vm.deal(buyer, price);
        vm.startPrank(buyer);
        uint256 beforeFee = nftMarketplace.feeAccumulate();
        nftMarketplace.buyNFT{value: price}(nftAddress, tokenId);
        uint256 afterFee = nftMarketplace.feeAccumulate();
        uint256 feeGain = afterFee - beforeFee;
        uint256 beforeContractBalance = address(nftMarketplace).balance;
        uint256 maxFee = nftMarketplace.MAX_FEE();

        vm.stopPrank();

        uint256 amount = feeGain - maxFee;
        vm.startPrank(owner);
        nftMarketplace.claimFee(amount);
        uint256 afterContractBalance = address(nftMarketplace).balance;
        uint256 contractFeeBalance = beforeContractBalance - afterContractBalance;
        uint256 balanceOwner = address(owner).balance;
        assertEq(balanceOwner, contractFeeBalance);
        vm.stopPrank();
    }

    function testClaimFeeNotOwner(uint256 amount_) public {
        vm.startPrank(user);
        vm.expectPartialRevert(Ownable.OwnableUnauthorizedAccount.selector);
        nftMarketplace.claimFee(amount_);
        vm.stopPrank();
    }

    function testClaimMoreFeeMaxFunds(uint256 amount_) public {
        uint256 feeAccumulate = nftMarketplace.feeAccumulate();
        amount_ = bound(amount_, feeAccumulate + 1, type(uint256).max);
        vm.startPrank(owner);
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.amountIsTooHigh.selector, amount_, feeAccumulate));
        nftMarketplace.claimFee(amount_);
        vm.stopPrank();
    }

    function testClaimAmount0() public {
        uint256 amount_ = 0;
        vm.startPrank(owner);
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.claimCannotBe0.selector, amount_, owner));
        nftMarketplace.claimFee(amount_);
    }

    function testClaimTotalCorrect(uint256 price) public {
        // price * fee must be <= type(uint256).max
        // this gets the max price we can use
        // max price = type(uint256).max / fee
        uint256 fee = nftMarketplace.fee();
        price = bound(price, 1 ether, type(uint256).max / fee);
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;

        mockNFT.approve(address(nftMarketplace), 0);
        vm.expectEmit(true, true, true, true, address(nftMarketplace));
        emit NFTMarketplace.NFTListed(user, nftAddress, tokenId, price);
        nftMarketplace.listNFT(nftAddress, tokenId, price);

        vm.stopPrank();
        vm.deal(buyer, price);
        vm.startPrank(buyer);
        nftMarketplace.buyNFT{value: price}(nftAddress, tokenId);
        uint256 beforeContractBalance = address(nftMarketplace).balance;

        vm.stopPrank();

        uint256 amount = nftMarketplace.feeAccumulate();
        vm.startPrank(owner);
        nftMarketplace.claimFee(amount);
        uint256 afterContractBalance = address(nftMarketplace).balance;
        uint256 contractFeeBalance = beforeContractBalance - afterContractBalance;
        uint256 balanceOwner = address(owner).balance;
        assertEq(balanceOwner, contractFeeBalance);
        vm.stopPrank();
    }

    function testClaimTransferFaild(uint256 price) public {
        // price * fee must be <= type(uint256).max
        // this gets the max price we can use
        // max price = type(uint256).max / fee
        uint256 fee = nftMarketplace.fee();
        price = bound(price, 1 ether, type(uint256).max / fee);
        vm.startPrank(user);
        // the first NFT has tokenId 0
        uint256 tokenId = 0;

        mockNFT.approve(address(nftMarketplace), 0);
        vm.expectEmit(true, true, true, true, address(nftMarketplace));
        emit NFTMarketplace.NFTListed(user, nftAddress, tokenId, price);
        nftMarketplace.listNFT(nftAddress, tokenId, price);

        vm.stopPrank();
        vm.deal(buyer, price);
        vm.startPrank(buyer);

        nftMarketplace.buyNFT{value: price}(nftAddress, tokenId);
        uint256 beforeContractBalance = address(nftMarketplace).balance;

        vm.stopPrank();

        uint256 amount = nftMarketplace.feeAccumulate();
        vm.startPrank(owner);
        vm.mockCallRevert(owner, bytes(""), bytes("Fail"));
        vm.expectRevert(abi.encodeWithSelector(NFTMarketplace.transferFailed.selector, false, owner));
        nftMarketplace.claimFee(amount);

        vm.stopPrank();
    }
}
