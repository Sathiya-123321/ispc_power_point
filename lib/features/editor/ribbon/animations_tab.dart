import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ribbon_commit_field.dart';
import '../../../core/widgets/ribbon_dropdown.dart';
import '../../../core/widgets/ribbon_group_box.dart';
import '../../../core/widgets/ribbon_large_button.dart';
import '../../../core/widgets/ribbon_menu.dart';
import '../../../core/widgets/ribbon_small_button.dart';
import '../../../data/models/animation_effect.dart';
import '../../../data/models/slide.dart';
import '../../../data/models/slide_element.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import '../animations/animation_utils.dart';
import '../dialogs/animation_preview_dialog.dart';

/// PowerPoint 365-style Animations tab.
///
/// Everything here edits the real ordered [Slide.animations] sequence used by
/// Slide Show and the Animation Pane. There are no toast-only placeholders:
/// every visible command either changes the model or reports why it cannot.
class AnimationsTab extends ConsumerStatefulWidget {
  const AnimationsTab({super.key});

  @override
  ConsumerState<AnimationsTab> createState() => _AnimationsTabState();
}

class _AnimationsTabState extends ConsumerState<AnimationsTab> {
  static const _uuid = Uuid();

  int get _slideIndex {
    final presentation = ref.read(presentationControllerProvider);
    final index = ref.read(editorControllerProvider).currentSlideIndex;
    if (presentation.slides.isEmpty) return 0;
    return index.clamp(0, presentation.slides.length - 1);
  }

  Slide get _slide {
    final presentation = ref.read(presentationControllerProvider);
    if (presentation.slides.isEmpty) {
      return Slide.createDefault(index: 1);
    }
    return presentation.slides[_slideIndex];
  }

  String? get _targetElementId {
    final editor = ref.read(editorControllerProvider);
    final slide = _slide;
    final candidate = editor.selectedElementId ?? editor.lastSelectedElementId;
    if (candidate == null) return null;
    return slide.elements.any((element) => element.id == candidate)
        ? candidate
        : null;
  }

  AnimationEffect? get _activeAnimation {
    final slide = _slide;
    final selectedId = ref.read(editorControllerProvider).selectedAnimationId;
    if (selectedId != null) {
      for (final animation in slide.animations) {
        if (animation.id == selectedId) return animation;
      }
    }
    final target = _targetElementId;
    if (target == null) return null;
    final matches = slide.animations
        .where((animation) => animation.elementId == target)
        .toList();
    return matches.isEmpty ? null : matches.last;
  }

