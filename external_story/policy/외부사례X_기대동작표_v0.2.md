# 외부 사례(X) 기대 동작 대응표 v0.2

- 대상: Story Protocol protocol-core-v1, 태그 v1.3.2, 커밋 51617212 (2025-04-07), 라이선스 BUSL-1.1(비상용 연구 목적 로컬 실행)
- 저장소: https://github.com/thedatafoundation/protocol-core-v1
- 작성: 2026-11-08 이두종(v0.1) → 2026-11-11 v0.2 (저자 내부 검토 의견 11/11 반영)
- 상태: 저자 내부 검토 후 「Story 기대값」 열을 고정하며, 결과를 본 뒤 바꾸지 않는다. 바꿔야 하면 사유와 함께 별도 행으로 남긴다.
- 명칭: 논문 V0~V2와 구분하기 위해 "V3" 대신 **"외부 사례(X)"** 로 부른다.

## v0.1 → v0.2 변경 사항

| # | 검토 의견 | 반영 |
|---|---|---|
| 1 | 위임 관리자(D)는 소유자가 부여하고 NFT 이전 시 효력을 잃으므로 C보다 운영자(Op)에 가까움 | 역할 대응을 "D ≈ Op(부분 대응)"로 수정 |
| 2 | 기대값이 "?"이면 고정 불가 | 「Story 기대값」과 「논문 정책 기준」 두 열로 분리, "?" 제거 |
| 3 | X08·X10 | Story 기대값 = 허용, 논문 정책 기준 = 위반. 결함이 아니라 설계 정책 차이로 보고 |
| 4 | X06·X08·X16 동작 기록 | 동의 → 근거 등급 B, 결함 근거로 쓰지 않음 |
| 5 | X11 Foundry 단일 트랜잭션 문제 | `forge test --isolate` 또는 호출을 별도 트랜잭션으로 분리해 검증 |
| 6 | X12 발행자 예외 | 전제 "L은 발행자(licensor IP)가 아님" 명시 |
| 7 | 무효화 토큰 이전 거부 추가 | X18 신설(만료 U 대응) |
| 8 | 판본 표기 | 태그 + 커밋 해시 병기 |

## 1. 역할 대응 (논문 C/O/U와 같지 않음)

| Story 역할 | 판별 | 논문 대응 | 차이 |
|---|---|---|---|
| IP 소유자(O) | IP NFT ownerOf = IPAccount owner() | O | 같음 |
| 위임 관리자(D) | AccessController.setPermission 으로 ALLOW 받은 signer | **Op(부분 대응)** | 소유자가 부여, 독립 이전 불가, 권한 키에 소유자 주소 포함 → 소유자 변경 시 효력 상실. 논문의 독립 관리 권한 C와는 다름 |
| 라이선스 토큰 보유자(L) | LicenseToken.ownerOf(tokenId) | U와 비슷 | ERC-721 토큰이라 조건에 따라 이전 가능. 시간 만료 대신 분쟁에 따른 무효(revoked) |
| 제3자(G) | 위 어느 것도 아님 | G | 같음 |

논문 C에 직접 대응하는 Story 역할은 없다(한계로 명시).

## 2. 근거 등급

- **A (문서·주석)**: NatSpec 주석이나 공식 문서에 의도가 적힘. 실패 시 "문서와 구현 불일치" 발견.
- **B (코드만)**: 의도 문장 없이 코드에서만 읽힘. 현재 동작 기록(characterization)으로만 보고, 결함 검출 근거로 쓰지 않음.

## 3. 케이스 (18건)

