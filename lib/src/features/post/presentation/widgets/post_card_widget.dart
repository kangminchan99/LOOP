import 'package:flutter/material.dart';
import 'package:loop/src/core/utils/helpers/initializer.dart';
import 'package:loop/src/features/post/domain/models/post_list_model.dart';

class PostCardWidget extends StatelessWidget {
  const PostCardWidget({required this.post, required this.onTap, super.key});

  final PostListModel post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border(
            bottom: BorderSide(color: theme.dividerColor, width: 1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              post.title,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Wrap(
              // 같은 줄에 배치되는 위젯 사이의 간격
              spacing: 8,

              // 다음 줄로 넘어갔을 때의 세로 간격
              runSpacing: 4,

              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  post.authorNickname,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  Helpers().formatDate(post.createdAt),
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
