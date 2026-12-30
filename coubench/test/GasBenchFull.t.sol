// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {V0Baseline} from "../src/V0Baseline.sol";
import {COURightsV1} from "../src/COURightsV1.sol";
import {COURightsV2} from "../src/COURightsV2.sol";
import {ICOURights} from "../src/interfaces/ICOURights.sol";

/// @title RQ4 함수별 Gas(표 5-8): V0·V1·V2 전 함수, 성공 호출 1회씩
/// @dev 결과는 forge test --match-contract GasBenchFull --gas-report (기본 21,000 포함).
///      mint·setUser·transferFrom 은 토큰 1, approve·setApprovalForAll·revokeUser 는 토큰 2, C 함수는 이전 뒤 토큰 1.
contract GasBenchFull is Test {
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");
    address internal carol = makeAddr("carol");
    address internal dave = makeAddr("dave");
    address internal frank = makeAddr("frank");
    address internal eve = makeAddr("eve");
    uint64 internal exp;

    function setUp() public {
        vm.warp(1_800_000_000);
        exp = uint64(block.timestamp + 7 days);
    }

    function test_gasFull_V0() public {
        V0Baseline v0 = new V0Baseline();
        vm.startPrank(alice, alice);
        vm.startSnapshotGas("Full_V0", "mint");
        v0.mint(alice, 1);
        vm.stopSnapshotGas();
        vm.startSnapshotGas("Full_V0", "setUser");
        v0.setUser(1, carol, exp);
        vm.stopSnapshotGas();
        vm.startSnapshotGas("Full_V0", "transferFrom_withUser");
        v0.transferFrom(alice, bob, 1);
        vm.stopSnapshotGas();
        v0.mint(alice, 2);
        vm.startSnapshotGas("Full_V0", "approve");
        v0.approve(dave, 2);
        vm.stopSnapshotGas();
        vm.startSnapshotGas("Full_V0", "setApprovalForAll");
        v0.setApprovalForAll(frank, true);
        vm.stopSnapshotGas();
        vm.stopPrank();
    }

    function _run(ICOURights c, string memory g) internal {
        vm.startPrank(alice, alice);
        vm.startSnapshotGas(g, "mint");
        c.mint(1, "terms-v1");
        vm.stopSnapshotGas();
        vm.startSnapshotGas(g, "setUser");
        c.setUser(1, carol, exp);
        vm.stopSnapshotGas();
        vm.startSnapshotGas(g, "transferFrom_withUser");
        IERC721(address(c)).transferFrom(alice, bob, 1);
        vm.stopSnapshotGas();
        c.mint(2, "terms-v1");
        vm.startSnapshotGas(g, "approve");
        IERC721(address(c)).approve(dave, 2);
        vm.stopSnapshotGas();
        vm.startSnapshotGas(g, "setApprovalForAll");
        IERC721(address(c)).setApprovalForAll(frank, true);
        vm.stopSnapshotGas();
        c.setUser(2, carol, exp);
        vm.startSnapshotGas(g, "revokeUser");
        c.revokeUser(2);
        vm.stopSnapshotGas();
        vm.startSnapshotGas(g, "setLicenseTerms");
        c.setLicenseTerms(1, "terms-v2");
        vm.stopSnapshotGas();
        vm.startSnapshotGas(g, "setRoyalty");
        c.setRoyalty(1, alice, 500);
        vm.stopSnapshotGas();
        vm.startSnapshotGas(g, "transferCopyright");
        c.transferCopyright(1, eve);
        vm.stopSnapshotGas();
        vm.stopPrank();
    }

    function test_gasFull_V1() public {
        COURightsV1 v1 = new COURightsV1(address(this));
        v1.grantRole(v1.CREATOR_ROLE(), alice);
        _run(ICOURights(address(v1)), "Full_V1");
    }

    function test_gasFull_V2() public {
        COURightsV2 v2 = new COURightsV2(address(this));
        v2.grantRole(v2.CREATOR_ROLE(), alice);
        _run(ICOURights(address(v2)), "Full_V2");
    }
}