  Future<void> _previewLatestSlide() async {
    final latestPresentation = ref.read(presentationControllerProvider);
    final latestIndex = ref.read(editorControllerProvider).currentSlideIndex;
    if (latestPresentation.slides.isEmpty) {
      _notify('No slide available to preview.');
      return;
    }
    final safeIndex = latestIndex.clamp(
      0,
      latestPresentation.slides.length - 1,
    );
    final latestSlide = latestPresentation.slides[safeIndex];
    debugPrint(
      '[ANIMATION PREVIEW REQUEST] '
      'slide=${latestSlide.id} '
      'elements=${latestSlide.elements.length} '
      'animations=${latestSlide.animations.length}',
    );
    await showAnimationPreview(context, latestPresentation, latestSlide);
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 1200),
      ),
    );
  }

  void _applyType(AnimationType type, {required bool append}) {
    final target = _targetElementId;
    if (target == null) {
      _notify('Select an object on the slide first.');
      return;
    }

    final slide = _slide;
    final editor = ref.read(editorControllerProvider);
    final presNotifier = ref.read(presentationControllerProvider.notifier);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    AnimationEffect? existing;
    if (!append) {
      final selectedId = editor.selectedAnimationId;
      if (selectedId != null) {
        for (final animation in slide.animations) {
          if (animation.id == selectedId && animation.elementId == target) {
            existing = animation;
            break;
          }
        }
      }
      if (existing == null) {
        final matches = slide.animations
            .where((animation) => animation.elementId == target)
            .toList();
        if (matches.isNotEmpty) existing = matches.last;
      }
    }

    final String animationId;
    if (existing != null) {
      presNotifier.updateAnimation(
        _slideIndex,
        existing.id,
        (animation) => animation.copyWith(
          type: type,
          option: type.defaultOption,
          durationMs: type.defaultDurationMs,
        ),
      );
      animationId = existing.id;
    } else {
      final animation = AnimationEffect(
        id: _uuid.v4(),
        elementId: target,
        type: type,
        option: type.defaultOption,
        durationMs: type.defaultDurationMs,
      );
      presNotifier.addAnimation(_slideIndex, animation);
      animationId = animation.id;
    }

    editorNotifier.selectAnimation(animationId, target);
    final savedSlide = ref
        .read(presentationControllerProvider)
        .slides[_slideIndex];
    debugPrint(
      '[ANIMATION DEBUG] index=$_slideIndex '
      'slide=${savedSlide.id} target=$target '
      'type=${type.label} total=${savedSlide.animations.length}',
    );
    _notify(
      '${existing != null ? 'Applied' : 'Added'} ${type.label} to '
      '${animationObjectName(slide, target)}.',
    );
  }

  List<PopupMenuEntry<AnimationType>> _animationMenuItems() {
    final activeType = _activeAnimation?.type;
    final items = <PopupMenuEntry<AnimationType>>[];
    for (final kind in AnimationKind.values) {
      final types = AnimationType.byKind(kind);
      if (types.isEmpty) continue;
      items.add(
        PopupMenuItem<AnimationType>(
          enabled: false,
          height: 26,
          child: Text(
            kind.label,
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF605E5C),
            ),
          ),
        ),
      );
      for (final type in types) {
        items.add(
          PopupMenuItem<AnimationType>(
            value: type,
            height: 30,
            child: Row(
              children: [
                Icon(type.icon, size: 16, color: AppColors.text),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    type.label,
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                    ),
                  ),
                ),
                if (type == activeType)
                  const Icon(Icons.check, size: 14, color: AppColors.accent),
              ],
            ),
          ),
        );
      }
    }
    return items;
  }

  Future<void> _showAnimationMenu(
    BuildContext anchor, {
    required bool append,
  }) async {
    final selected = await showRibbonMenu<AnimationType>(
      anchor: anchor,
      items: _animationMenuItems(),
    );
    if (selected != null) _applyType(selected, append: append);
  }

  Future<void> _showAnimationGallery({required bool append}) async {
    final selected = await showDialog<AnimationType>(
      context: context,
      builder: (dialogContext) {
        final screenSize = MediaQuery.of(dialogContext).size;
        return Dialog(
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 900,
              maxHeight: screenSize.height * 0.86,
            ),
            child: SizedBox(
              width: screenSize.width * 0.88,
              height: screenSize.height * 0.82,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 10, 10),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Animation Gallery',
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Choose an animation effect for the selected object',
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 11,
                                  color: Color(0xFF605E5C),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.pop(dialogContext),
                          icon: const Icon(Icons.close, size: 19),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final kind in AnimationKind.values) ...[
                            _buildAnimationCategory(kind, dialogContext),
                            const SizedBox(height: 20),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (selected != null) {
      _applyType(selected, append: append);
    }
  }

  Widget _buildAnimationCategory(
    AnimationKind kind,
    BuildContext dialogContext,
  ) {
    final types = AnimationType.byKind(kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            kind.label.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: types.map((type) {
            final isSelected = _activeAnimation?.type == type;
            return SizedBox(
              width: 112,
              height: 82,
              child: Material(
                color: isSelected ? AppColors.accentTint : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                  side: BorderSide(
                    color: isSelected ? AppColors.accent : AppColors.border,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.pop(dialogContext, type),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        type.icon,
                        size: 27,
                        color: isSelected
                            ? AppColors.accent
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 7),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          type.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            fontSize: 10,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> _showEffectOptions(BuildContext anchor) async {
    final animation = _activeAnimation;
    if (animation == null || !animation.type.hasOptions) return;
    final option = await showRibbonMenu<String>(
      anchor: anchor,
      items: [
        for (final item in animation.type.options)
          ribbonMenuItem(
            value: item.value,
            label: item.label,
            checked: animation.effectiveOption == item.value,
          ),
      ],
    );
    if (option == null) return;
    _updateActive((effect) => effect.copyWith(option: option));
  }

  Future<void> _showTriggerDialog() async {
    final animation = _activeAnimation;
    if (animation == null) {
      _notify('Apply an animation first, then choose its trigger.');
      return;
    }
    final slide = _slide;
    final result = await showDialog<_TriggerSelection>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Trigger',
          style: TextStyle(fontFamily: 'Segoe UI', fontSize: 16),
        ),
        contentPadding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
        content: SizedBox(
          width: 340,
          height: 350,
          child: ListView(
            children: [
              ListTile(
                dense: true,
                leading: const Icon(Icons.format_list_numbered, size: 18),
                title: const Text(
                  'Start with the animation sequence',
                  style: TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
                ),
                selected: !animation.isTriggered,
                onTap: () => Navigator.pop(ctx, const _TriggerSelection('')),
              ),
              const Divider(height: 1),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Text(
                  'Start effect on click of:',
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF605E5C),
                  ),
                ),
              ),
              for (final element in slide.elements)
                ListTile(
                  dense: true,
                  leading: Icon(_elementIcon(element.type), size: 18),
                  title: Text(
                    animationObjectName(slide, element.id),
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                    ),
                  ),
                  selected: animation.triggerElementId == element.id,
                  onTap: () =>
                      Navigator.pop(ctx, _TriggerSelection(element.id)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;

    final index = _slideIndex;
    final current = ref
        .read(presentationControllerProvider)
        .slides[index]
        .animations
        .where((item) => item.id == animation.id)
        .firstOrNull;
    if (current == null) return;
    ref
        .read(presentationControllerProvider.notifier)
        .updateAnimation(
          index,
          animation.id,
          (item) => item.copyWith(triggerElementId: result.elementId),
        );
    _notify(
      result.elementId.isEmpty
          ? 'Trigger removed; the effect is back in the sequence.'
          : 'Effect now starts on click of '
                '${animationObjectName(_slide, result.elementId)}.',
    );
  }

  void _togglePainter() {
    final editor = ref.read(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    if (editor.isAnimationPainterActive) {
      editorNotifier.clearAnimationPainter();
      _notify('Animation Painter off.');
      return;
    }

    final target = _activeAnimation?.elementId ?? _targetElementId;
    if (target == null) {
      _notify('Select an animated object to copy its animation.');
      return;
    }
    final effects = _slide.animations
        .where((animation) => animation.elementId == target)
        .toList();
    if (effects.isEmpty) {
      _notify('The selected object has no animation to copy.');
      return;
    }
    editorNotifier.setAnimationPainter(effects);
    _notify(
      'Animation Painter: click another object to apply '
      '${effects.length} ${effects.length == 1 ? 'animation' : 'animations'} '
      'from ${animationObjectName(_slide, target)}.',
    );
  }

  void _updateActive(AnimationEffect Function(AnimationEffect) update) {
    final animation = _activeAnimation;
    if (animation == null) return;
    ref
        .read(presentationControllerProvider.notifier)
        .updateAnimation(_slideIndex, animation.id, update);
  }

  void _setDurationSeconds(String value) {
    final seconds = double.tryParse(value.trim());
    if (seconds == null) return;
    final ms = (seconds * 1000).round().clamp(10, 60000);
    _updateActive((animation) => animation.copyWith(durationMs: ms));
  }

  void _setDelaySeconds(String value) {
    final seconds = double.tryParse(value.trim());
    if (seconds == null) return;
    final ms = (seconds * 1000).round().clamp(0, 60000);
    _updateActive((animation) => animation.copyWith(delayMs: ms));
  }

  void _moveActive(int delta) {
    final animation = _activeAnimation;
    if (animation == null) return;
    final notifier = ref.read(presentationControllerProvider.notifier);
    if (notifier.moveAnimation(_slideIndex, animation.id, delta)) {
      ref
          .read(editorControllerProvider.notifier)
          .selectAnimation(animation.id, animation.elementId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    if (presentation.slides.isEmpty) return const SizedBox.shrink();

    final slideIndex = editorState.currentSlideIndex.clamp(
      0,
      presentation.slides.length - 1,
    );
    final slide = presentation.slides[slideIndex];
    final active = _activeAnimation;
    final activeIndex = active == null
        ? -1
        : slide.animations.indexWhere((item) => item.id == active.id);
    final painterActive = editorState.isAnimationPainterActive;

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        height: 128,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            RibbonGroupBox(
              title: 'Preview',
              child: RibbonLargeButton(
                label: 'Preview',
                icon: Icons.play_arrow_outlined,
                width: 58,
                onPressed: _previewLatestSlide,
              ),
            ),
            RibbonGroupBox(
              title: 'Animation',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final type in AnimationType.galleryTypes)
                    _AnimationTile(
                      type: type,
                      selected: active?.type == type,
                      onTap: () => _applyType(type, append: false),
                    ),
                  Builder(
                    builder: (anchorContext) => Tooltip(
                      message: 'More animation effects',
                      child: InkWell(
                        onTap: () => _showAnimationGallery(append: false),
                        child: const SizedBox(
                          width: 20,
                          height: 54,
                          child: Icon(
                            Icons.keyboard_arrow_down,
                            size: 18,
                            color: Color(0xFF605E5C),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            RibbonGroupBox(
              title: 'Advanced Animation',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Builder(
                    builder: (anchorContext) => RibbonLargeButton(
                      label: 'Add Animation',
                      icon: Icons.add_circle_outline,
                      hasDropdown: true,
                      width: 92,
                      onPressed: () =>
                          _showAnimationMenu(anchorContext, append: true),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Builder(
                        builder: (anchorContext) {
                          final hasOptions = active?.type.hasOptions ?? false;
                          return Tooltip(
                            message: hasOptions
                                ? 'Effect Options'
                                : 'This effect has no options',
                            child: RibbonSmallButton(
                              label: 'Effect Options',
                              icon: Icons.tune,
                              hasDropdown: hasOptions,
                              isEnabled: hasOptions,
                              onPressed: hasOptions
                                  ? () => _showEffectOptions(anchorContext)
                                  : null,
                            ),
                          );
                        },
                      ),
                      RibbonSmallButton(
                        label: 'Trigger',
                        icon: Icons.bolt_outlined,
                        hasDropdown: true,
                        isEnabled: active != null,
                        onPressed: active != null ? _showTriggerDialog : null,
                      ),
                      RibbonSmallButton(
                        label: 'Animation Pane',
                        icon: Icons.playlist_play,
                        isEnabled: true,
                        isToggled: editorState.isAnimationPaneOpen,
                        onPressed: () => ref
                            .read(editorControllerProvider.notifier)
                            .toggleAnimationPane(),
                      ),
                      RibbonSmallButton(
                        label: 'Animation Painter',
                        icon: Icons.format_paint_outlined,
                        isEnabled: active != null || painterActive,
                        isToggled: painterActive,
                        onPressed: _togglePainter,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            RibbonGroupBox(
              title: 'Timing',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 38,
                            child: Text(
                              'Start:',
                              style: TextStyle(
                                fontFamily: 'Segoe UI',
                                fontSize: 10,
                                color: AppColors.lightText,
                              ),
                            ),
                          ),
                          RibbonDropdown<AnimationStart>(
                            width: 112,
                            height: 22,
                            value: active?.start ?? AnimationStart.onClick,
                            items: [
                              for (final start in AnimationStart.values)
                                DropdownMenuItem(
                                  value: start,
                                  child: Text(start.label),
                                ),
                            ],
                            onChanged: active == null
                                ? null
                                : (value) {
                                    if (value == null) return;
                                    _updateActive(
                                      (animation) =>
                                          animation.copyWith(start: value),
                                    );
                                  },
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 48,
                            child: Text(
                              'Duration:',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: 'Segoe UI',
                                fontSize: 10,
                                color: AppColors.lightText,
                              ),
                            ),
                          ),
                          RibbonCommitField(
                            enabled: active != null,
                            width: 44,
                            value: active == null
                                ? '0.50'
                                : (active.durationMs / 1000).toStringAsFixed(2),
                            tooltip: 'Duration in seconds',
                            onCommit: _setDurationSeconds,
                          ),
                          RibbonStepButtons(
                            enabled: active != null,
                            onUp: () => _updateActive(
                              (animation) => animation.copyWith(
                                durationMs: (animation.durationMs + 250).clamp(
                                  10,
                                  60000,
                                ),
                              ),
                            ),
                            onDown: () => _updateActive(
                              (animation) => animation.copyWith(
                                durationMs: (animation.durationMs - 250).clamp(
                                  10,
                                  60000,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          const SizedBox(
                            width: 34,
                            child: Text(
                              'Delay:',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: 'Segoe UI',
                                fontSize: 10,
                                color: AppColors.lightText,
                              ),
                            ),
                          ),
                          RibbonCommitField(
                            enabled: active != null,
                            width: 44,
                            value: active == null
                                ? '0.00'
                                : (active.delayMs / 1000).toStringAsFixed(2),
                            tooltip: 'Delay in seconds',
                            onCommit: _setDelaySeconds,
                          ),
                          RibbonStepButtons(
                            enabled: active != null,
                            onUp: () => _updateActive(
                              (animation) => animation.copyWith(
                                delayMs: (animation.delayMs + 250).clamp(
                                  0,
                                  60000,
                                ),
                              ),
                            ),
                            onDown: () => _updateActive(
                              (animation) => animation.copyWith(
                                delayMs: (animation.delayMs - 250).clamp(
                                  0,
                                  60000,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RibbonSmallButton(
                        label: 'Move Earlier',
                        icon: Icons.keyboard_arrow_up,
                        isEnabled: activeIndex > 0,
                        onPressed: activeIndex > 0
                            ? () => _moveActive(-1)
                            : null,
                      ),
                      RibbonSmallButton(
                        label: 'Move Later',
                        icon: Icons.keyboard_arrow_down,
                        isEnabled:
                            activeIndex >= 0 &&
                            activeIndex < slide.animations.length - 1,
                        onPressed:
                            activeIndex >= 0 &&
                                activeIndex < slide.animations.length - 1
                            ? () => _moveActive(1)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimationTile extends StatelessWidget {
  final AnimationType type;
  final bool selected;
  final VoidCallback onTap;

  const _AnimationTile({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '${type.label} (${type.kind.label})',
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 47,
          height: 54,
          margin: const EdgeInsets.only(right: 2),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE1DFDD) : Colors.transparent,
            border: Border.all(
              color: selected ? AppColors.accent : const Color(0xFFE1DFDD),
              width: selected ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                type.icon,
                size: 18,
                color: selected ? AppColors.accent : AppColors.text,
              ),
              const SizedBox(height: 2),
              Text(
                type.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 8.5,
                  height: 1.05,
                  color: selected ? AppColors.accent : AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TriggerSelection {
  final String elementId;

  const _TriggerSelection(this.elementId);
}

IconData _elementIcon(SlideElementType type) {
  return switch (type) {
    SlideElementType.text => Icons.text_fields,
    SlideElementType.shape => Icons.category_outlined,
    SlideElementType.image => Icons.image_outlined,
    SlideElementType.table => Icons.grid_on_outlined,
    SlideElementType.audio => Icons.audiotrack_outlined,
    SlideElementType.video => Icons.videocam_outlined,
    SlideElementType.zoom => Icons.zoom_in_outlined,
    SlideElementType.chart => Icons.insert_chart_outlined,
    SlideElementType.smartart => Icons.account_tree_outlined,
    SlideElementType.model3d => Icons.view_in_ar_outlined,
    SlideElementType.icon => Icons.emoji_symbols_outlined,
  };
}
