import 'package:dio/dio.dart';
import 'package:loop/src/features/post/domain/models/post_request_model.dart';

class PostApi {
  final Dio _dio;

  PostApi(this._dio);

  Future<Response<Map<String, dynamic>>> createPost(PostRequestModel requset) {
    return _dio.post<Map<String, dynamic>>('/posts', data: requset.toJson());
  }

  Future<Response<Map<String, dynamic>>> getPosts({
    int limit = 20,
    String? cursor,
  }) {
    return _dio.get<Map<String, dynamic>>(
      '/posts',
      queryParameters: {'limit': limit, if (cursor != null) 'cursor': cursor},
    );
  }

  Future<Response<Map<String, dynamic>>> getPostById(int postId) {
    return _dio.get<Map<String, dynamic>>('/posts/$postId');
  }

  Future<Response<void>> deletePost(int postId) {
    return _dio.delete<void>('/posts/$postId');
  }

  Future<Response<Map<String, dynamic>>> updatePost(
    int postId,
    PostRequestModel request,
  ) {
    return _dio.patch<Map<String, dynamic>>(
      '/posts/$postId',
      data: request.toJson(),
    );
  }

  // 게시글 검색 api
  Future<Response<Map<String, dynamic>>> searchPosts({
    required String keyword,
    int limit = 20,
    String? cursor,
  }) {
    return _dio.get<Map<String, dynamic>>(
      '/posts/search',
      queryParameters: {
        'keyword': keyword,
        'limit': limit,
        if (cursor != null) 'cursor': cursor,
      },
    );
  }

  Future<Response<Map<String, dynamic>>> uploadPostAudio({
    required String filePath,
    CancelToken? cancelToken,
  }) async {
    // 호출할 때마다 새로운 업로드 데이터를 만든다.
    final formData = FormData.fromMap({
      // 서버의 FileInterceptor('audio')와 이름을 맞춘다.
      'audio': await MultipartFile.fromFile(
        filePath,
        filename: 'recording.m4a',
        contentType: DioMediaType('audio', 'mp4'),
      ),
    });

    return _dio.post<Map<String, dynamic>>(
      '/upload/post-audio',
      data: formData,
      cancelToken: cancelToken,
      options: Options(
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
  }

  Future<Response<Map<String, dynamic>>> getPostAudioPlayback(
    int postId, {
    CancelToken? cancelToken,
  }) {
    return _dio.get<Map<String, dynamic>>(
      '/posts/$postId/audio/playback',
      cancelToken: cancelToken,
      options: Options(extra: {'sensitiveResponse': true}),
    );
  }
}
