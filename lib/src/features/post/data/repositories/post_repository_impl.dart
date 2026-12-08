import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:logging/logging.dart';
import 'package:loop/src/core/network/error/dio_error_handler.dart';
import 'package:loop/src/core/network/error/failures.dart';
import 'package:loop/src/features/post/data/data_sources/local/post_local_data_source.dart';
import 'package:loop/src/features/post/data/data_sources/remote/post_api.dart';
import 'package:loop/src/features/post/domain/models/post_audio_playback_model.dart';
import 'package:loop/src/features/post/domain/models/post_audio_upload_model.dart';
import 'package:loop/src/features/post/domain/models/post_detail_model.dart';
import 'package:loop/src/features/post/domain/models/post_list_model.dart';
import 'package:loop/src/features/post/domain/models/post_request_model.dart';
import 'package:loop/src/features/post/domain/models/post_response_model.dart';
import 'package:loop/src/features/post/domain/repositories/abstract_post_repository.dart';
import 'package:loop/src/shared/domain/models/cursor_paginated_response.dart';

class PostRepositoryImpl implements AbstractPostRepository {
  PostRepositoryImpl(
    this._postApi,
    this._localDataSource, {
    bool allowPublicCache = true,
    bool requireAuthenticatedViewer = false,
    Future<bool> Function()? canReadPublicCache,
  }) : _session = _localDataSource.session,
       _allowPublicCache = allowPublicCache,
       _requireAuthenticatedViewer = requireAuthenticatedViewer,
       _canReadPublicCache = canReadPublicCache;

  final int _session;
  final bool _allowPublicCache;
  final bool _requireAuthenticatedViewer;
  final Future<bool> Function()? _canReadPublicCache;
  int? _snapshotRevision;
  DateTime? _snapshotFetchedAt;
  final _logger = Logger('PostRepositoryImpl');

  Future<void> _updateCache(Future<void> Function() update) async {
    if (_session != _localDataSource.session) return;
    try {
      await update();
    } catch (error, stack) {
      _logger.warning('게시글 캐시 갱신 실패', error, stack);
      // 오래된 내용을 다시 표시하지 않도록 캐시를 무효화.
      try {
        await _localDataSource.invalidate();
      } catch (error, stack) {
        _logger.warning('게시글 캐시 정리 실패', error, stack);
      }
    }
  }

  final PostApi _postApi;
  final PostLocalDataSource _localDataSource;

  bool _hasAuthorization(Response<dynamic> response) =>
      response.requestOptions.headers.entries.any(
        (header) =>
            header.key.toLowerCase() == 'authorization' &&
            header.value is String &&
            (header.value as String).trim().isNotEmpty,
      );

  bool _isMissingViewer(Response<dynamic> response) =>
      _requireAuthenticatedViewer && !_hasAuthorization(response);

  static const _missingViewer = ServerFailure('로그인 상태를 확인해 주세요.', 401);

  @override
  Future<Either<Failure, PostDetailModel>> createPost(
    PostRequestModel request,
  ) async {
    try {
      final response = await _postApi.createPost(request);
      await _updateCache(_localDataSource.invalidate);

      final data = response.data;

      if (data == null) {
        return const Left(ServerFailure('응답 데이터가 없습니다.', 500));
      }

      final parsed = PostResponseModel.fromJson(data);

      return Right(
        PostDetailModel(
          id: parsed.id,
          title: parsed.title,
          content: parsed.content,
          authorId: parsed.authorId,
          updatedAt: parsed.updatedAt,
        ),
      );
    } on DioException catch (e) {
      return Left(
        ServerFailure(extractDioErrorMessage(e), e.response?.statusCode),
      );
    } catch (e) {
      return Left(ServerFailure(e.toString(), null));
    }
  }

