# NFT C·O·U 권리관리 스마트 컨트랙트 접근제어·권한 변경 이력 검증 (모델 기반 보안 테스팅)

논문 **「모델 기반 보안 테스팅을 이용한 NFT 권리관리 스마트 컨트랙트의 접근제어 및 권한 변경 이력 검증」**
(*Model-based security testing of access control and permission-change history in NFT rights-management smart contracts*)
의 실험 코드와 결과 산출물입니다. 저자: 이두종, 이가은, 이동기, 최승관(교신저자) — 서강대학교 가상융합전문대학원.
정보보호학회논문지 투고(심사 중).

> Experiment artifacts for a paper on verifying access control and permission-change history of
> copyright-related authority (C), token ownership (O) and usage rights (U) in NFT rights-management
> smart contracts, using model-based security testing with threats mapped to OWASP Smart Contract Top 10:2026 (SC01, SC02, SC05).

## 구성

| 폴더 | 내용 |
|---|---|
| [`coubench/`](coubench/) | V0 기준선·V1 결함 주입·V2 보완 구현, 정책 모델에서 도출한 74건 명세 테스트, 가스 측정, 만료 경계 비교 |
| [`slither_cmp/`](slither_cmp/) | 같은 V1·V2에 대한 Slither 0.11.6 결과(원시 JSON/텍스트, 결함별 대조표) |
| [`external_story/`](external_story/) | Story Protocol protocol-core-v1 v1.3.2에 적용한 외부 사례 18건(X01–X18), 사전 고정 기대값, 실행 기록 |
| [`mutation/`](mutation/) | 권리관리 전용 변이 연산자 11종, V2 변이체 70개(유효)와 74건의 검출 결과, 놓친 변이체 분류, 보강 케이스 G01–G08 |

원고 수치의 출처는 `coubench/results/run_20261104_1037/`(확정 실행본, `FINAL_FIGURES.md`, `MANIFEST.sha256`)와
`mutation/SUMMARY.md`입니다.

## 고정 환경

| 항목 | 값 |
|---|---|
| Solidity | 0.8.30, EVM cancun, optimizer on (runs 200) |
| Foundry | forge 1.7.1, forge-std 1.11.0 |
| OpenZeppelin Contracts | 5.6.1 |
| 무작위성 | 없음(퍼징 미사용, 결정적 실행) |
| 외부 사례 | storyprotocol/protocol-core-v1 태그 v1.3.2, 커밋 `51617212363d8c428538fc32e7a1156504faec4e`, solc 0.8.26 |
| 정적 분석 | Slither 0.11.6, crytic-compile 0.4.2 (`slither_cmp/pip_freeze.txt`) |

## 재현

### 1. 74건 명세 테스트와 가스 (`coubench/`)

```bash
cd coubench
npm ci                                   # forge 1.7.1, OpenZeppelin 5.6.1
git clone --depth 1 -b v1.11.0 https://github.com/foundry-rs/forge-std lib/forge-std
FORGE="npx --no-install forge" bash scripts/run_all.sh          # → results/case_results.csv
npx --no-install forge test --match-contract GasBenchFull --gas-report   # 함수별 가스 (값 − 21,000)
npx --no-install forge test --match-contract ExpiryBoundary -vv         # 만료 경계 비교
```

기대 결과: `cases=74 V1 FAIL=27 V2 FAIL=0`. 생성된 `results/case_results.csv`는
`results/run_20261104_1037/case_results.csv`와 행 순서를 무시하면 같아야 합니다.