| ID | 시나리오 | Story 기대값 (고정 대상) | 논문 정책 기준 | 근거 | 대응 범주 |
|---|---|---|---|---|---|
| X01 | G가 남의 IP에 attachLicenseTerms | 거부 | 거부 | A: LicensingModule.sol 143행 "must be called by the IP owner or an authorized operator" | T1 무단 실행 |
| X02 | O가 자기 IP에 attachLicenseTerms | 허용, LicenseTermsAttached 1건 | 허용 | A: 같은 주석 | 정상 동작 |
| X03 | D(해당 함수만 ALLOW)가 attachLicenseTerms | 허용 | 허용 | A: AccessController.sol 130~132행(함수 단위 권한) | 정상 동작 |
| X04 | D(attachLicenseTerms만 ALLOW)가 setLicensingConfig | 거부 | 거부 | A: checkPermission 주석(함수→모듈→전체 ABSTAIN이면 거부) | T4 오부여 |
| X05 | O가 D 권한을 DENY로 바꾼 뒤 D가 호출 | 거부 | 거부 | A: "Specific function permission is DENY, revert" | T3 회수 |
| X06 | O가 IP NFT를 새 소유자에게 이전한 뒤 D가 호출 | 거부 (동작 기록) | 거부 | B: _encodePermission 키에 owner() 포함 | T3 이전 후 잔존 |
| X07 | 이전 뒤 옛 소유자가 attachLicenseTerms | 거부 | 거부 | A: owner 주석 | T3 이전 후 잔존 |
| X08 | NFT가 원래 소유자에게 되돌아온 뒤 옛 D가 호출 | **허용 (현재 동작 기록)** | **위반: 권한 잔존** | B | T3 잔존(저장값 부활) · 설계 정책 차이 |
| X09 | G가 남의 IP에 대해 setPermission | 거부 | 거부 | A/B: CallerIsNotIPAccountOrOwner | T1 무단 실행 |
| X10 | D(전체 ALLOW)가 IPAccount execute로 제3자에게 권한 부여 | **허용** | **위반: 재위임 금지** | A: AccessController.sol 213행 주석 "IP account can also modify its own Permissions" | T4 재위임 · 설계 정책 차이 |
| X11 | 일시 권한(transient)이 다음 트랜잭션에서 남는지 | 남지 않음 | 남지 않음 | A: setTransientPermission 주석. **검증 방법: `forge test --isolate` 또는 부여·사용 호출을 별도 트랜잭션으로 분리** (같은 테스트 함수 안에서는 한 트랜잭션이라 유지됨) | T3 만료 |
| X12 | 이전 불가 조건의 라이선스 토큰을 L이 이전 (**전제: L은 발행자 licensor IP가 아님**) | 거부 | 거부 | A/B: LicenseToken _update, NotTransferable. 발행자 이전은 예외로 허용됨 | T4 오부여 |
| X13 | 이전 가능 조건의 토큰을 이전한 뒤 옛 L이 파생 IP 등록에 사용 | 거부 | 거부 | A: CallerAndChildIPNotTokenOwner | T3 이전 후 잔존 |
| X14 | 라이선스 비활성(disabled) IP에 대해 G가 mintLicenseTokens | 거부 | 거부 | A/B: LicenseDisabled | T1 무단 실행 |
| X15 | 공개 조건(누구나 발행)에서 G가 mintLicenseTokens | 허용 | 허용 | A: PIL 공개 조건 설계 | 정상 동작 |
| X16 | 권한 이벤트로 D 유효성 재구성: PermissionSet 이후 NFT 이전 | 권한 이벤트만으로는 D 무효를 알 수 없음, Transfer 이벤트를 함께 봐야 함 (동작 기록) | 이력 불완전(E07과 같은 구조) | B | T6 이력 |
| X17 | attachLicenseTerms·mintLicenseTokens 이벤트 인자 = 저장 상태 | 일치 | 일치 | A: 이벤트 주석 | T6 이력 |
| **X18 (신규)** | 무효화(revoked)된 라이선스 토큰을 L이 이전 | 거부 (RevokedLicense) | 거부 (만료된 U와 대응) | A/B: LicenseToken RevokedLicense | T3 만료·무효 |

## 4. 보고 방식

- X08·X10: Story 기대값과 논문 정책 기준이 다른 **설계 정책 차이**로 보고. 결함으로 쓰지 않음.
- X06·X08·X16: 근거 B, **동작 기록**으로만 보고.
- 논문 V2 74건과 같은 표에 놓지 않고 5.6 외부 사례 절에 따로 둔다.

## 5. 검토 기록

| 날짜 | 이름 | 역할 | 내용 |
|---|---|---|---|
| 2026-11-11 | 저자 | 내부 검토 | 저장소 v1.3.2 태그에서 인용 주석·오류 위치 대조, 모두 일치. 의견 8건 → v0.2 반영 |
