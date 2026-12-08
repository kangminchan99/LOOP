import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:loop/l10n/app_localizations.dart';
import 'package:loop/src/core/layout/default_layout.dart';
import 'package:loop/src/features/post/domain/models/post_request_model.dart';
import 'package:loop/src/features/post/presentation/providers/create_post/create_post_state.dart';
import 'package:loop/src/features/post/presentation/providers/post_audio/post_audio_preview_provider.dart';
import 'package:loop/src/features/post/presentation/providers/post_audio/post_audio_preview_state.dart';
import 'package:loop/src/features/post/presentation/providers/post_audio/post_audio_provider.dart';
import 'package:loop/src/features/post/presentation/providers/post_audio/post_audio_state.dart';
import 'package:loop/src/features/post/presentation/providers/post_providers.dart';
import 'package:loop/src/features/post/presentation/widgets/post_audio_recorder_section.dart';

class BoardWritePage extends ConsumerStatefulWidget {
  const BoardWritePage({super.key});

  @override
  ConsumerState<BoardWritePage> createState() => _BoardWritePageState();
}

class _BoardWritePageState extends ConsumerState<BoardWritePage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final _audioSessionKey = Object();

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submitPost() async {
    final provider = createPostProvider(_audioSessionKey);

    if (ref.read(provider) is CreatePostLoading) return;

    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('제목과 내용을 모두 입력해주세요.')));
      return;
    }

    String? audioFilePath;

    final supportsAudio =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);

    if (supportsAudio) {
      final audioState = ref.read(postAudioProvider(_audioSessionKey));

      // 녹음·파일 저장이 진행 중이면 등록하지 않는다.
      if (audioState is PostAudioPreparing ||
          audioState is PostAudioRecording ||
          audioState is PostAudioStopping) {
        return;
      }

      if (audioState is PostAudioReady) {
        final preview = ref.read(postAudioPreviewProvider(_audioSessionKey));

        // 미리듣기 로딩·파일 삭제 작업과 업로드가 겹치지 않게 한다.
        if (preview is PostAudioPreviewLoading) return;

        audioFilePath = audioState.filePath;
      }
    }

    await ref
        .read(provider.notifier)
        .submitPost(
          PostRequestModel(title: title, content: content),
          audioFilePath: audioFilePath,
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final provider = createPostProvider(_audioSessionKey);
    final createState = ref.watch(provider);
    final createNotifier = ref.read(provider.notifier);
    final isSubmitting = createState is CreatePostLoading;
    final hasPendingAudioRequest = createNotifier.hasPendingAudioRequest;
    final submitLabel = isSubmitting
        ? l10n.postSubmitting
        : hasPendingAudioRequest
        ? l10n.postsRetry
        : l10n.postSubmit;

    // 결과가 불확실한 음성 글은 원래 내용을 유지한다.
    final isDraftLocked = isSubmitting || hasPendingAudioRequest;

    ref.listen(createPostProvider(_audioSessionKey), (previous, next) {
      next.whenOrNull(
        success: (post) {
          // 성공 상태로 화면과 PopScope가 갱신된 뒤 이동한다.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            if (ref.read(provider) is! CreatePostSuccess) return;

            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('게시글이 등록되었습니다.')));

            context.pop();
          });
        },
        error: (message) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('게시글 등록 실패: $message')));
        },
      );
    });
    return PopScope(
      canPop: !isSubmitting,
      child: DefaultLayout(
        appBarTitle: '글 작성',
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.close, color: colorScheme.onSurface),
          onPressed: isSubmitting ? null : () => context.pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: isSubmitting ? null : _submitPost,
              child: Text(
                submitLabel,
                style: const TextStyle(
                  color: Color(0xFF4F7CFF),
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (!isSubmitting && hasPendingAudioRequest)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          l10n.postAudioRetryPending,
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: '자유게시판',
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down),
                          items: const [
                            DropdownMenuItem(
                              value: '자유게시판',
                              child: Text('자유게시판'),
                            ),
                            DropdownMenuItem(
                              value: '질문게시판',
                              child: Text('질문게시판'),
                            ),
                            DropdownMenuItem(
                              value: '동네소식',
                              child: Text('동네소식'),
                            ),
                          ],
                          onChanged: (value) {},
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: TextField(
                        controller: _titleController,
                        readOnly: isDraftLocked,
                        decoration: InputDecoration(
                          hintText: '제목을 입력하세요',
                          border: InputBorder.none,
                        ),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Container(
                      height: 300,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: TextField(
                        controller: _contentController,
                        readOnly: isDraftLocked,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        decoration: InputDecoration(
                          hintText: '내용을 입력하세요\n\n서로 존중하는 글을 작성해주세요.',
                          border: InputBorder.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (!kIsWeb &&
                        (defaultTargetPlatform == TargetPlatform.android ||
                            defaultTargetPlatform == TargetPlatform.iOS)) ...[
                      IgnorePointer(
                        ignoring: isDraftLocked,
                        child: PostAudioRecorderSection(
                          sessionKey: _audioSessionKey,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: theme.dividerColor),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.camera_alt_outlined,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '사진',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '사진을 추가해 게시글을 더 자세히 보여줄 수 있어요.',
                              style: TextStyle(
                                fontSize: 13,
                                color: colorScheme.onSurfaceVariant,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              color: colorScheme.surface,
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : _submitPost,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F7CFF),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    submitLabel,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
