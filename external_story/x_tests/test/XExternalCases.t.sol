// SPDX-License-Identifier: BUSL-1.1
// 외부 사례(X) 검증 테스트 X01~X18.
// 대상: Story protocol-core-v1 태그 v1.3.2, 커밋 51617212363d8c428538fc32e7a1156504faec4e (../story-v1.3.2, 읽기 전용)
// 기대값 출처: ../policy/X_expected_behavior_v0.2.md 의 「Story 기대값」 열 (실행 전 고정, 결과에 맞춰 바꾸지 않음).
// 각 테스트는 Story 기대값을 단언한다. 테스트 통과 = Story 기대값과 일치.
// X11 은 forge test --isolate 로 실행해야 의미가 있다(각 최상위 호출이 별도 트랜잭션).
pragma solidity 0.8.26;

import { Vm } from "forge-std/Vm.sol";

import { Errors } from "contracts/lib/Errors.sol";
import { AccessPermission } from "contracts/lib/AccessPermission.sol";
import { Licensing } from "contracts/lib/Licensing.sol";
import { PILTerms } from "contracts/interfaces/modules/licensing/IPILicenseTemplate.sol";
import { ILicensingModule } from "contracts/interfaces/modules/licensing/ILicensingModule.sol";
import { IAccessController } from "contracts/interfaces/access/IAccessController.sol";
import { IIPAccount } from "contracts/interfaces/IIPAccount.sol";
import { ILicenseToken } from "contracts/interfaces/ILicenseToken.sol";

import { XBaseTest as BaseTest } from "./XBaseTest.sol";

