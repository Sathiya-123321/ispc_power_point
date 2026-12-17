import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_layout.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/animation_effect.dart';
import '../../../data/models/slide.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import '../animations/animation_utils.dart';
import '../dialogs/animation_preview_dialog.dart';

/// Docked, real Animation Pane. It lists the slide's actual playback sequence
/// and edits the same model used by Slide Show.
class AnimationPane extends ConsumerWidget {
  const AnimationPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    if (presentation.slides.isEmpty) return const SizedBox.shrink();
    final slideIndex = editorState.currentSlideIndex.clamp(
      0,
      presentation.slides.length - 1,
    );
    final slide = presentation.slides[slideIndex];
    final animations = slide.animations;
    debugPrint(
      '[PANE DEBUG] editorIndex=${editorState.currentSlideIndex} '
      'paneIndex=$slideIndex slide=${slide.id} '
      'animations=${animations.length}',
    );

    final isMobile = useMobileLayout(context);
    return Container(
      width: isMobile ? double.infinity : 286,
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
            padding: const EdgeInsets.only(left: 12, right: 2),
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.play_circle_outline,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 7),
                const Expanded(
                  child: Text(
                    'Animation Pane',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Play all animations',
                  onPressed: animations.isEmpty
                      ? null
                      : () =>
                            showAnimationPreview(context, presentation, slide),
                  icon: const Icon(Icons.play_arrow, size: 18),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Close Animation Pane',
                  onPressed: () => editorNotifier.toggleAnimationPane(false),
                  icon: const Icon(Icons.close, size: 16),
                ),
              ],
            ),
          ),
          Expanded(
            child: animations.isEmpty
                ? const _EmptyPane()
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: animations.length,
                    itemBuilder: (context, index) {
                      final animation = animations[index];
                      return _AnimationRow(
                        index: index,
                        animation: animation,
                        slide: slide,
                        selected:
                            editorState.selectedAnimationId == animation.id,
                        onSelect: () => editorNotifier.selectAnimation(
                          animation.id,
                          animation.elementId,
                        ),
                        onRemove: () {
                          presNotifier.removeAnimation(
                            slideIndex,
                            animation.id,
                          );
                          if (editorState.selectedAnimationId == animation.id) {
                            editorNotifier.clearAnimationSelection();
                          }
                        },
                        onMoveEarlier: index == 0
                            ? null
                            : () {
                                if (presNotifier.moveAnimation(
                                  slideIndex,
                                  animation.id,
                                  -1,
                                )) {
                                  editorNotifier.selectAnimation(
                                    animation.id,
                                    animation.elementId,
                                  );
                                }
                              },
                        onMoveLater: index == animations.length - 1
                            ? null
                            : () {
                                if (presNotifier.moveAnimation(
                                  slideIndex,
                                  animation.id,
                                  1,
                                )) {
                                  editorNotifier.selectAnimation(
                                    animation.id,
                                    animation.elementId,
                                  );
                                }
                              },
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 7, 8, 8),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.tips_and_updates_outlined,
                  size: 13,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    animations.isEmpty
                        ? 'Select an object, then choose an animation.'
                        : 'Click a row to edit Start, Duration, or Delay.',
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 10,
                      color: AppColors.textSecondary,
                      height: 1.2,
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
}

class _EmptyPane extends StatelessWidget {
  const _EmptyPane();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.animation_outlined, size: 34, color: AppColors.disabled),
            SizedBox(height: 10),
            Text(
              'No animations on this slide',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Select an object on the slide and choose an effect in the '
              'Animations ribbon.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 10.5,
                color: AppColors.textSecondary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimationRow extends StatelessWidget {
  final int index;
  final AnimationEffect animation;
  final Slide slide;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onRemove;
  final VoidCallback? onMoveEarlier;
  final VoidCallback? onMoveLater;

  const _AnimationRow({
    required this.index,
    required this.animation,
    required this.slide,
    required this.selected,
    required this.onSelect,
    required this.onRemove,
    required this.onMoveEarlier,
    required this.onMoveLater,
  });

  @override
  Widget build(BuildContext context) {
    final startLabel = animation.isTriggered
        ? 'On Click of ${animationObjectName(slide, animation.triggerElementId)}'
        : animation.start.label;
    return Material(
      color: selected ? AppColors.accentTint : Colors.transparent,
      child: InkWell(
        onTap: onSelect,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 5, 2, 5),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.divider)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 18,
                child: Text(
                  '${index + 1}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                animation.type.icon,
                size: 16,
                color: selected ? AppColors.accent : AppColors.text,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      animation.type.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    Text(
                      animationObjectName(slide, animation.elementId),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Row(
                      children: [
                        if (animation.isTriggered) ...[
                          const Icon(
                            Icons.bolt,
                            size: 11,
                            color: Color(0xFF986F0B),
                          ),
                          const SizedBox(width: 2),
                        ],
                        Flexible(
                          child: Text(
                            startLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 9.5,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Animation options',
                padding: EdgeInsets.zero,
                iconSize: 16,
                onSelected: (value) {
                  switch (value) {
                    case 'remove':
                      onRemove();
                    case 'earlier':
                      onMoveEarlier?.call();
                    case 'later':
                      onMoveLater?.call();
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'earlier',
                    height: 32,
                    enabled: onMoveEarlier != null,
                    child: const Text('Move Earlier'),
                  ),
                  PopupMenuItem(
                    value: 'later',
                    height: 32,
                    enabled: onMoveLater != null,
                    child: const Text('Move Later'),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'remove',
                    height: 32,
                    child: Text('Remove'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
