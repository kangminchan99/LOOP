import 'package:flutter/material.dart';
import 'package:loop/src/core/layout/responsive_breakpoints.dart';

class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    required this.mobile,
    this.tablet,
    this.desktop,
    super.key,
  });

  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 부모 위젯이 제공하는 너비로 화면 크기를 판단
        final size = ResponsiveBreakpoints.fromWidth(constraints.maxWidth);

        // 화면 크기에 맞는 위젯 반환
        return switch (size) {
          ResponsiveSize.compact => mobile,
          ResponsiveSize.medium => tablet ?? mobile,
          ResponsiveSize.expanded => desktop ?? tablet ?? mobile,
        };
      },
    );
  }
}
