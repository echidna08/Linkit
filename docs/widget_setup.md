# 홈 화면 위젯 설정 가이드

Flutter/네이티브 코드는 이미 준비되어 있다:
- 앱이 링크 변경 시 최근 5개를 앱 그룹 UserDefaults(`recentLinks`)에 기록하고 위젯 타임라인을 갱신한다 (AppDelegate `saveRecentLinks`)
- 위젯 구현체: `ios/LinkdropWidget/LinkdropWidget.swift`

Xcode에서 위젯 타깃을 만드는 것만 수동 작업이다 (약 5분):

## 1. Widget Extension 타깃 추가

1. `ios/Runner.xcworkspace` 를 Xcode로 연다
2. **File → New → Target… → Widget Extension** 선택
3. Product Name: `LinkdropWidget`
   - "Include Live Activity" / "Include Configuration App Intent" **체크 해제**
   - Embed in Application: **Runner**
4. Activate scheme 물으면 **Activate**

## 2. 생성된 템플릿 파일 교체

1. Xcode가 만든 `LinkdropWidget/LinkdropWidget.swift` (및 `LinkdropWidgetBundle.swift`가 있으면 그것도) 내용을 삭제하고,
   이 저장소의 `ios/LinkdropWidget/LinkdropWidget.swift` 내용으로 교체한다
   (`@main`이 두 군데면 빌드 오류 — Bundle 파일을 지우고 이 파일 하나만 남긴다)

## 3. App Group 연결

1. 프로젝트 설정 → **LinkdropWidget 타깃 → Signing & Capabilities**
2. **+ Capability → App Groups** 추가
3. `group.com.linkdrop.app` 체크 (Runner와 동일한 그룹)

## 4. 배포 타깃 확인

- LinkdropWidget 타깃의 iOS Deployment Target을 **17.0 이상**으로
  (`containerBackground` API 사용)

## 5. 빌드 & 확인

```bash
flutter run
```

1. 앱에서 링크를 하나 저장한다 (위젯 데이터 기록 트리거)
2. 홈 화면 길게 누르기 → **+** → Linkdrop 검색 → 위젯 추가
3. 최근 링크가 보이고, 탭하면 해당 URL이 열린다

## 문제 해결

- **위젯에 "저장된 링크가 없습니다"**: 앱에서 링크를 저장/삭제해 스냅샷 기록을 트리거했는지 확인. 앱 그룹 ID가 세 타깃(Runner/ShareExtension/LinkdropWidget) 모두 동일한지 확인
- **빌드 오류 `@main` 중복**: 템플릿의 WidgetBundle 파일이 남아 있음 — 삭제
- **위젯이 갱신 안 됨**: 위젯을 제거 후 다시 추가; 시뮬레이터는 타임라인 갱신이 느릴 수 있음
