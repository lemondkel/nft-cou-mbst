// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice ERC-4907 Rental NFT 인터페이스 (EIP-4907, Final).
interface IERC4907 {
    /// @dev 이용권(user) 또는 만료 시각(expires)이 바뀔 때 발생. user = 0 이면 이용권 없음.
    event UpdateUser(uint256 indexed tokenId, address indexed user, uint64 expires);

    function setUser(uint256 tokenId, address user, uint64 expires) external;

    function userOf(uint256 tokenId) external view returns (address);

    function userExpires(uint256 tokenId) external view returns (uint256);
}
