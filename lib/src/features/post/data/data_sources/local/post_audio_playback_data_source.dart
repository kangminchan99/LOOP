import 'package:just_audio/just_audio.dart';

// SDK 예외의 URL·메시지를 외부로 그대로 전달하지 않는다.
class PostAudioPlaybackException implements Exception {
  const PostAudioPlaybackException({this.interrupted = false});

  final bool interrupted;

  @override
  String toString() => 'PostAudioPlaybackException';
}

class PostAudioPlaybackDataSource {
  final AudioPlayer _player = AudioPlayer();

  // 화면 상태에 필요한 값만 전달한다.
  Stream<({bool playing, bool completed, bool buffering})> get playbackChanges {
    return _player.playerStateStream.map(
      (state) => (
        playing: state.playing,
        completed: state.processingState == ProcessingState.completed,
        buffering:
            state.processingState == ProcessingState.loading ||
            state.processingState == ProcessingState.buffering,
      ),
    );
  }

  Stream<Duration> get positionChanges => _player.positionStream;

  // 오류 발생 사실만 전달하고 원문은 노출하지 않는다.
  Stream<void> get playbackErrors => _player.errorStream.map<void>((_) {});

  // 서버에서 받은 서명 URL을 로드한다. 자동 재생은 하지 않는다.
  Future<Duration?> loadUrl(String url) {
    return _guard(() => _player.setUrl(url));
  }

  Future<void> play() => _guard(_player.play);

  Future<void> pause() => _guard(_player.pause);

  Future<void> seekToStart() {
    return _guard(() => _player.seek(Duration.zero));
  }

  // 재생을 중단하고 로드한 소스를 해제한다.
  Future<void> unload() {
    return _guard(() async {
      await _player.stop();
      await _player.clearAudioSources();
    });
  }

  Future<void> dispose() => _guard(_player.dispose);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlayerInterruptedException {
      // 화면 종료·다른 로딩 작업에 의한 중단을 구분한다.
      throw const PostAudioPlaybackException(interrupted: true);
    } catch (_) {
      throw const PostAudioPlaybackException();
    }
  }
}
