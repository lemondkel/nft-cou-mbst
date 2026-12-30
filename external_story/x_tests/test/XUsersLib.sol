// SPDX-License-Identifier: BUSL-1.1
// 사본: story-v1.3.2/test/foundry/utils/Users.t.sol 의 UsersLib 와 같은 로직.
// 차이: 함수 가시성 public → internal (테스트 폴더가 저장소 밖에 있어 forge 의 외부 라이브러리 링크가 실패하므로).
pragma solidity 0.8.26;

import { Vm } from "forge-std/Vm.sol";
import { Users } from "test/foundry/utils/Users.t.sol";

library XUsersLib {
    function createUser(string memory name, Vm vm) internal returns (address payable user) {
        user = payable(address(uint160(uint256(keccak256(abi.encodePacked(name))))));
        vm.deal(user, 100 ether); // set balance to 100 ether
        vm.label(user, name);
        return user;
    }

    function createMockUsers(Vm vm) internal returns (Users memory) {
        return
            Users({
                admin: createUser("Admin", vm),
                alice: createUser("Alice", vm),
                bob: createUser("Bob", vm),
                carl: createUser("Carl", vm),
                dan: createUser("Dan", vm),
                eve: createUser("Eve", vm),
                relayer: createUser("Relayer", vm)
            });
    }
}