contract XExternalCasesTest is BaseTest {
    // 역할
    address internal O = makeAddr("X_Owner"); // IP 소유자
    address internal O2 = makeAddr("X_NewOwner"); // IP NFT 를 넘겨받는 새 소유자
    address internal D = makeAddr("X_Delegate"); // 위임 관리자 (≈ Op, 부분 대응)
    address internal L = makeAddr("X_LicenseHolder"); // 라이선스 토큰 보유자 (≈ U)
    address internal L2 = makeAddr("X_LicenseHolder2");
    address internal G = makeAddr("X_ThirdParty"); // 제3자

    uint256 internal ipNftId;
    address internal ip;

    uint256 internal publicTermsId; // 공개(누구나 발행), 이전 가능, 비상업
    uint256 internal nonTransferableTermsId; // 이전 불가, 비상업

    bytes4 internal SEL_ATTACH;
    bytes4 internal SEL_SETCFG;

    function setUp() public override {
        super.setUp();
        ipNftId = mockNFT.mint(O);
        ip = ipAssetRegistry.register(block.chainid, address(mockNFT), ipNftId);
        vm.label(ip, "X_IPAccount");

        publicTermsId = pilTemplate.registerLicenseTerms(_terms(true, "x-tests/public-transferable"));
        nonTransferableTermsId = pilTemplate.registerLicenseTerms(_terms(false, "x-tests/non-transferable"));
        (, uint256 defaultTermsId) = licenseRegistry.getDefaultLicenseTerms();
        require(publicTermsId != defaultTermsId && nonTransferableTermsId != defaultTermsId, "terms collide with default");

        SEL_ATTACH = ILicensingModule.attachLicenseTerms.selector;
        SEL_SETCFG = ILicensingModule.setLicensingConfig.selector;
    }

    // ---------------------------------------------------------------- helpers
    function _terms(bool transferable, string memory uri) internal view returns (PILTerms memory) {
        return
            PILTerms({
                transferable: transferable,
                royaltyPolicy: address(0),
                defaultMintingFee: 0,
                expiration: 0,
                commercialUse: false,
                commercialAttribution: false,
                commercializerChecker: address(0),
                commercializerCheckerData: "",
                commercialRevShare: 0,
                commercialRevCeiling: 0,
                derivativesAllowed: true,
                derivativesAttribution: true,
                derivativesApproval: false,
                derivativesReciprocal: true,
                derivativeRevCeiling: 0,
                currency: address(USDC),
                uri: uri
            });
    }

    function _grantAttachToD() internal {
        vm.prank(O);
        accessController.setPermission(ip, D, address(licensingModule), SEL_ATTACH, AccessPermission.ALLOW);
    }

    function _attach(address caller, uint256 termsId) internal {
        vm.prank(caller);
        licensingModule.attachLicenseTerms(ip, address(pilTemplate), termsId);
    }

    function _mint(address caller, uint256 termsId, uint256 amount, address receiver) internal returns (uint256) {
        vm.prank(caller);
        return licensingModule.mintLicenseTokens(ip, address(pilTemplate), termsId, amount, receiver, "", 0, 0);
    }

    function _transferIpNft(address from, address to) internal {
        vm.prank(from);
        mockNFT.transferFrom(from, to, ipNftId);
    }

    function _denied(address signer, bytes4 sel) internal view returns (bytes memory) {
        return
            abi.encodeWithSelector(
                Errors.AccessController__PermissionDenied.selector,
                ip,
                signer,
                address(licensingModule),
                sel
            );
    }

    function _countLogs(Vm.Log[] memory logs, address emitter, bytes32 topic0) internal pure returns (uint256 n) {
        for (uint256 i = 0; i < logs.length; i++) {
            if (logs[i].emitter == emitter && logs[i].topics.length > 0 && logs[i].topics[0] == topic0) n++;
        }
    }

    function _countFrom(Vm.Log[] memory logs, address emitter) internal pure returns (uint256 n) {
        for (uint256 i = 0; i < logs.length; i++) {
            if (logs[i].emitter == emitter) n++;
        }
    }

    // ---------------------------------------------------------------- X01~X18

    /// X01: G 가 남의 IP 에 attachLicenseTerms → 거부
    function test_X01_thirdPartyAttach_reverts() public {
        vm.expectRevert(_denied(G, SEL_ATTACH));
        _attach(G, publicTermsId);
        assertFalse(licenseRegistry.hasIpAttachedLicenseTerms(ip, address(pilTemplate), publicTermsId));
    }

    /// X02: O 가 자기 IP 에 attachLicenseTerms → 허용, LicenseTermsAttached 1건
    function test_X02_ownerAttach_allowed_oneEvent() public {
        vm.recordLogs();
        _attach(O, publicTermsId);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(_countLogs(logs, address(licensingModule), ILicensingModule.LicenseTermsAttached.selector), 1);
        assertTrue(licenseRegistry.hasIpAttachedLicenseTerms(ip, address(pilTemplate), publicTermsId));
    }

    /// X03: D(attachLicenseTerms 만 ALLOW) 가 attachLicenseTerms → 허용
    function test_X03_delegateWithFuncAllow_attach_allowed() public {
        _grantAttachToD();
        _attach(D, publicTermsId);
        assertTrue(licenseRegistry.hasIpAttachedLicenseTerms(ip, address(pilTemplate), publicTermsId));
    }

    /// X04: D(attachLicenseTerms 만 ALLOW) 가 setLicensingConfig → 거부
    function test_X04_delegateOtherFunction_reverts() public {
        _grantAttachToD();
        Licensing.LicensingConfig memory cfg;
        vm.expectRevert(_denied(D, SEL_SETCFG));
        vm.prank(D);
        licensingModule.setLicensingConfig(ip, address(pilTemplate), publicTermsId, cfg);
    }

    /// X05: O 가 D 권한을 DENY 로 바꾼 뒤 D 호출 → 거부
    function test_X05_revokedToDeny_reverts() public {
        _grantAttachToD();
        vm.prank(O);
        accessController.setPermission(ip, D, address(licensingModule), SEL_ATTACH, AccessPermission.DENY);
        vm.expectRevert(_denied(D, SEL_ATTACH));
        _attach(D, publicTermsId);
    }

    /// X06 (근거 B, 동작 기록): IP NFT 이전 뒤 옛 D 호출 → 거부
    function test_X06_afterNftTransfer_delegate_reverts() public {
        _grantAttachToD();
        _transferIpNft(O, O2);
        assertEq(IIPAccount(payable(ip)).owner(), O2);
        assertEq(accessController.getPermission(ip, D, address(licensingModule), SEL_ATTACH), AccessPermission.ABSTAIN);
        vm.expectRevert(_denied(D, SEL_ATTACH));
        _attach(D, publicTermsId);
    }

    /// X07: 이전 뒤 옛 소유자 O 가 attachLicenseTerms → 거부
    function test_X07_afterNftTransfer_oldOwner_reverts() public {
        _transferIpNft(O, O2);
        vm.expectRevert(_denied(O, SEL_ATTACH));
        _attach(O, publicTermsId);
    }

    /// X08 (근거 B, 동작 기록): NFT 가 O 에게 되돌아온 뒤 옛 D 호출 → Story 기대값 허용(저장값 부활)
    function test_X08_nftReturned_oldDelegate_allowed() public {
        _grantAttachToD();
        _transferIpNft(O, O2);
        _transferIpNft(O2, O);
        assertEq(IIPAccount(payable(ip)).owner(), O);
        assertEq(accessController.getPermission(ip, D, address(licensingModule), SEL_ATTACH), AccessPermission.ALLOW);
        _attach(D, publicTermsId);
        assertTrue(licenseRegistry.hasIpAttachedLicenseTerms(ip, address(pilTemplate), publicTermsId));
    }

    /// X09: G 가 남의 IP 에 setPermission → 거부
    function test_X09_thirdPartySetPermission_reverts() public {
        vm.expectRevert(Errors.AccessController__CallerIsNotIPAccountOrOwner.selector);
        vm.prank(G);
        accessController.setPermission(ip, G, address(licensingModule), SEL_ATTACH, AccessPermission.ALLOW);
    }

    /// X10: D(전체 ALLOW) 가 IPAccount.execute 로 G 에게 권한 부여 → Story 기대값 허용
    function test_X10_delegateRedelegatesViaExecute_allowed() public {
        vm.prank(O);
        accessController.setAllPermissions(ip, D, AccessPermission.ALLOW);

        bytes memory data = abi.encodeCall(
            IAccessController.setPermission,
            (ip, G, address(licensingModule), SEL_ATTACH, AccessPermission.ALLOW)
        );
        vm.recordLogs();
        vm.prank(D);
        IIPAccount(payable(ip)).execute(address(accessController), 0, data);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(_countLogs(logs, address(accessController), IAccessController.PermissionSet.selector), 1);
        assertEq(accessController.getPermission(ip, G, address(licensingModule), SEL_ATTACH), AccessPermission.ALLOW);

        // 재위임받은 G 가 실제로 실행 가능
        _attach(G, publicTermsId);
        assertTrue(licenseRegistry.hasIpAttachedLicenseTerms(ip, address(pilTemplate), publicTermsId));
    }

    /// X11: 일시 권한이 다음 트랜잭션에 남지 않음 → --isolate 로 실행 (각 최상위 호출 = 별도 트랜잭션)
    function test_X11_transientPermission_notCarriedToNextTx() public {
        vm.prank(O);
        accessController.setTransientPermission(ip, D, address(licensingModule), SEL_ATTACH, AccessPermission.ALLOW);
        // 아래 호출은 --isolate 에서 새 트랜잭션
        assertEq(
            accessController.getTransientPermission(ip, D, address(licensingModule), SEL_ATTACH),
            AccessPermission.ABSTAIN
        );
        vm.expectRevert(_denied(D, SEL_ATTACH));
        _attach(D, publicTermsId);
    }

    /// X12: 이전 불가 조건 토큰을 L(발행자 IP 아님) 이 이전 → 거부(NotTransferable)
    function test_X12_nonTransferableToken_holderTransfer_reverts() public {
        _attach(O, nonTransferableTermsId);
        uint256 tid = _mint(O, nonTransferableTermsId, 1, L);
        assertEq(licenseToken.ownerOf(tid), L);
        assertTrue(L != licenseToken.getLicensorIpId(tid)); // 전제: L 은 발행자(licensor IP) 가 아님
        vm.expectRevert(Errors.LicenseToken__NotTransferable.selector);
        vm.prank(L);
        licenseToken.transferFrom(L, L2, tid);
        assertEq(licenseToken.ownerOf(tid), L);
    }

    /// X13: 이전 가능 토큰을 넘긴 뒤 옛 L 이 파생 IP 등록에 사용 → 거부(CallerAndChildIPNotTokenOwner)
    function test_X13_afterTokenTransfer_oldHolderDerivative_reverts() public {
        _attach(O, publicTermsId);
        uint256 tid = _mint(L, publicTermsId, 1, L);
        uint256 childNft = mockNFT.mint(L);
        address childIp = ipAssetRegistry.register(block.chainid, address(mockNFT), childNft);

        vm.prank(L);
        licenseToken.transferFrom(L, L2, tid);

        uint256[] memory ids = new uint256[](1);
        ids[0] = tid;
        vm.expectRevert(
            abi.encodeWithSelector(Errors.LicenseToken__CallerAndChildIPNotTokenOwner.selector, tid, L, childIp, L2)
        );
        vm.prank(L);
        licensingModule.registerDerivativeWithLicenseTokens(childIp, ids, "", 0);
    }

    /// X14: 라이선스 비활성(disabled) IP 에 G 가 mintLicenseTokens → 거부(LicenseDisabled)
    function test_X14_disabledLicense_mint_reverts() public {
        _attach(O, publicTermsId);
        Licensing.LicensingConfig memory cfg = Licensing.LicensingConfig({
            isSet: true,
            mintingFee: 0,
            licensingHook: address(0),
            hookData: "",
            commercialRevShare: 0,
            disabled: true,
            expectMinimumGroupRewardShare: 0,
            expectGroupRewardPool: address(0)
        });
        vm.prank(O);
        licensingModule.setLicensingConfig(ip, address(pilTemplate), publicTermsId, cfg);

        vm.expectRevert(
            abi.encodeWithSelector(
                Errors.LicensingModule__LicenseDisabled.selector,
                ip,
                address(pilTemplate),
                publicTermsId
            )
        );
        _mint(G, publicTermsId, 1, G);
    }

    /// X15: 공개 조건에서 G 가 mintLicenseTokens → 허용
    function test_X15_publicTerms_thirdPartyMint_allowed() public {
        _attach(O, publicTermsId);
        uint256 tid = _mint(G, publicTermsId, 1, G);
        assertEq(licenseToken.ownerOf(tid), G);
    }

    /// X16 (근거 B, 동작 기록): PermissionSet 이후 NFT 이전 — 권한 무효화가 AccessController 이벤트로 남지 않음
    function test_X16_permissionInvalidatedWithoutPermissionEvent() public {
        vm.recordLogs();
        _grantAttachToD();
        Vm.Log[] memory grantLogs = vm.getRecordedLogs();
        assertEq(_countLogs(grantLogs, address(accessController), IAccessController.PermissionSet.selector), 1);

        vm.recordLogs();
        _transferIpNft(O, O2);
        Vm.Log[] memory xferLogs = vm.getRecordedLogs();
        // 이전 시점에 AccessController 는 어떤 이벤트도 내지 않는다
        assertEq(_countFrom(xferLogs, address(accessController)), 0);
        // IP NFT 의 Transfer 이벤트만 남는다
        assertEq(_countLogs(xferLogs, address(mockNFT), keccak256("Transfer(address,address,uint256)")), 1);
        // 이벤트만으로 재구성하면 ALLOW 이지만 실제 상태는 ABSTAIN
        assertEq(accessController.getPermission(ip, D, address(licensingModule), SEL_ATTACH), AccessPermission.ABSTAIN);
    }

    /// X17: attachLicenseTerms / mintLicenseTokens 이벤트 인자 = 저장 상태
    function test_X17_eventArgsMatchState() public {
        vm.recordLogs();
        _attach(O, publicTermsId);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        bool seen;
        for (uint256 i = 0; i < logs.length; i++) {
            if (
                logs[i].emitter == address(licensingModule) &&
                logs[i].topics[0] == ILicensingModule.LicenseTermsAttached.selector
            ) {
                seen = true;
                assertEq(address(uint160(uint256(logs[i].topics[1]))), O); // caller
                address evIp = address(uint160(uint256(logs[i].topics[2])));
                (address evTpl, uint256 evTerms) = abi.decode(logs[i].data, (address, uint256));
                assertEq(evIp, ip);
                assertTrue(licenseRegistry.hasIpAttachedLicenseTerms(evIp, evTpl, evTerms));
                assertEq(evTerms, publicTermsId);
            }
        }
        assertTrue(seen);

        uint256 amount = 3;
        vm.recordLogs();
        uint256 startId = _mint(G, publicTermsId, amount, L);
        logs = vm.getRecordedLogs();
        seen = false;
        for (uint256 i = 0; i < logs.length; i++) {
            if (
                logs[i].emitter == address(licensingModule) &&
                logs[i].topics[0] == ILicensingModule.LicenseTokensMinted.selector
            ) {
                seen = true;
                assertEq(address(uint160(uint256(logs[i].topics[1]))), G); // caller
                address evLicensor = address(uint160(uint256(logs[i].topics[2])));
                uint256 evTerms = uint256(logs[i].topics[3]);
                (address evTpl, uint256 evAmount, address evReceiver, uint256 evStart) = abi.decode(
                    logs[i].data,
                    (address, uint256, address, uint256)
                );
                assertEq(evStart, startId);
                assertEq(evAmount, amount);
                for (uint256 k = 0; k < evAmount; k++) {
                    ILicenseToken.LicenseTokenMetadata memory m = licenseToken.getLicenseTokenMetadata(evStart + k);
                    assertEq(licenseToken.ownerOf(evStart + k), evReceiver);
                    assertEq(m.licensorIpId, evLicensor);
                    assertEq(m.licenseTemplate, evTpl);
                    assertEq(m.licenseTermsId, evTerms);
                }
            }
        }
        assertTrue(seen);
    }

    /// X18: 무효화(revoked)된 라이선스 토큰을 L 이 이전 → 거부(RevokedLicense)
    function test_X18_revokedToken_holderTransfer_reverts() public {
        _attach(O, publicTermsId);
        uint256 tid = _mint(L, publicTermsId, 1, L);
        assertFalse(licenseToken.isLicenseTokenRevoked(tid));

        _disputeIp(u.bob, ip); // 발행자 IP 에 분쟁 태그 → 해당 IP 가 발행한 토큰 전부 revoked
        assertTrue(licenseToken.isLicenseTokenRevoked(tid));

        vm.expectRevert(abi.encodeWithSelector(Errors.LicenseToken__RevokedLicense.selector, tid));
        vm.prank(L);
        licenseToken.transferFrom(L, L2, tid);
        assertEq(licenseToken.ownerOf(tid), L);
    }
}
