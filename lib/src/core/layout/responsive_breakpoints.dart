// 기기 종류가 아닌 실제 사용 가능한 화면 너비를 기준으로 분류
enum ResponsiveSize { compact, medium, expanded }

class ResponsiveBreakpoints {
  const ResponsiveBreakpoints._();

  static const double mobile = 600;
  static const double tablet = 900;
  static const double desktop = 1200;

  // 부모 위젯이 제공하는 너비에 따라 레이아웃 크기를 반환
  static ResponsiveSize fromWidth(double width) {
    // 너비 제약이 없는 경우 큰 화면으로 잘못 판단하지 않도록 처리
    if (!width.isFinite) {
      return ResponsiveSize.compact;
    }

    if (width >= desktop) {
      return ResponsiveSize.expanded;
    }

    if (width >= mobile) {
      return ResponsiveSize.medium;
    }

    return ResponsiveSize.compact;
  }
}
