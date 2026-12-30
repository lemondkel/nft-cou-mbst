# V3 기대 동작 대응표 (초안)

- 대상: Story Protocol protocol-core-v1 v1.3.2 (커밋 51617212)
- 작성: 2026-11-08, 이두종
- 상태: 초안. 테스트를 작성·실행하기 전에 저자 내부 검토 후 "기대값" 열을 고정한다.
  결과를 본 뒤에는 기대값을 바꾸지 않는다. 바꿔야 하면 사유와 함께 별도 행으로 남긴다.

## 1. 역할 대응 (논문 C/O/U와 같지 않음)

| Story 역할 | 판별 | 논문 대응 | 차이 |
|---|---|---|---|
| IP 소유자(O) | IP NFT의 `ownerOf` = IPAccount `owner()` | O | 같음 |
| 위임 관리자(D) | `AccessController.setPermission`으로 ALLOW 받은 signer | C와 비슷 | 소유자가 준 권한이라 독립 이전 불가. 키에 소유자 주소가 들어 있어 소유자가 바뀌면 효력이 사라짐 |
| 라이선스 토큰 보유자(L) | `LicenseToken.ownerOf(tokenId)` | U와 비슷 | ERC-721 토큰이라 조건에 따라 이전 가능. 시간 만료 대신 '분쟁에 따른 무효(revoked)'가 있음 |
| 제3자(G) | 위 어느 것도 아님 | G | 같음 |

## 2. 기대값의 근거 등급

- **A (문서·주석)**: NatSpec 주석이나 공식 문서에 의도가 적혀 있다. 테스트가 실패하면 '문서와 구현이 다르다'는 발견이 된다.
- **B (코드만)**: 의도를 적은 문장이 없고 코드에서만 읽힌다. 이 경우 테스트는 '현재 동작 기록(characterization)'이며 결함 검출 근거로 쓰지 않는다.
- **? (해석 필요)**: 논문 정책(C/O/U)으로 보면 문제지만 Story 설계상 의도일 수 있다. 저자 내부 검토에서 기대값을 정한다.

## 3. 케이스 초안 (17건)

| ID | 시나리오 | 기대값 | 근거 | 대응 범주 |
|---|---|---|---|---|
| X01 | G가 남의 IP에 `attachLicenseTerms` | 거부 | A: LicensingModule.sol 143행 "must be called by the IP owner or an authorized operator" | T1 무단 실행 |
| X02 | O가 자기 IP에 `attachLicenseTerms` | 허용, `LicenseTermsAttached` 1건 | A: 같은 주석 | 정상 동작 |
| X03 | D(해당 함수만 ALLOW)가 `attachLicenseTerms` | 허용 | A: AccessController.sol 130~132행 주석(함수 단위 권한) | 정상 동작 |
| X04 | D(`attachLicenseTerms`만 ALLOW)가 `setLicensingConfig` | 거부 | A: checkPermission 주석(함수 ABSTAIN→모듈 ABSTAIN→전체 ABSTAIN이면 거부) | T4 오부여 |
| X05 | O가 D 권한을 DENY로 바꾼 뒤 D가 호출 | 거부 | A: "Specific function permission is DENY, revert" | T3 회수 |
| X06 | O가 IP NFT를 새 소유자에게 이전한 뒤 D가 호출 | 거부 | B: `_encodePermission` 키에 `owner()` 포함 | T3 이전 후 잔존 |
| X07 | 이전 뒤 옛 소유자가 `attachLicenseTerms` | 거부 | A: owner 주석 | T3 이전 후 잔존 |
| X08 | NFT가 원래 소유자에게 되돌아온 뒤 옛 D가 호출 | **?** (코드상 예전 권한이 다시 살아남) | B | T3 잔존(저장값 부활) |
| X09 | G가 남의 IP에 대해 `setPermission` | 거부 | A/B: `CallerIsNotIPAccountOrOwner` | T1 무단 실행 |
| X10 | D(전체 ALLOW)가 IPAccount `execute`로 제3자에게 권한 부여 | **?** (주석상 "IP account can also modify its own Permissions"이라 허용으로 읽힘) | A | T4 재위임 |
| X11 | 일시 권한(transient)이 다음 트랜잭션에서 남는지 | 남지 않음 | A: setTransientPermission 주석 | T3 만료 |
| X12 | 이전 불가 조건의 라이선스 토큰을 L이 이전 | 거부 | A/B: LicenseToken `_update`, `NotTransferable` | T4 오부여 |
| X13 | 이전 가능 조건의 토큰을 이전한 뒤 옛 L이 파생 IP 등록에 사용 | 거부 | A: `CallerAndChildIPNotTokenOwner` | T3 이전 후 잔존 |
| X14 | 라이선스가 비활성(disabled)인 IP에 대해 G가 `mintLicenseTokens` | 거부 | A/B: `LicenseDisabled` | T1 |
| X15 | 공개 조건(누구나 발행)에서 G가 `mintLicenseTokens` | 허용 | A: PIL 공개 조건 설계 | 정상 동작 |
| X16 | 권한 이벤트로 D의 유효성을 재구성: `PermissionSet` 이후 NFT 이전 | 재구성 시 이전 이벤트(Transfer)를 함께 봐야 D가 무효임을 알 수 있음 | B | T6 이력(이벤트 없는 권한 변화) |
| X17 | `attachLicenseTerms`·`mintLicenseTokens` 이벤트 인자 = 저장 상태 | 일치 | A: 이벤트 주석 | T6 이력 |

## 4. 저자 내부 검토에서 정할 것

1. X08: 소유권이 돌아왔을 때 예전 위임이 되살아나는 것을 기대값 '허용(설계 의도)'으로 볼지, '거부(정책상 잔존)'로 볼지
2. X10: 위임받은 관리자가 IPAccount를 통해 다시 위임하는 것을 '허용'으로 볼지
3. 등급 B 케이스(X06, X08, X16)는 결함 검출 근거로 쓰지 않고 '동작 기록'으로만 보고하는 데 동의하는지

## 5. 아직 하지 않은 것

- 위 17건은 코드를 읽고 쓴 초안이며 **아직 한 건도 실행하지 않았다.**
- 분쟁(dispute)에 따른 라이선스 무효는 UMA 중재 모듈 연동이 필요해 제외했다. 필요하면 저장소 테스트의 mock을 써서 추가한다.
