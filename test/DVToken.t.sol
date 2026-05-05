// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {IERC2981} from "@openzeppelin/contracts/interfaces/IERC2981.sol";
import {DVToken} from "../src/DVToken.sol";
import {IDVToken} from "../src/interfaces/IDVToken.sol";

contract DVTokenTest is Test {
    DVToken private token;

    address private owner = address(this);
    address private minter = address(0xA11CE);
    address private fan = address(0xB0B);
    address private artist = address(0xA87157);
    address private otherArtist = address(0xBAD);

    string private constant FILE_SET_ID = "ar://release-manifest-1";
    string private constant TOKEN_URI = "ar://metadata-1";
    uint256 private constant EDITION_TOTAL = 3;
    uint96 private constant ROYALTY_BPS = 750;

    event DVMinted(
        uint256 indexed tokenId,
        address indexed artist,
        address indexed to,
        string fileSetId,
        uint256 editionNumber,
        uint256 editionTotal
    );

    function setUp() public {
        token = new DVToken();
        token.addMinter(minter);
    }

    function testBasicMintStoresTokenData() public {
        vm.warp(1_735_689_600);
        vm.prank(minter);

        uint256 tokenId = token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);

        assertEq(tokenId, 1);
        assertEq(token.ownerOf(tokenId), fan);
        assertEq(token.tokenURI(tokenId), TOKEN_URI);

        IDVToken.DVData memory data = token.getDVData(tokenId);
        assertEq(data.editionNumber, 1);
        assertEq(data.editionTotal, EDITION_TOTAL);
        assertEq(data.fileSetId, FILE_SET_ID);
        assertEq(data.mintTimestamp, 1_735_689_600);
    }

    function testTokenIdsStartAtOne() public {
        vm.startPrank(minter);
        uint256 first = token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);
        uint256 second = token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);
        vm.stopPrank();

        assertEq(first, 1);
        assertEq(second, 2);
    }

    function testEditionNumbersIncrement() public {
        vm.startPrank(minter);
        uint256 first = token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);
        uint256 second = token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);
        vm.stopPrank();

        (uint256 firstNumber, uint256 firstTotal) = token.getEditionInfo(first);
        (uint256 secondNumber, uint256 secondTotal) = token.getEditionInfo(second);

        assertEq(firstNumber, 1);
        assertEq(firstTotal, EDITION_TOTAL);
        assertEq(secondNumber, 2);
        assertEq(secondTotal, EDITION_TOTAL);
    }

    function testLimitedEditionRejectsPastCap() public {
        vm.startPrank(minter);
        token.mint(fan, FILE_SET_ID, TOKEN_URI, 2, artist, ROYALTY_BPS);
        token.mint(fan, FILE_SET_ID, TOKEN_URI, 2, artist, ROYALTY_BPS);

        vm.expectRevert(abi.encodeWithSelector(DVToken.EditionSoldOut.selector, FILE_SET_ID));
        token.mint(fan, FILE_SET_ID, TOKEN_URI, 2, artist, ROYALTY_BPS);
        vm.stopPrank();
    }

    function testOpenEditionMintsWithoutCap() public {
        vm.startPrank(minter);
        uint256 first = token.mint(fan, FILE_SET_ID, TOKEN_URI, 0, artist, ROYALTY_BPS);
        uint256 second = token.mint(fan, FILE_SET_ID, TOKEN_URI, 0, artist, ROYALTY_BPS);
        uint256 third = token.mint(fan, FILE_SET_ID, TOKEN_URI, 0, artist, ROYALTY_BPS);
        vm.stopPrank();

        (uint256 firstNumber, uint256 firstTotal) = token.getEditionInfo(first);
        (uint256 secondNumber,) = token.getEditionInfo(second);
        (uint256 thirdNumber,) = token.getEditionInfo(third);

        assertEq(firstNumber, 1);
        assertEq(firstTotal, 0);
        assertEq(secondNumber, 2);
        assertEq(thirdNumber, 3);
    }

    function testRejectsMismatchedEditionTotalForFileSet() public {
        vm.startPrank(minter);
        token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);

        vm.expectRevert(abi.encodeWithSelector(DVToken.FileSetConfigMismatch.selector, FILE_SET_ID));
        token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL + 1, artist, ROYALTY_BPS);
        vm.stopPrank();
    }

    function testRejectsMismatchedRoyaltyRecipientForFileSet() public {
        vm.startPrank(minter);
        token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);

        vm.expectRevert(abi.encodeWithSelector(DVToken.FileSetConfigMismatch.selector, FILE_SET_ID));
        token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, otherArtist, ROYALTY_BPS);
        vm.stopPrank();
    }

    function testRejectsMismatchedRoyaltyBpsForFileSet() public {
        vm.startPrank(minter);
        token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);

        vm.expectRevert(abi.encodeWithSelector(DVToken.FileSetConfigMismatch.selector, FILE_SET_ID));
        token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS + 1);
        vm.stopPrank();
    }

    function testRejectsMismatchedTokenURIForFileSet() public {
        vm.startPrank(minter);
        token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);

        vm.expectRevert(abi.encodeWithSelector(DVToken.FileSetConfigMismatch.selector, FILE_SET_ID));
        token.mint(fan, FILE_SET_ID, "ar://metadata-2", EDITION_TOTAL, artist, ROYALTY_BPS);
        vm.stopPrank();
    }

    function testRoyaltyInfoReturnsExpectedValue() public {
        vm.prank(minter);
        uint256 tokenId = token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);

        (address receiver, uint256 royaltyAmount) = token.royaltyInfo(tokenId, 1 ether);

        assertEq(receiver, artist);
        assertEq(royaltyAmount, 0.075 ether);
    }

    function testNonMinterCannotMint() public {
        vm.prank(fan);
        vm.expectRevert(abi.encodeWithSelector(DVToken.NotAuthorizedMinter.selector, fan));
        token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);
    }

    function testOwnerCanMint() public {
        uint256 tokenId = token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);
        assertEq(token.ownerOf(tokenId), fan);
    }

    function testOwnerCanAddAndRemoveMinters() public {
        address newMinter = address(0xCAFE);

        assertFalse(token.isMinter(newMinter));
        token.addMinter(newMinter);
        assertTrue(token.isMinter(newMinter));
        token.removeMinter(newMinter);
        assertFalse(token.isMinter(newMinter));
    }

    function testRemovedMinterCannotMint() public {
        token.removeMinter(minter);

        vm.prank(minter);
        vm.expectRevert(abi.encodeWithSelector(DVToken.NotAuthorizedMinter.selector, minter));
        token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);
    }

    function testTokenURIReturnsArweaveMetadataURI() public {
        vm.prank(minter);
        uint256 tokenId = token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);

        assertEq(token.tokenURI(tokenId), TOKEN_URI);
    }

    function testNonexistentTokenGettersRevert() public {
        vm.expectRevert(abi.encodeWithSelector(DVToken.NonexistentToken.selector, 404));
        token.getDVData(404);

        vm.expectRevert(abi.encodeWithSelector(DVToken.NonexistentToken.selector, 404));
        token.getEditionInfo(404);
    }

    function testBatchMintRespectsEditionLimitsAndReturnsTokenIds() public {
        vm.prank(minter);
        uint256[] memory tokenIds = token.mintBatch(fan, FILE_SET_ID, TOKEN_URI, 3, artist, ROYALTY_BPS, 3);

        assertEq(tokenIds.length, 3);
        assertEq(tokenIds[0], 1);
        assertEq(tokenIds[1], 2);
        assertEq(tokenIds[2], 3);

        (uint256 editionNumber, uint256 editionTotal) = token.getEditionInfo(tokenIds[2]);
        assertEq(editionNumber, 3);
        assertEq(editionTotal, 3);

        vm.prank(minter);
        vm.expectRevert(abi.encodeWithSelector(DVToken.EditionSoldOut.selector, FILE_SET_ID));
        token.mintBatch(fan, FILE_SET_ID, TOKEN_URI, 3, artist, ROYALTY_BPS, 1);
    }

    function testBatchMintRejectsZeroQuantity() public {
        vm.prank(minter);
        vm.expectRevert(DVToken.InvalidQuantity.selector);
        token.mintBatch(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS, 0);
    }

    function testGetFileSetConfigReturnsCanonicalConfig() public {
        vm.prank(minter);
        token.mint(fan, FILE_SET_ID, TOKEN_URI, EDITION_TOTAL, artist, ROYALTY_BPS);

        IDVToken.FileSetConfig memory config = token.getFileSetConfig(FILE_SET_ID);
        assertTrue(config.initialized);
        assertEq(config.editionTotal, EDITION_TOTAL);
        assertEq(config.mintedCount, 1);
        assertEq(config.royaltyRecipient, artist);
        assertEq(config.royaltyBps, ROYALTY_BPS);
        assertEq(config.tokenURI, TOKEN_URI);
    }

    function testSupportsErc2981() public view {
        assertTrue(token.supportsInterface(type(IERC2981).interfaceId));
    }
}
