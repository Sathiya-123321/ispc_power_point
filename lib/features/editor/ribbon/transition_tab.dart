import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ribbon_commit_field.dart';
import '../../../core/widgets/ribbon_dropdown.dart';
import '../../../core/widgets/ribbon_group_box.dart';
import '../../../core/widgets/ribbon_large_button.dart';
import '../../../core/widgets/ribbon_menu.dart';
import '../../../core/widgets/ribbon_small_button.dart';
import '../../../data/models/presentation.dart';
import '../../../data/models/slide.dart';
import '../../../data/models/transition_effect.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import '../../editor/canvas/slide_preview.dart';
import '../../present/slide_transition_view.dart';

/// PowerPoint 365-style Transitions tab.
///
/// The tab edits the currently selected slide and shares its playback widget
/// with Slide Show, so Preview and the real presentation are identical.
class TransitionTab extends ConsumerStatefulWidget {
  const TransitionTab({super.key});

  @override
  ConsumerState<TransitionTab> createState() => _TransitionTabState();
}

class _TransitionTabState extends ConsumerState<TransitionTab> {
  static const List<SlideTransitionType> _galleryTypes = [
    SlideTransitionType.none,
    SlideTransitionType.morph,
    SlideTransitionType.fade,
    SlideTransitionType.push,
    SlideTransitionType.wipe,
    SlideTransitionType.split,
    SlideTransitionType.reveal,
    SlideTransitionType.randomBars,
  ];

  int get _slideIndex {
    final presentation = ref.read(presentationControllerProvider);
    final index = ref.read(editorControllerProvider).currentSlideIndex;
    if (presentation.slides.isEmpty) return 0;
    return index.clamp(0, presentation.slides.length - 1);
  }

  TransitionEffect get _current =>
      ref.read(presentationControllerProvider).slides[_slideIndex].transition;

  void _apply(TransitionEffect next) {
    ref
        .read(presentationControllerProvider.notifier)
        .updateSlideTransition(_slideIndex, next);
  }

  void _selectType(SlideTransitionType type) {
    final current = _current;
    final next = current.copyWith(type: type, option: type.defaultOption);
    if (type != current.type) {
      _apply(next);
    }
    if (type != SlideTransitionType.none) {
      final presentation = ref.read(presentationControllerProvider);
      final slide = presentation.slides[_slideIndex];
      _preview(context, presentation, slide.copyWith(transition: next));
    }
  }

