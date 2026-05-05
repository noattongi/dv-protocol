// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {ERC2981} from "@openzeppelin/contracts/token/common/ERC2981.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IDVToken} from "./interfaces/IDVToken.sol";

contract DVToken is ERC721URIStorage, ERC2981, Ownable {
    uint256 private _nextId = 1;

    mapping(uint256 tokenId => IDVToken.DVData data) private _dvData;
    mapping(bytes32 fileSetKey => IDVToken.FileSetConfig config) private _fileSetConfigs;
    mapping(address account => bool authorized) private _minters;

    event DVMinted(
        uint256 indexed tokenId,
        address indexed artist,
        address indexed to,
        string fileSetId,
        uint256 editionNumber,
        uint256 editionTotal
    );

    event MinterAdded(address indexed minter);
    event MinterRemoved(address indexed minter);

    error NotAuthorizedMinter(address account);
    error InvalidAddress();
    error InvalidQuantity();
    error InvalidRoyaltyBps();
    error NonexistentToken(uint256 tokenId);
    error EditionSoldOut(string fileSetId);
    error FileSetConfigMismatch(string fileSetId);

    modifier onlyMinter() {
        if (msg.sender != owner() && !_minters[msg.sender]) {
            revert NotAuthorizedMinter(msg.sender);
        }
        _;
    }

    constructor() ERC721("DV Protocol", "DV") Ownable(msg.sender) {}

    function mint(
        address to,
        string calldata fileSetId,
        string calldata tokenURI_,
        uint256 editionTotal,
        address royaltyRecipient,
        uint96 royaltyBps
    ) external onlyMinter returns (uint256 tokenId) {
        tokenId = _mintOne(to, fileSetId, tokenURI_, editionTotal, royaltyRecipient, royaltyBps);
    }

    function mintBatch(
        address to,
        string calldata fileSetId,
        string calldata tokenURI_,
        uint256 editionTotal,
        address royaltyRecipient,
        uint96 royaltyBps,
        uint256 quantity
    ) external onlyMinter returns (uint256[] memory tokenIds) {
        if (quantity == 0) revert InvalidQuantity();

        tokenIds = new uint256[](quantity);
        for (uint256 i = 0; i < quantity; i++) {
            tokenIds[i] = _mintOne(to, fileSetId, tokenURI_, editionTotal, royaltyRecipient, royaltyBps);
        }
    }

    function getDVData(uint256 tokenId) external view returns (IDVToken.DVData memory) {
        _requireMinted(tokenId);
        return _dvData[tokenId];
    }

    function getEditionInfo(uint256 tokenId) external view returns (uint256 editionNumber, uint256 editionTotal) {
        _requireMinted(tokenId);
        IDVToken.DVData memory data = _dvData[tokenId];
        return (data.editionNumber, data.editionTotal);
    }

    function getFileSetConfig(string calldata fileSetId) external view returns (IDVToken.FileSetConfig memory) {
        return _fileSetConfigs[_fileSetKey(fileSetId)];
    }

    function addMinter(address minter) external onlyOwner {
        if (minter == address(0)) revert InvalidAddress();

        _minters[minter] = true;
        emit MinterAdded(minter);
    }

    function removeMinter(address minter) external onlyOwner {
        _minters[minter] = false;
        emit MinterRemoved(minter);
    }

    function isMinter(address account) external view returns (bool) {
        return _minters[account];
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721URIStorage, ERC2981)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }

    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }

    function _mintOne(
        address to,
        string calldata fileSetId,
        string calldata tokenURI_,
        uint256 editionTotal,
        address royaltyRecipient,
        uint96 royaltyBps
    ) private returns (uint256 tokenId) {
        if (to == address(0) || royaltyRecipient == address(0)) revert InvalidAddress();
        if (royaltyBps > _feeDenominator()) revert InvalidRoyaltyBps();

        bytes32 key = _fileSetKey(fileSetId);
        IDVToken.FileSetConfig storage config = _fileSetConfigs[key];

        if (!config.initialized) {
            config.initialized = true;
            config.editionTotal = editionTotal;
            config.royaltyRecipient = royaltyRecipient;
            config.royaltyBps = royaltyBps;
            config.tokenURI = tokenURI_;
        } else if (
            config.editionTotal != editionTotal
                || config.royaltyRecipient != royaltyRecipient
                || config.royaltyBps != royaltyBps
                || keccak256(bytes(config.tokenURI)) != keccak256(bytes(tokenURI_))
        ) {
            revert FileSetConfigMismatch(fileSetId);
        }

        if (editionTotal > 0 && config.mintedCount >= editionTotal) {
            revert EditionSoldOut(fileSetId);
        }

        config.mintedCount += 1;
        uint256 editionNumber = config.mintedCount;

        tokenId = _nextTokenId();
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, tokenURI_);
        _setTokenRoyalty(tokenId, royaltyRecipient, royaltyBps);

        _dvData[tokenId] = IDVToken.DVData({
            editionNumber: editionNumber,
            editionTotal: editionTotal,
            fileSetId: fileSetId,
            mintTimestamp: block.timestamp
        });

        emit DVMinted(tokenId, royaltyRecipient, to, fileSetId, editionNumber, editionTotal);
    }

    function _nextTokenId() private returns (uint256 tokenId) {
        tokenId = _nextId;
        _nextId += 1;
    }

    function _fileSetKey(string calldata fileSetId) private pure returns (bytes32) {
        return keccak256(bytes(fileSetId));
    }

    function _requireMinted(uint256 tokenId) private view {
        if (_ownerOf(tokenId) == address(0)) revert NonexistentToken(tokenId);
    }
}
