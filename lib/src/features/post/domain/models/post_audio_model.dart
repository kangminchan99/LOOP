import 'package:freezed_annotation/freezed_annotation.dart';

part 'post_audio_model.freezed.dart';
part 'post_audio_model.g.dart';

@freezed
abstract class PostAudioModel with _$PostAudioModel {
  const factory PostAudioModel({
    // 서버에서 검증한 음성 길이. 밀리초 단위
    required int durationMs,
  }) = _PostAudioModel;

  factory PostAudioModel.fromJson(Map<String, dynamic> json) =>
      _$PostAudioModelFromJson(json);
}
