# coubench: NFT C/O/U 권리관리 V0·V1·V2 (WBS 2.5)

작성 이두종, 2026-10-31 (11/6 갱신: 74건·확정 실행본). 설계 출처: 공동연구개발기관 (주)엠블럭은 C/O/U 세 권리를 나눈다는 논리 설계(개념 수준)만 제공했고, 연구팀의 정책 모델은 그 설계와 같지 않습니다. 정책 모델, 구현, 검사 순서, 이벤트 규칙, 테스트는 연구팀이 작성했습니다. (V2 소스의 설계 출처 주석은 가스 측정값을 유지하기 위해 초기 문구 그대로 둡니다.)

## 구성
| 파일 | 내용 |
|---|---|
| `src/V0Baseline.sol` | 기준선: OZ ERC721 + ERC-4907 참조 구현 그대로 (Gas 바닥선, 표현 가능 n/N) |
| `src/COURightsV1.sol` | 취약판: V2 와 같은 인터페이스에 결함 D-01~D-10 주입 |
| `src/COURightsV2.sol` | 보완판: 2.1 정책 5개·불변식 I1~I6 적용 |
| `src/interfaces/` | IERC4907, ICOURights |
| `test/COUSpec.sol` | 2.4 케이스 74개 (M 50 · S 11 · B 2 · V 4 · E 7) |
| `test/Specs.t.sol` | 같은 명세를 V1·V2 에 각각 실행 |
| `test/GasBench.t.sol` | V0·V2 mint·setUser·transferFrom Gas (snapshot) |
| `test/GasBenchFull.t.sol` | V0·V1·V2 전 함수 Gas (`--gas-report`) |
| `test/ExpiryBoundary.t.sol` | 만료 경계 비교: V0 는 expires ≥ now, V1·V2 는 now < expires |
| `scripts/run_all.sh` | 전체 실행 → `results/` |
| `results/cases.json` | 케이스 74건 메타데이터(정답 기준·위협·RQ·결함 라벨)와 확정 실행 판정 |
| `results/run_20261104_1037/` | **확정 실행본** (원고 수치의 출처, `FINAL_FIGURES.md`·`MANIFEST.sha256` 포함) |

## 케이스 변경 이력
- 10/31 66건 (사전 실행, 클라우드)
- 11/3 +4건 M47~M50: 승인 주소·운영자의 승인 범위 (2.3 검토 ①)
- 11/4 +4건 S09~S11·E07: 상태 전이 빈칸(만료 U 회수 거부, 만료 뒤 이전, 만료 직전 이용, 만료 후 재구성)
- 11/6 정책: revokeUser·useContent 의 승인 주소·운영자 칸 = DENY (V2 동작 그대로, 2.1 반영)
- 11/7 결함 라벨: S09(만료 U 회수 거부)의 V1 실패는 주입 결함 밖으로 두고 FP 1 로 보고한다(D-06 은 useContent 만).

## 확정 결과 (2026-11-04 10:37, 로컬 PC, 74건)
- V2 74/74 통과, V1 47 통과·27 실패 → 주입 결함 10/10 검출(실패 27 중 26 은 결함 연결, S09 1 건은 주입 결함 밖), V2 오탐 0
- 정책 위반율(거부+전이) V1 23/52 (44.2%, setRoyalty 제외 23/49), V2 0 · 정상 동작 둘 다 15/15 · 이력 일치 V1 3/7, V2 7/7
- 혼동행렬(케이스×버전 148): TP 26 · FP 1 · FN 0 · TN 121
- 기존 66건은 10/31 클라우드 사전 실행과 판정 132/132 일치, Gas 23개 값 일치
- 자세한 수치: `results/run_20261104_1037/FINAL_FIGURES.md`

## 사전 실행 결과 (2026-10-31, 클라우드, 66건)
- V2 66/66 통과, V1 24건 실패 → 주입 결함 10/10 탐지
- 정책 위반 성공률 V1 20/46, V2 0/46 · 정상 수행 둘 다 14/14 · 이력 일치 V1 2/6, V2 6/6
- Gas(V0→V2, snapshot 방식, 기본 21,000 제외): mint 49,966→99,099(+98.3%), setUser 26,394→26,361, transferFrom(U 있음) 34,109→34,154

## PC 에서 실행 (Windows: Git Bash 또는 WSL)
```
npm i                                        # forge 1.7.1, OZ 5.6.1
git clone --depth 1 -b v1.11.0 https://github.com/foundry-rs/forge-std lib/forge-std
npx --no-install forge --version             # 안 되면 node_modules/@foundry-rs/forge-*/bin/forge 직접
FORGE="npx --no-install forge" bash scripts/run_all.sh
npx --no-install forge test --match-contract GasBenchFull --gas-report   # 함수별 가스
```
Windows 에서 `npm i` 가 `'TARGET_TOOL'은(는) 내부 또는 외부 명령...` 으로 실패하면, forge 패키지의 설치 스크립트가 POSIX 문법이라 cmd 에서 돌지 않는 것이다. Git Bash 를 스크립트 셸로 지정해 다시 설치한다.
```
npm i --script-shell "C:\Program Files\Git\usr\bin\bash.exe"
```
Foundry 를 정식 설치(foundryup)했다면 `forge test` 만으로도 된다. solc 0.8.30 은 forge 가 자동으로 받는다.

`run_all.sh` 는 `results/` 바로 아래 파일을 덮어쓴다. 확정 실행본과 따로 두려면 `results/run_YYYYMMDD_HHMM/` 에 저장한다.
