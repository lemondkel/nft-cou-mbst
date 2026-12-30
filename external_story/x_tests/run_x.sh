#!/usr/bin/env bash
# 외부 사례(X) 테스트 실행 스크립트.
# 사용: bash run_x.sh  (FORGE 환경변수로 forge 경로 지정 가능)
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$HERE/../story-v1.3.2"
FORGE="${FORGE:-/d/20261104_coubench/coubench/node_modules/@foundry-rs/forge-win32-amd64/bin/forge.exe}"
export FOUNDRY_TEST="../x_tests/test"
export FOUNDRY_OUT="../x_tests/out"
export FOUNDRY_CACHE_PATH="../x_tests/forge-cache"
export FOUNDRY_ALLOW_PATHS="[../x_tests]"
export FOUNDRY_GAS_REPORTS="[]"
# forge 의 재실행 기록 파일도 저장소 밖에 두도록 지정 (11/13 첫 실행 때는 지정하지 않아 저장소 cache/test-failures(git 무시 파일)가 덮어써짐)
export FOUNDRY_TEST_FAILURES_FILE="../x_tests/forge-cache/test-failures"
# 원본 UsersLib(저장소 test 폴더)를 고정 주소로 링크. XBaseTest.setUp 이 이 주소에 코드를 vm.etch 한다.
export FOUNDRY_LIBRARIES="[test/foundry/utils/Users.t.sol:UsersLib:0x000000000000000000000000000000000000A5B5]"
cd "$REPO"
"$FORGE" "$@"
