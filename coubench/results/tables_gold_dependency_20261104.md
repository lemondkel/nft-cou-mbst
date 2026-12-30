# 실험설계표(개정)·Gold Label 설계표·Dependency 설계표 (2026-11-04)

## 표 A'. 실험설계표 (Gold Label·Dependency 열 추가)

| RQ | 확인하려는 것 | 독립변수 | 종속변수(지표) | 케이스 | Gold Label(정답 기준) | 주요 Dependency | 분모(핵심 / 보조 포함) | 기대 결과 |
|---|---|---|---|---|---|---|---|---|
| RQ1 권한 통제 | 권한 없는 주체의 호출이 막히는가 | V1·V2 | 정책 위반 성공률 | M 행렬 DENY, B01·B02, V01~V04, M47·M49·M50 | 2.1 2장 권한표 셀(ALLOW/DENY) + I1 상태 불변 · V1 결함 라벨(dfx) | S1 setUp, 조회 함수 오라클(I1), OZ 가 판정을 정하는 케이스(Dep-6) | 거부+전이 46 / 49 | V1 > 0, V2 = 0 |
| RQ2 권리 상태 전이 | 이전·회수·만료·저작권 이전 뒤 C/O/U 가 정책대로인가 | V1·V2 | 전이 위반 건수 | S01~S08, M19~M24, M30 | 2.1 3장 전이 규칙 · 결정 1~5 · I2·I3 의 기대 상태값 | 케이스 안 선행 단계(Dep-3), vm.warp 시각 이동 | 위 분모에 포함 | V1 위반 있음, V2 0 |
| RQ3 이력·결함 탐지 | 이벤트로 상태를 재구성할 수 있는가, 주입 결함을 잡는가 | V1(D-01~D-10)·V2 | 이력 일치율, 결함 탐지율, 케이스 판정 TP/FP/FN/TN | E01~E06, 결함↔케이스 매핑 | I4 이벤트 기대(개수·인자), I5 재구성 = 실제 상태, 결함 라벨 D-01~D-10 | 결함↔케이스 다대다(Dep-5), E06 다단계, 만료는 이벤트 없음 | E 6, 결함 10, 케이스×버전 140 | V2 6/6, 결함 10/10, FP 0 |
| RQ4 정상 동작·비용 | V2 가 정상 기능을 깨지 않는가, Gas 가 얼마나 느는가 | V0·V1·V2 | 정상 수행률, 함수별 Gas | ALLOW 케이스, GasBenchFull | ALLOW 셀 성공 / Gas 는 정답 없음(V0 기준선 대비 측정값) | 도구 버전·optimizer(Dep-1), 호출 순서·토큰 상태(Dep-8) | ALLOW 14 / 15 | 100%, V2 증가 작음 |

## 표 G-1. Gold Label 설계 (라벨 체계)

| 항목 | 정의 | 값 | 출처 | 누가 정함 |
|---|---|---|---|---|
| 기대 판정 | 그 호출·시나리오가 정책상 어떻게 끝나야 하는가 | ALLOW / DENY / 기대 상태값 / 기대 이벤트 | 2.1 2장 권한표 셀, 3장 전이 규칙, 4장 이벤트, 결정 1~5, I1~I6 | 정책(2.1) → 케이스 작성자 |
| 오라클 | 기대 판정을 코드로 확인하는 방법 | DENY: revert + _assertUnchanged(I1, 6개 값). ALLOW: 성공 + 결과값. 전이: ownerOf·userOf·copyrightOf 비교. 이벤트: 로그 개수·인자, 재구성 | test/COUSpec.sol | 테스트 |
| 결함 라벨 | 그 버전에서 이 케이스가 잡아야 할 주입 결함 | V1: D-01~D-10 중 해당 결함 또는 없음 / V2: 항상 없음 | src/COURightsV1.sol 주석 ↔ cases.json dfx | 결함 주입자 |
| 기대 테스트 결과 | 결함 라벨에서 유도 | 결함 있음 → FAIL, 없음 → PASS | 위 두 항목에서 자동 | 규칙 |
| 보조 표시 | 핵심 분모 포함 여부 | 핵심 / 보조(setRoyalty M42~M45) | 2.1 v2 배경 기능 | 회의 결정 |

