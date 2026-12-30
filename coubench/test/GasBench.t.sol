// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {V0Baseline} from "../src/V0Baseline.sol";
import {COURightsV2} from "../src/COURightsV2.sol";

/// @title RQ4 Gas 바닥선: V0 와 V2 의 공통 함수(mint·setUser·transferFrom)
/// @dev 결과는 snapshots/GasBench.json 에 기록된다(forge test --match-contract GasBench).
///      transferFrom 은 유효한 이용권이 있는 상태(이전 시 U 정리 비용 포함)에서 잰다.
contract GasBench is Test {
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");
    address internal carol = makeAddr("carol");
    uint64 internal exp;

    function setUp() public {
        vm.warp(1_800_000_000);
        exp = uint64(block.timestamp + 7 days);
    }

    function test_gas_V0() public {
        V0Baseline v0 = new V0Baseline();
        vm.startPrank(alice, alice);
        vm.startSnapshotGas("V0", "mint");
        v0.mint(alice, 1);
        vm.stopSnapshotGas();
        vm.startSnapshotGas("V0", "setUser");
        v0.setUser(1, carol, exp);
        vm.stopSnapshotGas();
        vm.startSnapshotGas("V0", "transferFrom_withUser");
        v0.transferFrom(alice, bob, 1);
        vm.stopSnapshotGas();
        vm.stopPrank();
    }

    function test_gas_V2() public {
        COURightsV2 v2 = new COURightsV2(address(this));
        v2.grantRole(v2.CREATOR_ROLE(), alice);
        vm.startPrank(alice, alice);
        vm.startSnapshotGas("V2", "mint");
        v2.mint(1, "terms-v1");
        vm.stopSnapshotGas();
        vm.startSnapshotGas("V2", "setUser");
        v2.setUser(1, carol, exp);
        vm.stopSnapshotGas();
        vm.startSnapshotGas("V2", "transferFrom_withUser");
        v2.transferFrom(alice, bob, 1);
        vm.stopSnapshotGas();
        vm.stopPrank();
    }
}
