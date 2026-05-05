// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {IERC2981} from "@openzeppelin/contracts/interfaces/IERC2981.sol";

interface IDVToken is IERC721, IERC2981 {
    struct DVData {
        uint256 editionNumber;
        uint256 editionTotal;
        string fileSetId;
        uint256 mintTimestamp;
    }

    struct FileSetConfig {
        bool initialized;
        uint256 editionTotal;
        uint256 mintedCount;
        address royaltyRecipient;
        uint96 royaltyBps;
        string tokenURI;
    }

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

    function mint(
        address to,
        string calldata fileSetId,
        string calldata tokenURI_,
        uint256 editionTotal,
        address royaltyRecipient,
        uint96 royaltyBps
    ) external returns (uint256 tokenId);

    function mintBatch(
        address to,
        string calldata fileSetId,
        string calldata tokenURI_,
        uint256 editionTotal,
        address royaltyRecipient,
        uint96 royaltyBps,
        uint256 quantity
    ) external returns (uint256[] memory tokenIds);

    function getDVData(uint256 tokenId) external view returns (DVData memory);

    function getEditionInfo(uint256 tokenId) external view returns (uint256 editionNumber, uint256 editionTotal);

    function getFileSetConfig(string calldata fileSetId) external view returns (FileSetConfig memory);

    function addMinter(address minter) external;

    function removeMinter(address minter) external;

    function isMinter(address account) external view returns (bool);
}
