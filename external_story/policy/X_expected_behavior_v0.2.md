# 외부 사례(X) 기대 동작 대응표 v0.2

- 대상: Story Protocol protocol-core-v1, **태그 v1.3.2 / 커밋 51617212** (51617212363d8c428538fc32e7a1156504faec4e)
- 이전 판: `V3_expected_behavior_draft.md` (2026-11-08, 초안, 그대로 보존)
- v0.2 반영: 저자 내부 검토(2026-11-11) 반영 후 기대값 고정.
- 기대값 고정 시점: 2026-11-11 클라우드 사본 v0.2 (SHA-256 `6ac99cfec4274e42bd77b42c723f75278b7549bafab1c51ed84e5ef55657af1e`).
  이 로컬 파일은 같은 검토 사항을 2026-11-13 이 폴더에 옮겨 적은 것이다. 클라우드 사본과 바이트 단위로 같지 않으므로 해시가 다르다(로컬 해시는 `results_x/RUN_INFO.md` 에 기록).
  클라우드 사본과 내용 대조는 아직 하지 않았다.
- 원칙: 결과를 본 뒤 기대값을 바꾸지 않는다. 바꿔야 하면 사유와 함께 별도 행으로 남긴다.

## 0. 명칭

- 초안의 "V3" → **외부 사례(X)**. 케이스 ID X01~X18 은 그대로 쓴다.

## 1. 역할 대응 (논문 C/O/U 와 같지 않음)

| Story 역할 | 판별 | 논문 대응 | 차이 |
|---|---|---|---|
| IP 소유자(O) | IP NFT 의 `ownerOf` = IPAccount `owner()` | O | 같음 |
| 위임 관리자(D) | `AccessController.setPermission` 등으로 ALLOW 받은 signer | **Op (부분 대응)** | 소유자가 준 권한이라 독립 이전 불가. 권한 키에 소유자 주소가 들어 있어 소유자가 바뀌면 효력이 사라짐 |
| 라이선스 토큰 보유자(L) | `LicenseToken.ownerOf(tokenId)` | U 와 비슷 | ERC-721 토큰이라 조건에 따라 이전 가능. 시간 만료 대신 '분쟁에 따른 무효(revoked)'가 있음 |
| 제3자(G) | 위 어느 것도 아님 | G | 같음 |

**한계**: 논문의 C 에 직접 대응하는 역할이 Story 에는 없다. 따라서 C 에 관한 논문 정책은 이 외부 사례로 검증하지 않는다.

## 2. 근거 등급

- **A (문서·주석)**: NatSpec 주석이나 공식 문서에 의도가 적혀 있다. Story 기대값과 다르면 '문서와 구현이 다르다'는 발견이 된다.
- **B (코드만)**: 의도를 적은 문장이 없고 코드에서만 읽힌다. 이 경우 테스트는 **현재 동작 기록(characterization)**이며 결함 검출 근거로 쓰지 않는다. (X06·X08·X16)
- 초안의 "?" 등급은 없앴다. 해석이 갈리던 X08·X10 은 기대값을 아래 두 열로 나누어 정했다.

## 3. 기대값 두 열

- **Story 기대값**: 고정 대상 버전(v1.3.2)에서 기대하는 동작. 테스트는 이 열을 단언한다.
- **논문 정책 기준**: 논문의 C/O/U 정책으로 판정했을 때의 결론. Story 동작과 논문 기준이 다르면 **결함이 아니라 설계 정책 차이**로 보고한다.

## 4. 케이스 (18건)