  @override
  Future<Either<Failure, CursorPaginatedResponse<PostListModel>>> getPosts({
    String? cursor,
  }) async {
    final revision = _localDataSource.revision;
    try {
      final response = await _postApi.getPosts(cursor: cursor);
      if (_isMissingViewer(response)) return const Left(_missingViewer);
      final data = response.data;
      if (data == null) return const Left(ServerFailure('응답 데이터가 없습니다.', 500));

      if (_session != _localDataSource.session ||
          revision != _localDataSource.revision) {
        return const Left(CancelTokenFailure('목록이 변경되었습니다. 다시 조회해주세요.', null));
      }
      final page = CursorPaginatedResponse.fromJson(
        json: data,
        itemParser: (e) => PostListModel.fromJson(e),
      );
      if (!_allowPublicCache || _hasAuthorization(response)) {
        _snapshotRevision = null;
        _snapshotFetchedAt = null;
      } else if (cursor == null) {
        _snapshotRevision = revision;
        _snapshotFetchedAt = DateTime.now().toUtc();
      }
      return Right(page);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return Left(NetworkFailure(extractDioErrorMessage(e)));
      }
      return Left(
        ServerFailure(extractDioErrorMessage(e), e.response?.statusCode),
      );
    } catch (e) {
      return Left(ServerFailure(e.toString(), null));
    }
  }

  @override
  Future<Either<Failure, PostDetailModel>> getPostById(int postId) async {
    try {
      final response = await _postApi.getPostById(postId);
      if (_isMissingViewer(response)) return const Left(_missingViewer);
      final data = response.data;
      if (data == null) return const Left(ServerFailure('응답 데이터가 없습니다.', 500));
      return Right(PostDetailModel.fromJson(data));
    } on DioException catch (e) {
      return Left(
        ServerFailure(extractDioErrorMessage(e), e.response?.statusCode),
      );
    } catch (e) {
      return Left(ServerFailure(e.toString(), null));
    }
  }

  @override
  Future<Either<Failure, void>> deletePost(int postId) async {
    try {
      await _postApi.deletePost(postId);
      await _updateCache(() => _localDataSource.removePost(postId));
      return const Right(null);
    } on DioException catch (e) {
      return Left(
        ServerFailure(extractDioErrorMessage(e), e.response?.statusCode),
      );
    } catch (e) {
      return Left(ServerFailure(e.toString(), null));
    }
  }

  @override
  Future<Either<Failure, PostDetailModel>> updatePost(
    int postId,
    PostRequestModel request,
  ) async {
    try {
      final response = await _postApi.updatePost(postId, request);

      final data = response.data;

      if (data == null) {
        return const Left(ServerFailure('응답 데이터가 없습니다.', 500));
      }

      final parsed = PostResponseModel.fromJson(data);
      await _updateCache(
        () => _localDataSource.updateTitle(postId, parsed.title),
      );

      return Right(
        PostDetailModel(
          id: parsed.id,
          title: parsed.title,
          content: parsed.content,
          authorId: parsed.authorId,
          updatedAt: parsed.updatedAt,
        ),
      );
    } on DioException catch (e) {
      return Left(
        ServerFailure(extractDioErrorMessage(e), e.response?.statusCode),
      );
    } catch (e) {
      return Left(ServerFailure(e.toString(), null));
    }
  }

  @override
  Future<Either<Failure, CursorPaginatedResponse<PostListModel>>> searchPosts({
    required String keyword,
    String? cursor,
  }) async {
    try {
      final response = await _postApi.searchPosts(
        keyword: keyword,
        cursor: cursor,
      );
      if (_isMissingViewer(response)) return const Left(_missingViewer);

      final data = response.data;

      if (data == null) {
        return const Left(ServerFailure('응답 데이터가 없습니다.', 500));
      }

      return Right(
        CursorPaginatedResponse.fromJson(
          json: data,
          itemParser: (e) => PostListModel.fromJson(e),
        ),
      );
    } on DioException catch (e) {
      return Left(
        ServerFailure(extractDioErrorMessage(e), e.response?.statusCode),
      );
    } catch (e) {
      return Left(ServerFailure(e.toString(), null));
    }
  }

  @override
  Future<Either<Failure, List<PostListModel>>> getCachedPosts() async {
    try {
      if (!_allowPublicCache || _session != _localDataSource.session) {
        return const Right([]);
      }
      final revision = _localDataSource.revision;
      final canRead = _canReadPublicCache;
      if (canRead != null && !await canRead()) return const Right([]);
      final posts = await _localDataSource.getCachedPosts();
      if (canRead != null && !await canRead()) return const Right([]);
      if (_session != _localDataSource.session ||
          revision != _localDataSource.revision) {
        return const Right([]);
      }
      return Right(posts);
    } catch (_) {
      return const Left(CacheFailure('저장된 게시글을 불러오지 못했습니다.'));
    }
  }

  @override
  Future<Either<Failure, void>> savePostsCache(
    List<PostListModel> freshPosts,
  ) async {
    try {
      if (!_allowPublicCache ||
          _session != _localDataSource.session ||
          _snapshotRevision == null) {
        return const Right(null);
      }
      await _localDataSource.saveSnapshot(
        freshPosts,
        expectedRevision: _snapshotRevision,
        fetchedAt: _snapshotFetchedAt,
      );
      return const Right(null);
    } catch (_) {
      return const Left(CacheFailure('게시글을 기기에 저장하지 못했습니다.'));
    }
  }

  @override
  Future<Either<Failure, void>> clearPostsCache() async {
    try {
      await _localDataSource.clear();
      return const Right(null);
    } catch (_) {
      return const Left(CacheFailure('저장된 게시글을 삭제하지 못했습니다.'));
    }
  }

  @override
  Future<Either<Failure, PostAudioUploadModel>> uploadPostAudio({
    required String filePath,
  }) async {
    // 이전 로그인 세션에서 만들어진 Repository라면 실행하지 않는다.
    if (_session != _localDataSource.session) {
      return const Left(CancelTokenFailure('로그인 상태가 변경되었습니다.', null));
    }

    try {
      // 1. 녹음 파일 업로드
      final response = await _postApi.uploadPostAudio(filePath: filePath);

      // 2. 업로드 중 로그아웃·계정 전환이 발생했다면 결과를 사용하지 않는다.
      if (_session != _localDataSource.session) {
        return const Left(CancelTokenFailure('로그인 상태가 변경되었습니다.', null));
      }

      final data = response.data;

      if (data == null) {
        return Left(ServerFailure('음성 업로드 응답이 없습니다.', response.statusCode));
      }

      // 3. 서버 JSON을 앱 모델로 변환
      return Right(PostAudioUploadModel.fromJson(data));
    } on DioException catch (error) {
      if (error.type == DioExceptionType.cancel) {
        return const Left(CancelTokenFailure('음성 업로드가 취소되었습니다.', null));
      }

      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return const Left(NetworkFailure('음성 업로드 중 네트워크 연결을 확인하지 못했습니다.'));
      }

      return Left(
        ServerFailure(
          extractDioErrorMessage(error),
          error.response?.statusCode,
        ),
      );
    } catch (_) {
      // 파일 접근·응답 변환 등의 예외 내용을 그대로 노출하지 않는다.
      return const Left(ServerFailure('음성 파일 업로드 또는 응답 처리에 실패했습니다.', null));
    }
  }

  @override
  Future<Either<Failure, PostAudioPlaybackModel>> getPostAudioPlayback(
    int postId,
  ) async {
    const sessionChanged = CancelTokenFailure('로그인 상태가 변경되었습니다.', null);

    if (_session != _localDataSource.session) {
      return const Left(sessionChanged);
    }

    try {
      final response = await _postApi.getPostAudioPlayback(postId);

      if (_session != _localDataSource.session) {
        return const Left(sessionChanged);
      }

      if (_isMissingViewer(response)) {
        return const Left(_missingViewer);
      }

      final data = response.data;

      if (data == null) {
        return const Left(ServerFailure('음성 재생 응답이 없습니다.', null));
      }

      final playback = PostAudioPlaybackModel.fromJson(data);
      final uri = Uri.tryParse(playback.url);

      // 현재 S3 재생 주소는 HTTPS만 사용한다.
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        return const Left(ServerFailure('음성 재생 주소 형식이 올바르지 않습니다.', null));
      }

      // 임시 주소는 로컬 DB나 공용 캐시에 저장하지 않는다.
      return Right(playback);
    } on DioException catch (error) {
      if (error.type == DioExceptionType.cancel) {
        return const Left(CancelTokenFailure('재생 주소 요청이 취소되었습니다.', null));
      }

      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return const Left(NetworkFailure('음성 재생 주소를 가져오지 못했습니다.'));
      }

      // 오류 본문에 URL이 포함될 수 있으므로 원문을 전달하지 않는다.
      return Left(
        ServerFailure('음성 재생 주소를 가져오지 못했습니다.', error.response?.statusCode),
      );
    } catch (_) {
      return const Left(ServerFailure('음성 재생 응답을 처리하지 못했습니다.', null));
    }
  }
}
