// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {IERC4907} from "./interfaces/IERC4907.sol";

/// @title V0 기준선: OpenZeppelin ERC-721 + ERC-4907 참조 구현
/// @notice C/O/U 분리가 없다. 저작권자(C)·라이선스·회수·재위임·이용 확인 함수가 없고,
///         setUser 는 참조 구현대로 소유자뿐 아니라 승인 주소·운영자도 호출할 수 있다.
/// @dev 쓰는 곳: (1) 2.1 권한 행렬 중 표현 가능한 정책 수 (2) 공통 함수(mint·transfer·setUser) Gas 바닥선.
///      위반율·탐지율 비교에는 쓰지 않는다(2.1 5-1).
contract V0Baseline is ERC721, IERC4907 {
    struct UserInfo {
        address user;
        uint64 expires;
    }

    mapping(uint256 => UserInfo) internal _users;

    constructor() ERC721("COU Baseline V0", "COU0") {}

    /// @dev 참조 구현과 같이 발행 권한 제한이 없다.
    function mint(address to, uint256 tokenId) external {
        _mint(to, tokenId);
    }

    function setUser(uint256 tokenId, address user, uint64 expires) external {
        address owner = _requireOwned(tokenId);
        _checkAuthorized(owner, msg.sender, tokenId);
        _users[tokenId] = UserInfo(user, expires);
        emit UpdateUser(tokenId, user, expires);
    }

    function userOf(uint256 tokenId) external view returns (address) {
        UserInfo memory info = _users[tokenId];
        return uint256(info.expires) >= block.timestamp ? info.user : address(0);
    }

    function userExpires(uint256 tokenId) external view returns (uint256) {
        return _users[tokenId].expires;
    }

    function supportsInterface(bytes4 interfaceId) public view override returns (bool) {
        return interfaceId == type(IERC4907).interfaceId || super.supportsInterface(interfaceId);
    }

    /// @dev 참조 구현: 소유자가 바뀌면 이용권을 지운다.
    function _update(address to, uint256 tokenId, address auth) internal override returns (address from) {
        from = super._update(to, tokenId, auth);
        if (from != to && _users[tokenId].user != address(0)) {
            delete _users[tokenId];
            emit UpdateUser(tokenId, address(0), 0);
        }
    }
}
