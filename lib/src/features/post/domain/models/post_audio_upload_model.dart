import 'package:freezed_annotation/freezed_annotation.dart';

part 'post_audio_upload_model.freezed.dart';
part 'post_audio_upload_model.g.dart';

@freezed
abstract class PostAudioUploadModel with _$PostAudioUploadModel {
  const factory PostAudioUploadModel({
    // 게시글 등록 요청에 포함할 첨부 ID
    required String audioAttachmentId,

    // 서버에서 확인한 음성 길이와 파일 크기
    required int durationMs,
    required int sizeBytes,

    // 이 첨부를 게시글에 연결할 수 있는 기한
    required DateTime expiresAt,
  }) = _PostAudioUploadModel;

  factory PostAudioUploadModel.fromJson(Map<String, dynamic> json) =>
      _$PostAudioUploadModelFromJson(json);
}
