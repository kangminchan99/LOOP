import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:loop/src/core/network/interceptors/logger_interceptor.dart';
import 'package:loop/src/core/utils/constant/network_constant.dart';
import 'package:loop/src/core/utils/log/app_logger.dart';

class DioNetwork {
  static late Dio appAPI;
  static late Dio retryAPI;

  static late FlutterSecureStorage _secureStorage;

  static void initDio(FlutterSecureStorage storage) {
    _secureStorage = storage;
    appAPI = Dio(_baseOptions(apiUrl));
    appAPI.interceptors.add(_loggerInterceptor());
    appAPI.interceptors.add(_authQueuedInterceptor());

    retryAPI = Dio(_baseOptions(apiUrl));
    retryAPI.interceptors.add(_loggerInterceptor());
  }

  static LoggerInterceptor _loggerInterceptor() {
    return LoggerInterceptor(
      logger,
      request: true,
      requestBody: true,
      error: true,
      responseBody: true,
      responseHeader: false,
      requestHeader: true,
    );
  }

  /// AccessToken 자동 주입 + 401 시 자동 갱신하는 큐 인터셉터.
  /// Queue 방식으로 동시 요청 중 토큰 갱신이 중복 실행되지 않도록 보장.
  static QueuedInterceptorsWrapper _authQueuedInterceptor() {
    return QueuedInterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _secureStorage.read(key: kAccessTokenKey);
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },

      onError: (error, handler) async {
        final isUnauthorized = error.response?.statusCode == 401;
        final isRefreshRequest = error.requestOptions.path == '/auth/refresh';

        if (!isUnauthorized || isRefreshRequest) {
          return handler.next(error);
        }

        // 1. Access Token 갱신
        String? newToken;

        try {
          newToken = await _tryRefreshToken();
        } on DioException catch (refreshError) {
          // 서버가 갱신 자격증명을 거절한 경우에만 토큰 삭제
          if (refreshError.response?.statusCode == 401) {
            await _secureStorage.delete(key: kAccessTokenKey);
            await _secureStorage.delete(key: kRefreshTokenKey);
          }

          return handler.next(error);
        } catch (_) {
          return handler.next(error);
        }

        if (newToken == null) {
          return handler.next(error);
        }

        // 2. 새 토큰으로 원래 요청을 한 번 재전송
        try {
          final options = error.requestOptions;
          final data = options.data;

          // 소비된 파일 스트림을 다시 사용할 수 있도록 복제
          if (data is FormData) {
            options.data = data.clone();
          }

          options.headers['Authorization'] = 'Bearer $newToken';

          // 인증 갱신 인터셉터가 없는 클라이언트 사용
          final response = await retryAPI.fetch<dynamic>(options);

          return handler.resolve(response);
        } on DioException catch (retryError) {
          // 업로드·통신 실패만으로 로그인 토큰을 삭제하지 않는다.
          return handler.next(retryError);
        } catch (_) {
          return handler.next(error);
        }
      },

      onResponse: (response, handler) => handler.next(response),
    );
  }

  /// retryAPI로 RefreshToken → 새 AccessToken 발급 후 SecureStorage에 저장.
  static Future<String?> _tryRefreshToken() async {
    final refreshToken = await _secureStorage.read(key: kRefreshTokenKey);
    if (refreshToken == null) return null;

    final response = await retryAPI.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );

    final newToken = response.data?['accessToken'] as String?;
    if (newToken != null) {
      await _secureStorage.write(key: kAccessTokenKey, value: newToken);
    }
    return newToken;
  }

  static BaseOptions _baseOptions(String url) {
    return BaseOptions(
      baseUrl: url,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      validateStatus: (status) =>
          status != null && status >= 200 && status < 300,
      responseType: ResponseType.json,
    );
  }
}
