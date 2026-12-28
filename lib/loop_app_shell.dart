import 'package:flutter/material.dart';
import 'package:loop/l10n/app_localizations.dart';
import 'package:loop/src/core/layout/responsive_breakpoints.dart';

class LoopAppShell extends StatelessWidget {
  final Widget child;
  final int currentPageIndex;
  final ValueChanged<int> onDestinationSelected;
  const LoopAppShell({
    super.key,
    required this.child,
    required this.currentPageIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 사용 가능한 화면 너비 판단
        final size = ResponsiveBreakpoints.fromWidth(constraints.maxWidth);

        // 태블릿 이상에서는 측면 메뉴 사용
        final useRail = size != ResponsiveSize.compact;

        return Scaffold(
          body: Row(
            children: [
              // 화면 크기에 따라 측면 메뉴만 변경
              if (useRail)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SideNavigation(
                      currentPageIndex: currentPageIndex,
                      onDestinationSelected: onDestinationSelected,
                    ),
                    const VerticalDivider(width: 1),
                  ],
                )
              else
                const SizedBox.shrink(),

              // 화면 크기가 변경되어도 본문 위치 유지
              Expanded(child: child),
            ],
          ),

          // 좁은 화면에서만 하단 메뉴 표시
          bottomNavigationBar: useRail
              ? null
              : _BottomNavigation(
                  currentPageIndex: currentPageIndex,
                  onDestinationSelected: onDestinationSelected,
                ),
        );
      },
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({
    required this.currentPageIndex,
    required this.onDestinationSelected,
  });

  final int currentPageIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return NavigationBar(
      selectedIndex: currentPageIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home),
          label: l10n.appShellHome,
        ),
        NavigationDestination(
          icon: const Icon(Icons.settings_outlined),
          selectedIcon: const Icon(Icons.settings),
          label: l10n.appShellMyPage,
        ),
      ],
    );
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.currentPageIndex,
    required this.onDestinationSelected,
  });

  final int currentPageIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return NavigationRail(
      selectedIndex: currentPageIndex,
      onDestinationSelected: onDestinationSelected,
      labelType: NavigationRailLabelType.all,
      destinations: [
        NavigationRailDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home),
          label: Text(l10n.appShellHome),
        ),
        NavigationRailDestination(
          icon: const Icon(Icons.settings_outlined),
          selectedIcon: const Icon(Icons.settings),
          label: Text(l10n.appShellMyPage),
        ),
      ],
    );
  }
}