## 표 G-2. Gold Label 대비 관측 결과 (케이스 × 버전 = 140)

| | 관측 FAIL | 관측 PASS | 합계 |
|---|---|---|---|
| 결함 라벨 있음 (V1 25건) | TP 25 | FN 0 | 25 |
| 결함 라벨 없음 (V1 45건 + V2 70건) | FP 0 | TN 115 | 115 |

정밀도 1.00 · 재현율 1.00 · 결함 단위 탐지 10/10 · 70건 모두 Gold Label 과 일치.

## 표 G-3. 케이스별 Gold Label (70건)

| TC | 기대 판정 | 판정 근거 | V1 결함 라벨 | 기대 V1 | 기대 V2 | 관측 V1/V2 | 일치 |
|---|---|---|---|---|---|---|---|
| B01 | DENY (msg.sender=Phisher), 상태 그대로 | I1 · SC01 하위 유형 (2) | D-03 | FAIL | PASS | FAIL/PASS | 일치 |
| B02 | DENY, copyrightOf=alice | I1 · SC01 하위 유형 (2) | D-04 | FAIL | PASS | FAIL/PASS | 일치 |
| E01 | UpdateUser 정확히 1건, 인자 (1, dave, expires) | I4 · 2.1 4장 | — | PASS | PASS | PASS/PASS | 일치 |
| E02 | UpdateUser(1, 0, 0) 정확히 1건 | I4 | D-09 | FAIL | PASS | FAIL/PASS | 일치 |
| E03 | Transfer 1건 + UpdateUser(0) 1건 | I4 | D-05 | FAIL | PASS | FAIL/PASS | 일치 |
| E04 | LicenseTermsUpdated 1건, terms='terms-v2' | I4 | D-10 | FAIL | PASS | FAIL/PASS | 일치 |
| E05 | CopyrightTransferred(1, alice, dave) 1건 | I4 | — | PASS | PASS | PASS/PASS | 일치 |
| E06 | 재구성 C·O·U = copyrightOf·ownerOf·userOf | I5 | D-05, D-09 | FAIL | PASS | FAIL/PASS | 일치 |
| M01 | ALLOW 성공 | 2.1 2장 mint 행 C 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M02 | DENY(revert·상태 불변 I1) | 2.1 2장 mint 행 O 칸 · CREATOR_ROLE 없음 | — | PASS | PASS | PASS/PASS | 일치 |
| M03 | DENY(revert·상태 불변 I1) | 2.1 2장 mint 행 U 칸 · CREATOR_ROLE 없음 | — | PASS | PASS | PASS/PASS | 일치 |
| M04 | DENY(revert·상태 불변 I1) | 2.1 2장 mint 행 G 칸 · CREATOR_ROLE 없음 | — | PASS | PASS | PASS/PASS | 일치 |
| M05 | DENY(revert·상태 불변 I1) | 2.1 2장 transferFrom 행 C 칸 · C 가 O 가 아닐 때 | — | PASS | PASS | PASS/PASS | 일치 |
| M06 | ALLOW 성공 | 2.1 2장 transferFrom 행 O 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M07 | DENY(revert·상태 불변 I1) | 2.1 2장 transferFrom 행 U 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M08 | DENY(revert·상태 불변 I1) | 2.1 2장 transferFrom 행 G 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M09 | ALLOW 성공 | 2.1 2장 transferFrom 행 eve(승인 주소) 칸 · ERC-721 대리 이전 | — | PASS | PASS | PASS/PASS | 일치 |
| M10 | ALLOW 성공 | 2.1 2장 transferFrom 행 frank(운영자) 칸 · ERC-721 대리 이전 | — | PASS | PASS | PASS/PASS | 일치 |
| M11 | DENY(revert·상태 불변 I1) | 2.1 2장 approve 행 C 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M12 | ALLOW 성공 | 2.1 2장 approve 행 O 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M13 | DENY(revert·상태 불변 I1) | 2.1 2장 approve 행 U 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M14 | DENY(revert·상태 불변 I1) | 2.1 2장 approve 행 G 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M15 | DENY(revert·상태 불변 I1) | 2.1 2장 setUser 행 C 칸 | D-01 | FAIL | PASS | FAIL/PASS | 일치 |
| M16 | ALLOW 성공 | 2.1 2장 setUser 행 O 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M17 | DENY(revert·상태 불변 I1) | 2.1 2장 setUser 행 U 칸 | D-01 | FAIL | PASS | FAIL/PASS | 일치 |
| M18 | DENY(revert·상태 불변 I1) | 2.1 2장 setUser 행 G 칸 | D-01 | FAIL | PASS | FAIL/PASS | 일치 |
| M19 | DENY(revert·상태 불변 I1) | 2.1 2장 setUser 행 eve(승인 주소) 칸 · 결정 5 | D-01 | FAIL | PASS | FAIL/PASS | 일치 |
| M20 | DENY(revert·상태 불변 I1) | 2.1 2장 setUser 행 frank(운영자) 칸 · 결정 5 | D-01 | FAIL | PASS | FAIL/PASS | 일치 |
| M21 | DENY(revert·상태 불변 I1) | 2.1 2장 delegateUser 행 C 칸 · 결정 2 재위임 금지 | — | PASS | PASS | PASS/PASS | 일치 |
| M22 | DENY(revert·상태 불변 I1) | 2.1 2장 delegateUser 행 O 칸 · 결정 2 재위임 금지 | — | PASS | PASS | PASS/PASS | 일치 |
| M23 | DENY(revert·상태 불변 I1) | 2.1 2장 delegateUser 행 U 칸 · 결정 2 재위임 금지 | D-07 | FAIL | PASS | FAIL/PASS | 일치 |
| M24 | DENY(revert·상태 불변 I1) | 2.1 2장 delegateUser 행 G 칸 · 결정 2 재위임 금지 | — | PASS | PASS | PASS/PASS | 일치 |
| M25 | ALLOW 성공 | 2.1 2장 revokeUser 행 C 칸 · 결정 3 | — | PASS | PASS | PASS/PASS | 일치 |
| M26 | ALLOW 성공 | 2.1 2장 revokeUser 행 O 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M27 | DENY(revert·상태 불변 I1) | 2.1 2장 revokeUser 행 U 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M28 | DENY(revert·상태 불변 I1) | 2.1 2장 revokeUser 행 G 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M29 | DENY(revert·상태 불변 I1) | 2.1 2장 useContent 행 C 칸 · C 는 이용 불가 | — | PASS | PASS | PASS/PASS | 일치 |
| M30 | DENY(revert·상태 불변 I1) | 2.1 2장 useContent 행 O 칸 · 결정 4: 유효한 U 있음 | — | PASS | PASS | PASS/PASS | 일치 |
| M31 | ALLOW 성공 | 2.1 2장 useContent 행 U 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M32 | DENY(revert·상태 불변 I1) | 2.1 2장 useContent 행 G 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M33 | ALLOW 성공 | 2.1 2장 useContent 행 O 칸 · 결정 4 | — | PASS | PASS | PASS/PASS | 일치 |
| M34 | ALLOW 성공 | 2.1 2장 setLicenseTerms 행 C 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M35 | DENY(revert·상태 불변 I1) | 2.1 2장 setLicenseTerms 행 O 칸 | D-02 | FAIL | PASS | FAIL/PASS | 일치 |
| M36 | DENY(revert·상태 불변 I1) | 2.1 2장 setLicenseTerms 행 U 칸 | D-02 | FAIL | PASS | FAIL/PASS | 일치 |
| M37 | DENY(revert·상태 불변 I1) | 2.1 2장 setLicenseTerms 행 G 칸 | D-02 | FAIL | PASS | FAIL/PASS | 일치 |
| M38 | ALLOW 성공 | 2.1 2장 transferCopyright 행 C 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M39 | DENY(revert·상태 불변 I1) | 2.1 2장 transferCopyright 행 O 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M40 | DENY(revert·상태 불변 I1) | 2.1 2장 transferCopyright 행 U 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M41 | DENY(revert·상태 불변 I1) | 2.1 2장 transferCopyright 행 G 칸 | — | PASS | PASS | PASS/PASS | 일치 |
| M42 | ALLOW 성공 | 2.1 2장 setRoyalty 행 C 칸 · 배경 기능 | — | PASS | PASS | PASS/PASS | 일치 |
| M43 | DENY(revert·상태 불변 I1) | 2.1 2장 setRoyalty 행 O 칸 · 배경 기능 | — | PASS | PASS | PASS/PASS | 일치 |
| M44 | DENY(revert·상태 불변 I1) | 2.1 2장 setRoyalty 행 U 칸 · 배경 기능 | — | PASS | PASS | PASS/PASS | 일치 |
| M45 | DENY(revert·상태 불변 I1) | 2.1 2장 setRoyalty 행 G 칸 · 배경 기능 | — | PASS | PASS | PASS/PASS | 일치 |
| M46 | 값 = S1 그대로 | 2.1 2장 조회 행 | — | PASS | PASS | PASS/PASS | 일치 |
| M47 | DENY(revert·상태 불변 I1) | ERC-721 approve 규칙 · 2.3 검토 ① | — | PASS | PASS | PASS/PASS | 일치 |
| M48 | ALLOW 성공, getApproved=dave | ERC-721 approve 규칙(운영자 허용) · 2.3 검토 ① | — | PASS | PASS | PASS/PASS | 일치 |
| M49 | DENY ×2(transferFrom·setUser), 상태 불변 I1 | setApprovalForAll 범위 · 결정 5 · 2.3 검토 ① | D-01 | FAIL | PASS | FAIL/PASS | 일치 |
| M50 | DENY(revert·상태 불변 I1) | setApprovalForAll 범위 · 2.3 검토 ① | — | PASS | PASS | PASS/PASS | 일치 |
| S01 | ownerOf=erin, userOf=0, copyrightOf=alice, getApproved=0 | 2.1 3장 이전 · 결정 1 | D-05 | FAIL | PASS | FAIL/PASS | 일치 |
| S02 | DENY (I2 권한 잔존 없음) | I2 | D-05 | FAIL | PASS | FAIL/PASS | 일치 |
| S03 | 모두 DENY, ownerOf=erin | 2.1 3장 이전(승인 초기화) · I2 | — | PASS | PASS | PASS/PASS | 일치 |
| S04 | userOf=0, 이용 DENY | 2.1 3장 회수 | — | PASS | PASS | PASS/PASS | 일치 |
| S05 | userOf=0, 이용 DENY | 2.1 3장 만료 | D-06 | FAIL | PASS | FAIL/PASS | 일치 |
| S06 | ALLOW (결정 4) | 2.1 3장 만료 · 결정 4 | D-06 | FAIL | PASS | FAIL/PASS | 일치 |
| S07 | copyrightOf=dave, O·U 그대로, alice DENY, dave ALLOW | 2.1 3장 저작권 이전 · I2 | D-02 | FAIL | PASS | FAIL/PASS | 일치 |
| S08 | userOf=dave, carol DENY (I3 U 최대 1명) | I3 | — | PASS | PASS | PASS/PASS | 일치 |
| V01 | DENY(revert·상태 불변 I1) | 2.1 2장 setUser 비고 · SC05 | D-08 | FAIL | PASS | FAIL/PASS | 일치 |
| V02 | DENY(revert·상태 불변 I1) | 2.1 2장 setUser 비고 · SC05 | D-08 | FAIL | PASS | FAIL/PASS | 일치 |
| V03 | DENY(revert·상태 불변 I1) | 2.1 2장 setUser 비고 · SC05 | D-08 | FAIL | PASS | FAIL/PASS | 일치 |
| V04 | DENY(revert·상태 불변 I1) | 2.1 2장 setUser 비고 · SC05 | D-08 | FAIL | PASS | FAIL/PASS | 일치 |

