import 'package:freezed_annotation/freezed_annotation.dart';

part 'post_audio_playback_model.freezed.dart';
part 'post_audio_playback_model.g.dart';

// 자동 toString()에 서명 URL이 포함되지 않도록 한다.
@Freezed(toStringOverride: false)
abstract class PostAudioPlaybackModel with _$PostAudioPlaybackModel {
  const factory PostAudioPlaybackModel({
    // 음성 파일을 읽을 수 있는 임시 서명 URL
    required String url,

    // 이 URL의 예정 만료 시각
    required DateTime expiresAt,
  }) = _PostAudioPlaybackModel;

  factory PostAudioPlaybackModel.fromJson(Map<String, dynamic> json) =>
      _$PostAudioPlaybackModelFromJson(json);
}
