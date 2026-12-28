import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loop/l10n/app_localizations.dart';
import 'package:loop/src/core/router/router.dart';
import 'package:loop/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:loop/src/features/auth/presentation/providers/login/login_state.dart';
import 'package:loop/src/features/post/presentation/providers/post_providers.dart';
import 'package:loop/src/features/settings/presentation/pages/setting_page.dart';
import 'package:loop/src/features/settings/presentation/providers/setting_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/post/post_cache_test.dart'
    show FakeRepository, PageResult, page;
import 'features/settings/settings_page_test.dart'
    show FakeLogin, UnusedRepository;

class _Posts extends FakeRepository {
  final searches = <(String, String?)>[];

  @override
  Future<PageResult> searchPosts({
    required String keyword,
    String? cursor,
  }) async {
    searches.add((keyword, cursor));
    return page(101, 40);
  }
}

void main() {
  testWidgets('599 → 600 → 599 전환 시 탭과 게시판 검색 위치를 유지한다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(599, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final posts = _Posts()..response = (_) async => page(1, 40);
    final container = ProviderContainer(
      overrides: [
        loginProvider.overrideWith(
          (_) => FakeLogin(const LoginState.initial()),
        ),
        createPostRepositoryProvider.overrideWithValue(posts),
        settingRepositoryProvider.overrideWithValue(UnusedRepository()),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    addTearDown(router.dispose);

    // 앱을 새로 띄우지 않고 같은 라우터와 화면에서 창 크기만 바꾼다.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> checkShell(double width, int tab) async {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpAndSettle();
      final bar = find.byType(NavigationBar);
      final rail = find.byType(NavigationRail);
      if (width < 600) {
        expect(rail, findsNothing);
        expect(tester.widget<NavigationBar>(bar).selectedIndex, tab);
      } else {
        expect(bar, findsNothing);
        expect(tester.widget<NavigationRail>(rail).selectedIndex, tab);
      }
      expect(tester.takeException(), isNull);
    }

    final search = find.byType(TextField);
    await tester.enterText(search, 'Loop');
    await tester.pump(const Duration(milliseconds: 400)); // 검색 디바운스
    await tester.pumpAndSettle();
    final reading = find.text('Post 120');
    await tester.scrollUntilVisible(
      reading,
      350,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();

    void expectSearch() {
      expect(tester.widget<TextField>(search).controller!.text, 'Loop');
      // 화면 밖에 캐시된 항목은 보이는 항목으로 세지 않는다.
      expect(reading.hitTestable(), findsOneWidget);
      expect(posts.requests, [null]);
      expect(posts.searches, [('Loop', null)]);
    }

    for (final width in [599.0, 600.0, 599.0]) {
      await checkShell(width, 0);
      expectSearch();
    }

    final labels = AppLocalizations.of(tester.element(search));
    await tester.tap(find.text(labels.appShellMyPage));
    for (final width in [599.0, 600.0, 599.0]) {
      await checkShell(width, 1);
      expect(find.byType(SettingPage), findsOneWidget);
    }

    await tester.tap(find.text(labels.appShellHome));
    await checkShell(599, 0);
    expectSearch();
  });
}
