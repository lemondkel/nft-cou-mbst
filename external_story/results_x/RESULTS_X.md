# 외부 사례(X) 실행 결과 — X01~X18

- 대상: Story protocol-core-v1 **태그 v1.3.2 / 커밋 51617212363d8c428538fc32e7a1156504faec4e**
- 기대값: `policy/X_expected_behavior_v0.2.md` (실행 전 고정, 결과를 본 뒤 바꾸지 않음)
- 실행: 2026-11-13, forge 1.7.1 (실행 정보는 `RUN_INFO.md`)
- 판정 방식: 각 테스트는 「Story 기대값」을 단언한다. PASS = Story 기대값과 일치.
  「논문 정책 기준」 판정은 관측된 실제 동작을 v0.2 의 논문 기준 열과 비교한 것이다.

## 요약

| 항목 | 건수 |
|---|---|
| Story 기대값 일치 | **18 / 18** |
| Story 기대값 불일치 | 0 |
| 논문 정책 기준 충족 | 15 |
| 논문 정책 기준과 다름 | 3 (X08, X10, X16) |
| └ 설계 정책 차이 (결함 아님) | X08 (근거 B), X10 (근거 A) |
| └ 동작 기록 (근거 B, 결함 근거로 쓰지 않음) | X08, X16 |

## 케이스별 결과

| ID | 시나리오 (요약) | Story 기대값 | 실제 동작 | Story 일치 | 논문 정책 기준 | 논문 기준 판정 | 근거 | 실행 |
|---|---|---|---|---|---|---|---|---|
| X01 | G 가 attachLicenseTerms | 거부 | `AccessController__PermissionDenied(ip,G,LM,attach)` | 일치 | 거부 | 충족 | A | 기본 |
| X02 | O 가 attachLicenseTerms | 허용, 이벤트 1건 | 허용, `LicenseTermsAttached` 1건 | 일치 | 허용 | 충족 | A | 기본 |
| X03 | D(함수 ALLOW) 가 attach | 허용 | 허용, 조건 부착됨 | 일치 | 허용 | 충족 | A | 기본 |
| X04 | D(attach 만) 가 setLicensingConfig | 거부 | `PermissionDenied(ip,D,LM,setLicensingConfig)` | 일치 | 거부 | 충족 | A | 기본 |
| X05 | DENY 로 회수 뒤 D 호출 | 거부 | `PermissionDenied` | 일치 | 거부 | 충족 | A | 기본 |
| X06 | NFT 이전 뒤 옛 D 호출 | 거부 | `getPermission`=ABSTAIN, `PermissionDenied` | 일치 | 거부 | 충족 (동작 기록) | **B** | 기본 |
| X07 | NFT 이전 뒤 옛 O 호출 | 거부 | `PermissionDenied(ip,O,…)` | 일치 | 거부 | 충족 | A | 기본 |
| X08 | NFT 가 O 에게 돌아온 뒤 옛 D 호출 | 허용 (현재 동작 기록) | `getPermission`=ALLOW 로 복귀, D 의 attach 성공 | 일치 | 위반: 권한 잔존 | **다름 — 설계 정책 차이** (동작 기록) | **B** | 기본 |
| X09 | G 가 setPermission | 거부 | `AccessController__CallerIsNotIPAccountOrOwner` | 일치 | 거부 | 충족 | A/B | 기본 |
| X10 | D(전체 ALLOW) 가 IPAccount.execute 로 G 에 권한 부여 | 허용 (213행 주석) | `setPermission` 성공, `PermissionSet` 1건, G 의 attach 성공 | 일치 | 위반: 재위임 금지 | **다름 — 설계 정책 차이** | A | 기본 |
| X11 | 일시 권한이 다음 트랜잭션에 남는지 | 남지 않음 | 다음 호출에서 `getTransientPermission`=0, D 호출 `PermissionDenied` | 일치 | 남지 않음 | 충족 | A | **--isolate** |
| X12 | 이전 불가 토큰을 L(발행자 아님) 이 이전 | 거부 | `LicenseToken__NotTransferable` | 일치 | 거부 | 충족 | A/B | 기본 |
| X13 | 토큰 이전 뒤 옛 L 이 파생 등록 | 거부 | `CallerAndChildIPNotTokenOwner(tid,L,child,L2)` | 일치 | 거부 | 충족 | A | 기본 |
| X14 | disabled 조건에서 G 가 mint | 거부 | `LicensingModule__LicenseDisabled(ip,pil,terms)` | 일치 | 거부 | 충족 | A/B | 기본 |
| X15 | 공개 조건에서 G 가 mint | 허용 | 허용, 토큰 소유자 G | 일치 | 허용 | 충족 | A | 기본 |
| X16 | PermissionSet 이후 NFT 이전 — 이벤트 재구성 | 이전 시 AccessController 이벤트 없음 | 이전 중 AccessController 이벤트 0건, IP NFT `Transfer` 1건, `getPermission`=ABSTAIN | 일치 | 이력 불충분 | **다름 — 동작 기록** | **B** | 기본 |
| X17 | 이벤트 인자 = 저장 상태 | 일치 | attach·mint(3개) 이벤트 인자 모두 저장 상태와 같음 | 일치 | 일치 | 충족 | A | 기본 |
| X18 | revoked 토큰을 L 이 이전 (신규) | 거부 | 분쟁 태그 후 `isLicenseTokenRevoked`=true, `LicenseToken__RevokedLicense(tid)` | 일치 | 거부 (만료 U 대응) | 충족 | A/B | 기본 |

