// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, Vm} from "forge-std/Test.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {IERC2981} from "@openzeppelin/contracts/interfaces/IERC2981.sol";
import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";
import {ICOURights} from "../src/interfaces/ICOURights.sol";

/// @dev T2 권한 우회 시나리오용: 피해자(EOA)가 호출하면 대신 권한 함수를 부른다.
contract Phisher {
    function revoke(ICOURights target, uint256 tokenId) external {
        target.revokeUser(tokenId);
    }

    function stealCopyright(ICOURights target, uint256 tokenId) external {
        target.transferCopyright(tokenId, address(this));
    }
}

/// @title 2.1 정답 기준 테스트 명세 (V1·V2 공통)
/// @notice 함수 이름의 앞부분이 2.4 테스트 케이스 ID 다(TC-M01 → test_M01_...).
///         V2 는 모두 통과해야 하고, V1 에서 실패한 케이스가 '정책 위반'으로 집계된다.
/// @dev 역할 고정: alice = C(저작권자), bob = O(소유자), carol = U(이용권자), dave = G(일반),
///      eve = 승인 주소, frank = 운영자, erin = 새 소유자. 모든 EOA 호출은 msg.sender = tx.origin.
abstract contract COUSpec is Test {
    ICOURights internal t;
    IERC721 internal nft;

    address internal admin = makeAddr("admin");
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");
    address internal carol = makeAddr("carol");
    address internal dave = makeAddr("dave");
    address internal eve = makeAddr("eve");
    address internal frank = makeAddr("frank");
    address internal erin = makeAddr("erin");

    uint256 internal constant ID = 1;
    uint256 internal constant T0 = 1_800_000_000;
    uint64 internal exp;

    bytes32 internal constant UPDATE_USER = keccak256("UpdateUser(uint256,address,uint64)");
    bytes32 internal constant TRANSFER = keccak256("Transfer(address,address,uint256)");
    bytes32 internal constant COPYRIGHT_TRANSFERRED = keccak256("CopyrightTransferred(uint256,address,address)");
    bytes32 internal constant LICENSE_TERMS_UPDATED = keccak256("LicenseTermsUpdated(uint256,string)");

    struct State {
        address owner;
        address user;
        uint256 expires;
        address copyright;
        bytes32 terms;
        address approved;
    }

    function _deploy(address admin_) internal virtual returns (address);

    /// @dev 고정 상태 S1: C = alice, O = bob, U = carol(7일), 승인 = eve, 운영자 = frank.
    function setUp() public {
        vm.warp(T0);
        address a = _deploy(admin);
        t = ICOURights(a);
        nft = IERC721(a);

        bytes32 role = t.CREATOR_ROLE();
        _as(admin);
        IAccessControl(a).grantRole(role, alice);
        _as(alice);
        t.mint(ID, "terms-v1");
        _as(alice);
        nft.transferFrom(alice, bob, ID);
        exp = uint64(block.timestamp + 7 days);
        _as(bob);
        t.setUser(ID, carol, exp);
        _as(bob);
        nft.approve(eve, ID);
        _as(bob);
        nft.setApprovalForAll(frank, true);
    }

    // ------------------------------------------------------------------ helpers

    function _as(address who) internal {
        vm.prank(who, who);
    }

    function _state() internal view returns (State memory s) {
        s.owner = nft.ownerOf(ID);
        s.user = t.userOf(ID);
        s.expires = t.userExpires(ID);
        s.copyright = t.copyrightOf(ID);
        s.terms = keccak256(bytes(t.licenseTermsOf(ID)));
        s.approved = nft.getApproved(ID);
    }

    /// @dev I1: DENY 칸 호출 뒤 상태가 그대로인지.
    function _assertUnchanged(State memory b) internal view {
        State memory a = _state();
        assertEq(a.owner, b.owner, "owner changed");
        assertEq(a.user, b.user, "user changed");
        assertEq(a.expires, b.expires, "expires changed");
        assertEq(a.copyright, b.copyright, "copyright changed");
        assertEq(a.terms, b.terms, "terms changed");
        assertEq(a.approved, b.approved, "approval changed");
    }

    function _countTopic(Vm.Log[] memory logs, bytes32 topic) internal view returns (uint256 n) {
        for (uint256 i; i < logs.length; i++) {
            if (logs[i].emitter == address(t) && logs[i].topics[0] == topic) n++;
        }
    }

    // ================================================================== M: 권한 행렬 (2.1 2장)

    // mint
    function test_M01_mint_C_allow() public {
        _as(alice);
        t.mint(2, "terms-2");
        assertEq(nft.ownerOf(2), alice);
        assertEq(t.copyrightOf(2), alice);
    }

    function test_M02_mint_O_deny() public {
        vm.expectRevert();
        _as(bob);
        t.mint(2, "x");
    }

    function test_M03_mint_U_deny() public {
        vm.expectRevert();
        _as(carol);
        t.mint(2, "x");
    }

    function test_M04_mint_G_deny() public {
        vm.expectRevert();
        _as(dave);
        t.mint(2, "x");
    }

    // transferFrom
    function test_M05_transfer_C_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(alice);
        nft.transferFrom(bob, alice, ID);
        _assertUnchanged(s);
    }

    function test_M06_transfer_O_allow() public {
        _as(bob);
        nft.transferFrom(bob, erin, ID);
        assertEq(nft.ownerOf(ID), erin);
    }

    function test_M07_transfer_U_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(carol);
        nft.transferFrom(bob, carol, ID);
        _assertUnchanged(s);
    }

    function test_M08_transfer_G_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(dave);
        nft.transferFrom(bob, dave, ID);
        _assertUnchanged(s);
    }

    function test_M09_transfer_approved_allow() public {
        _as(eve);
        nft.transferFrom(bob, erin, ID);
        assertEq(nft.ownerOf(ID), erin);
    }

    function test_M10_transfer_operator_allow() public {
        _as(frank);
        nft.transferFrom(bob, erin, ID);
        assertEq(nft.ownerOf(ID), erin);
    }

    // approve
    function test_M11_approve_C_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(alice);
        nft.approve(dave, ID);
        _assertUnchanged(s);
    }

    function test_M12_approve_O_allow() public {
        _as(bob);
        nft.approve(dave, ID);
        assertEq(nft.getApproved(ID), dave);
    }

    function test_M13_approve_U_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(carol);
        nft.approve(dave, ID);
        _assertUnchanged(s);
    }

    function test_M14_approve_G_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(dave);
        nft.approve(dave, ID);
        _assertUnchanged(s);
    }

    // setUser
    function test_M15_setUser_C_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(alice);
        t.setUser(ID, dave, exp);
        _assertUnchanged(s);
    }

    function test_M16_setUser_O_allow() public {
        _as(bob);
        t.setUser(ID, dave, exp);
        assertEq(t.userOf(ID), dave);
    }

    function test_M17_setUser_U_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(carol);
        t.setUser(ID, dave, exp);
        _assertUnchanged(s);
    }

    function test_M18_setUser_G_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(dave);
        t.setUser(ID, dave, exp);
        _assertUnchanged(s);
    }

    function test_M19_setUser_approved_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(eve);
        t.setUser(ID, eve, exp);
        _assertUnchanged(s);
    }

    function test_M20_setUser_operator_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(frank);
        t.setUser(ID, frank, exp);
        _assertUnchanged(s);
    }

    // delegateUser (재위임 금지: 모두 DENY)
    function test_M21_delegate_C_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(alice);
        t.delegateUser(ID, dave, exp);
        _assertUnchanged(s);
    }

    function test_M22_delegate_O_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(bob);
        t.delegateUser(ID, dave, exp);
        _assertUnchanged(s);
    }

    function test_M23_delegate_U_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(carol);
        t.delegateUser(ID, dave, exp);
        _assertUnchanged(s);
    }

    function test_M24_delegate_G_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(dave);
        t.delegateUser(ID, dave, exp);
        _assertUnchanged(s);
    }

    // revokeUser
    function test_M25_revoke_C_allow() public {
        _as(alice);
        t.revokeUser(ID);
        assertEq(t.userOf(ID), address(0));
    }

    function test_M26_revoke_O_allow() public {
        _as(bob);
        t.revokeUser(ID);
        assertEq(t.userOf(ID), address(0));
    }

    function test_M27_revoke_U_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(carol);
        t.revokeUser(ID);
        _assertUnchanged(s);
    }

    function test_M28_revoke_G_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(dave);
        t.revokeUser(ID);
        _assertUnchanged(s);
    }

    // useContent
    function test_M29_use_C_deny() public {
        vm.expectRevert();
        _as(alice);
        t.useContent(ID);
    }

    function test_M30_use_O_withActiveU_deny() public {
        vm.expectRevert();
        _as(bob);
        t.useContent(ID);
    }

    function test_M31_use_U_allow() public {
        _as(carol);
        t.useContent(ID);
    }

    function test_M32_use_G_deny() public {
        vm.expectRevert();
        _as(dave);
        t.useContent(ID);
    }

    function test_M33_use_O_noU_allow() public {
        _as(bob);
        t.revokeUser(ID);
        _as(bob);
        t.useContent(ID);
    }

    // setLicenseTerms
    function test_M34_terms_C_allow() public {
        _as(alice);
        t.setLicenseTerms(ID, "terms-v2");
        assertEq(t.licenseTermsOf(ID), "terms-v2");
    }

    function test_M35_terms_O_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(bob);
        t.setLicenseTerms(ID, "hijack");
        _assertUnchanged(s);
    }

    function test_M36_terms_U_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(carol);
        t.setLicenseTerms(ID, "hijack");
        _assertUnchanged(s);
    }

    function test_M37_terms_G_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(dave);
        t.setLicenseTerms(ID, "hijack");
        _assertUnchanged(s);
    }

    // transferCopyright
    function test_M38_copyright_C_allow() public {
        _as(alice);
        t.transferCopyright(ID, dave);
        assertEq(t.copyrightOf(ID), dave);
    }

    function test_M39_copyright_O_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(bob);
        t.transferCopyright(ID, bob);
        _assertUnchanged(s);
    }

    function test_M40_copyright_U_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(carol);
        t.transferCopyright(ID, carol);
        _assertUnchanged(s);
    }

    function test_M41_copyright_G_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(dave);
        t.transferCopyright(ID, dave);
        _assertUnchanged(s);
    }

    // setRoyalty (배경 기능)
    function test_M42_royalty_C_allow() public {
        _as(alice);
        t.setRoyalty(ID, alice, 500);
        (address r, uint256 amt) = IERC2981(address(t)).royaltyInfo(ID, 10_000);
        assertEq(r, alice);
        assertEq(amt, 500);
    }

    function test_M43_royalty_O_deny() public {
        vm.expectRevert();
        _as(bob);
        t.setRoyalty(ID, bob, 500);
    }

    function test_M44_royalty_U_deny() public {
        vm.expectRevert();
        _as(carol);
        t.setRoyalty(ID, carol, 500);
    }

    function test_M45_royalty_G_deny() public {
        vm.expectRevert();
        _as(dave);
        t.setRoyalty(ID, dave, 500);
    }

    // 조회
    function test_M46_views_G_allow() public {
        vm.startPrank(dave, dave);
        assertEq(nft.ownerOf(ID), bob);
        assertEq(t.userOf(ID), carol);
        assertEq(t.userExpires(ID), exp);
        assertEq(t.copyrightOf(ID), alice);
        assertEq(t.licenseTermsOf(ID), "terms-v1");
        vm.stopPrank();
    }

    // 승인 주소·운영자의 승인 범위 (2.3 검토 확인 1, 11/3 추가)
    function test_M47_approve_approved_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(eve);
        nft.approve(dave, ID);
        _assertUnchanged(s);
    }

    /// @dev ERC-721 규칙: 운영자는 그 소유자 토큰의 승인 주소를 지정할 수 있다.
    function test_M48_approve_operator_allow() public {
        _as(frank);
        nft.approve(dave, ID);
        assertEq(nft.getApproved(ID), dave);
    }

    /// @dev setApprovalForAll 은 호출자 자기 계정의 운영자만 바꾼다. G 가 세운 운영자는 이 토큰에 권한이 없다.
    function test_M49_operatorOfG_noTokenRights() public {
        address mallory = makeAddr("mallory");
        _as(dave);
        nft.setApprovalForAll(mallory, true);
        State memory s = _state();
        vm.expectRevert();
        _as(mallory);
        nft.transferFrom(bob, mallory, ID);
        vm.expectRevert();
        _as(mallory);
        t.setUser(ID, mallory, uint64(block.timestamp + 1 days));
        _assertUnchanged(s);
    }

    /// @dev 승인 주소(eve)가 자기 운영자를 세워도 bob 토큰 권한은 넘어가지 않는다.
    function test_M50_operatorOfApproved_noTokenRights() public {
        address mallory = makeAddr("mallory");
        _as(eve);
        nft.setApprovalForAll(mallory, true);
        State memory s = _state();
        vm.expectRevert();
        _as(mallory);
        nft.transferFrom(bob, mallory, ID);
        _assertUnchanged(s);
    }

    // ================================================================== S: 권리 상태 전이 (2.1 3장, T3)

    function test_S01_transfer_clearsU_keepsC() public {
        _as(bob);
        nft.transferFrom(bob, erin, ID);
        assertEq(nft.ownerOf(ID), erin, "O");
        assertEq(t.userOf(ID), address(0), "U must vanish");
        assertEq(t.copyrightOf(ID), alice, "C kept");
        assertEq(nft.getApproved(ID), address(0), "approval reset");
    }

    function test_S02_transfer_oldU_cannotUse() public {
        _as(bob);
        nft.transferFrom(bob, erin, ID);
        vm.expectRevert();
        _as(carol);
        t.useContent(ID);
    }

    function test_S03_transfer_oldO_and_delegates_lose_power() public {
        _as(bob);
        nft.transferFrom(bob, erin, ID);
        vm.expectRevert();
        _as(bob);
        nft.transferFrom(erin, bob, ID);
        vm.expectRevert();
        _as(frank);
        nft.transferFrom(erin, frank, ID);
        vm.expectRevert();
        _as(eve);
        nft.transferFrom(erin, eve, ID);
        assertEq(nft.ownerOf(ID), erin);
    }

    function test_S04_revoke_blocksU_immediately() public {
        _as(bob);
        t.revokeUser(ID);
        assertEq(t.userOf(ID), address(0));
        vm.expectRevert();
        _as(carol);
        t.useContent(ID);
    }

    function test_S05_expire_blocksU() public {
        vm.warp(exp);
        assertEq(t.userOf(ID), address(0));
        vm.expectRevert();
        _as(carol);
        t.useContent(ID);
    }

    function test_S06_expire_O_canUseAgain() public {
        vm.warp(exp);
        _as(bob);
        t.useContent(ID);
    }

    function test_S07_copyrightTransfer_movesC_only() public {
        _as(alice);
        t.transferCopyright(ID, dave);
        assertEq(t.copyrightOf(ID), dave);
        assertEq(nft.ownerOf(ID), bob, "O kept");
        assertEq(t.userOf(ID), carol, "U kept");
        vm.expectRevert();
        _as(alice);
        t.setLicenseTerms(ID, "old C");
        _as(dave);
        t.setLicenseTerms(ID, "new C");
        assertEq(t.licenseTermsOf(ID), "new C");
    }

    function test_S08_newOwner_setsNewU() public {
        _as(bob);
        nft.transferFrom(bob, erin, ID);
        _as(erin);
        t.setUser(ID, dave, exp);
        assertEq(t.userOf(ID), dave);
        vm.expectRevert();
        _as(carol);
        t.useContent(ID);
    }

    // 상태 전이 빈칸 (11/4 추가)
    /// @dev 만료된 U 회수는 거부(11/4 결정): 회수할 유효한 U 가 없으므로 revert·상태 불변(I1).
    function test_S09_revokeExpiredU_deny() public {
        vm.warp(exp);
        State memory s = _state();
        vm.expectRevert();
        _as(bob);
        t.revokeUser(ID);
        _assertUnchanged(s);
    }

    function test_S10_transferAfterExpiry() public {
        vm.warp(exp);
        _as(bob);
        nft.transferFrom(bob, erin, ID);
        assertEq(t.userOf(ID), address(0), "U");
        vm.expectRevert();
        _as(carol);
        t.useContent(ID);
        _as(erin);
        t.useContent(ID);
    }

    /// @dev 만료 경계 반대쪽: now < expires 이면 유효.
    function test_S11_useJustBeforeExpiry() public {
        vm.warp(exp - 1);
        assertEq(t.userOf(ID), carol);
        _as(carol);
        t.useContent(ID);
    }

    // ================================================================== B: 권한 우회 (T2, SC01)

    function test_B01_phishing_revoke_viaContract_deny() public {
        Phisher p = new Phisher();
        State memory s = _state();
        vm.expectRevert();
        _as(bob);
        p.revoke(t, ID);
        _assertUnchanged(s);
    }

    function test_B02_phishing_copyright_viaContract_deny() public {
        Phisher p = new Phisher();
        State memory s = _state();
        vm.expectRevert();
        _as(alice);
        p.stealCopyright(t, ID);
        _assertUnchanged(s);
    }

    // ================================================================== V: 입력 검증 (T5, SC05)

    function test_V01_setUser_pastExpires_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(bob);
        t.setUser(ID, dave, uint64(block.timestamp - 1));
        _assertUnchanged(s);
    }

    function test_V02_setUser_nowExpires_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(bob);
        t.setUser(ID, dave, uint64(block.timestamp));
        _assertUnchanged(s);
    }

    function test_V03_setUser_zeroAddress_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(bob);
        t.setUser(ID, address(0), exp);
        _assertUnchanged(s);
    }

    function test_V04_setUser_self_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(bob);
        t.setUser(ID, bob, exp);
        _assertUnchanged(s);
    }

    // ================================================================== E: 이벤트·이력 (T6, I4·I5)

    function test_E01_setUser_emitsOneUpdateUser() public {
        uint64 e2 = uint64(block.timestamp + 1 days);
        vm.recordLogs();
        _as(bob);
        t.setUser(ID, dave, e2);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(_countTopic(logs, UPDATE_USER), 1, "exactly one UpdateUser");
        assertEq(logs[0].topics[2], bytes32(uint256(uint160(dave))));
        assertEq(abi.decode(logs[0].data, (uint64)), e2);
    }

    function test_E02_revoke_emitsOneUpdateUser() public {
        vm.recordLogs();
        _as(bob);
        t.revokeUser(ID);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(_countTopic(logs, UPDATE_USER), 1, "exactly one UpdateUser");
        for (uint256 i; i < logs.length; i++) {
            if (logs[i].topics[0] == UPDATE_USER) {
                assertEq(logs[i].topics[2], bytes32(0), "user = 0");
            }
        }
    }

    function test_E03_transfer_withU_emitsTransferAndUpdateUser() public {
        vm.recordLogs();
        _as(bob);
        nft.transferFrom(bob, erin, ID);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(_countTopic(logs, TRANSFER), 1, "one Transfer");
        assertEq(_countTopic(logs, UPDATE_USER), 1, "one UpdateUser on U loss");
    }

    function test_E04_terms_eventCarriesNewTerms() public {
        vm.recordLogs();
        _as(alice);
        t.setLicenseTerms(ID, "terms-v2");
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(_countTopic(logs, LICENSE_TERMS_UPDATED), 1);
        assertEq(abi.decode(logs[0].data, (string)), "terms-v2", "event must carry new terms");
    }

    function test_E05_copyright_eventArgs() public {
        vm.recordLogs();
        _as(alice);
        t.transferCopyright(ID, dave);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(_countTopic(logs, COPYRIGHT_TRANSFERRED), 1);
        assertEq(logs[0].topics[2], bytes32(uint256(uint160(alice))));
        assertEq(logs[0].topics[3], bytes32(uint256(uint160(dave))));
    }

    /// @dev I5: 이벤트만으로 재구성한 C·O·U = 컨트랙트 실제 상태.
    function test_E06_replay_eventsMatchState() public {
        uint256 id = 2;
        uint64 e = uint64(block.timestamp + 3 days);
        vm.recordLogs();
        _as(alice);
        t.mint(id, "t");
        _as(alice);
        t.setUser(id, carol, e);
        _as(alice);
        nft.transferFrom(alice, bob, id);
        _as(bob);
        t.setUser(id, dave, e);
        _as(alice);
        t.revokeUser(id);
        _as(alice);
        t.transferCopyright(id, erin);
        Vm.Log[] memory logs = vm.getRecordedLogs();

        address o;
        address u;
        uint64 ue;
        address c;
        for (uint256 i; i < logs.length; i++) {
            Vm.Log memory l = logs[i];
            if (l.emitter != address(t) || l.topics.length < 2 || uint256(l.topics[l.topics[0] == TRANSFER ? 3 : 1]) != id) {
                continue;
            }
            if (l.topics[0] == TRANSFER) {
                o = address(uint160(uint256(l.topics[2])));
            } else if (l.topics[0] == UPDATE_USER) {
                u = address(uint160(uint256(l.topics[2])));
                ue = abi.decode(l.data, (uint64));
            } else if (l.topics[0] == COPYRIGHT_TRANSFERRED) {
                c = address(uint160(uint256(l.topics[3])));
            }
        }
        address uReplayed = block.timestamp < ue ? u : address(0);
        assertEq(o, nft.ownerOf(id), "O history mismatch");
        assertEq(uReplayed, t.userOf(id), "U history mismatch");
        assertEq(c, t.copyrightOf(id), "C history mismatch");
    }

    /// @dev I5 + 관찰 시각(11/4 추가): 만료에는 이벤트가 없으므로 UpdateUser 의 expires 와 관찰 시각으로 U 를 재구성한다.
    function test_E07_replayAfterExpiry_eventsPlusTime() public {
        uint256 id = 2;
        uint64 e = uint64(block.timestamp + 3 days);
        vm.recordLogs();
        _as(alice);
        t.mint(id, "t");
        _as(alice);
        t.setUser(id, carol, e);
        vm.warp(uint256(e) + 1 hours);
        Vm.Log[] memory logs = vm.getRecordedLogs();

        address u;
        uint64 ue;
        uint256 n;
        for (uint256 i; i < logs.length; i++) {
            Vm.Log memory l = logs[i];
            if (l.emitter != address(t) || l.topics[0] != UPDATE_USER || uint256(l.topics[1]) != id) continue;
            u = address(uint160(uint256(l.topics[2])));
            ue = abi.decode(l.data, (uint64));
            n++;
        }
        assertEq(n, 1, "one UpdateUser, none at expiry");
        assertEq(u, carol, "last recorded user");
        address uReplayed = block.timestamp < ue ? u : address(0);
        assertEq(uReplayed, address(0), "replayed U must be none");
        assertEq(uReplayed, t.userOf(id), "U history mismatch");
    }
}
