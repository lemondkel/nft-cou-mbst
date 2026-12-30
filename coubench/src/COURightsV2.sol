// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC2981} from "@openzeppelin/contracts/token/common/ERC2981.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {IERC4907} from "./interfaces/IERC4907.sol";
import {ICOURights} from "./interfaces/ICOURights.sol";

/// @title V2 보완: 2.1 C/O/U 정책을 모두 만족하는 구현
/// @notice 정책 5개: 이전 시 U 소멸 · 재위임 금지 · C 의 회수 가능 · O 는 유효한 U 가 없을 때만 이용 ·
///         승인 주소·운영자의 setUser 불가. 권한 판정은 모두 msg.sender 기준(tx.origin 미사용).
/// @dev [설계 출처] 엠블럭 C/O/U 논리 설계를 따르고, 구현·검사 순서·이벤트 규칙은 연구팀 작성.
contract COURightsV2 is ERC721, ERC2981, AccessControl, ICOURights {
    bytes32 public constant CREATOR_ROLE = keccak256("CREATOR_ROLE");

    struct UserInfo {
        address user;
        uint64 expires;
    }

    mapping(uint256 => UserInfo) internal _users;
    mapping(uint256 => address) internal _copyright;
    mapping(uint256 => string) internal _terms;

    error NotTokenOwner();
    error NotCopyrightHolder();
    error NotOwnerOrCopyrightHolder();
    error DelegationForbidden();
    error InvalidUser();
    error InvalidExpires();
    error NoActiveUser();
    error UseNotAllowed();
    error ZeroAddress();

    modifier onlyCopyrightHolder(uint256 tokenId) {
        _requireOwned(tokenId);
        if (msg.sender != _copyright[tokenId]) revert NotCopyrightHolder();
        _;
    }

    constructor(address admin) ERC721("COU Rights V2", "COU2") {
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

    function setLicenseTerms(uint256 tokenId, string calldata terms) external onlyCopyrightHolder(tokenId) {
        _terms[tokenId] = terms;
        emit LicenseTermsUpdated(tokenId, terms);
    }

    function transferCopyright(uint256 tokenId, address to) external onlyCopyrightHolder(tokenId) {
        if (to == address(0)) revert ZeroAddress();
        address from = _copyright[tokenId];
        _copyright[tokenId] = to;
        emit CopyrightTransferred(tokenId, from, to);
    }

    /// @dev 배경 기능(실험 측정 대상 아님).
    function setRoyalty(uint256 tokenId, address receiver, uint96 feeNumerator)
        external
        onlyCopyrightHolder(tokenId)
    {
        _setTokenRoyalty(tokenId, receiver, feeNumerator);
    }

    // ---------------------------------------------------------------- U

    /// @dev O 본인만. 승인 주소·운영자 불가(결정 5). 0 주소·자기 자신·과거 만료 시각 거부(SC05).
    function setUser(uint256 tokenId, address user, uint64 expires) external {
        address owner = _requireOwned(tokenId);
        if (msg.sender != owner) revert NotTokenOwner();
        if (user == address(0) || user == owner) revert InvalidUser();
        if (expires <= block.timestamp) revert InvalidExpires();
        _users[tokenId] = UserInfo(user, expires);
        emit UpdateUser(tokenId, user, expires);
    }

    /// @dev 재위임 금지(결정 2): 모든 역할에서 거부.
    function delegateUser(uint256, address, uint64) external pure {
        revert DelegationForbidden();
    }

    /// @dev O 또는 C(라이선스 위반 회수, 결정 3). 회수 즉시 이용 차단.
    function revokeUser(uint256 tokenId) external {
        address owner = _requireOwned(tokenId);
        if (msg.sender != owner && msg.sender != _copyright[tokenId]) revert NotOwnerOrCopyrightHolder();
        address former = _activeUser(tokenId);
        if (former == address(0)) revert NoActiveUser();
        delete _users[tokenId];
        emit UpdateUser(tokenId, address(0), 0);
        emit LicenseRevoked(tokenId, former, msg.sender);
    }

    /// @dev 유효한 U 가 있으면 U 만, 없으면 O 만 이용(결정 4). C·G 는 거부.
    function useContent(uint256 tokenId) external view {
        address owner = _requireOwned(tokenId);
        address active = _activeUser(tokenId);
        if (active != address(0)) {
            if (msg.sender != active) revert UseNotAllowed();
        } else if (msg.sender != owner) {
            revert UseNotAllowed();
        }
    }

    // ---------------------------------------------------------------- views

    /// @dev 만료(block.timestamp >= expires)되면 0 주소(2.1 3장).
    function userOf(uint256 tokenId) external view returns (address) {
        return _activeUser(tokenId);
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

    // ---------------------------------------------------------------- internal

    function _activeUser(uint256 tokenId) internal view returns (address) {
        UserInfo memory info = _users[tokenId];
        return block.timestamp < info.expires ? info.user : address(0);
    }

    /// @dev 이전 시 U 소멸(결정 1). 승인 주소 초기화는 ERC-721 이 처리한다.
    function _update(address to, uint256 tokenId, address auth) internal override returns (address from) {
        from = super._update(to, tokenId, auth);
        if (from != to && _users[tokenId].user != address(0)) {
            delete _users[tokenId];
            emit UpdateUser(tokenId, address(0), 0);
        }
    }
}
