// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC4907} from "./IERC4907.sol";

/// @notice V1·V2 공통 인터페이스: 저작권 관련 권한(C)·토큰 소유권(O)·이용권(U).
/// @dev 정답 기준은 2.1 C/O/U 정책·OWASP 매핑 확정본(2026-10-28). O 관련 함수는 ERC-721 그대로 쓴다.
interface ICOURights is IERC4907 {
    /// @dev C 변경(발행 시 from = 0).
    event CopyrightTransferred(uint256 indexed tokenId, address indexed from, address indexed to);
    /// @dev 라이선스 조건 변경(발행 시 최초 조건 포함).
    event LicenseTermsUpdated(uint256 indexed tokenId, string terms);
    /// @dev 이용권 회수 사유 기록(누가 회수했는지). U 상태 변화 자체는 UpdateUser 로 남는다.
    event LicenseRevoked(uint256 indexed tokenId, address indexed formerUser, address indexed by);

    function CREATOR_ROLE() external view returns (bytes32);

    /// @notice 발행: 호출자가 최초 C 이자 최초 O 가 된다.
    function mint(uint256 tokenId, string calldata terms) external;

    /// @notice 이용권 재위임. 정책상 모든 역할에서 금지(2.1 결정 2).
    function delegateUser(uint256 tokenId, address newUser, uint64 expires) external;

    /// @notice 이용권 회수(O, 또는 라이선스 위반 시 C).
    function revokeUser(uint256 tokenId) external;

    /// @notice 콘텐츠 이용 가능 여부 확인. 허용되지 않으면 revert.
    function useContent(uint256 tokenId) external view;

    function setLicenseTerms(uint256 tokenId, string calldata terms) external;

    function transferCopyright(uint256 tokenId, address to) external;

    function setRoyalty(uint256 tokenId, address receiver, uint96 feeNumerator) external;

    function copyrightOf(uint256 tokenId) external view returns (address);

    function licenseTermsOf(uint256 tokenId) external view returns (string memory);
}
