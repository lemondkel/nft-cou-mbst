# 외부 사례(X) 실행 정보

## 대상과 도구

- 저장소: storyprotocol/protocol-core-v1, `../story-v1.3.2`
- 판본: 태그 **v1.3.2**, 커밋 **51617212363d8c428538fc32e7a1156504faec4e** (실행 뒤 `git rev-parse HEAD`·`git describe --tags` 로 다시 확인. 추적 파일 변경 없음)
- forge: 1.7.1 (Commit SHA 4072e48705af9d93e3c0f6e29e93b5e9a40caed8, `forge_version.txt`). 경로: `coubench/node_modules/@foundry-rs/forge-win32-amd64/bin/forge.exe`
- 컴파일러: solc 0.8.26, evm cancun, optimizer_runs 20000 (저장소 foundry.toml 그대로)
- 실행 일시: 2026-11-13 17:33~17:41 (KST), Windows 11, Git Bash

## 실행 명령

`x_tests/run_x.sh` 가 저장소를 root 로 두고 환경변수로 test·out·cache 경로만 `x_tests/` 로 돌린다. 저장소의 설정 파일은 수정하지 않는다.

```
cd v3_external/x_tests
bash run_x.sh test --match-contract XExternalCasesTest --no-match-test X11 -vv      # 본 실행 17건 → run_main.log
bash run_x.sh test --match-contract XExternalCasesTest --match-test X11 --isolate -vvv  # X11 → run_x11_isolate.log
# 보조 (판정에 쓰지 않음)
bash run_x.sh test --match-contract XExternalCasesTest --match-test X11 -vvv           # → run_x11_no_isolate_reference.log
bash run_x.sh test --match-contract XExternalCasesTest --isolate                       # → run_all_isolate_supplementary.log
```

## 기대값 고정 기록

- 기대값 기준: 클라우드 사본 v0.2 (2026-11-11 작성), SHA-256 `6ac99cfec4274e42bd77b42c723f75278b7549bafab1c51ed84e5ef55657af1e`. 11/13 17:43 사본이 `policy/외부사례X_기대동작표_v0.2.md` 로 들어와 해시 일치를 확인했고, 18건 기대값이 로컬 v0.2 와 모두 같음을 대조했다(`cloud_vs_local_v0.2.md`).
- 로컬 `policy/X_expected_behavior_v0.2.md` 는 같은 검토 사항(2026-11-11)을 2026-11-13 17:33 이전에 옮겨 적은 것이다. 해시 `a7a6ee8d…f4353` (클라우드 사본과 다름). 실행 전 해시는 `prerun_hashes.txt`, 실행 뒤 해시는 `SHA256SUMS_postrun.txt` 에 있고 두 값이 같다. 실행 중 기대값은 바뀌지 않았다.
- 저자 내부 검토 후 기대값 고정, 그 뒤 실행.
- 공개본 정리(2026-12-30): `policy/` 의 기대 동작표 3개는 작성자 표기와 검토 상태 문장만 정리했다. 그래서 이 파일들의 SHA-256은 기록해 둔 값(`prerun_hashes.txt`, `SHA256SUMS_postrun.txt`, `README_V3.md` 의 클라우드 사본 해시)과 다르다. 기대값 열과 판정은 바뀌지 않았다.

## 테스트 코드와 실행 환경에서 바꾼 것 (기대값·단언은 바꾸지 않음)

1. `XExternalCases.t.sol` 의 import 한 줄: 실행 전 해시(`e242…1a80`, prerun_hashes.txt)를 기록한 뒤 `BaseTest` import 를 `XBaseTest` 로 바꿨다. 단언과 시나리오는 그대로다. 이유는 아래 2번과 같다.
2. 테스트 폴더가 저장소 밖에 있으면 forge 가 저장소 test 폴더의 `UsersLib`(public 라이브러리) artifact 를 찾지 못해 링크에 실패한다. 그래서
   - `XBaseTest.sol` = 저장소 `BaseTest.t.sol` 사본. 바꾼 것은 import 경로, 계약 이름, 내부용 `XUsersLib`(같은 로직, internal), setUp 첫 줄에 원본 `UsersLib` 코드를 고정 주소(0x…A5B5)에 `vm.etch` 하는 부분뿐이다. 차이 전체는 `XBaseTest_vs_BaseTest.diff` 에 있다(줄 끝 CR 차이는 무시).
   - `run_x.sh` 에서 `FOUNDRY_LIBRARIES` 로 원본 `UsersLib` 를 같은 고정 주소에 링크했다(저장소 배포 스크립트 BroadcastManager 가 chainid 31337 에서 이 라이브러리를 호출함).
3. forge 가 출력하는 "Unable to resolve imports" 줄은 저장소 밖 파일의 경로 표시 문제다. 컴파일은 성공한다(`Compiler run successful`).

## 저장소에 생긴 부수 변경 (추적 파일 아님)

- 첫 실행들에서는 forge 의 재실행 기록 파일 위치를 지정하지 않았다. 그래서 저장소의 git 무시 파일 `story-v1.3.2/cache/test-failures` 가 덮어써졌다. 지금 내용은 X11 비-isolate 보조 실행의 실패 이름 한 줄이다. 이전 내용(11/8 전체 실행의 실패 기록으로 추정)은 복원할 수 없다. 그 뒤 `run_x.sh` 에 `FOUNDRY_TEST_FAILURES_FILE` 을 지정해 이제는 `x_tests/forge-cache/` 에 쓴다.
- `coubench/src`, `coubench/results` 는 건드리지 않았다(수정 시각 확인).
