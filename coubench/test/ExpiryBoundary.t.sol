// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {V0Baseline} from "../src/V0Baseline.sol";
import {COURightsV1} from "../src/COURightsV1.sol";
import {COURightsV2} from "../src/COURightsV2.sol";
import {ICOURights} from "../src/interfaces/ICOURights.sol";

/// @title 만료 경계 비교(11/5, 가은님 ③ 확인): now = expires−1 · expires · expires+1 에서 userOf
/// @dev V0 는 ERC-4907 참조 구현(expires >= now 이면 유효), V1·V2 는 now < expires 이면 유효.
contract ExpiryBoundary is Test {
    address internal alice = makeAddr("alice");
    address internal carol = makeAddr("carol");
    uint64 internal exp;

    function setUp() public {
        vm.warp(1_800_000_000);
        exp = uint64(block.timestamp + 7 days);
    }

    function _log(string memory v, uint256 dt, address u) internal {
        emit log_named_string(string.concat(v, " userOf at expires", dt == 0 ? "-1" : dt == 1 ? "" : "+1"),
            u == carol ? "carol(valid)" : "0(expired)");
    }

    function test_boundary_V0() public {
        V0Baseline v0 = new V0Baseline();
        vm.startPrank(alice, alice);
        v0.mint(alice, 1);
        v0.setUser(1, carol, exp);
        vm.stopPrank();
        vm.warp(exp - 1);
        assertEq(v0.userOf(1), carol);
        _log("V0", 0, v0.userOf(1));
        vm.warp(exp);
        assertEq(v0.userOf(1), carol, "V0: still valid at now == expires");
        _log("V0", 1, v0.userOf(1));
        vm.warp(uint256(exp) + 1);
        assertEq(v0.userOf(1), address(0));
        _log("V0", 2, v0.userOf(1));
    }

    function _check(ICOURights c, string memory v) internal {
        vm.startPrank(alice, alice);
        c.mint(1, "t");
        c.setUser(1, carol, exp);
        vm.stopPrank();
        vm.warp(exp - 1);
        assertEq(c.userOf(1), carol);
        _log(v, 0, c.userOf(1));
        vm.warp(exp);
        assertEq(c.userOf(1), address(0), "expired at now == expires");
        _log(v, 1, c.userOf(1));
        vm.warp(uint256(exp) + 1);
        assertEq(c.userOf(1), address(0));
        _log(v, 2, c.userOf(1));
    }

    function test_boundary_V1() public {
        COURightsV1 v1 = new COURightsV1(address(this));
        v1.grantRole(v1.CREATOR_ROLE(), alice);
        _check(ICOURights(address(v1)), "V1");
    }

    function test_boundary_V2() public {
        COURightsV2 v2 = new COURightsV2(address(this));
        v2.grantRole(v2.CREATOR_ROLE(), alice);
        _check(ICOURights(address(v2)), "V2");
    }
}