  void _applyToAll() {
    ref
        .read(presentationControllerProvider.notifier)
        .applyTransitionToAllSlides(_current);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Transition applied to all slides.'),
        duration: Duration(milliseconds: 900),
      ),
    );
  }

  Future<T?> _showAnchoredMenu<T>(
    BuildContext anchor,
    List<PopupMenuEntry<T>> items,
  ) {
    return showRibbonMenu<T>(anchor: anchor, items: items);
  }

  Future<void> _showMoreTransitions() async {
    final selected = await showDialog<SlideTransitionType>(
      context: context,
      builder: (dialogContext) {
        final screenSize = MediaQuery.sizeOf(dialogContext);
        const subtle = <SlideTransitionType>[
          SlideTransitionType.none,
          SlideTransitionType.morph,
          SlideTransitionType.fade,
          SlideTransitionType.push,
          SlideTransitionType.wipe,
          SlideTransitionType.split,
          SlideTransitionType.reveal,
          SlideTransitionType.randomBars,
          SlideTransitionType.shape,
          SlideTransitionType.uncover,
          SlideTransitionType.cover,
          SlideTransitionType.cut,
        ];
        const exciting = <SlideTransitionType>[SlideTransitionType.dissolve];
        return Dialog(
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 840,
              maxHeight: screenSize.height * 0.84,
            ),
            child: SizedBox(
              width: screenSize.width * 0.84,
              height: screenSize.height * 0.78,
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
                                'Transition Gallery',
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Choose a transition for the selected slide',
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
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
                          _buildTransitionCategory(
                            'SUBTLE',
                            subtle,
                            dialogContext,
                          ),
                          const SizedBox(height: 20),
                          _buildTransitionCategory(
                            'EXCITING',
                            exciting,
                            dialogContext,
                          ),
                          const SizedBox(height: 20),
                          _buildUnavailableCategory(
                            'DYNAMIC CONTENT',
                            'Pan, Ferris Wheel, Conveyor, Rotate, Window, '
                                'Orbit and Fly Through are not yet supported '
                                'in this app.',
                          ),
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
      _selectType(selected);
    }
  }

  Widget _buildTransitionCategory(
    String title,
    List<SlideTransitionType> types,
    BuildContext dialogContext,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            title,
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
          spacing: 9,
          runSpacing: 9,
          children: types.map((type) {
            final isSelected = _current.type == type;
            return SizedBox(
              width: 104,
              height: 80,
              child: Material(
                color: isSelected ? AppColors.accentTint : AppColors.surface,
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
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Text(
                          type.label,
                          maxLines: 1,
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

  Widget _buildUnavailableCategory(String title, String message) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            message,
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 11,
              color: AppColors.textTertiary,
            ),
          ),
        ),
      ],
    );
  }

  List<_EffectOption> _effectOptions(TransitionEffect transition) {
    switch (transition.type) {
      case SlideTransitionType.push:
      case SlideTransitionType.wipe:
      case SlideTransitionType.cover:
      case SlideTransitionType.uncover:
        return const [
          _EffectOption('l', 'From Left'),
          _EffectOption('r', 'From Right'),
          _EffectOption('t', 'From Top'),
          _EffectOption('b', 'From Bottom'),
        ];
      case SlideTransitionType.reveal:
        return const [
          _EffectOption('l', 'From Left'),
          _EffectOption('r', 'From Right'),
          _EffectOption('lBlack', 'From Left, Through Black'),
          _EffectOption('rBlack', 'From Right, Through Black'),
        ];
      case SlideTransitionType.split:
        return const [
          _EffectOption('horzOut', 'Horizontal Out'),
          _EffectOption('horzIn', 'Horizontal In'),
          _EffectOption('vertOut', 'Vertical Out'),
          _EffectOption('vertIn', 'Vertical In'),
        ];
      case SlideTransitionType.randomBars:
        return const [
          _EffectOption('horz', 'Horizontal'),
          _EffectOption('vert', 'Vertical'),
        ];
      case SlideTransitionType.shape:
        return const [_EffectOption('in', 'In'), _EffectOption('out', 'Out')];
      case SlideTransitionType.morph:
        return const [_EffectOption('byObject', 'Objects')];
      case SlideTransitionType.none:
      case SlideTransitionType.fade:
      case SlideTransitionType.cut:
      case SlideTransitionType.dissolve:
        return const [];
    }
  }

  Future<void> _showEffectOptions(
    BuildContext anchor,
    TransitionEffect transition,
  ) async {
    final options = _effectOptions(transition);
    if (options.isEmpty) return;
    final selected = await _showAnchoredMenu<String>(
      anchor,
      options
          .map(
            (option) => PopupMenuItem<String>(
              value: option.value,
              height: 30,
              child: Row(
                children: [
                  Icon(
                    option.value == _effectiveOption(transition)
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 14,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    option.label,
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
    if (selected == null || !mounted) return;
    final updatedTransition = _current.copyWith(option: selected);
    _apply(updatedTransition);
    final presentation = ref.read(presentationControllerProvider);
    if (presentation.slides.isEmpty) return;
    final slide = presentation.slides[_slideIndex];
    _preview(
      context,
      presentation,
      slide.copyWith(transition: updatedTransition),
    );
  }

  static String _effectiveOption(TransitionEffect transition) =>
      transition.option.isEmpty
      ? transition.type.defaultOption
      : transition.option;

  void _preview(BuildContext context, Presentation presentation, Slide slide) {
    final transition = slide.transition;
    if (transition.type == SlideTransitionType.none) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No transition is applied to this slide.'),
          duration: Duration(milliseconds: 900),
        ),
      );
      return;
    }
    final slideIndex = presentation.slides.indexWhere(
      (item) => item.id == slide.id,
    );
    final previousSlide = slideIndex > 0
        ? presentation.slides[slideIndex - 1]
        : null;
    showDialog<void>(
      context: context,
      barrierColor: const Color(0xCC000000),
      builder: (ctx) => _TransitionPreviewDialog(
        presentation: presentation,
        slide: slide,
        previousSlide: previousSlide,
        transition: transition,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(presentationControllerProvider);
    final slideIndex = _slideIndex;
    final slide = presentation.slides[slideIndex];
    final transition = slide.transition;

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        height: 128,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 1. Preview
            RibbonGroupBox(
              title: 'Preview',
              height: 128,
              lightStyle: true,
              child: RibbonLargeButton(
                label: 'Preview',
                icon: Icons.play_arrow_outlined,
                width: 58,
                onPressed: () => _preview(context, presentation, slide),
              ),
            ),

            // 2. Transition gallery + per-slide options
            RibbonGroupBox(
              title: 'Transition to This Slide',
              height: 128,
              lightStyle: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: _galleryTypes.map((type) {
                      return _TransitionTile(
                        type: type,
                        selected: type == transition.type,
                        onTap: () => _selectType(type),
                      );
                    }).toList(),
                  ),
                  SizedBox(
                    width: 20,
                    height: 62,
                    child: Column(
                      children: [
                        Expanded(
                          child: Builder(
                            builder: (anchorContext) => Tooltip(
                              message: 'More Transitions',
                              child: InkWell(
                                onTap: () => _showMoreTransitions(),
                                child: const Center(
                                  child: Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Builder(
                        builder: (anchorContext) {
                          final hasOptions = _effectOptions(transition)
                              .isNotEmpty;
                          return Tooltip(
                            message: hasOptions
                                ? 'Effect Options'
                                : 'No effect options for this transition',
                            child: RibbonSmallButton(
                              label: 'Effect Options',
                              icon: Icons.tune,
                              hasDropdown: hasOptions,
                              isEnabled: hasOptions,
                              onPressed: hasOptions
                                  ? () => _showEffectOptions(
                                      anchorContext,
                                      transition,
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // 3. Timing
            RibbonGroupBox(
              title: 'Timing',
              height: 128,
              lightStyle: true,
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
                            width: 56,
                            child: Text(
                              'Sound:',
                              style: TextStyle(
                                fontFamily: 'Segoe UI',
                                fontSize: 10,
                                color: AppColors.lightText,
                              ),
                            ),
                          ),
                          Tooltip(
                            message:
                                'Click and Alert use the Windows system sounds. '
                                'PowerPoint sound files are not bundled with this build.',
                            child: RibbonDropdown<String>(
                              height: 22,
                              value: transition.sound.isEmpty
                                  ? '[No Sound]'
                                  : transition.sound,
                              items: const [
                                DropdownMenuItem(
                                  value: '[No Sound]',
                                  child: Text('[No Sound]'),
                                ),
                                DropdownMenuItem(
                                  value: 'Click',
                                  child: Text('Click'),
                                ),
                                DropdownMenuItem(
                                  value: 'Alert',
                                  child: Text('Alert'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value == null) return;
                                _apply(
                                  _current.copyWith(
                                    sound: value == '[No Sound]' ? '' : value,
                                  ),
                                );
                              },
                              width: 116,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 56,
                            child: Text(
                              'Duration:',
                              style: TextStyle(
                                fontFamily: 'Segoe UI',
                                fontSize: 10,
                                color: AppColors.lightText,
                              ),
                            ),
                          ),
                          RibbonCommitField(
                            width: 50,
                            value: (transition.durationMs / 1000)
                                .toStringAsFixed(2),
                            tooltip: 'Duration in seconds (0.10 - 10.00)',
                            onCommit: (value) {
                              final seconds = double.tryParse(value);
                              if (seconds == null) return;
                              _apply(
                                _current.copyWith(
                                  durationMs: (seconds * 1000).round().clamp(
                                    100,
                                    10000,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 2),
                          RibbonStepButtons(
                            onUp: () => _apply(
                              _current.copyWith(
                                durationMs: (transition.durationMs + 250).clamp(
                                  100,
                                  10000,
                                ),
                              ),
                            ),
                            onDown: () => _apply(
                              _current.copyWith(
                                durationMs: (transition.durationMs - 250).clamp(
                                  100,
                                  10000,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _AdvanceRow(
                        checked: transition.advanceOnClick,
                        label: 'On Mouse Click',
                        onChanged: (value) =>
                            _apply(_current.copyWith(advanceOnClick: value)),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _AdvanceCheckbox(
                            checked: transition.advanceAfter,
                            onChanged: (value) =>
                                _apply(_current.copyWith(advanceAfter: value)),
                          ),
                          const Text(
                            'After:',
                            style: TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 10,
                              color: AppColors.lightText,
                            ),
                          ),
                          const SizedBox(width: 4),
                          RibbonCommitField(
                            width: 54,
                            value: _formatClock(transition.advanceAfterMs),
                            tooltip: 'Auto-advance time (mm:ss)',
                            onCommit: (value) {
                              final ms = _parseClock(value);
                              if (ms == null) return;
                              _apply(
                                _current.copyWith(
                                  advanceAfterMs: ms.clamp(500, 600000),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  RibbonLargeButton(
                    label: 'Apply To All',
                    icon: Icons.done_all,
                    width: 66,
                    onPressed: _applyToAll,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatClock(int milliseconds) {
    final totalSeconds = (milliseconds / 1000).round();
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  static int? _parseClock(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.contains(':')) {
      final parts = trimmed.split(':');
      if (parts.length != 2) return null;
      final minutes = int.tryParse(parts[0]);
      final seconds = int.tryParse(parts[1]);
      if (minutes == null || seconds == null) return null;
      return (minutes * 60 + seconds) * 1000;
    }
    final seconds = double.tryParse(trimmed);
    if (seconds == null) return null;
    return (seconds * 1000).round();
  }
}

class _EffectOption {
  final String value;
  final String label;

  const _EffectOption(this.value, this.label);
}

class _TransitionTile extends StatelessWidget {
  final SlideTransitionType type;
  final bool selected;
  final VoidCallback onTap;
  const _TransitionTile({
    required this.type,
    required this.selected,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final accent = selected ? AppColors.accent : AppColors.textSecondary;
    return Tooltip(
      message: type.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(3),
        child: Container(
          width: 70,
          height: 62,
          margin: const EdgeInsets.only(right: 4),
          padding: const EdgeInsets.fromLTRB(2, 3, 2, 2),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentTint : AppColors.surface,
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
              width: selected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Container(
                    width: 42,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Icon(type.icon, size: 23, color: accent),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                type.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 8,
                  height: 1.0,
                  color: selected ? AppColors.accent : AppColors.text,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdvanceRow extends StatelessWidget {
  final bool checked;
  final String label;
  final ValueChanged<bool> onChanged;

  const _AdvanceRow({
    required this.checked,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _AdvanceCheckbox(checked: checked, onChanged: onChanged),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 10,
            color: AppColors.lightText,
          ),
        ),
      ],
    );
  }
}

class _AdvanceCheckbox extends StatelessWidget {
  final bool checked;
  final ValueChanged<bool> onChanged;

  const _AdvanceCheckbox({required this.checked, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 26,
      height: 24,
      child: Checkbox(
        value: checked,
        activeColor: AppColors.accent,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        onChanged: (value) => onChanged(value ?? false),
      ),
    );
  }
}

class _TransitionPreviewDialog extends StatefulWidget {
  final Presentation presentation;
  final Slide slide;
  final Slide? previousSlide;
  final TransitionEffect transition;

  const _TransitionPreviewDialog({
    required this.presentation,
    required this.slide,
    required this.previousSlide,
    required this.transition,
  });

  @override
  State<_TransitionPreviewDialog> createState() =>
      _TransitionPreviewDialogState();
}

class _TransitionPreviewDialogState extends State<_TransitionPreviewDialog> {
  int _run = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _play();
    });
  }

  void _play() {
    if (widget.transition.type == SlideTransitionType.none) return;
    if (widget.transition.sound == 'Click') {
      SystemSound.play(SystemSoundType.click);
    } else if (widget.transition.sound == 'Alert') {
      SystemSound.play(SystemSoundType.alert);
    }
    setState(() => _run++);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
              child: Row(
                children: [
                  Text(
                    'Preview: ${widget.transition.type.label} '
                    '(${(widget.transition.durationMs / 1000).toStringAsFixed(2)} s)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Segoe UI',
                      fontSize: 13,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 640,
                  maxHeight: 480,
                ),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: 800,
                      height: 600,
                      child: SlideTransitionView(
                        key: ValueKey(_run),
                        slideKey: _run,
                        transition: widget.transition,
                        initialPrevious: widget.previousSlide != null
                            ? SlidePreview(
                                presentation: widget.presentation,
                                slide: widget.previousSlide!,
                                showPlaceholders: false,
                              )
                            : const ColoredBox(color: Colors.white),
                        child: SlidePreview(
                          presentation: widget.presentation,
                          slide: widget.slide,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: _play,
                    icon: const Icon(Icons.replay, size: 18),
                    label: const Text('Play Again'),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                  ),
                  const SizedBox(width: 16),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                    child: const Text('Close'),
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
