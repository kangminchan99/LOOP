import 'package:fpdart/fpdart.dart';
import 'package:loop/src/core/network/error/failures.dart';
import 'package:loop/src/features/post/domain/models/post_audio_upload_model.dart';
import 'package:loop/src/features/post/domain/repositories/abstract_post_repository.dart';

class UploadPostAudioUseCase {
  const UploadPostAudioUseCase(this._repository);

  final AbstractPostRepository _repository;

  // 녹음 파일을 업로드하고 첨부 정보를 반환한다.
  Future<Either<Failure, PostAudioUploadModel>> call({
    required String filePath,
  }) {
    return _repository.uploadPostAudio(filePath: filePath);
  }
}
