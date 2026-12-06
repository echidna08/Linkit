# Linkit (Linkdrop)

다른 앱에서 공유받은 링크를 폴더별로 정리하는 로컬 우선 Flutter 앱.

## 실행 / 빌드

RevenueCat 키는 `--dart-define`으로 주입한다. 키 없이 빌드하면 앱은 정상 동작하지만 **인앱 결제가 비활성화**된다 (페이월에 "가격을 불러오지 못했습니다" 표시).

```bash
# 개발 실행 (시뮬레이터)
flutter run --dart-define=REVENUECAT_IOS_KEY=appl_xxx

# 무료 링크 제한 게이트 테스트 (기본 50 → 3으로 축소)
flutter run --dart-define=REVENUECAT_IOS_KEY=appl_xxx --dart-define=FREE_LINK_LIMIT=3

# 릴리즈 빌드
flutter build ipa \
  --dart-define=REVENUECAT_IOS_KEY=appl_xxx \
  --dart-define=SENTRY_DSN=https://xxx@sentry.io/xxx
```

### dart-define 목록

| 키 | 필수 | 설명 |
|---|---|---|
| `REVENUECAT_IOS_KEY` | 릴리즈 시 | RevenueCat public Apple API key (`appl_...`) |
| `REVENUECAT_ANDROID_KEY` | Android 릴리즈 시 | RevenueCat public Google API key |
| `SENTRY_DSN` | 권장 | Sentry 크래시 리포팅 DSN |
| `FREE_LINK_LIMIT` | 아니오 | 무료 티어 링크 저장 제한 (기본 50) |

## 구독 구성 (RevenueCat)

- Entitlement: **`pro`** (`PremiumService.entitlementId`와 일치해야 함)
- Offering `default`: `$rc_annual`(연간 구독 `linkdrop_pro_annual`) + `$rc_lifetime`(평생 이용권 `linkdrop_pro_lifetime`, 비소모성)
- 프리미엄 기능: 무제한 링크 저장(무료 50개), 다중 선택, 태그

## 릴리즈 체크리스트

- [ ] App Store Connect: 유료 앱 계약, 상품 2종 등록, App Privacy 설문
- [ ] RevenueCat: entitlement `pro`에 두 상품 연결, offering `default` 구성
- [ ] 법적 문서 호스팅(`docs/privacy.html`, `docs/terms.html`) 후 `AppConstants.privacyPolicyUrl/termsOfServiceUrl` 실제 URL로 교체
- [ ] `REVENUECAT_IOS_KEY` 넣고 빌드했는지 확인 (키 없으면 결제 silently 비활성)
- [ ] TestFlight 샌드박스에서 구매/복원/갱신/만료 테스트

## 구조

- `lib/data/` — Hive 모델·레포지토리, 서비스(공유 인텐트, 메타데이터, RevenueCat, 알림, 내보내기)
- `lib/presentation/` — Riverpod provider + 화면/위젯
- `ios/` — 네이티브 Share Extension 포함 (MethodChannel `app.linkdrop/share`, app group `group.com.linkdrop.app`)
