import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loop/l10n/app_localizations.dart';
import 'package:loop/src/features/post/presentation/providers/post_audio_playback/post_audio_playback_provider.dart';
import 'package:loop/src/features/post/presentation/providers/post_audio_playback/post_audio_playback_state.dart';

class PostAudioPlaybackSection extends ConsumerWidget {
  const PostAudioPlaybackSection({
    required this.postId,
    required this.screenKey,
    required this.durationMs,
    super.key,
  });

  final int postId;
  final Object screenKey;
  final int durationMs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = postAudioPlaybackProvider((
      postId: postId,
      screenKey: screenKey,
    ));
    final state = ref.watch(provider);
    final isLoading = state.status == PostAudioPlaybackStatus.loading;
    final isPlaying = state.status == PostAudioPlaybackStatus.playing;

    final seconds = (durationMs + 999) ~/ 1000;
    final durationLabel =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

    final label = switch (state.status) {
      PostAudioPlaybackStatus.loading => l10n.postAudioPlaybackLoading,
      PostAudioPlaybackStatus.playing => l10n.postAudioPause,
      PostAudioPlaybackStatus.failed => l10n.postsRetry,
      _ => l10n.postAudioPlay,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: isLoading
                  ? null
                  : () {
                      final notifier = ref.read(provider.notifier);
                      if (isPlaying) {
                        notifier.pause();
                      } else {
                        notifier.play();
                      }
                    },
              icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
              label: Text(label),
            ),
            Text(durationLabel),
            if (isPlaying && state.isBuffering)
              const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        if (state.failure != null) Text(l10n.postAudioPlaybackFailed),
      ],
    );
  }
}