Foundry가 solc를 내려받지 못하는 환경이면 [solc 0.8.30 정적 바이너리](https://github.com/ethereum/solidity/releases/tag/v0.8.30)를
받아 `SOLC=/path/to/solc bash scripts/run_all.sh` 또는 `forge test --use /path/to/solc`로 지정합니다.
Windows 설치 주의 사항은 [`coubench/README.md`](coubench/README.md)에 있습니다.

### 2. Slither 비교 (`slither_cmp/`)

`RESULTS_SLITHER.md`의 명령을 실행하되, `src_copy/`는 `coubench/src/`와 SHA-256이 같은 사본이므로
(`src_hashes_original.txt` = `src_hashes_copy.txt`) `../coubench/src/`를 대상으로 지정하면 됩니다.

### 3. 외부 사례 18건 (`external_story/`)

```bash
cd external_story
git clone https://github.com/storyprotocol/protocol-core-v1 story-v1.3.2
cd story-v1.3.2 && git checkout 51617212363d8c428538fc32e7a1156504faec4e
yarn install --frozen-lockfile --ignore-scripts && git submodule update --init --recursive
cd ../x_tests
FORGE=forge bash run_x.sh test --match-contract XExternalCasesTest            # X01–X18
FORGE=forge bash run_x.sh test --match-test test_X11 --isolate                # X11(일시 권한)은 --isolate
```

`run_x.sh`는 저장소 파일을 수정하지 않고 test/out/cache 경로만 `x_tests/`로 돌립니다. 기본 `FORGE` 경로는
원 실행 PC의 경로이므로 `FORGE` 환경변수로 지정하세요. 기대값의 근거(A: 주석·문서, B: 코드에서만 읽힘)는
`policy/X_expected_behavior_v0.2.md`, 결과는 `results_x/RESULTS_X.md`에 있습니다.

### 4. 변이 분석 (`mutation/`)

변이체 생성(`rmmut.py`), 실행(`run_mutants.py`), Slither 비교(`run_slither.py`), 요약(`summarize.py`) 순서입니다.
대상 파일을 바꿔 가며 실행하므로 반드시 `coubench/`의 **사본**에서 돌립니다. 사용법과 연산자 정의는
[`mutation/README.md`](mutation/README.md), 결과는 [`mutation/SUMMARY.md`](mutation/SUMMARY.md)에 있습니다.
기대 결과: 유효 변이체 70개 중 57개 검출(81.4%), 보강 케이스 추가 뒤 68/69(98.6%, 동치 1개 제외).

## 교차 재현 기록

| 실행 | 환경 | 케이스 | 결과 |
|---|---|---|---|
| 2026-10-31 | 클라우드 Linux | 66건(사전) | 로컬 재실행과 판정 132개·가스 23개 일치 |
| 2026-11-04 10:37 | Windows 11, Ryzen 9 5950X | 74건 | **확정 실행본** (원고 수치) |
| 2026-11-14 | 클라우드 Linux, forge 1.7.1, solc 0.8.30 정적 바이너리 | 74건 | 판정 74/74 동일, `GasBenchFull` 가스 전 항목 원고와 동일 → [`coubench/results/reproduce_linux_20261114/`](coubench/results/reproduce_linux_20261114/) |

## 설계 출처와 범위

- 공동연구개발기관 (주)엠블럭은 C/O/U 세 권리를 나눈다는 **논리 설계(개념 수준)**만 제공했습니다. 연구팀의 정책 모델은 그 설계와 같지 않습니다.
- 다음은 모두 연구팀이 새로 정의하고 작성했습니다.
  - 정책 모델: 권한 행렬, 상태 전이 규칙, 불변식 I1–I6, 정책 1–5
  - 테스트 도출 절차와 74건 명세 테스트
  - V0–V2 구현, 결함 D-01–D-10
  - 이벤트 기반 상태 재구성 판정, 변이 연산자 11종
- V1의 결함 D-01–D-10은 실험을 위해 **의도적으로 넣은 것**입니다. V0–V2는 연구용 코드이며 배포·운영용으로 검토되지 않았습니다.
- 법적 저작권 귀속이나 이용허락의 법적 효력은 다루지 않습니다.

## 라이선스

- `coubench/`, `slither_cmp/`, `mutation/`, 이 README: [MIT](LICENSE)
- `external_story/x_tests/`의 Solidity 파일은 Story Protocol 테스트 코드를 일부 복사·수정한 것으로
  **Business Source License 1.1**(Story Protocol, Inc.)을 따릅니다. 원문: [`external_story/LICENSE-BUSL-1.1-StoryProtocol`](external_story/LICENSE-BUSL-1.1-StoryProtocol).
  비운영(non-production) 용도로만 사용할 수 있습니다. 자세한 내용은 [`external_story/NOTICE.md`](external_story/NOTICE.md).

## 인용

[`CITATION.cff`](CITATION.cff)를 참고하세요. 게재 정보가 확정되면 갱신합니다.

## 지원

본 연구는 과학기술정보통신부 및 정보통신기획평가원의 ‘메타버스 융합대학원’ 과제(RS-2022-00156318)와,
문화체육관광부 및 한국콘텐츠진흥원의 ‘메타버스에서 저작권 보호 및 이용 활성화 기술 개발’ 과제(RS-2023-00219237)의
지원을 받아 수행되었습니다.
