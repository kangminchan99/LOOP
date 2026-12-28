# Loop 공통 레이아웃 설계와 회귀 테스트

**목표:** 게시판에서 검색하고 스크롤한 뒤 창을 넓혀도, 하단 메뉴만 왼쪽으로 옮겨지고 사용자가 보던 글과 검색어는 남아 있어야 한다. 좁은 화면이나 큰 글씨에서는 입력·전송·취소 같은 필수 동작에 끝까지 접근할 수 있어야 한다.

이 문서는 현재 코드와 다음 구현 기준을 구분한다. 아래 설계와 테스트 목록은 구현·실기기 검증 결과가 아니다. 상태·권한은 [앱 아키텍처](../CLAUDE.md), 프레임·요청 측정은 [성능 가이드](APP_PERFORMANCE_GUIDE.md)를 따른다.

## 1. 새 화면을 만들 때 고르는 방법

| 필요한 동작 | 사용할 곳 | Loop 예시 |
| --- | --- | --- |
| 한 줄에 다 안 들어간다 | 해당 행의 `Flexible`·`Expanded`·`Wrap` | 댓글 작성자와 날짜는 줄을 바꿔도 삭제 버튼은 보인다. |
| 큰 화면에서 본문이 너무 길어진다 | [MaxWidthContainer](../lib/src/core/layout/max_width_container.dart) | 게시글·설정은 한 열로 유지하고 본문만 가운데 정렬한다. |
| 공간에 따라 구조가 달라진다 | [ResponsiveLayout](../lib/src/core/layout/responsive_layout.dart) 또는 해당 영역의 `LayoutBuilder` | [LoopAppShell](../lib/loop_app_shell.dart)의 하단 메뉴 ↔ 측면 메뉴 |
| 배경·영상·플랫폼 뷰가 화면을 채운다 | 바깥은 전체 폭, 조작부만 안전 영역과 폭 제한 적용 | 로그인 배경, 관리자 WebView |
| 제목·뒤로 가기·하단 액션을 배치한다 | [DefaultLayout](../lib/src/core/layout/default_layout.dart) | 페이지의 Scaffold와 AppBar. 모든 화면을 일괄 720으로 제한하지 않는다. |

단순히 여백이나 줄바꿈만 달라지는 화면은 모바일·태블릿용 페이지를 따로 만들지 않는다. 화면 폭을 저장하는 전역 Provider나 전체 UI를 비율로 확대·축소하는 패키지도 필요하지 않다.

## 2. 너비를 재는 곳과 전환 기준

단위는 **논리 픽셀**이다. 기기 이름, 실제 해상도, 가로·세로 방향 대신 앱에 주어진 공간을 사용한다. 태블릿에서도 분할 화면으로 폭이 500이면 하단 메뉴를 사용한다.

