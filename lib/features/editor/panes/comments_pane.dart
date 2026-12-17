import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_layout.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/comment.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';

/// Asks the user to type a comment. Returns the message, or null on cancel.
Future<String?> showCommentComposer(
  BuildContext context, {
  String title = 'New Comment',
  String initialText = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) =>
        _CommentComposerDialog(title: title, initialText: initialText),
  );
}

/// Owns the composer's text controller so it is disposed with the route,
/// after the dialog's closing animation has finished building.
class _CommentComposerDialog extends StatefulWidget {
  final String title;
  final String initialText;

  const _CommentComposerDialog({
    required this.title,
    required this.initialText,
  });

  @override
  State<_CommentComposerDialog> createState() => _CommentComposerDialogState();
}

class _CommentComposerDialogState extends State<_CommentComposerDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _post() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.title,
        style: const TextStyle(
          fontFamily: 'Segoe UI',
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 380,
        child: TextField(
          controller: _controller,
          autofocus: true,
          minLines: 4,
          maxLines: 8,
          onSubmitted: (_) => _post(),
          decoration: const InputDecoration(
            hintText: 'Type your comment...',
            border: OutlineInputBorder(),
            alignLabelWithHint: true,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _post, child: const Text('Post')),
      ],
    );
  }
}

/// Adds a comment to [slideIndex] and selects it in the comments pane.
Future<Comment?> addCommentToSlide(
  BuildContext context,
  WidgetRef ref, {
  int? slideIndex,
  String initialText = '',
}) async {
  final editorState = ref.read(editorControllerProvider);
  final presentation = ref.read(presentationControllerProvider);
  if (presentation.slides.isEmpty) return null;
  final index = (slideIndex ?? editorState.currentSlideIndex).clamp(
    0,
    presentation.slides.length - 1,
  );
  final message = await showCommentComposer(context, initialText: initialText);
  if (message == null) return null;
  final comment = Comment(
    id: const Uuid().v4(),
    author: 'You',
    message: message,
    createdAt: DateTime.now(),
  );
  final notifier = ref.read(presentationControllerProvider.notifier);
  notifier.addComment(index, comment);
  ref.read(editorControllerProvider.notifier).selectSlide(index);
  ref.read(editorControllerProvider.notifier).selectComment(comment.id);
  if (!context.mounted) return comment;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Comment added to slide ${index + 1}.'),
      duration: const Duration(seconds: 1),
    ),
  );
  return comment;
}

/// Right-hand comments pane shared by Review > Show Comments and New Comment.
class CommentsPane extends ConsumerWidget {
  const CommentsPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    final totalComments = presentation.slides.fold<int>(
      0,
      (sum, slide) => sum + slide.comments.length,
    );

    final isMobile = useMobileLayout(context);
    return Container(
      width: isMobile ? double.infinity : 280,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: isMobile
            ? null
            : const Border(left: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 38,
            padding: const EdgeInsets.only(left: 12, right: 4),
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.comment_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 7),
                const Text(
                  'Comments',
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '($totalComments)',
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'New comment',
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.add_comment_outlined),
                  onPressed: () => addCommentToSlide(context, ref),
                ),
                IconButton(
                  tooltip: 'Close comments',
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close),
                  onPressed: () => editorNotifier.toggleCommentsPane(false),
                ),
              ],
            ),
          ),
          Expanded(
            child: totalComments == 0
                ? _emptyState(context, ref)
                : ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      for (
                        int slideIndex = 0;
                        slideIndex < presentation.slides.length;
                        slideIndex++
                      )
                        if (presentation.slides[slideIndex].comments.isNotEmpty)
                          _slideGroup(
                            context,
                            ref,
                            slideIndex,
                            presentation.slides[slideIndex].comments,
                            editorState,
                            editorNotifier,
                          ),
                    ],
                  ),
          ),
          Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 13,
                  color: AppColors.textTertiary,
                ),
                SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Comments are saved with the presentation.',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 10,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context, WidgetRef ref) {
    final editorState = ref.read(editorControllerProvider);
    final slideNumber = editorState.currentSlideIndex + 1;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.forum_outlined,
              size: 42,
              color: AppColors.textTertiary,
            ),
            const SizedBox(height: 12),
            const Text(
              'No comments yet',
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Add a note to slide $slideNumber to start a review.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11,
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => addCommentToSlide(context, ref),
              icon: const Icon(Icons.add_comment_outlined, size: 15),
              label: const Text('New Comment', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slideGroup(
    BuildContext context,
    WidgetRef ref,
    int slideIndex,
    List<Comment> comments,
    EditorState editorState,
    EditorController editorNotifier,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => editorNotifier.selectSlide(slideIndex),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: editorState.currentSlideIndex == slideIndex
                        ? AppColors.accent
                        : AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    'Slide ${slideIndex + 1}',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: editorState.currentSlideIndex == slideIndex
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${comments.length}',
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 10,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final comment in comments)
          _CommentTile(
            comment: comment,
            selected: editorState.selectedCommentId == comment.id,
            onTap: () {
              editorNotifier.selectSlide(slideIndex);
              editorNotifier.selectComment(comment.id);
            },
            onDelete: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete this comment?'),
                  content: Text(comment.message),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirmed != true) return;
              ref
                  .read(presentationControllerProvider.notifier)
                  .deleteComment(slideIndex, comment.id);
              if (editorState.selectedCommentId == comment.id) {
                editorNotifier.selectComment(null);
              }
            },
          ),
      ],
    );
  }
}

class _CommentTile extends StatelessWidget {
  final Comment comment;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _CommentTile({
    required this.comment,
    required this.selected,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final initial = comment.author.trim().isEmpty
        ? '?'
        : comment.author.trim()[0].toUpperCase();
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 3, 8, 3),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected ? AppColors.accentTint : AppColors.surface,
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 9,
                  backgroundColor: AppColors.accent,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 9,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    comment.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Delete comment',
                  iconSize: 13,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 22,
                    minHeight: 22,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              comment.message,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11.5,
                height: 1.3,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTime(comment.createdAt),
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 9,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.month}/${local.day}/${local.year} $hour:$minute';
  }
}
