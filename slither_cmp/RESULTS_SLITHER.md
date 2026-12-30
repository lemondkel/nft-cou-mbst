# Slither 비교: 주입 결함 10개 검출 (V1·V2)

- 실행: 2026-11-13, Slither 0.11.6 (crytic-compile 0.4.2), solc 0.8.30 (solc-select), evm cancun, optimizer 200
  (논문 본 실행과 같은 컴파일러 설정), OpenZeppelin 5.6.1 (coubench/node_modules)
- 대상: `coubench/src` 의 사본(`src_copy/`). 원본과 SHA-256 전부 같음(`src_hashes_original.txt` = `src_hashes_copy.txt`). coubench/src·results 는 수정하지 않음
- 탐지기: 기본 전체 102개, OpenZeppelin 경로 결과는 제외(`--filter-paths node_modules`)
- 명령:
  ```
  slither src_copy/COURightsV1.sol --solc-remaps "@openzeppelin/contracts/=<coubench>/node_modules/@openzeppelin/contracts/" \
    --solc-args "--evm-version cancun --optimize --optimize-runs 200" --filter-paths node_modules --json slither_V1.json
  (V2 도 같은 옵션)
  ```
- 원시 결과: `slither_V1.json`·`slither_V1.txt`, `slither_V2.json`·`slither_V2.txt`

## 표 1. 주입 결함별 검출 비교 (V1)

| 결함 | 내용 (V1 주석) | 위협·OWASP | Slither 검출 | Slither 탐지기 | 정책 모델 테스트 검출 | 잡은 케이스 |
|---|---|---|---|---|---|---|
| D-01 | setUser 소유자 검사 누락 (누구나 이용권 부여) | T1·SC01 | ✗ | — | ✓ | M15·M17·M18·M19·M20·M49 |
| D-02 | setLicenseTerms 역할(C) 검사 누락 | T1·SC01 | ✗ | — | ✓ | M35·M36·M37·S07 |
| D-03 | revokeUser 를 tx.origin 으로 판정 | T2·SC01 | **✓** | tx-origin (Medium) | ✓ | B01 |
| D-04 | transferCopyright 를 tx.origin 으로 판정 | T2·SC01 | **✓** | tx-origin (Medium) | ✓ | B02 |
| D-05 | 토큰 이전 시 이용권 미소멸·이벤트 없음 (_update 미재정의) | T3·SC02 | ✗ | — | ✓ | S01·S02·S10·E03·E06 |
| D-06 | useContent 가 만료 시각을 보지 않음 | T3·SC02 | ✗ | — ※ | ✓ | S05·S06·S10 |
| D-07 | 이용권자의 재위임 허용 (delegateUser) | T4·SC02 | ✗ | — | ✓ | M23 |
| D-08 | setUser 입력 검증 누락 (0 주소·자기 자신·과거 만료) | T5·SC05 | ✗ | — | ✓ | V01~V04 |
| D-09 | 회수 시 UpdateUser 이벤트 누락 | T6·SC01 | ✗ | — | ✓ | E02·E06 |
| D-10 | 조건 변경 이벤트에 옛 조건 기록 | T6·SC01 | ✗ | — | ✓ | E04 |
| **합계** | | | **2 / 10** | | **10 / 10** | |

※ V1 의 timestamp 경고는 `userOf` 의 `block.timestamp < expires` 비교(올바른 코드)에 붙은 것이다. 만료를 **보지 않는** useContent(D-06)는 비교식이 없어 잡히지 않는다.

## 표 2. 버전별 Slither 경고 (OpenZeppelin 제외)

| 버전 | Medium 이상 | Low | Informational | 결함과 관련된 경고 |
|---|---|---|---|---|
| V1 (결함 10개) | 2 (tx-origin ×2) | 1 (timestamp: userOf) | 1 (naming: CREATOR_ROLE) | 2 → D-03·D-04 |
| V2 (보완) | 0 | 2 (timestamp: setUser 만료 입력 검증, _activeUser) | 1 (naming) | 0 |

- V2 의 timestamp 경고 2건은 정책상 의도한 만료 비교에 붙은 일반 경고이다(결함 아님).
- 같은 74건 기준 정책 모델 테스트: V1 27 실패(결함 10/10 검출), V2 0 실패. 케이스×버전 TP 26 · FP 1(S09) · FN 0.

## 해석 (원고용 요약)

- Slither 는 코드 패턴(tx.origin 인증)으로 드러나는 2개만 잡았다. 나머지 8개는 「누가 호출해야 하는가」(D-01·D-02·D-07), 「이전·만료 뒤 상태가 어때야 하는가」(D-05·D-06), 「입력·이벤트가 정책과 맞는가」(D-08·D-09·D-10)처럼 **정책 명세가 있어야 판단할 수 있는 결함**이다. 정적 분석기에는 이 명세가 없다.
- 즉 두 방법은 대체 관계가 아니라 보완 관계다. 정적 분석은 명세 없이 알려진 위험 패턴을 빠르게 걸러 주고, 정책 모델 기반 테스트는 역할·전이·이력 결함을 잡는다.
- 한계: 결함은 연구팀이 주입한 것이고, 정적 분석 도구는 Slither 하나만 비교했다. Mythril 같은 기호 실행 도구와 AChecker 는 비교하지 않았다.