- 창 전체 크기가 필요하면 `MediaQuery.sizeOf(context)`, 부모가 자식에게 준 공간은 `LayoutBuilder`의 제약으로 판단한다. 셸은 메뉴를 배치하기 **전** 폭, 본문은 메뉴를 배치한 **후** 남은 폭을 본다. [Flutter 크기 판단 가이드](https://docs.flutter.dev/ui/adaptive-responsive/general)
- 예: 창이 600이고 레일과 구분선이 합쳐 81을 쓴다면 본문은 519다. 이때 양쪽 여백이 16씩이면 카드에 남는 폭은 487이다. 81은 계산 예시이지 고정할 레일 폭이 아니다.
- 가로 스크롤 안처럼 `maxWidth`가 무한대면 ‘넓은 화면’이 아니다. 유한한 폭을 가진 부모에서 판단하거나 먼저 제약을 지정한다. 짧은 가로 화면·키보드는 너비와 별개로 **가용 높이**를 확인한다.

### 현재 동작과 호환 기준

[현재 상수](../lib/src/core/layout/responsive_breakpoints.dart)와 실제 분기를 구분한다. 첫 리팩토링에서는 다음 동작을 유지한다.

| 셸에 주어진 폭 | 현재 ResponsiveLayout 선택 | LoopAppShell에 표시할 메뉴 |
| --- | --- | --- |
| 600 미만 | `mobile` | 하단 `NavigationBar` |
| 600 이상, 1200 미만 | `tablet`, 없으면 `mobile` | 측면 `NavigationRail` |
| 1200 이상 | `desktop`, 없으면 `tablet` → `mobile` 순 | 현재 별도 `desktop`이 없으므로 측면 메뉴 유지 |

- 현재 `mobile = 600`은 하단 메뉴의 **상한 경계**다. `tablet = 900`은 실제 분기에 쓰이지 않는다. 화면마다 숫자를 복사하지 말고 공통 판정 한 곳에서 사용한다. 이름 변경·미사용 상수 제거는 참조와 경계 테스트를 확인한 뒤 진행한다.
- 600은 메뉴 기준이지 모든 위젯의 기준이 아니다. [Android 창 크기 분류](https://developer.android.com/develop/ui/compose/layouts/adaptive/use-window-size-classes)의 840 등은 참고값이다. 2열은 목록·상세 각각의 최소 폭과 사이 간격이 **실제 본문 폭** 안에 들어가고 키보드·확대 글자에서도 조작할 수 있을 때만 검토한다. 1차 범위는 한 열이다.

### 본문 폭과 여백

[MaxWidthContainer](../lib/src/core/layout/max_width_container.dart)는 현재 `Align → ConstrainedBox → Padding` 순서다. 부모가 허용하는 범위에서 **좌우 여백을 포함한 바깥 폭**이 최대 720이다. 기본 여백 16씩을 빼면 안쪽은 최대 688이다.

| 화면 성격 | 1차 기준 | 적용 시 확인 |
| --- | --- | --- |
| 목록·글·설정·채팅 | 최대 720, 좌우 16 | 본문과 입력창·고정 하단 버튼의 좌우 기준선을 맞춘다. |
| 로그인·회원가입 | 폼 최대 480부터 검증 | 배경은 전체 폭. 앱 잠금의 기존 400 제한은 별도 유지한다. |
| 다이얼로그·하단 시트 | 부모의 남은 폭과 높이 안에서 배치 | 긴 내용은 스크롤하고 키보드가 열려도 닫기·확인을 누를 수 있게 한다. |

480은 Loop 제안값이고 720은 기존 기본값이다. 이미 목록이나 폼이 바깥 여백을 담당한다면 컨테이너에는 `padding: EdgeInsets.zero`를 주거나 안쪽의 중복 여백을 제거한다. 쿠폰·차단 목록의 기존 폭 제한을 교체할 때 특히 확인한다. 카드 내부 여백과 페이지 여백은 구분한다.

## 3. 메뉴가 바뀌어도 본문은 유지한다

현재 [셸](../lib/loop_app_shell.dart)은 600에서 `_MobileShell`과 `_RailShell`을 교체한다. 본문의 부모 구조가 달라지는 지점이므로 상태가 실제로 사라지는지 테스트로 먼저 확인한다. [라우터](../lib/src/core/router/router.dart)의 `StatefulShellRoute.indexedStack`만 보고 모든 위젯의 상태 보존을 단정하지 않는다.

**권장 구조** — 셸의 Scaffold와 본문 슬롯은 하나씩만 유지한다. 아래는 구조도이며 아직 구현한 코드가 아니다.

```text
LoopAppShell
└─ Scaffold
   ├─ body: Row
   │  ├─ 왼쪽 슬롯: 좁으면 빈 공간(폭 0), 넓으면 NavigationRail + 구분선
   │  └─ Expanded: 같은 navigationShell (홈·설정의 탭별 Navigator)
   └─ bottomNavigationBar: 좁으면 NavigationBar, 넓으면 null
```

1. [main.dart](../lib/main.dart)의 `MaterialApp.router`와 `AppLockGate`는 분기 바깥에 둔다. 루트 화면과 다이얼로그를 포함한 잠금 범위를 유지한다. 셸은 홈·설정에만 적용한다. 글 상세·글쓰기·채팅 등 루트 경로를 억지로 탭 안으로 옮기지 않는다.
2. 내비게이션 두 형태는 같은 메뉴 순서·번역·선택 인덱스·콜백을 쓴다. 현재 탭 재선택 시 기존 `goBranch` 동작을 유지한다. 크기 변화는 클릭이 아니므로 `goBranch`, `push`, `refresh`를 호출하지 않는다.
3. 본문은 같은 위치·타입·키로 한 번만 배치한다. 너비를 키로 사용하거나 동일한 Navigator를 두 트리에 동시에 넣지 않는다. 전체 셸을 교체하는 애니메이션 대신 메뉴 영역만 바꾼다. [Flutter 상태 유지 권장사항](https://docs.flutter.dev/ui/adaptive-responsive/best-practices)
4. 크기 변화만으로 Router, NavigatorKey, ProviderScope, 화면 컨트롤러, FocusNode, 녹음 세션 키를 재생성하지 않는다. 로그아웃·계정 전환·실제 화면 종료 때의 정리 규칙은 그대로 지킨다. 프로세스 종료 후 복원은 별도 범위다.

## 4. 잘림·입력 손실·중복 요청 방지

### 가려지는 영역과 글자

- AppBar가 처리하는 위쪽이나 하단 메뉴의 여백을 본문에 수동으로 또 더하지 않는다. `DefaultLayout`은 본문을 자동으로 보호하지 않는다. 배경과 별도로 가로 노치, 입력창, 하단 버튼 등 가려질 영역을 [SafeArea](https://docs.flutter.dev/ui/adaptive-responsive/safearea-mediaquery)로 보호한다.
- 키보드에 맞춰 [Scaffold가 본문을 줄이는 경우](https://api.flutter.dev/flutter/material/Scaffold/resizeToAvoidBottomInset.html) 그 높이를 다시 빼지 않는다. 직접 띄우는 시트 등 자동 처리가 없는 경우에만 `MediaQuery.viewInsetsOf(context).bottom`을 한 곳에서 반영한다. 가용 높이는 스크롤 바깥에서 측정한다.
- 사용자 글자 배율을 끄거나 화면 폭에 비례해 축소하지 않는다. `TextScaler`를 존중하고, 고정 높이보다 최소 높이와 줄바꿈을 우선한다. 목록 미리보기만 필요시 말줄임하고 오류·필수 동작은 전부 읽을 수 있게 한다. [비선형 글자 확대](https://docs.flutter.dev/release/breaking-changes/android-14-nonlinear-text-scaling-migration)
- 가로 모드처럼 높이가 낮은 화면에서는 레일의 마지막 목적지까지 접근 가능한지 본다. 세로 공간이 부족하면 설치 SDK의 [NavigationRail.scrollable](https://api.flutter.dev/flutter/material/NavigationRail/scrollable.html) 지원을 확인한다. 키보드 포커스 순서와 스크린리더 레이블도 테스트한다.
- 폴더블에서 힌지가 표시 영역을 가르면 [displayFeatures](https://api.flutter.dev/flutter/widgets/MediaQueryData/displayFeatures.html)를 확인한다. 단일 폼은 [한쪽 표시 영역](https://api.flutter.dev/flutter/widgets/DisplayFeatureSubScreen-class.html) 안에 두고 팝업은 누른 쪽에서 열리도록 한다. 분리된 영역을 더한 전체 폭으로 열 수를 결정하지 않는다.

### 스크롤과 수명

- 긴 목록은 하나의 지연 생성 목록 또는 sliver 구조를 쓴다. 무한 높이의 세로 스크롤 안에 `Expanded`를 직접 넣지 않는다. `TextField.expands: true`에는 유한한 높이가 필요하다. 줄 수 기반으로 바꿀 때는 `expands`도 해제한다.
- 동일 목록이면 기존 컨트롤러를 유지한다. 재생성이 불가피할 때만 목록별 `PageStorageKey`를 검토한다. 줄바꿈으로 행 높이가 달라지면 픽셀 오프셋보다 사용자가 읽던 항목 ID와 화면 안의 위치를 기준으로 확인한다. 일반 목록과 검색 결과의 위치를 섞지 않는다.
- [커서 목록](../lib/src/shared/presentation/widgets/cursor_paginated_list_view.dart)은 끝에서 200 이내로 스크롤할 때 추가 로드를 요청한다. 창이 커져 한 페이지가 화면을 못 채우면 스크롤 없이 다음 페이지에 접근할 수 있는지도 확인한다. 필요하면 명시적 ‘더 보기’ 또는 [크기 변경 알림](https://api.flutter.dev/flutter/widgets/ScrollMetricsNotification-class.html)을 활용한다. 자동 보충은 진행 중·끝·오류·같은 커서 반복에서 멈추고 횟수를 제한한다.
- `build`와 레이아웃 계산에서 API·저장·소켓 연결을 시작하지 않는다. 크기만 바뀌면 첫 페이지 재요청과 재구독은 0회가 목표다. 이미 예약된 검색, 끝에 도달한 목록의 정상 추가 로드, 실제 앱 복귀 갱신은 구분해 기록한다. [커서 요청 방어](../lib/src/shared/presentation/providers/cursor_pagination_notifier.dart)를 유지한다.

## 5. 구현 순서

각 단계는 별도로 검증하고 다음으로 넘어간다. 표의 범위는 첫 작업 대상이며 나머지 화면의 통과를 의미하지 않는다.

| 단계 | 먼저 확인할 코드 | 변경·검증 목표 |
| --- | --- | --- |
| 1. 기준선 테스트 | [셸](../lib/loop_app_shell.dart) · [기존 위젯 테스트](../test/features/settings/settings_widgets_test.dart) | 600 경계 왕복과 메뉴·본문 상태를 먼저 테스트한다. 실패하는 조건을 분리해 기록한다. |
| 2. 공통 구조 | [공통 레이아웃](../lib/src/core/layout) · [라우터](../lib/src/core/router/router.dart) | 전환 기준을 한곳에 두고 본문 슬롯을 유지한다. 기존 한 열 화면의 패딩·라우팅은 보존한다. |
| 3. 게시판 | [게시글 카드](../lib/src/features/post/presentation/widgets/post_card_widget.dart) · [댓글](../lib/src/features/comments/presentation/widgets/comment_item_widget.dart) | 긴 닉네임·날짜는 재배치하고 삭제 버튼 자리를 남긴다. 댓글이 많을 때는 스크롤 비용을 따로 측정한다. |
| 4. 입력 화면 | [글쓰기](../lib/src/features/post/presentation/pages/board_write_page.dart) · [수정](../lib/src/features/post/presentation/pages/board_edit_page.dart) · [로그인](../lib/src/features/auth/presentation/pages/login_page.dart) · [회원가입](../lib/src/features/auth/presentation/pages/sign_up_page.dart) | 글쓰기의 고정 높이 300과 등록 버튼 52를 재검토한다. 키보드·가로 화면에서 제목, 본문, 녹음·등록·인증 동작에 접근할 수 있어야 한다. |
| 5. 대화·보조 화면 | [채팅](../lib/src/features/chat/presentation/pages/chat_room_detail_page.dart) · [알림](../lib/src/features/notifications/presentation/pages/notifications_page.dart) · [출석](../lib/src/features/attendance/presentation/widgets/attendance_dialog_widget.dart) · [서버 상태](../lib/src/features/admin/presentation/pages/admin_server_status_page.dart) | 채팅 입력창과 목록 폭을 맞춘다. 말풍선은 부모 폭 안에서 제한하고, 짧은 화면에서 다이얼로그와 상태 카드를 끝까지 읽을 수 있게 한다. |

## 6. 검증 기준

**회귀 테스트 첫 사례:** 홈에서 검색 결과를 띄우고 목록 중간까지 내린다. 같은 앱에서 폭을 `599 → 600 → 599`로 바꾼다. 검색어, 선택한 탭, 보던 항목이 남고 내비게이션은 항상 한 종류만 보여야 한다. 설정 탭에서도 반복하고, 알림 → 상세 → 뒤로 가기 시 알림 목록으로 돌아오는지 확인한다.

| 시나리오 | 확인할 결과 |
| --- | --- |
| 320·360 폭, 한국어·영어, 기본·200% 글자 | 긴 이름·빈 목록·오류·로딩·버튼이 잘리지 않고 필수 동작을 누를 수 있다. |
| 599/600/601, 899/900/901, 1199/1200/1201 | 600에서만 셸 메뉴가 전환된다. 별도 `desktop`이 있는 공통 위젯은 1200에서 해당 분기를 택한다. |
| 800×360 가로, 1024×768 태블릿, 1440×900 큰 창 | 레일의 마지막 메뉴와 본문이 보인다. 최대 폭과 좌우 정렬이 유지되며 스크롤 끝까지 접근할 수 있다. |
| 키보드 열기·닫기, 멀티윈도우, 접기·펼치기 | 입력값·커서·포커스가 의도 없이 초기화되지 않는다. 하단 액션이 키보드나 힌지에 가려지지 않는다. |
| 입력 중·추가 로딩 중·채팅 연결 중 크기 변경 | 작성 세션과 페이지 커서 유지. 같은 요청 중복, 재전송, 중복 연결·구독 없음. |
| 밝은/어두운 테마, 잠금·복귀, 계정 전환 | 대비·포커스·탭 영역을 확인한다. 잠금 뒤나 다른 계정에서 이전 콘텐츠가 노출되지 않는다. |

- **자동화:** [기존 설정 테스트](../test/features/settings/settings_widgets_test.dart)의 `tester.view` 설정과 `addTearDown` 복구를 재사용한다. DPR 1에서 앱을 한 번만 `pumpWidget`하고 크기만 바꿔 `pump`한다. 글자 배율은 기존 `MediaQuery`의 `copyWith`로 바꿔 창 크기와 안전 영역을 보존한다. 각 전환 후 예외뿐 아니라 텍스트·선택 인덱스·항목 가시성·버튼 동작·가짜 저장소의 호출 횟수를 검증한다. [접근성 검사](https://docs.flutter.dev/ui/accessibility/accessibility-testing)를 함께 사용한다.
- **실기기:** `TextScaler.linear(2)` 테스트는 비선형 글자 확대나 실제 키보드를 대체하지 않는다. Android·iOS에서 큰 글씨, 노치와 키보드, 회전과 뒤로 가기를 확인한다. 지원 장비가 없는 경우 미검증으로 남긴다.
- **완료 판단:** 준비된 환경에서 `flutter analyze --no-pub`, `flutter test`와 기존 기능 회귀를 확인한다. [성능 가이드](APP_PERFORMANCE_GUIDE.md)의 UI-03·UI-09를 동일 실기기 profile로 비교하고 초기 로드 수·느린 프레임·구독 수를 기록한다. 상태 유실·중복 쓰기·접근 불가가 보이면 해당 화면 변경을 중단하고 이전 단계와 비교한다.
