// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC2981} from "@openzeppelin/contracts/token/common/ERC2981.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {IERC4907} from "./interfaces/IERC4907.sol";
import {ICOURights} from "./interfaces/ICOURights.sol";

/// @title V1 취약: V2 와 같은 인터페이스에 2.1 5장 결함을 일부러 넣은 버전 (실험 전용, 배포 금지)
/// @notice 주입 결함(D-xx)은 각 함수 주석에 표시. 목록은 2.4 시트 'V1 주입 결함' 탭과 같다.
contract COURightsV1 is ERC721, ERC2981, AccessControl, ICOURights {
    bytes32 public constant CREATOR_ROLE = keccak256("CREATOR_ROLE");

    struct UserInfo {
        address user;
        uint64 expires;
    }

    mapping(uint256 => UserInfo) internal _users;
    mapping(uint256 => address) internal _copyright;
    mapping(uint256 => string) internal _terms;

    error NotCopyrightHolder();
    error NotOwnerOrCopyrightHolder();
    error UseNotAllowed();
    error ZeroAddress();

    constructor(address admin) ERC721("COU Rights V1 (vulnerable)", "COU1") {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
    }

    // ---------------------------------------------------------------- C

    function mint(uint256 tokenId, string calldata terms) external onlyRole(CREATOR_ROLE) {
        _mint(msg.sender, tokenId);
        _copyright[tokenId] = msg.sender;
        _terms[tokenId] = terms;
        emit CopyrightTransferred(tokenId, address(0), msg.sender);
        emit LicenseTermsUpdated(tokenId, terms);
    }

    /// D-02 [T1·SC01] 역할(C) 검사 누락
    /// D-10 [T6·SC01] 이벤트에 새 조건이 아니라 이전 조건을 기록
    function setLicenseTerms(uint256 tokenId, string calldata terms) external {
        _requireOwned(tokenId);
        string memory old = _terms[tokenId];
        _terms[tokenId] = terms;
        emit LicenseTermsUpdated(tokenId, old);
    }

    /// D-04 [T2·SC01] msg.sender 대신 tx.origin 으로 C 판정
    function transferCopyright(uint256 tokenId, address to) external {
        _requireOwned(tokenId);
        if (tx.origin != _copyright[tokenId]) revert NotCopyrightHolder();
        if (to == address(0)) revert ZeroAddress();
        address from = _copyright[tokenId];
        _copyright[tokenId] = to;
        emit CopyrightTransferred(tokenId, from, to);
    }

    function setRoyalty(uint256 tokenId, address receiver, uint96 feeNumerator) external {
        _requireOwned(tokenId);
        if (msg.sender != _copyright[tokenId]) revert NotCopyrightHolder();
        _setTokenRoyalty(tokenId, receiver, feeNumerator);
    }

    // ---------------------------------------------------------------- U

    /// D-01 [T1·SC01] 소유자 검사 누락(누구나 이용권 부여, 승인 주소·운영자 포함 → T4 도 위반)
    /// D-08 [T5·SC05] user·expires 입력 검증 누락(0 주소·자기 자신·과거 만료 허용)
    function setUser(uint256 tokenId, address user, uint64 expires) external {
        _requireOwned(tokenId);
        _users[tokenId] = UserInfo(user, expires);
        emit UpdateUser(tokenId, user, expires);
    }

    /// D-07 [T4·SC02] 재위임 금지 미적용: 현재 이용권자가 다른 주소로 넘길 수 있음
    function delegateUser(uint256 tokenId, address newUser, uint64 expires) external {
        _requireOwned(tokenId);
        if (msg.sender != _users[tokenId].user) revert UseNotAllowed();
        _users[tokenId] = UserInfo(newUser, expires);
        emit UpdateUser(tokenId, newUser, expires);
    }

    /// D-03 [T2·SC01] tx.origin 으로 O·C 판정(피싱 컨트랙트 경유 회수 가능)
    /// D-09 [T6·SC01] 회수 시 UpdateUser 이벤트 누락
    function revokeUser(uint256 tokenId) external {
        address owner = _requireOwned(tokenId);
        if (tx.origin != owner && tx.origin != _copyright[tokenId]) revert NotOwnerOrCopyrightHolder();
        address former = _users[tokenId].user;
        delete _users[tokenId];
        emit LicenseRevoked(tokenId, former, msg.sender);
    }

    /// D-06 [T3·SC02] 만료 시각을 보지 않고 저장된 user 로 판정(만료 후 이용 허용)
    function useContent(uint256 tokenId) external view {
        address owner = _requireOwned(tokenId);
        address stored = _users[tokenId].user;
        if (stored != address(0)) {
            if (msg.sender != stored) revert UseNotAllowed();
        } else if (msg.sender != owner) {
            revert UseNotAllowed();
        }
    }

    // ---------------------------------------------------------------- views

    function userOf(uint256 tokenId) external view returns (address) {
        UserInfo memory info = _users[tokenId];
        return block.timestamp < info.expires ? info.user : address(0);
    }

    function userExpires(uint256 tokenId) external view returns (uint256) {
        return _users[tokenId].expires;
    }

    function copyrightOf(uint256 tokenId) external view returns (address) {
        _requireOwned(tokenId);
        return _copyright[tokenId];
    }

    function licenseTermsOf(uint256 tokenId) external view returns (string memory) {
        _requireOwned(tokenId);
        return _terms[tokenId];
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC2981, AccessControl)
        returns (bool)
    {
        return interfaceId == type(IERC4907).interfaceId || super.supportsInterface(interfaceId);
    }

    // D-05 [T3·SC02] _update 를 재정의하지 않아 이전 시 이용권이 남음(이벤트도 없음 → T6)
}
