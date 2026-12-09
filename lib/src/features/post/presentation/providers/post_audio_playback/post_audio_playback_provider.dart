import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:loop/src/features/post/data/data_sources/local/post_audio_playback_data_source.dart';
import 'package:loop/src/features/post/presentation/providers/post_providers.dart';

import 'post_audio_playback_notifier.dart';
import 'post_audio_playback_state.dart';

typedef PostAudioPlaybackKey = ({int postId, Object screenKey});

final postAudioPlaybackProvider = StateNotifierProvider.autoDispose
    .family<
      PostAudioPlaybackNotifier,
      PostAudioPlaybackState,
      PostAudioPlaybackKey
    >((ref, key) {
      return PostAudioPlaybackNotifier(
        key.postId,
        ref.watch(getPostAudioPlaybackUseCaseProvider),
        PostAudioPlaybackDataSource(),
      );
    });
