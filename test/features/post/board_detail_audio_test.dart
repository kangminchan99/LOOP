import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:loop/l10n/app_localizations.dart';
import 'package:loop/src/core/analytics/analytics_providers.dart';
import 'package:loop/src/core/network/error/failures.dart';
import 'package:loop/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:loop/src/features/auth/presentation/providers/login/login_state_notifier.dart';
import 'package:loop/src/features/comments/presentation/providers/comment_provider.dart';
import 'package:loop/src/features/post/data/data_sources/local/post_audio_playback_data_source.dart';
import 'package:loop/src/features/post/domain/models/post_audio_model.dart';
import 'package:loop/src/features/post/domain/models/post_audio_playback_model.dart';
import 'package:loop/src/features/post/domain/models/post_detail_model.dart';
import 'package:loop/src/features/post/presentation/pages/board_detail_page.dart';
import 'package:loop/src/features/post/presentation/providers/post_audio_playback/post_audio_playback_notifier.dart';
import 'package:loop/src/features/post/presentation/providers/post_audio_playback/post_audio_playback_provider.dart';
import 'package:loop/src/features/post/presentation/providers/post_providers.dart';
import 'package:loop/src/features/post/presentation/widgets/post_audio_playback_section.dart';

import 'post_cache_session_test.dart' show AuthFake, GoogleFake, KakaoFake;
import 'post_detail_common_refresh_test.dart' show CommentsRepository;
import 'post_detail_retry_test.dart'
    show DetailAnalytics, DetailRepository, DetailResult;

const _postId = 42;
const _signedUrl = 'https://audio.example.test/clip.m4a?signature=fake';
typedef _PlaybackResult = Either<Failure, PostAudioPlaybackModel>;
typedef _PlaybackChange = ({bool playing, bool completed, bool buffering});

class _Posts extends DetailRepository {
  _Posts({this.audio = const PostAudioModel(durationMs: 6000)});

  final PostAudioModel? audio;
  final requestedIds = <int>[];
  Completer<_PlaybackResult>? pendingPlayback;

  static _PlaybackResult get playback => Right(
    PostAudioPlaybackModel(
      url: _signedUrl,
      expiresAt: DateTime.now().add(const Duration(minutes: 1)),
    ),
  );

  @override
  Future<DetailResult> getPostById(int postId) async => Right(
    PostDetailModel(
      id: postId,
      title: 'Post',
      content: 'Body',
      authorId: 1,
      updatedAt: DateTime.utc(2026),
      audio: audio,
    ),
  );

  @override
  Future<_PlaybackResult> getPostAudioPlayback(int postId) async {
    requestedIds.add(postId);
    return await pendingPlayback?.future ?? playback;
  }
}

class _Player implements PostAudioPlaybackDataSource {
  final _changes = StreamController<_PlaybackChange>.broadcast();
  final _errors = StreamController<void>.broadcast();
  final loadedUrls = <String>[];
  Completer<void>? pauseGate;
  int plays = 0;
  bool disposed = false;

  @override
  Stream<_PlaybackChange> get playbackChanges => _changes.stream;

  @override
  Stream<Duration> get positionChanges => const Stream.empty();

  @override
  Stream<void> get playbackErrors => _errors.stream;

  @override
  Future<Duration?> loadUrl(String url) async {
    loadedUrls.add(url);
    return const Duration(seconds: 6);
  }

  @override
  Future<void> play() async {
    plays++;
    _changes.add((playing: true, completed: false, buffering: false));
  }

  @override
  Future<void> pause() async {
    _changes.add((playing: false, completed: false, buffering: false));
    await pauseGate?.future;
  }

  @override
  Future<void> seekToStart() async {}

  @override
  Future<void> unload() async {}

  @override
  Future<void> dispose() async {
    disposed = true;
    await Future.wait<void>([_changes.close(), _errors.close()]);
  }
}

void main() {
  const mobile = TargetPlatformVariant({TargetPlatform.android});

  Future<void> showPage(
    WidgetTester tester,
    _Posts posts,
    _Player player,
  ) async {
    final analytics = DetailAnalytics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          createPostRepositoryProvider.overrideWithValue(posts),
          commentRepositoryProvider.overrideWithValue(
            CommentsRepository()..offline = false,
          ),
          analyticsServiceProvider.overrideWithValue(analytics),
          loginProvider.overrideWith(
            (_) => LoginStateNotifier(
              AuthFake(),
              const FlutterSecureStorage(),
              KakaoFake(),
              GoogleFake(),
              analytics,
            ),
          ),
          postAudioPlaybackProvider.overrideWith(
            (ref, key) => PostAudioPlaybackNotifier(
              key.postId,
              ref.watch(getPostAudioPlaybackUseCaseProvider),
              player,
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BoardDetailPage(postId: _postId),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'plays on tap and waits for pause before resuming without a new URL',
    (tester) async {
      final posts = _Posts()..pendingPlayback = Completer<_PlaybackResult>();
      final player = _Player()..pauseGate = Completer<void>();
      await showPage(tester, posts, player);

      expect(find.text('0:06'), findsOneWidget);
      expect(posts.requestedIds, isEmpty);
      await tester.tap(find.text('Play audio'));
      await tester.pumpAndSettle();

      final loading = find.ancestor(
        of: find.text('Loading audio…'),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      );
      expect(tester.widget<OutlinedButton>(loading).onPressed, isNull);
      expect(posts.requestedIds, [_postId]);
      posts.pendingPlayback!.complete(_Posts.playback);
      await tester.pumpAndSettle();
      expect(player.loadedUrls, [_signedUrl]);
      expect(player.plays, 1);

      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play audio'));
      await tester.pumpAndSettle();
      expect(player.plays, 1);

      player.pauseGate!.complete();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play audio'));
      await tester.pumpAndSettle();
      expect(player.plays, 2);
      expect(posts.requestedIds, [_postId]);

      final sectionFinder = find.byType(PostAudioPlaybackSection);
      final section = tester.widget<PostAudioPlaybackSection>(sectionFinder);
      final container = ProviderScope.containerOf(
        tester.element(sectionFinder),
        listen: false,
      );
      final notifier = container.read(
        postAudioPlaybackProvider((
          postId: section.postId,
          screenKey: section.screenKey,
        )).notifier,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(notifier.mounted, isFalse);
      expect(player.disposed, isTrue);
    },
    variant: mobile,
  );

  testWidgets(
    'hides controls and makes no playback request for a text-only post',
    (tester) async {
      final posts = _Posts(audio: null);
      await showPage(tester, posts, _Player());

      expect(find.text('Body'), findsOneWidget);
      expect(find.byType(PostAudioPlaybackSection), findsNothing);
      expect(posts.requestedIds, isEmpty);
    },
    variant: mobile,
  );

  testWidgets(
    'shows a localized error, omits the raw URL, and retries on tap',
    (tester) async {
      final posts = _Posts()..pendingPlayback = Completer<_PlaybackResult>();
      final player = _Player();
      await showPage(tester, posts, player);

      await tester.tap(find.text('Play audio'));
      posts.pendingPlayback!.complete(
        const Left(ServerFailure(_signedUrl, 503)),
      );
      await tester.pumpAndSettle();
      expect(find.text("Couldn't play the audio."), findsOneWidget);
      expect(find.textContaining(_signedUrl), findsNothing);
      expect(player.loadedUrls, isEmpty);

      posts.pendingPlayback = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(posts.requestedIds, [_postId, _postId]);
      expect(player.plays, 1);
    },
    variant: mobile,
  );
}
