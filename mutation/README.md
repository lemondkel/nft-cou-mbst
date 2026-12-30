# 권리관리 전용 변이 분석 (2026-11-14)

보완 구현 `COURightsV2.sol`을 규칙으로 한 군데씩 망가뜨린 사본(변이체)을 만들고, 확정 명세 74건이 그것을 검출하는지 잰 실험이다.
`coubench/src`와 `coubench/results`는 읽기만 했고 바꾸지 않았다. 변이체는 사본 프로젝트에서만 실행했다.

## 결과 한눈에

| 항목 | 값 |
|---|---|
| 생성한 변이체 | 73개 (연산자 11종) |
| 컴파일 불가 | 3개 (제외) |
| 유효 변이체 | 70개 |
| 74건이 검출 | 57개 → 변이 점수 81.4% (57/70) |
| 동치 변이체 | 1개 (M056) → 제외 시 82.6% (57/69) |
| 놓친 변이체 | 13개 (동치 1, 거부 사유만 다름 1, 검출 누락 11) |
| 보강 케이스 G01–G08 추가 뒤 | 68/69 = 98.6% |
| Slither 0.11.6 새 경고 | 70개 중 4개 (모두 tx-origin) |

자세한 표는 `SUMMARY.md`, 변이체별 결과는 `results_V2/mutant_results.csv`, 놓친 변이체의 분류 근거는 `survivor_analysis.csv`에 있다.

## 변이 연산자

| 기호 | 이름 | 규칙 | 대응하는 정책 요소 | V1 주입 결함 |
|---|---|---|---|---|
| AGD | 인가 가드 삭제 | 호출자를 검사하는 `if (...) revert` 또는 `onlyX(...)` 수식어를 지운다 | 권한 행렬 | D-01, D-02 |
| ASR | 인가 주체 치환 | `msg.sender`를 `tx.origin`으로, 또는 비교 대상(O·C·U)을 다른 권리 주체로 바꾼다 | 권한 행렬, 권한 우회 | D-03, D-04 |
| ACW | 인가 조건 약화·반전 | 인가 조건의 `&&`↔`||`, `!=`→`==` | 권한 행렬 | — |
| PRD | 금지 해제 | 조건 없는 `revert`(금지된 기능)를 지운다 | 재위임 금지 | D-07 |
| IVD | 입력·존재 검증 삭제 | 호출자와 무관한 검증 가드, 검증 조건의 일부, `_requireOwned`를 지운다 | 입력 검증 | D-08 |
| EBS | 만료 경계 이동 | `block.timestamp` 비교의 `<`↔`<=` | 만료 전이 | — |
| EXD | 만료 검사 삭제 | 만료 비교 없이 저장된 이용자를 그대로 돌려준다 | 만료 전이 | D-06 |
| RCD | 잔존 권한 정리 삭제·조건 변경 | `delete _users[...]`를 지우거나 정리 조건을 바꾼다 | 이전·회수 전이 | D-05 |
| SWD | 권리 상태 기록 삭제 | `_copyright`·`_terms`·`_users`에 쓰는 문장을 지운다 | 전이 결과 | — |
| HED | 이력 이벤트 삭제 | `emit` 문장을 지운다 | 이력 불변식 | D-09 |
| HEA | 이력 이벤트 인자 교체 | 이벤트 인자 두 개를 맞바꾸거나 새 값 대신 이전 값을 기록한다 | 이력 불변식 | D-10 |

V1에 손으로 넣은 결함 10개는 모두 이 중 8종으로 표현된다. ACW·EBS·SWD는 V1에 없던 유형이다.

## 판정 기준

- 검출(killed): 74건 중 하나라도 실패. `setUp`이 실패하면 전부 실패로 센다(M025–M027).
- 컴파일 불가(invalid): 집계에서 뺀다.
- 동치: 컴파일된 바이트코드가 원본과 같으면 자동으로 동치(이번에는 0개). 놓친 변이체는 손으로 읽어 분류했다.
- Slither: 원본 V2에 없던 (탐지기, 함수) 경고가 생기면 새 경고. 옵션은 `slither_cmp/RESULTS_SLITHER.md`와 같다.

## 재현

```bash
# 0) coubench 사본을 만든다(원본에서 돌리지 않는다)
cp -r ../coubench work && cd work && npm ci
git clone --depth 1 -b v1.11.0 https://github.com/foundry-rs/forge-std lib/forge-std && cd ..
# 1) 변이체 생성 (결정적: 같은 입력이면 같은 73개)
python3 rmmut.py ../coubench/src/COURightsV2.sol mutants_V2
# 2) 74건 실행
FORGE=forge SOLC=/path/to/solc-0.8.30 python3 run_mutants.py work src/COURightsV2.sol mutants_V2 V2Spec results_V2
# 3) Slither
SOLC=/path/to/solc-0.8.30 python3 run_slither.py ../coubench/src/COURightsV2.sol mutants_V2 work/node_modules results_V2
# 4) 보강 케이스(74건 + G01–G08)로 놓친 변이체만 다시
cp gap_tests/COUGapSpec.t.sol work/test/
ONLY="M001 M009 M010 M011 M017 M024 M050 M051 M053 M056 M058 M064 M065" \
  FORGE=forge SOLC=/path/to/solc-0.8.30 python3 run_mutants.py work src/COURightsV2.sol mutants_V2 V2Gap results_V2_gap
# 5) 요약
python3 summarize.py
```

환경: forge 1.7.1, solc 0.8.30(cancun, optimizer 200), OpenZeppelin 5.6.1, forge-std 1.11.0, Slither 0.11.6, 클라우드 Linux. 무작위 요소 없음.

## 한계

- 대상은 컨트랙트 하나(V2, 160줄)이고 1차 변이(한 곳만 변경)만 만들었다.
- 생성기는 `forge fmt` 양식(한 줄 한 문장)과 이 구현의 이름 규칙(`_users`, `_copyright`, `owner`, `active`)에 기대는 줄 단위 규칙이다. 다른 컨트랙트에 쓰려면 권리 주체 이름 목록을 바꿔야 한다.
- 연산자는 V1 결함 10개를 아는 같은 팀이 정했다. 결함 위치는 규칙이 정하지만 연산자 선택에는 팀의 판단이 들어 있다.
- 범용 Solidity 변이 도구(SuMo 등)의 연산자와 직접 비교하지 않았다. 개별 변환 일부는 범용 연산자와 겹칠 수 있다.
- 보강 케이스 G01–G08은 놓친 변이체를 본 뒤에 쓴 것이라 74건의 결과와 따로 보고한다. G08(없는 토큰 조회 거부)의 기대값은 구현 관례를 따른 것으로, 정책 문서 반영 여부는 공동저자 확인이 필요하다.
- 동치 분류(M056)와 "거부 사유만 다름"(M001) 판정은 한 사람이 코드를 읽어 내렸다.