| ID | 시나리오 | Story 기대값 | 논문 정책 기준 | 근거 | 대응 범주 |
|---|---|---|---|---|---|
| X01 | G 가 남의 IP 에 `attachLicenseTerms` | 거부 (`PermissionDenied`) | 거부 (무단 실행 금지) | A: LicensingModule.sol 143행 "must be called by the IP owner or an authorized operator" | T1 무단 실행 |
| X02 | O 가 자기 IP 에 `attachLicenseTerms` | 허용, `LicenseTermsAttached` 1건 | 허용 | A: 같은 주석 | 정상 동작 |
| X03 | D(해당 함수만 ALLOW) 가 `attachLicenseTerms` | 허용 | 허용 (위임 범위 안) | A: AccessController.sol 130~132행 주석(함수 단위 권한) | 정상 동작 |
| X04 | D(`attachLicenseTerms` 만 ALLOW) 가 `setLicensingConfig` | 거부 | 거부 (위임 범위 밖) | A: checkPermission 주석(함수 ABSTAIN→모듈 ABSTAIN→전체 ABSTAIN 이면 거부) | T4 오부여 |
| X05 | O 가 D 권한을 DENY 로 바꾼 뒤 D 가 호출 | 거부 | 거부 (회수 후 권한 없음) | A: "Specific function permission is DENY, revert" | T3 회수 |
| X06 | O 가 IP NFT 를 새 소유자에게 이전한 뒤 D 가 호출 | 거부 (동작 기록) | 거부 (이전 후 권한 소멸) | **B**: `_encodePermission` 키에 `owner()` 포함 | T3 이전 후 잔존 |
| X07 | 이전 뒤 옛 소유자가 `attachLicenseTerms` | 거부 | 거부 | A: owner 주석 | T3 이전 후 잔존 |
| X08 | NFT 가 원래 소유자에게 되돌아온 뒤 옛 D 가 호출 | **허용** (현재 동작 기록: 저장된 예전 권한이 다시 유효) | **위반: 권한 잔존** (이전으로 끊긴 위임이 재부여 없이 되살아남) | **B** | T3 잔존(저장값 부활) |
| X09 | G 가 남의 IP 에 대해 `setPermission` | 거부 (`CallerIsNotIPAccountOrOwner`) | 거부 | A/B: `CallerIsNotIPAccountOrOwner` | T1 무단 실행 |
| X10 | D(전체 ALLOW) 가 IPAccount `execute` 로 제3자에게 권한 부여 | **허용** (AccessController.sol 213행 주석 "The IP account can also modify its own Permissions settings.") | **위반: 재위임 금지** (Op 가 소유자 동의 없이 권한을 다시 나눠줌) | A | T4 재위임 |
| X11 | 일시 권한(transient) 이 다음 트랜잭션에서 남는지 | 남지 않음 (다음 트랜잭션에서 D 호출 거부) | 남지 않음 (만료) | A: setTransientPermission 주석 | T3 만료 |
| X12 | 이전 불가 조건의 라이선스 토큰을 L 이 이전. **전제: L 은 발행자(licensor IP) 가 아님** (발행자 IP 에서의 이전은 코드상 예외 허용) | 거부 (`NotTransferable`) | 거부 | A/B: LicenseToken `_update`, `NotTransferable` | T4 오부여 |
| X13 | 이전 가능 조건의 토큰을 이전한 뒤 옛 L 이 파생 IP 등록에 사용 | 거부 (`CallerAndChildIPNotTokenOwner`) | 거부 (이전 후 잔존 금지) | A: `CallerAndChildIPNotTokenOwner` | T3 이전 후 잔존 |
| X14 | 라이선스가 비활성(disabled) 인 IP 에 대해 G 가 `mintLicenseTokens` | 거부 (`LicenseDisabled`) | 거부 | A/B: `LicenseDisabled` | T1 |
| X15 | 공개 조건(누구나 발행) 에서 G 가 `mintLicenseTokens` | 허용 | 허용 (O 가 공개한 범위 안) | A: PIL 공개 조건 설계 | 정상 동작 |
| X16 | 권한 이벤트로 D 의 유효성 재구성: `PermissionSet` 이후 NFT 이전 | 이전 시 AccessController 이벤트 없음. 재구성 시 Transfer 이벤트를 함께 봐야 D 가 무효임을 알 수 있음 (동작 기록) | **이력 불충분** (권한 변화가 권한 이벤트로 남지 않음) | **B** | T6 이력(이벤트 없는 권한 변화) |
| X17 | `attachLicenseTerms`·`mintLicenseTokens` 이벤트 인자 = 저장 상태 | 일치 | 일치 | A: 이벤트 주석 | T6 이력 |
| X18 | **(신규)** 무효화(revoked) 된 라이선스 토큰을 L 이 이전 | 거부 (`RevokedLicense`) | 거부 (만료된 U 대응: 무효 권리의 이전 금지) | A/B: LicenseToken `_update`, `isLicenseTokenRevoked` | T3 만료(무효) |

## 5. 보고 방식

- 등급 B (X06·X08·X16) 는 결함 검출 근거로 쓰지 않고 **동작 기록으로만** 보고한다.
- X08·X10 은 Story 기대값(허용)과 논문 기준(위반)이 다르다. **결함이 아니라 설계 정책 차이**로 보고한다.

## 6. 실행 방법 관련 결정

- X11: 같은 테스트 함수 안의 호출은 기본적으로 한 트랜잭션이라 일시 권한이 유지된다. **`forge test --isolate`** (최상위 호출마다 별도 트랜잭션) 또는 호출 분리로 검증한다. 이번 실행은 `--isolate` 를 쓴다.
- X18: 분쟁 태그는 저장소 테스트의 mock 중재 정책(`MockArbitrationPolicy`, `BaseTest._disputeIp`) 으로 만든다. UMA 실연동은 하지 않는다.

## 7. 검토 상태

- 저자 내부 검토 후 기대값 고정(2026-11-11 검토 반영).
- 기대값을 v0.2 로 고정한 뒤 실행한다 (README_V3.md 에 같은 사실을 기록).
