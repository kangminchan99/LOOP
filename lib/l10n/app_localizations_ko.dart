// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'Loop';

  @override
  String get loginStartTitle => '시작하기';

  @override
  String get loginStartDescription => '나와 비슷한 생각을 가진 사람들과 가볍게 연결돼요.';

  @override
  String get loginIdOrEmailHint => '아이디 또는 이메일';

  @override
  String get loginPasswordHint => '비밀번호';

  @override
  String get loginButton => '로그인';

  @override
  String get loginWithKakao => '카카오로 간편 로그인';

  @override
  String get loginWithGoogle => '구글로 간편 로그인';

  @override
  String get signUpQuestion => '아직 계정이 없나요?';

  @override
  String get signUp => '회원가입';

  @override
  String get appShellHome => '홈';

  @override
  String get appShellMyPage => '마이페이지';

  @override
  String get settingsAccount => '계정';

  @override
  String get settingsCommunity => '커뮤니티';

  @override
  String get settingsAppSettings => '앱 설정';

  @override
  String get settingsSupport => '지원';

  @override
  String get settingsMyComments => '내 댓글';

  @override
  String get settingsAttendanceCheck => '출석 체크';

  @override
  String get settingsNotificationList => '알림 목록';

  @override
  String get settingsBlockedUsers => '차단한 사용자';

  @override
  String get blockedUsersLoginRequired => '차단한 사용자 목록은 로그인 후 확인할 수 있어요.';

  @override
  String get blockedUsersEmpty => '차단한 사용자가 없어요.';

  @override
  String get blockedUsersLoadFailed => '차단 목록을 불러오지 못했어요.';

  @override
  String get blockedUsersUnknownName => '닉네임 없음';

  @override
  String get blockedUsersRetry => '다시 시도';

  @override
  String get blockedUsersLoadMore => '더 보기';

  @override
  String get blockedUsersUnblock => '차단 해제';

  @override
  String blockedUsersUnblockConfirm(String nickname) {
    return '$nickname 사용자의 차단을 해제할까요?';
  }

  @override
  String get blockedUsersUnblockSucceeded => '차단을 해제했어요.';

  @override
  String get blockedUsersUnblockFailed => '차단을 해제하지 못했어요. 다시 시도해 주세요.';

  @override
  String get blockedUsersUnblockUnconfirmed =>
      '해제 결과를 확인하지 못했어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get postBlockAuthor => '작성자 차단';

  @override
  String get postBlockAuthorConfirm =>
      '이 작성자를 차단하면 게시글 목록과 검색 결과에서 이 작성자의 글이 제외돼요.';

  @override
  String get postBlockAuthorSucceeded => '작성자를 차단했어요.';

  @override
  String get postBlockAuthorFailed => '작성자를 차단하지 못했어요.';

  @override
  String get postBlockAuthorUnconfirmed =>
      '차단 결과를 확인하지 못했어요. 설정의 차단 목록을 확인해 주세요.';

  @override
  String get postAudioRecord => '음성 녹음';

  @override
  String get postAudioPreparing => '녹음을 준비하고 있어요…';

  @override
  String get postAudioStop => '녹음 종료';

  @override
  String get postAudioStopping => '녹음 작업을 마무리하고 있어요…';

  @override
  String get postAudioLocalOnly => '기기에만 저장됐어요. 아직 게시글에는 첨부되지 않아요.';

  @override
  String get postAudioAttachOnSubmit => '게시글을 등록하면 이 녹음이 함께 첨부돼요.';

  @override
  String get postSubmit => '등록';

  @override
  String get postSubmitting => '등록 중…';

  @override
  String get postAudioRetryPending =>
      '등록 결과를 확인하지 못했어요. 내용과 음성을 유지한 채 다시 시도해 주세요.';

  @override
  String get postAudioDelete => '녹음 삭제';

  @override
  String get postAudioPermissionDenied => '녹음하려면 마이크 권한이 필요해요.';

  @override
  String get postAudioFailed => '녹음 작업을 완료하지 못했어요.';

  @override
  String get postAudioPreview => '미리 듣기';

  @override
  String get postAudioPause => '일시정지';

  @override
  String get postAudioPlay => '음성 재생';

  @override
  String get postAudioPlaybackLoading => '음성을 불러오는 중…';

  @override
  String get postAudioPlaybackFailed => '음성을 재생하지 못했어요.';

  @override
  String get postAudioPreviewFailed => '녹음을 재생하지 못했어요.';

  @override
  String get settingsSavedPosts => '저장한 글';

  @override
  String get settingsNotificationSettings => '알림 설정';

  @override
  String get settingsDisplayMode => '화면 모드';

  @override
  String get settingsLanguage => '언어';

  @override
  String get settingsNotice => '공지사항';

  @override
  String get settingsContact => '문의하기';

  @override
  String get settingsTermsPrivacy => '약관 및 개인정보 처리방침';

  @override
  String get settingsOn => '켜짐';

  @override
  String get settingsSystem => '시스템';

  @override
  String get settingsKorean => '한국어';

  @override
  String get settingsEnglish => 'English';

  @override
  String get settingsLoginRequiredTitle => '로그인이 필요해요';

  @override
  String get settingsLoginRequiredDescription =>
      '글 작성, 저장한 글, 내 댓글\n관리는 로그인 후 이용할 수 있어요.';

  @override
  String get settingsLoginSignup => '로그인 / 회원가입';

  @override
  String get settingsLogout => '로그아웃';

  @override
  String get settingsLogoutComplete => '로그아웃 되었습니다.';

  @override
  String get settingsUploadFailed => '업로드 실패';

  @override
  String get settingsNoProfileImage => '없음';

  @override
  String get settingsNoEmail => '이메일 없음';

  @override
  String get settingsPoints => '포인트';

  @override
  String get settingsEdit => '수정';

  @override
  String get languageDialogTitle => '언어 설정';

  @override
  String get languageDialogClose => '닫기';

  @override
  String get postsConnectionUnavailable =>
      '서버에 연결할 수 없어요. 이미 불러온 게시글만 볼 수 있어요.';

  @override
  String get postsRefreshFailed => '게시글을 갱신하지 못했어요. 다시 시도해주세요.';

  @override
  String get postsShowingCache => '기기에 저장된 게시글을 보여주고 있어요.';

  @override
  String get postsRetry => '다시 시도';

  @override
  String get postsRefresh => '새로고침';

  @override
  String get appLockTitle => '앱 잠금';

  @override
  String get appLockDescription => '앱을 사용하려면 본인 인증을 진행해주세요.';

  @override
  String get appLockChecking => '인증 상태를 확인하고 있어요.';

  @override
  String get appLockUnlock => '잠금 해제';

  @override
  String get appLockRetry => '다시 확인';

  @override
  String get appLockError => '인증 또는 설정 확인에 문제가 발생했습니다. 다시 시도해주세요.';

  @override
  String get appLockReason => '앱 잠금을 해제하려면 인증해주세요.';

  @override
  String get settingsAppLock => '생체 인증 앱 잠금';

  @override
  String get settingsAppLockDescription => '이 기기에서 생체 인증으로 앱을 보호합니다.';

  @override
  String get appLockEnableReason => '앱 잠금을 켜려면 인증해주세요.';

  @override
  String get appLockDisableReason => '앱 잠금을 끄려면 인증해주세요.';

  @override
  String get ocrTitle => '사진에서 글자 추출';

  @override
  String get ocrSelectImage => '사진 선택';

  @override
  String get ocrSelectImageHint => '사진을 선택하면 아래에 인식한 텍스트가 표시됩니다.';

  @override
  String get ocrSelecting => '사진을 선택하고 있어요.';

  @override
  String get ocrRecognizing => '텍스트를 인식하고 있어요.';

  @override
  String get ocrResultTitle => '인식한 텍스트';

  @override
  String get ocrEmptyResult => '인식된 텍스트가 없습니다. 글자가 선명한 사진을 선택해 주세요.';

  @override
  String get ocrUnsupportedPlatform => '이 기기에서는 텍스트 인식을 지원하지 않습니다.';

  @override
  String get ocrPermissionDenied => '사진 접근 권한을 확인해 주세요.';

  @override
  String get ocrImageSelectionFailed => '사진을 선택하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get ocrInvalidImage => '사용할 수 없는 이미지입니다. 다른 사진을 선택해 주세요.';

  @override
  String get ocrRecognitionFailed => '텍스트를 인식하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get ocrPreviewFailed => '사진 미리보기를 표시하지 못했습니다.';

  @override
  String get settingsActivity => '내 활동';

  @override
  String get settingsTools => '도구';

  @override
  String get settingsAdmin => '관리자';

  @override
  String get settingsChat => '채팅';

  @override
  String get settingsBluetooth => 'Bluetooth 기기';

  @override
  String get settingsAdminWebView => '관리자 웹뷰';

  @override
  String get settingsServerStatus => '서버 상태';

  @override
  String get settingsComingSoon => '준비 중';

  @override
  String get settingsLight => '라이트';

  @override
  String get settingsDark => '다크';

  @override
  String get settingsSaveFailed => '설정을 저장하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get settingsProcessing => '처리 중…';

  @override
  String get settingsProfileUpdateFailed =>
      '프로필 사진을 변경하지 못했습니다. 권한과 연결 상태를 확인해 주세요.';

  @override
  String get settingsLogoutFailed => '로그아웃을 완료하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get settingsLogoutDeviceWarning => '로그아웃되었습니다. 알림 연결 해제는 확인하지 못했습니다.';

  @override
  String settingsPointCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString 포인트';
  }

  @override
  String get myCouponsTitle => '내 쿠폰';

  @override
  String get myCouponsEmpty => '아직 발급받은 쿠폰이 없습니다.';

  @override
  String get myCouponsLoginRequired => '내 쿠폰은 로그인 후 확인할 수 있어요.';

  @override
  String get couponStatusIssued => '발급 완료';

  @override
  String get couponStatusExpired => '만료';

  @override
  String get couponEventsTitle => '쿠폰 이벤트';

  @override
  String get couponEventsEmpty => '등록된 쿠폰 이벤트가 없습니다.';

  @override
  String get couponLoginRequired => '쿠폰 이벤트는 로그인 후 이용할 수 있어요.';

  @override
  String get couponLoadFailed => '쿠폰 정보를 불러오지 못했습니다.';

  @override
  String get couponNetworkError => '네트워크 연결을 확인하고 다시 시도해주세요.';

  @override
  String get couponRetry => '다시 시도';

  @override
  String get couponRefresh => '새로고침';

  @override
  String get couponLoadMore => '더 보기';

  @override
  String couponRemainingCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '조회 당시 $countString장 남음';
  }

  @override
  String get couponEventDetailTitle => '쿠폰 이벤트 상세';

  @override
  String get couponIssuePeriod => '발급 기간';

  @override
  String get couponExpiresAt => '쿠폰 만료 일시';

  @override
  String get couponIssuedAt => '발급 일시';

  @override
  String get couponIssueButton => '쿠폰 받기';

  @override
  String get couponIssuing => '발급 결과 확인 중…';

  @override
  String get couponIssued => '발급된 쿠폰이 있습니다.';

  @override
  String get couponExpired => '발급받은 쿠폰이 만료되었습니다.';

  @override
  String get couponIssueFailed => '발급 요청을 완료하지 못했습니다. 이벤트 정보를 새로고침해 주세요.';

  @override
  String get couponIssueUnconfirmed =>
      '발급 여부를 아직 확인하지 못했습니다. 실패로 확정된 것은 아닙니다. 발급 결과를 다시 확인해 주세요.';

  @override
  String get couponConfirmIssue => '발급 결과 다시 확인';

  @override
  String get couponRetryIssue => '발급 요청 다시 보내기';

  @override
  String get couponRetryIssueHint => '같은 계정으로 이미 발급받았다면 기존 쿠폰을 반환합니다.';

  @override
  String get couponEventDisabled => '현재 신규 발급이 중지된 이벤트입니다.';

  @override
  String get couponEventNotStarted => '아직 발급 시작 전입니다.';

  @override
  String get couponEventEnded => '발급 기간이 종료되었습니다.';

  @override
  String get couponSoldOut => '쿠폰이 모두 발급되었습니다.';

  @override
  String get couponEventNotFound => '이벤트를 찾을 수 없습니다.';

  @override
  String get couponRateLimited => '요청이 많습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get couponIssueNotice => '잔여 수량은 조회 시점 기준이며, 최종 발급 가능 여부는 서버에서 확인합니다.';

  @override
  String get couponStorageOnlyNotice =>
      '현재는 발급·보관·만료 확인만 지원하며, 쿠폰 사용이나 포인트 교환은 지원하지 않습니다.';
}
