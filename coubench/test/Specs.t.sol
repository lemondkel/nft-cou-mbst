// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {COUSpec} from "./COUSpec.sol";
import {COURightsV1} from "../src/COURightsV1.sol";
import {COURightsV2} from "../src/COURightsV2.sol";

/// @notice 같은 명세(COUSpec)를 V1·V2 에 그대로 돌린다.
contract V2Spec is COUSpec {
    function _deploy(address admin_) internal override returns (address) {
        return address(new COURightsV2(admin_));
    }
}

contract V1Spec is COUSpec {
    function _deploy(address admin_) internal override returns (address) {
        return address(new COURightsV1(admin_));
    }
}
