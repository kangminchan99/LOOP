import 'package:fpdart/fpdart.dart';
import 'package:loop/src/core/network/error/failures.dart';
import 'package:loop/src/features/post/domain/models/post_audio_playback_model.dart';
import 'package:loop/src/features/post/domain/repositories/abstract_post_repository.dart';

class GetPostAudioPlaybackUseCase {
  const GetPostAudioPlaybackUseCase(this._repository);

  final AbstractPostRepository _repository;

  Future<Either<Failure, PostAudioPlaybackModel>> call({required int postId}) {
    if (postId <= 0) {
      return Future.value(
        const Left(ServerFailure('올바른 게시글 번호가 필요합니다.', null)),
      );
    }

    return _repository.getPostAudioPlayback(postId);
  }
}
