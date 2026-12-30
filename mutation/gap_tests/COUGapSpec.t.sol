// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Vm} from "forge-std/Test.sol";
import {COUSpec} from "./COUSpec.sol";
import {ICOURights} from "../src/interfaces/ICOURights.sol";
import {COURightsV1} from "../src/COURightsV1.sol";
import {COURightsV2} from "../src/COURightsV2.sol";

/// @dev 보강 케이스용 중계 컨트랙트: EOA 가 부르면 대신 대상 함수를 부른다.
contract Relay {
    function setUser(ICOURights target, uint256 tokenId, address user, uint64 expires) external {
        target.setUser(tokenId, user, expires);
    }

    function use(ICOURights target, uint256 tokenId) external view {
        target.useContent(tokenId);
    }
}

/// @title 변이 분석 뒤에 추가한 보강 케이스 G01–G08
/// @notice 확정 명세 74건(COUSpec)은 바꾸지 않는다. 이 파일은 74건이 놓친 변이체를 보고 사후에 쓴 것이므로
///         74건의 결과와 구분해 보고한다. 기대값의 근거는 README 의 표에 있다.
abstract contract COUGapSpec is COUSpec {
    bytes32 internal constant LICENSE_REVOKED = keccak256("LicenseRevoked(uint256,address,address)");
    uint256 internal constant ID2 = 2;

    function _topic(address a) internal pure returns (bytes32) {
        return bytes32(uint256(uint160(a)));
    }

    // 발행 이력: C 의 최초 귀속이 이벤트로 남는가 (I4·I5)
    function test_G01_mint_emitsCopyrightFromZero() public {
        vm.recordLogs();
        _as(alice);
        t.mint(ID2, "terms-2");
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(_countTopic(logs, COPYRIGHT_TRANSFERRED), 1, "one CopyrightTransferred on mint");
        for (uint256 i; i < logs.length; i++) {
            if (logs[i].topics[0] == COPYRIGHT_TRANSFERRED) {
                assertEq(logs[i].topics[2], bytes32(0), "from = 0");
                assertEq(logs[i].topics[3], _topic(alice), "to = minter");
            }
        }
    }

    // 발행 이력: 최초 라이선스 조건이 이벤트로 남는가
    function test_G02_mint_emitsInitialTerms() public {
        vm.recordLogs();
        _as(alice);
        t.mint(ID2, "terms-2");
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(_countTopic(logs, LICENSE_TERMS_UPDATED), 1, "one LicenseTermsUpdated on mint");
        for (uint256 i; i < logs.length; i++) {
            if (logs[i].topics[0] == LICENSE_TERMS_UPDATED) {
                assertEq(abi.decode(logs[i].data, (string)), "terms-2");
            }
        }
    }

    // 회수 이력: 누가 누구의 이용권을 회수했는지 남는가
    function test_G03_revoke_emitsLicenseRevokedWithFormerAndBy() public {
        vm.recordLogs();
        _as(alice);
        t.revokeUser(ID);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(_countTopic(logs, LICENSE_REVOKED), 1, "one LicenseRevoked");
        for (uint256 i; i < logs.length; i++) {
            if (logs[i].topics[0] == LICENSE_REVOKED) {
                assertEq(logs[i].topics[2], _topic(carol), "formerUser");
                assertEq(logs[i].topics[3], _topic(alice), "by");
            }
        }
    }

    // 입력 검증: C 를 0 주소로 넘길 수 없다 (SC05)
    function test_G04_copyright_toZeroAddress_deny() public {
        State memory s = _state();
        vm.expectRevert();
        _as(alice);
        t.transferCopyright(ID, address(0));
        _assertUnchanged(s);
    }

    // 권한 우회: O 가 부른 중계 컨트랙트가 setUser 를 대신 부를 수 없다 (T2, SC01)
    function test_G05_phishing_setUser_viaContract_deny() public {
        Relay r = new Relay();
        State memory s = _state();
        vm.expectRevert();
        _as(bob);
        r.setUser(t, ID, dave, exp);
        _assertUnchanged(s);
    }

    // 권한 우회: U 가 부른 중계 컨트랙트는 U 가 아니다
    function test_G06_use_viaContract_byU_deny() public {
        Relay r = new Relay();
        vm.expectRevert();
        _as(carol);
        r.use(t, ID);
    }

    // 권한 우회: 유효한 U 가 없을 때 O 가 부른 중계 컨트랙트는 O 가 아니다
    function test_G07_use_viaContract_byO_noU_deny() public {
        Relay r = new Relay();
        _as(bob);
        t.revokeUser(ID);
        vm.expectRevert();
        _as(bob);
        r.use(t, ID);
    }

    // 존재하지 않는 토큰의 C·조건 조회는 거부된다
    function test_G08_views_nonexistentToken_deny() public {
        vm.expectRevert();
        t.copyrightOf(999);
        vm.expectRevert();
        t.licenseTermsOf(999);
    }
}

contract V2Gap is COUGapSpec {
    function _deploy(address admin_) internal override returns (address) {
        return address(new COURightsV2(admin_));
    }
}

contract V1Gap is COUGapSpec {
    function _deploy(address admin_) internal override returns (address) {
        return address(new COURightsV1(admin_));
    }
}
