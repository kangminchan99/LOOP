import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:logging/logging.dart';
import 'package:loop/src/core/analytics/analytics_service.dart';
import 'package:loop/src/core/network/error/failures.dart';
import 'package:loop/src/features/post/domain/models/post_audio_upload_model.dart';
import 'package:loop/src/features/post/domain/models/post_request_model.dart';
import 'package:loop/src/features/post/domain/repositories/abstract_post_repository.dart';
import 'package:loop/src/features/post/domain/usecases/upload_post_audio_usecase.dart';
import 'package:loop/src/features/post/presentation/providers/create_post/create_post_state.dart';

class CreatePostStateNotifier extends StateNotifier<CreatePostState> {
  final AbstractPostRepository _postRepository;
  final AnalyticsService _analyticsService;
  final UploadPostAudioUseCase _uploadPostAudioUseCase;

  CreatePostStateNotifier(
    this._postRepository,
    this._analyticsService,
    this._uploadPostAudioUseCase,
  ) : super(const CreatePostState.initial());

  // 이 글쓰기 화면에서 업로드에 성공한 파일과 첨부 정보
  String? _uploadedAudioFilePath;
  PostAudioUploadModel? _uploadedAudio;

  final _logger = Logger('CreatePostStateNotifier');

  // 서버에 전송한 음성 글 요청을 보관한다.
  PostRequestModel? _pendingAudioRequest;
  String? _pendingAudioFilePath;
  // 같은 내용으로 재시도해야 하는 음성 글 요청이 있는지 확인한다.
  bool get hasPendingAudioRequest => _pendingAudioRequest != null;

  Future<void> submitPost(
    PostRequestModel request, {
    String? audioFilePath,
  }) async {
    if (!mounted || state is CreatePostLoading || state is CreatePostSuccess) {
      return;
    }

    final normalized = request.copyWith(
      title: request.title.trim(),
      content: request.content.trim(),
      audioAttachmentId: null,
    );

    final pending = _pendingAudioRequest;

    // 이전 요청이 이미 저장됐을 수 있으므로 다른 내용으로 바꾸지 않는다.
    if (pending != null &&
        (pending.title != normalized.title ||
            pending.content != normalized.content ||
            _pendingAudioFilePath != audioFilePath)) {
      state = const CreatePostState.error(
        '이전 등록 결과를 확인해야 합니다. 같은 내용과 음성으로 다시 시도해주세요.',
      );
      return;
    }

    state = const CreatePostState.loading();

    try {
      var requestToSend = pending ?? normalized;

      // 1. 첫 등록 시도에 음성이 있으면 업로드한다.
      if (pending == null && audioFilePath != null) {
        final uploadResult = await _uploadOrReuseAudio(audioFilePath);

        if (!mounted) return;

        final uploaded = uploadResult.match<PostAudioUploadModel?>((failure) {
          state = CreatePostState.error(failure.errorMessage);
          return null;
        }, (uploaded) => uploaded);

        // 업로드 실패 시 게시글 등록은 실행하지 않는다.
        if (uploaded == null) return;

        requestToSend = normalized.copyWith(
          audioAttachmentId: uploaded.audioAttachmentId,
        );

        // 2. 요청 전 원본을 보관해 재시도에 사용한다.
        _pendingAudioRequest = requestToSend;
        _pendingAudioFilePath = audioFilePath;
      }

      // 3. 첨부 ID를 포함해 게시글을 등록한다.
      final result = await _postRepository.createPost(requestToSend);

      if (!mounted) return;

      await result.match(
        (failure) async {
          // 현재 API에서 등록 전 거절되는 오류는 입력 수정을 허용한다.
          if (failure is ServerFailure &&
              const {
                400,
                401,
                403,
                404,
                413,
                415,
                422,
                429,
              }.contains(failure.statusCode)) {
            _pendingAudioRequest = null;
            _pendingAudioFilePath = null;
          }

          // 통신 오류·5xx 등 결과가 불확실한 경우 원본 요청을 유지한다.
          state = CreatePostState.error(failure.errorMessage);
        },
        (post) async {
          _pendingAudioRequest = null;
          _pendingAudioFilePath = null;

          state = CreatePostState.success(post);

          // 분석 이벤트 실패가 글 등록 성공을 뒤집지 않게 한다.
          try {
            await _analyticsService.logPostCreate(postId: post.id);
          } catch (_) {
            _logger.warning('게시글 생성 이벤트 기록 실패');
          }
        },
      );
    } catch (_) {
      if (!mounted) return;

      state = const CreatePostState.error('등록 처리에 실패했습니다. 같은 내용으로 다시 시도해주세요.');
    }
  }

  Future<Either<Failure, PostAudioUploadModel>> _uploadOrReuseAudio(
    String filePath,
  ) async {
    if (!mounted) {
      return const Left(CancelTokenFailure('글쓰기 작업이 종료되었습니다.', null));
    }

    final cached = _uploadedAudio;

    // 같은 녹음 파일은 이전에 받은 첨부 정보를 재사용한다.
    if (_uploadedAudioFilePath == filePath && cached != null) {
      return Right(cached);
    }

    // 아직 업로드하지 않은 파일만 서버로 전송한다.
    final result = await _uploadPostAudioUseCase(filePath: filePath);

    if (!mounted) {
      return const Left(CancelTokenFailure('글쓰기 작업이 종료되었습니다.', null));
    }

    // 성공한 경우에만 결과를 보관한다. 실패는 그대로 반환한다.
    return result.map((uploaded) {
      _uploadedAudioFilePath = filePath;
      _uploadedAudio = uploaded;
      return uploaded;
    });
  }
}
