import 'package:freezed_annotation/freezed_annotation.dart';

part 'post_audio_playback_state.freezed.dart';

enum PostAudioPlaybackStatus {
  idle,
  loading,
  playing,
  paused,
  completed,
  failed,
}

enum PostAudioPlaybackFailure {
  network,
  loginRequired,
  unavailable,
  rateLimited,
  server,
  playback,
}

@freezed
abstract class PostAudioPlaybackState with _$PostAudioPlaybackState {
  const factory PostAudioPlaybackState({
    @Default(PostAudioPlaybackStatus.idle) PostAudioPlaybackStatus status,

    // 재생 중에도 버퍼링이 발생할 수 있으므로 별도로 관리한다.
    @Default(false) bool isBuffering,

    // 실패 이유는 코드로 보관하고, 화면에서 다국어 문구를 선택한다.
    PostAudioPlaybackFailure? failure,
  }) = _PostAudioPlaybackState;
}
