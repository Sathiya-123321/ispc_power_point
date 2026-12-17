import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_layout.dart';

import '../../../core/theme/app_colors.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';

class FormatTextPane extends ConsumerStatefulWidget {
  const FormatTextPane({super.key});

  @override
  ConsumerState<FormatTextPane> createState() => _FormatTextPaneState();
}

class _FormatTextPaneState extends ConsumerState<FormatTextPane> {
  bool _textFillExpanded = true;
  bool _textOutlineExpanded = false;
  bool _textEffectsExpanded = false;
  bool _spacingExpanded = true;
  bool _bulletsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final presNotifier = ref.read(presentationControllerProvider.notifier);

    final selectedElement = presNotifier.getElement(
      editorState.currentSlideIndex,
      editorState.selectedElementId,
    );

    final isMobile = useMobileLayout(context);
    return Container(
      width: isMobile ? double.infinity : 300,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: isMobile
            ? null
            : const Border(
                left: BorderSide(color: AppColors.border, width: 1.0),
              ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border(
                bottom: BorderSide(color: AppColors.border, width: 1.0),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.format_color_text,
                  size: 16,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Format Text',
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(
                    Icons.close,
                    size: 15,
                    color: AppColors.textSecondary,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 24,
                    minHeight: 24,
                  ),
                  tooltip: 'Close Pane',
                  onPressed: () => editorNotifier.toggleFormatTextPane(false),
                ),
              ],
            ),
          ),

          // Scrollable Sections
          Expanded(
            child: selectedElement == null
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text(
                        'Select a text box or placeholder to edit text formatting options.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Segoe UI',
                          color: AppColors.textTertiary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(12.0),
                    children: [
                      // 1. Text Fill
                      _buildSectionHeader(
                        title: 'Text Fill',
                        isExpanded: _textFillExpanded,
                        onTap: () => setState(
                          () => _textFillExpanded = !_textFillExpanded,
                        ),
                      ),
                      if (_textFillExpanded)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 8.0,
                            top: 8.0,
                            bottom: 12.0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Color',
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  _buildColorSwatch(
                                    Colors.black,
                                    selectedElement.fontColor == Colors.black,
                                    () {
                                      presNotifier.updateElementFormatting(
                                        editorState.currentSlideIndex,
                                        selectedElement.id,
                                        fontColor: Colors.black,
                                      );
                                    },
                                  ),
                                  _buildColorSwatch(
                                    const Color(0xFFD24726),
                                    selectedElement.fontColor ==
                                        const Color(0xFFD24726),
                                    () {
                                      presNotifier.updateElementFormatting(
                                        editorState.currentSlideIndex,
                                        selectedElement.id,
                                        fontColor: const Color(0xFFD24726),
                                      );
                                    },
                                  ),
                                  _buildColorSwatch(
                                    const Color(0xFF2B579A),
                                    selectedElement.fontColor ==
                                        const Color(0xFF2B579A),
                                    () {
                                      presNotifier.updateElementFormatting(
                                        editorState.currentSlideIndex,
                                        selectedElement.id,
                                        fontColor: const Color(0xFF2B579A),
                                      );
                                    },
                                  ),
                                  _buildColorSwatch(
                                    const Color(0xFF107C41),
                                    selectedElement.fontColor ==
                                        const Color(0xFF107C41),
                                    () {
                                      presNotifier.updateElementFormatting(
                                        editorState.currentSlideIndex,
                                        selectedElement.id,
                                        fontColor: const Color(0xFF107C41),
                                      );
                                    },
                                  ),
                                  _buildColorSwatch(
                                    const Color(0xFFE38800),
                                    selectedElement.fontColor ==
                                        const Color(0xFFE38800),
                                    () {
                                      presNotifier.updateElementFormatting(
                                        editorState.currentSlideIndex,
                                        selectedElement.id,
                                        fontColor: const Color(0xFFE38800),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                      // 2. Text Outline
                      _buildSectionHeader(
                        title: 'Text Outline',
                        isExpanded: _textOutlineExpanded,
                        onTap: () => setState(
                          () => _textOutlineExpanded = !_textOutlineExpanded,
                        ),
                      ),
                      if (_textOutlineExpanded)
                        const Padding(
                          padding: EdgeInsets.only(
                            left: 8.0,
                            top: 6.0,
                            bottom: 12.0,
                          ),
                          child: Text(
                            'Solid Line, Gradient Line, Width (1 pt)',
                            style: TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 11,
                              color: Color(0xFF555555),
                            ),
                          ),
                        ),

                      // 3. Text Effects (Shadow, Reflection)
                      _buildSectionHeader(
                        title: 'Text Effects',
                        isExpanded: _textEffectsExpanded,
                        onTap: () => setState(
                          () => _textEffectsExpanded = !_textEffectsExpanded,
                        ),
                      ),
                      if (_textEffectsExpanded)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 8.0,
                            top: 6.0,
                            bottom: 12.0,
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: selectedElement.hasShadow,
                                onChanged: (v) {
                                  presNotifier.updateElementFormatting(
                                    editorState.currentSlideIndex,
                                    selectedElement.id,
                                    hasShadow: v ?? false,
                                  );
                                },
                              ),
                              const Text(
                                'Drop Shadow',
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // 4. Spacing (Character Spacing, Line Spacing)
                      _buildSectionHeader(
                        title: 'Spacing',
                        isExpanded: _spacingExpanded,
                        onTap: () => setState(
                          () => _spacingExpanded = !_spacingExpanded,
                        ),
                      ),
                      if (_spacingExpanded)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 8.0,
                            top: 6.0,
                            bottom: 12.0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'Letter Spacing: ',
                                    style: TextStyle(
                                      fontFamily: 'Segoe UI',
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    '${selectedElement.letterSpacing.toStringAsFixed(1)} px',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              Slider(
                                value: selectedElement.letterSpacing.clamp(
                                  -2.0,
                                  10.0,
                                ),
                                min: -2.0,
                                max: 10.0,
                                onChanged: (v) {
                                  presNotifier.updateElementFormatting(
                                    editorState.currentSlideIndex,
                                    selectedElement.id,
                                    letterSpacing: v,
                                  );
                                },
                              ),
                              Row(
                                children: [
                                  const Text(
                                    'Line Spacing: ',
                                    style: TextStyle(
                                      fontFamily: 'Segoe UI',
                                      fontSize: 11,
                                    ),
                                  ),
                                  Text(
                                    '${selectedElement.lineSpacing.toStringAsFixed(1)}x',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              Slider(
                                value: selectedElement.lineSpacing.clamp(
                                  1.0,
                                  3.0,
                                ),
                                min: 1.0,
                                max: 3.0,
                                onChanged: (v) {
                                  presNotifier.updateElementFormatting(
                                    editorState.currentSlideIndex,
                                    selectedElement.id,
                                    lineSpacing: v,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                      // 5. Bullets & Lists
                      _buildSectionHeader(
                        title: 'Bullets & Numbering',
                        isExpanded: _bulletsExpanded,
                        onTap: () => setState(
                          () => _bulletsExpanded = !_bulletsExpanded,
                        ),
                      ),
                      if (_bulletsExpanded)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 8.0,
                            top: 6.0,
                            bottom: 12.0,
                          ),
                          child: Row(
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.format_list_bulleted,
                                  size: 14,
                                ),
                                label: const Text(
                                  'Bullets',
                                  style: TextStyle(fontSize: 11),
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: selectedElement.isBullet
                                      ? AppColors.selectedFill
                                      : null,
                                ),
                                onPressed: () {
                                  presNotifier.updateElementFormatting(
                                    editorState.currentSlideIndex,
                                    selectedElement.id,
                                    isBullet: !selectedElement.isBullet,
                                    isNumbered: false,
                                  );
                                },
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.format_list_numbered,
                                  size: 14,
                                ),
                                label: const Text(
                                  'Numbers',
                                  style: TextStyle(fontSize: 11),
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: selectedElement.isNumbered
                                      ? AppColors.selectedFill
                                      : null,
                                ),
                                onPressed: () {
                                  presNotifier.updateElementFormatting(
                                    editorState.currentSlideIndex,
                                    selectedElement.id,
                                    isNumbered: !selectedElement.isNumbered,
                                    isBullet: false,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required bool isExpanded,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          border: Border.all(color: AppColors.border, width: 1.0),
          borderRadius: BorderRadius.circular(4.0),
        ),
        child: Row(
          children: [
            Icon(
              isExpanded
                  ? Icons.keyboard_arrow_down
                  : Icons.keyboard_arrow_right,
              size: 16,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorSwatch(Color color, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 22,
        height: 22,
        margin: const EdgeInsets.only(right: 6.0),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? AppColors.accent : AppColors.borderStrong,
            width: isSelected ? 2.5 : 1.0,
          ),
        ),
      ),
    );
  }
}