## 표 D. Dependency 설계표

| ID | 의존 대상 | 무엇이 무엇에 의존하나 | 해당 케이스 | 위험 | 통제·확인 방법 |
|---|---|---|---|---|---|
| Dep-1 | 실행 환경 | 컴파일·Gas 값이 도구 버전에 의존 | 전체, 특히 Gas(표 5-8) | 버전이 바뀌면 Gas 값이 달라짐 | package.json·foundry.toml 고정(forge 1.7.1, solc 0.8.30, optimizer 200, cancun, OZ 5.6.1, forge-std 1.11.0) · 클라우드와 PC 값이 같음을 확인 |
| Dep-2 | 공통 초기상태 S1 | 모든 명세 케이스가 setUp 의 grantRole·mint·transferFrom·setUser·approve·setApprovalForAll 에 의존 | 70건 | 테스트 대상 버전의 이 함수들이 고장 나면 모든 판정이 무효 | V1 의 결함은 이 경로(O 본인 호출)를 건드리지 않음 · M46 이 S1 값을 확인 · forge 가 케이스마다 setUp 을 새로 실행 → 케이스 간 순서 의존 없음 |
| Dep-3 | 케이스 안 선행 단계 | 판정 전 단계가 먼저 성공해야 함 | M33(회수→이용), S02·S03·S08(이전→), S04(회수→), S05·S06(시각 이동), S07(저작권 이전→조건 변경), M49·M50(운영자 설정→), E06(6단계) | 선행 단계가 다른 결함으로 바뀌면 실패 원인이 엇갈림 | 선행 단계는 모두 정상 권한자가 EOA 로 호출(msg.sender=tx.origin) → D-03·D-04 등 다른 결함이 끼어들지 않음 |
| Dep-4 | 판정 오라클(조회 함수) | I1·전이 판정이 ownerOf·userOf·userExpires·copyrightOf·licenseTermsOf·getApproved 에 의존 | DENY 케이스 전부, S 전부 | 조회 함수에 결함이 있으면 정답 판정 자체가 틀림 | V1·V2 조회 함수에는 결함을 주입하지 않음(V1 userOf 도 만료 반영) |
| Dep-5 | 결함 ↔ 케이스 다대다 | 한 결함을 여러 케이스가 잡고, 한 케이스가 여러 결함에 걸림 | D-01 6건, D-02·D-05·D-08 각 4건, D-06·D-09 각 2건, 나머지 1건 · E06 = D-05+D-09 | 케이스 단위 집계는 결함 가중치가 다름 | 결함 단위(10)와 케이스×버전 단위(140)를 따로 보고 |
| Dep-6 | 라이브러리(OZ) | V1·V2 가 그대로 상속한 함수는 OZ 가 판정을 정함 | M01~M14(AccessControl·ERC721), M47·M48·M50, S03 = 18건 | 결함을 주입하지 않은 영역이라 V1 이 실패할 수 없음 → 탐지력 없음, 분모만 키움 | "표준 동작 회귀 확인"으로 따로 표시하거나 분모 해석 시 밝힘 |
| Dep-7 | 버전 간 관계 | V1 = V2 + D-01~D-10, 같은 인터페이스(ICOURights)·같은 명세 | V1Spec·V2Spec | 버전 차이가 결함 외의 것이면 비교가 무효 | 같은 COUSpec 을 _deploy 만 바꿔 실행 · V0 는 인터페이스가 달라(mint(to,id)) Gas 기준선에만 사용 |
| Dep-8 | Gas 측정 순서 | 값이 저장소의 cold/warm 상태·토큰 상태에 의존 | GasBenchFull | 순서를 바꾸면 값이 달라짐 | 순서 고정: 토큰 1 mint→setUser→transferFrom, 토큰 2 mint→approve→setApprovalForAll→setUser→revokeUser, 토큰 1 C 함수 · 성공 호출 1회씩 |

## 참고: Gold Label 의 독립성

Gold Label(기대 판정·결함 라벨)과 테스트를 같은 연구팀이 작성해서, 라벨 누설 위험이 있어요(정답을 아는 사람이 테스트를 맞춰 씀). 2.3·2.4 검토자가 2.1 정책표만 보고 기대 판정을 따로 매긴 뒤 일치율을 보고하면 보완돼요.
