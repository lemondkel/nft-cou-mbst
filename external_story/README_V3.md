# V3 외부 검증 작업 폴더 (2026-11-08 시작)

coubench/src, coubench/results 는 건드리지 않는다. V3 관련 파일은 모두 이 폴더 아래에 둔다.

## 고정한 논문 버전
- coubench/drafts/20261108_paper/frozen_v1_20261108/ (읽기 전용, MANIFEST.sha256)
- main.tex sha256 b7439561d07077a605fe719176734ed1f5bd33ca893a5bb1b7c9c286c8bf3ad8

## V3 후보 1: Story Protocol protocol-core-v1
- 저장소: https://github.com/storyprotocol/protocol-core-v1
- 고정 버전: 태그 v1.3.2, 커밋 51617212363d8c428538fc32e7a1156504faec4e (2025-04-07)
- 라이선스: BUSL-1.1 (비상용 사용 허용, Additional Use Grant 없음) → 연구용 로컬 테스트 가능, 배포·상용 사용 불가
- 컴파일러: solc 0.8.26, cancun, optimizer_runs 20000 (저장소 설정 그대로)
- 의존성: yarn 1.22.22 --frozen-lockfile --ignore-scripts, git submodule --recursive
- forge: coubench 와 같은 forge 1.7.1

## 진행 기록
- 11/8 빌드 성공(약 2분 30초). 저장소 자체 테스트 확인:
  AccessController.t.sol 41/41, LicensingModule.t.sol 95/95, LicenseToken.t.sol 9/9 통과
- 다음: 정책 대응표(Story 문서 기준 기대 동작) → 저자 내부 검토 → 테스트 10~20건
- 11/8 저장소 전체 테스트(forge 1.7.1): 실패 3건, 모두 test/foundry/invariants/IPAssetRegistry.t.sol 의 불변식 테스트(IPAssetRegistryInvariants, AllRegistered, SameChain). revert 데이터 없음. 나머지 스위트는 통과.
  V3 대상(AccessController, LicensingModule, LicenseToken)과는 별개. 원인(forge 버전 차이 추정)은 미확인.
- GitHub 저장소 상태(11/8 조회): archived=false, 마지막 push 2026-09-21

## 11/13 외부 사례(X) 실행
- 명칭 "V3" → "외부 사례(X)". 기대값 v0.2: policy/X_expected_behavior_v0.2.md (초안 V3_expected_behavior_draft.md 는 그대로 보존)
- **저자 내부 검토 후 기대값 고정, 그 뒤 실행.** 기준 사본: 클라우드 v0.2 (SHA-256 6ac99cfec4274e42bd77b42c723f75278b7549bafab1c51ed84e5ef55657af1e, 11/11). 로컬 파일은 같은 검토 사항을 옮겨 적은 것이라 해시가 다르다(a7a6ee8d…). 11/13 클라우드 사본(policy/외부사례X_기대동작표_v0.2.md) 해시 일치 확인, 18건 Story 기대값·논문 기준 모두 같음(results_x/cloud_vs_local_v0.2.md).
- 테스트: x_tests/ (저장소 밖 별도 폴더, run_x.sh 로 실행). X11 은 --isolate.
- 결과: results_x/RESULTS_X.md. Story 기대값 일치 18/18. 논문 기준과 다른 것 3건(X08·X10 = 설계 정책 차이, X08·X16 = 근거 B 동작 기록)
- 부수: 저장소의 git 무시 파일 cache/test-failures 를 forge 가 덮어썼다(RUN_INFO.md 참고).