LM = LicensingModule, pil = PILicenseTemplate.

## X08 · X10 · X16 실제 동작

- **X08**: O→O2 로 IP NFT 를 넘기면 D 권한은 ABSTAIN(무효)이 된다(X06). O2→O 로 되돌리면 **재부여 없이** D 의 저장 권한이 ALLOW 로 다시 읽히고 D 가 `attachLicenseTerms` 를 실행할 수 있다. 원인: 권한 키 `keccak(owner, ipAccount, signer, to, func)` 에 현재 소유자가 들어가므로, 소유자가 같아지면 예전 키가 다시 맞는다. 저장값은 이전 때 지워지지 않는다.
- **X10**: D 가 `setAllPermissions` 로 전체 ALLOW 를 받으면, `IPAccount.execute(AccessController, setPermission(ip, G, …))` 로 제3자 G 에게 권한을 줄 수 있다. checkPermission 은 `to == AccessController` 인 호출을 모듈 등록 검사에서 빼고(213행 주석), 실제 `setPermission` 의 msg.sender 는 IPAccount 라서 허용된다. `PermissionSet` 이벤트의 `ipAccountOwner` 는 O 로 기록되며, D 가 실행했다는 정보는 이 이벤트에 없다(IPAccount `Executed` 이벤트에만 남음).
- **X16**: 소유권 이전 시 AccessController 는 아무 이벤트도 내지 않는다. `PermissionSet` 이벤트만으로 재구성하면 D 는 계속 ALLOW 로 보이지만, 실제 상태는 ABSTAIN 이다. D 의 유효성을 이벤트로 재구성하려면 IP NFT 의 `Transfer` 이벤트와 X08 처럼 소유자가 되돌아오는 경우까지 함께 따라가야 한다.

## 보조 기록 (판정에 쓰지 않음)

- X11 을 `--isolate` 없이 실행하면 FAIL: 같은 테스트 함수 안이 한 트랜잭션이라 일시 권한이 유지되고(`getTransientPermission`=1) D 의 호출이 성공한다. v0.2 6절의 판단(같은 함수 안은 한 트랜잭션)을 확인한 것이다. 로그: `run_x11_no_isolate_reference.log`.
- 18건 전체를 `--isolate` 로 다시 실행해도 18/18 PASS. 로그: `run_all_isolate_supplementary.log`.
