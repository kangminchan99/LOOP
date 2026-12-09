import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loop/src/core/network/error/failures.dart';
import 'package:loop/src/features/post/data/data_sources/local/post_audio_playback_data_source.dart';
import 'package:loop/src/features/post/domain/models/post_audio_playback_model.dart';
import 'package:loop/src/features/post/domain/usecases/get_post_audio_playback_usecase.dart';

import 'post_audio_playback_state.dart';

class PostAudioPlaybackNotifier extends StateNotifier<PostAudioPlaybackState> {
  PostAudioPlaybackNotifier(this._postId, this._getPlayback, this._player)
    : super(const PostAudioPlaybackState()) {
    _changes = _player.playbackChanges.listen((event) {
      if (!mounted || !_acceptPlayerEvents) return;

      if (event.completed) {
        _acceptPlayerEvents = false;
        state = const PostAudioPlaybackState(
          status: PostAudioPlaybackStatus.completed,
        );
        return;
      }

      state = PostAudioPlaybackState(
        status: event.playing
            ? PostAudioPlaybackStatus.playing
            : PostAudioPlaybackStatus.paused,
        isBuffering: event.buffering,
      );
    });

    _errors = _player.playbackErrors.listen((_) {
      if (mounted && _acceptPlayerEvents) {
        _fail(PostAudioPlaybackFailure.playback);
      }
    });
  }

  final int _postId;
  final GetPostAudioPlaybackUseCase _getPlayback;
  final PostAudioPlaybackDataSource _player;

  late final StreamSubscription<Object?> _changes;
  late final StreamSubscription<void> _errors;

  bool _acceptPlayerEvents = false;
  bool _hasSource = false;
  DateTime? _sourceExpiresAt;
  bool _isPausing = false;
  int _attempt = 0;

  Future<void> play() async {
    if (!mounted ||
        _isPausing ||
        state.status == PostAudioPlaybackStatus.loading ||
        state.status == PostAudioPlaybackStatus.playing) {
      return;
    }

    final expiresAt = _sourceExpiresAt;
    final canResume =
        state.status == PostAudioPlaybackStatus.paused &&
        _hasSource &&
        expiresAt != null &&
        expiresAt.isAfter(DateTime.now());

    final attempt = ++_attempt;
    _acceptPlayerEvents = false;
    state = const PostAudioPlaybackState(
      status: PostAudioPlaybackStatus.loading,
    );

    try {
      if (canResume) {
        _acceptPlayerEvents = true;
        await _player.play();
        return;
      }
      // 이전 소스를 먼저 정리해 새 URL이 로드될 때 자동 재생되지 않게 한다.
      if (_hasSource) {
        await _player.unload();
        if (!_isCurrent(attempt)) return;
        _hasSource = false;
        _sourceExpiresAt = null;
      }

      // 1. 기존 재생을 이어갈 수 없으면 새 주소를 받는다.
      final result = await _getPlayback(postId: _postId);
      if (!_isCurrent(attempt)) return;

      final playback = result.match<PostAudioPlaybackModel?>((failure) {
        if (failure is CancelTokenFailure) {
          state = const PostAudioPlaybackState();
        } else {
          _fail(_mapFailure(failure));
        }
        return null;
      }, (value) => value);

      if (playback == null) return;
      if (!playback.expiresAt.isAfter(DateTime.now())) {
        _fail(PostAudioPlaybackFailure.server);
        return;
      }

      // 2. 주소는 상태에 저장하지 않고 플레이어에 바로 전달한다.
      _hasSource = true;
      await _player.loadUrl(playback.url);
      if (!_isCurrent(attempt)) return;
      _sourceExpiresAt = playback.expiresAt;

      // 3. 재생 상태는 위에서 구독한 스트림으로 갱신한다.
      _acceptPlayerEvents = true;
      await _player.play();
    } catch (_) {
      // SDK 오류 원문에는 서명 URL이 포함될 수 있다.
      if (_isCurrent(attempt)) _fail(PostAudioPlaybackFailure.playback);
    }
  }

  bool _isCurrent(int attempt) => mounted && attempt == _attempt;

  void _fail(PostAudioPlaybackFailure failure) {
    _acceptPlayerEvents = false;
    state = PostAudioPlaybackState(
      status: PostAudioPlaybackStatus.failed,
      failure: failure,
    );
  }

  PostAudioPlaybackFailure _mapFailure(Failure failure) {
    return switch (failure) {
      NetworkFailure() => PostAudioPlaybackFailure.network,
      ServerFailure(statusCode: 401) => PostAudioPlaybackFailure.loginRequired,
      ServerFailure(statusCode: 403 || 404) =>
        PostAudioPlaybackFailure.unavailable,
      ServerFailure(statusCode: 429) => PostAudioPlaybackFailure.rateLimited,
      _ => PostAudioPlaybackFailure.server,
    };
  }

  @override
  void dispose() {
    _acceptPlayerEvents = false;
    super.dispose();
    unawaited(_release());
  }

  Future<void> _release() async {
    try {
      // 구독 취소를 요청한 뒤, 완료를 기다리지 않고 플레이어도 해제한다.
      // 이미 dispose된 Notifier에는 늦게 도착한 이벤트를 반영하지 않는다.
      await Future.wait<void>([
        Future<void>.sync(_changes.cancel),
        Future<void>.sync(_errors.cancel),
        Future<void>.sync(_player.dispose),
      ]);
    } catch (_) {
      // 화면 종료 중 발생한 SDK 오류 원문은 출력하지 않는다.
    }
  }

  Future<void> pause() async {
    if (!mounted ||
        _isPausing ||
        state.status != PostAudioPlaybackStatus.playing) {
      return;
    }

    final attempt = _attempt;
    _isPausing = true;

    try {
      // 일시정지 상태는 기존 플레이어 스트림에서 반영한다.
      await _player.pause();
    } catch (_) {
      if (_isCurrent(attempt) && _acceptPlayerEvents) {
        _fail(PostAudioPlaybackFailure.playback);
      }
    } finally {
      _isPausing = false;
    }
  }
}
