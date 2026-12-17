import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' hide SpellCheckService;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ribbon_group_box.dart';
import '../../../core/widgets/ribbon_large_button.dart';
import '../../../core/widgets/ribbon_menu.dart';
import '../../../data/local/local_database.dart';
import '../../../data/models/comment.dart';
import '../../../data/models/presentation.dart';
import '../../../data/models/slide_element.dart';
import '../../../services/accessibility_service.dart';
import '../../../services/document_service.dart';
import '../../../services/spell_check_service.dart';
import '../../../state/editor_controller.dart';
import '../../../state/ink_controller.dart';
import '../../../state/presentation_controller.dart';
import '../../../state/ribbon_controller.dart';
import '../../../state/thesaurus_controller.dart';
import '../panes/comments_pane.dart';

// â”€â”€ Review preferences â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _ProofingLanguageController extends Notifier<String> {
  @override
  String build() => 'English (United States)';

  void setLanguage(String language) => state = language;
}

final _proofingLanguageProvider =
    NotifierProvider<_ProofingLanguageController, String>(
      _ProofingLanguageController.new,
    );

class _ReadCommentsController extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void replaceAll(Iterable<String> ids) => state = ids.toSet();

  void clear() => state = <String>{};
}

final _readCommentIdsProvider =
    NotifierProvider<_ReadCommentsController, Set<String>>(
      _ReadCommentsController.new,
    );

const List<String> _proofingLanguages = <String>[
  'English (United States)',
  'English (United Kingdom)',
  'English (Australia)',
  'English (Canada)',
  'Spanish (Spain)',
  'French (France)',
  'German (Germany)',
  'Italian (Italy)',
  'Portuguese (Brazil)',
  'Japanese',
  'Chinese (Simplified)',
  'Arabic',
];

class ReviewTab extends ConsumerStatefulWidget {
  const ReviewTab({super.key});

  @override
  ConsumerState<ReviewTab> createState() => _ReviewTabState();
}

class _ReviewTabState extends ConsumerState<ReviewTab> {
  static const _uuid = Uuid();
  final SpellCheckService _spellCheck = SpellCheckService();
  final AccessibilityService _accessibility = AccessibilityService();
  final GlobalKey _languageButtonKey = GlobalKey();

  // â”€â”€ Proofing â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  void _showInfo(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _runSpelling() {
    final language = ref.read(_proofingLanguageProvider);
    if (!language.startsWith('English')) {
      _showInfo(
        'Spelling',
        'The offline proofing dictionary supports English only. Choose an '
            'English language in Review > Language, then run Spelling again.',
      );
      return;
    }

    final presentation = ref.read(presentationControllerProvider);
    final issues = <_SpellingIssue>[];
    for (
      int slideIndex = 0;
      slideIndex < presentation.slides.length;
      slideIndex++
    ) {
      final slide = presentation.slides[slideIndex];
      for (final element in slide.elements) {
        if (element.type != SlideElementType.text) continue;
        if (element.text.trim().isEmpty) continue;
        for (final word in _spellCheck.checkSpelling(element.text)) {
          issues.add(
            _SpellingIssue(
              slideIndex: slideIndex,
              elementId: element.id,
              word: word,
              suggestions: _spellCheck.suggest(word),
            ),
          );
        }
      }
    }

    if (issues.isEmpty) {
      _showInfo(
        'Spelling',
        'Spelling check complete. No misspelled words were found.',
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => _SpellingDialog(issues: issues),
    );
  }

  void _showThesaurus() {
    final presentation = ref.read(presentationControllerProvider);
    final editorState = ref.read(editorControllerProvider);
    final snapshot = ref.read(thesaurusSelectionProvider);
    if (Platform.isWindows) {
      try {
        File(r'C:\Users\acer\AppData\Local\Temp\opencode\th_debug.log')
            .writeAsStringSync(
              '${DateTime.now().toIso8601String()} show snapshot=$snapshot '
              'selected=${editorState.selectedElementId} '
              'last=${editorState.lastSelectedElementId} '
              'slide=${editorState.currentSlideIndex}\n',
              mode: FileMode.append,
            );
      } catch (_) {}
    }

    ThesaurusSelection? target;
    if (snapshot != null &&
        snapshot.isValid &&
        presentation.slides.isNotEmpty) {
      final slideIndex = editorState.currentSlideIndex.clamp(
        0,
        presentation.slides.length - 1,
      );
      final selectedId =
          editorState.selectedElementId ?? editorState.lastSelectedElementId;
      if (snapshot.slideIndex == slideIndex &&
          snapshot.elementId == selectedId) {
        target = snapshot;
      }
    }

    ref.read(editorControllerProvider.notifier).toggleThesaurusPane(true);
    ref.read(thesaurusRequestProvider.notifier).open(target);
  }

  ({int slideIndex, String elementId, String text})? _selectedTextTarget() {
    final presentation = ref.read(presentationControllerProvider);
    final state = ref.read(editorControllerProvider);
    if (presentation.slides.isEmpty) return null;
    final index = state.currentSlideIndex.clamp(
      0,
      presentation.slides.length - 1,
    );
    final id = state.selectedElementId ?? state.lastSelectedElementId;
    if (id == null) return null;
    for (final element in presentation.slides[index].elements) {
      if (element.id == id && element.type == SlideElementType.text) {
        return (slideIndex: index, elementId: id, text: element.text);
      }
    }
    return null;
  }

  // â”€â”€ Accessibility â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  void _checkAccessibility() {
    final presentation = ref.read(presentationControllerProvider);
    final issues = _accessibility.validateAccessibility(presentation);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.accessibility_new, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Accessibility Checker',
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 520,
          height: 360,
          child: issues.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        size: 42,
                        color: Color(0xFF2E7D32),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No accessibility issues found.',
                        style: TextStyle(
                          fontFamily: 'Segoe UI',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'All slides passed the readability checks.',
                        style: TextStyle(
                          fontFamily: 'Segoe UI',
                          fontSize: 11,
                          color: Color(0xFF666666),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${issues.length} '
                      '${issues.length == 1 ? 'issue' : 'issues'} found',
                      style: const TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFB3261E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.separated(
                        itemCount: issues.length,
                        separatorBuilder: (_, _) => const Divider(height: 12),
                        itemBuilder: (context, index) => Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 16,
                              color: Color(0xFFB26A00),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                issues[index],
                                style: const TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 11.5,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAccessibilityTips() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.lightbulb_outline, size: 20),
            SizedBox(width: 8),
            Text(
              'Accessibility Tips',
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: const SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TipRow(
                icon: Icons.text_fields,
                text: 'Give every slide a clear, descriptive title.',
              ),
              _TipRow(
                icon: Icons.image_outlined,
                text: 'Add alternative text to images, charts and media.',
              ),
              _TipRow(
                icon: Icons.contrast,
                text: 'Keep text contrast strong against the background.',
              ),
              _TipRow(
                icon: Icons.format_size,
                text: 'Use at least 12pt text for projected slides.',
              ),
              _TipRow(
                icon: Icons.reorder,
                text: 'Use a logical reading order for screen readers.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAccessibilityMenu(BuildContext anchor) async {
    final choice = await showRibbonMenu<String>(
      anchor: anchor,
      items: [
        ribbonMenuItem(
          value: 'check',
          label: 'Check Accessibility',
          icon: Icons.accessibility_new,
        ),
        ribbonMenuItem(
          value: 'tips',
          label: 'Accessibility Tips',
          icon: Icons.lightbulb_outline,
        ),
      ],
    );
    if (!mounted || choice == null) return;
    if (choice == 'check') {
      _checkAccessibility();
    } else {
      _showAccessibilityTips();
    }
  }

  // â”€â”€ Insights search â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  void _showSearch() {
    final presentation = ref.read(presentationControllerProvider);
    final hits = <_SearchHit>[];

    void command(String label, IconData icon, VoidCallback action) {
      hits.add(
        _SearchHit(
          icon: icon,
          title: label,
          subtitle: 'Review command',
          isCommand: true,
          onSelect: action,
        ),
      );
    }

    command('Spelling', Icons.spellcheck, _runSpelling);
    command('Thesaurus', Icons.menu_book_outlined, _showThesaurus);
    command(
      'Check Accessibility',
      Icons.accessibility_new,
      _checkAccessibility,
    );
    command('Translate', Icons.translate, _showTranslate);
    command('Language', Icons.language, () {
      final anchor = _languageButtonKey.currentContext;
      if (anchor != null) _showLanguageMenu(anchor);
    });
    command('Mark All as Read', Icons.done_all, _markAllAsRead);
    command('Show Changes', Icons.track_changes, _showChanges);
    command('New Comment', Icons.add_comment_outlined, _newComment);
    command('Delete Comment', Icons.delete_outline, _deleteComment);
    command(
      'Previous Comment',
      Icons.navigate_before,
      () => _navigateComment(-1),
    );
    command('Next Comment', Icons.navigate_next, () => _navigateComment(1));
    command('Show Comments', Icons.comment_outlined, _toggleShowComments);
    command('Compare', Icons.compare_arrows, _comparePresentation);
    command('Hide Ink', Icons.brush_outlined, _toggleInk);
    command('Linked Notes', Icons.note_alt_outlined, _showLinkedNotes);

    for (final tab in const <String>[
      'Home',
      'Insert',
      'Design',
      'Transitions',
      'Animations',
      'Slide Show',
      'Record',
      'Review',
      'View',
      'Help',
    ]) {
      hits.add(
        _SearchHit(
          icon: Icons.keyboard_tab,
          title: 'Go to $tab tab',
          subtitle: 'Ribbon tab',
          isCommand: true,
          onSelect: () =>
              ref.read(ribbonControllerProvider.notifier).setTab(tab),
        ),
      );
    }

    for (int i = 0; i < presentation.slides.length; i++) {
      final slideIndex = i;
      final slide = presentation.slides[i];
      if (slide.notes.trim().isNotEmpty) {
        hits.add(
          _SearchHit(
            icon: Icons.notes,
            title: _previewText(slide.notes),
            subtitle: 'Slide ${slideIndex + 1} Â· Notes',
            onSelect: () {
              ref
                  .read(editorControllerProvider.notifier)
                  .selectSlide(slideIndex);
              ref
                  .read(editorControllerProvider.notifier)
                  .setViewMode(EditorViewMode.notesPage);
            },
          ),
        );
      }
      for (final element in slide.elements) {
        final text = element.text.trim();
        if (text.isEmpty) continue;
        hits.add(
          _SearchHit(
            icon: _elementIcon(element.type),
            title: _previewText(text),
            subtitle: 'Slide ${slideIndex + 1} Â· ${element.type.name}',
            onSelect: () {
              ref
                  .read(editorControllerProvider.notifier)
                  .selectSlide(slideIndex);
              ref
                  .read(editorControllerProvider.notifier)
                  .selectElement(element.id);
            },
          ),
        );
      }
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => _SearchDialog(hits: hits),
    );
  }

  String _previewText(String text) {
    final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return flat.length <= 90 ? flat : '${flat.substring(0, 87)}...';
  }

  IconData _elementIcon(SlideElementType type) {
    switch (type) {
      case SlideElementType.text:
        return Icons.text_fields;
      case SlideElementType.shape:
        return Icons.category_outlined;
      case SlideElementType.image:
        return Icons.image_outlined;
      case SlideElementType.table:
        return Icons.table_chart_outlined;
      case SlideElementType.audio:
        return Icons.audiotrack;
      case SlideElementType.video:
        return Icons.videocam_outlined;
      case SlideElementType.zoom:
        return Icons.zoom_in;
      case SlideElementType.chart:
        return Icons.bar_chart;
      case SlideElementType.smartart:
        return Icons.account_tree_outlined;
      case SlideElementType.model3d:
        return Icons.view_in_ar_outlined;
      case SlideElementType.icon:
        return Icons.emoji_emotions_outlined;
    }
  }

  // â”€â”€ Language and translation â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Future<void> _showLanguageMenu(BuildContext anchor) async {
    final current = ref.read(_proofingLanguageProvider);
    final choice = await showRibbonMenu<String>(
      anchor: anchor,
      items: [
        for (final language in _proofingLanguages)
          ribbonMenuItem(
            value: language,
            label: language,
            icon: Icons.language,
            checked: language == current,
          ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          enabled: false,
          height: 30,
          child: Text(
            'Offline proofing dictionary: English',
            style: TextStyle(fontFamily: 'Segoe UI', fontSize: 10.5),
          ),
        ),
      ],
    );
    if (!mounted || choice == null) return;
    ref.read(_proofingLanguageProvider.notifier).setLanguage(choice);
    _showMessage('Proofing language set to $choice.');
  }

  void _showTranslate() {
    final target = _selectedTextTarget();
    final presentation = ref.read(presentationControllerProvider);
    final state = ref.read(editorControllerProvider);
    final slideIndex = presentation.slides.isEmpty
        ? 0
        : state.currentSlideIndex.clamp(0, presentation.slides.length - 1);
    var initial = target?.text ?? '';
    if (initial.trim().isEmpty && presentation.slides.isNotEmpty) {
      initial = presentation.slides[slideIndex].notes;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => _TranslateDialog(
        initialText: initial,
        applyLabel: target == null ? 'Insert as Text Box' : 'Apply to Slide',
        onApply: (translated) {
          final notifier = ref.read(presentationControllerProvider.notifier);
          if (target != null) {
            notifier.updateElementText(
              target.slideIndex,
              target.elementId,
              translated,
            );
            _showMessage('Translated text applied to the slide.');
            return;
          }
          if (presentation.slides.isEmpty) return;
          final id = _uuid.v4();
          notifier.addElement(
            slideIndex,
            SlideElement(
              id: id,
              type: SlideElementType.text,
              x: 80,
              y: 210,
              width: 640,
              height: 180,
              text: translated,
              fontSize: 24,
              verticalAlignment: 'top',
            ),
          );
          ref.read(editorControllerProvider.notifier).selectElement(id);
          _showMessage('Translated text inserted as a new text box.');
        },
      ),
    );
  }

  // â”€â”€ Activity â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  void _markAllAsRead() {
    final all = _allComments();
    if (all.isEmpty) {
      _showInfo(
        'Mark All as Read',
        'There are no comments or review changes to mark as read.',
      );
      return;
    }
    ref
        .read(_readCommentIdsProvider.notifier)
        .replaceAll(all.map((entry) => entry.comment.id));
    _showMessage(
      '${all.length} ${all.length == 1 ? 'comment' : 'comments'} marked as read.',
    );
  }

  void _showChanges() {
    final presentation = ref.read(presentationControllerProvider);
    final comments = _allComments();
    final readIds = ref.read(_readCommentIdsProvider);
    final hidden = presentation.slides.where((slide) => slide.isHidden).length;
    final recordings = presentation.slides
        .where(
          (slide) =>
              slide.recording != null || slide.rehearsedDurationMs != null,
        )
        .length;
    final unread = comments
        .where((entry) => !readIds.contains(entry.comment.id))
        .length;
    final hideInk = ref.read(hideInkProvider);
    final lastSaved = presentation.lastSavedAt?.toLocal();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.track_changes, size: 20),
            SizedBox(width: 8),
            Text(
              'Review Changes',
              style: TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 560,
          height: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _StatChip(
                    icon: Icons.slideshow,
                    label: '${presentation.slides.length} slides',
                  ),
                  _StatChip(
                    icon: Icons.visibility_off_outlined,
                    label: '$hidden hidden',
                  ),
                  _StatChip(
                    icon: Icons.comment_outlined,
                    label: '${comments.length} comments',
                  ),
                  _StatChip(
                    icon: Icons.mark_email_unread_outlined,
                    label: '$unread unread',
                  ),
                  _StatChip(
                    icon: Icons.mic_none,
                    label: '$recordings recorded',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Text(
                'Presentation changes',
                style: const TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              _ChangeRow(label: 'Theme', value: presentation.themeName),
              _ChangeRow(
                label: 'Marked as final',
                value: presentation.isMarkedFinal ? 'Yes' : 'No',
              ),
              _ChangeRow(
                label: 'Ink annotations',
                value: hideInk ? 'Hidden' : 'Visible',
              ),
              _ChangeRow(
                label: 'Last saved',
                value: lastSaved == null
                    ? 'Not saved yet'
                    : '${lastSaved.month}/${lastSaved.day}/${lastSaved.year} '
                          '${lastSaved.hour.toString().padLeft(2, '0')}:'
                          '${lastSaved.minute.toString().padLeft(2, '0')}',
              ),
              const SizedBox(height: 8),
              Text(
                'Comments and revisions',
                style: const TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: comments.isEmpty
                    ? const Center(
                        child: Text(
                          'No review comments have been added yet.',
                          style: TextStyle(
                            fontFamily: 'Segoe UI',
                            fontSize: 12,
                            color: Color(0xFF666666),
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: comments.length,
                        separatorBuilder: (_, _) => const Divider(height: 10),
                        itemBuilder: (context, index) {
                          final entry = comments[index];
                          final isRead = readIds.contains(entry.comment.id);
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                isRead
                                    ? Icons.mark_email_read_outlined
                                    : Icons.mark_email_unread_outlined,
                                size: 15,
                                color: isRead
                                    ? const Color(0xFF2E7D32)
                                    : const Color(0xFFB26A00),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Slide ${entry.slideIndex + 1} Â· '
                                      '${entry.comment.author}',
                                      style: const TextStyle(
                                        fontFamily: 'Segoe UI',
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      entry.comment.message,
                                      style: const TextStyle(
                                        fontFamily: 'Segoe UI',
                                        fontSize: 11,
                                        height: 1.3,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isRead ? 'Read' : 'Unread',
                                style: TextStyle(
                                  fontFamily: 'Segoe UI',
                                  fontSize: 10,
                                  color: isRead
                                      ? const Color(0xFF2E7D32)
                                      : const Color(0xFFB26A00),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // â”€â”€ Comments â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  List<({int slideIndex, Comment comment})> _allComments() {
    final presentation = ref.read(presentationControllerProvider);
    final result = <({int slideIndex, Comment comment})>[];
    for (int i = 0; i < presentation.slides.length; i++) {
      for (final comment in presentation.slides[i].comments) {
        result.add((slideIndex: i, comment: comment));
      }
    }
    return result;
  }

  void _newComment() {
    addCommentToSlide(context, ref);
  }

  Future<void> _deleteComment() async {
    final all = _allComments();
    if (all.isEmpty) {
      _showInfo('Delete Comment', 'There are no comments to delete.');
      return;
    }
    final state = ref.read(editorControllerProvider);
    final selectedId = state.selectedCommentId;
    final target = all.firstWhere(
      (entry) => entry.comment.id == selectedId,
      orElse: () {
        final current = state.currentSlideIndex;
        return all.firstWhere(
          (entry) => entry.slideIndex == current,
          orElse: () => all.last,
        );
      },
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this comment?'),
        content: Text(
          target.comment.message,
          style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
        ),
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
    if (confirmed != true || !mounted) return;
    ref
        .read(presentationControllerProvider.notifier)
        .deleteComment(target.slideIndex, target.comment.id);
    if (state.selectedCommentId == target.comment.id) {
      ref.read(editorControllerProvider.notifier).selectComment(null);
    }
    _showMessage('Comment deleted.');
  }

  Future<void> _deleteAllComments() async {
    final all = _allComments();
    if (all.isEmpty) {
      _showInfo('Delete Comments', 'There are no comments to delete.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all comments?'),
        content: Text(
          '${all.length} ${all.length == 1 ? 'comment' : 'comments'} will be '
          'removed from this presentation.',
          style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final notifier = ref.read(presentationControllerProvider.notifier);
    for (final entry in all) {
      notifier.deleteComment(entry.slideIndex, entry.comment.id);
    }
    ref.read(editorControllerProvider.notifier).selectComment(null);
    ref.read(_readCommentIdsProvider.notifier).clear();
    _showMessage(
      '${all.length} ${all.length == 1 ? 'comment' : 'comments'} deleted.',
    );
  }

  Future<void> _showDeleteMenu(BuildContext anchor) async {
    final choice = await showRibbonMenu<String>(
      anchor: anchor,
      items: [
        ribbonMenuItem(
          value: 'selected',
          label: 'Delete Selected Comment',
          icon: Icons.delete_outline,
        ),
        ribbonMenuItem(
          value: 'all',
          label: 'Delete All Comments',
          icon: Icons.delete_sweep_outlined,
        ),
      ],
    );
    if (!mounted || choice == null) return;
    if (choice == 'selected') {
      _deleteComment();
    } else {
      _deleteAllComments();
    }
  }

  void _navigateComment(int direction) {
    final all = _allComments();
    if (all.isEmpty) {
      _showInfo('Comments', 'There are no comments in this presentation.');
      return;
    }
    final state = ref.read(editorControllerProvider);
    int index = all.indexWhere(
      (entry) => entry.comment.id == state.selectedCommentId,
    );
    if (index == -1) {
      index = direction > 0 ? -1 : all.length;
    }
    final next = (index + direction + all.length) % all.length;
    final target = all[next];
    ref.read(editorControllerProvider.notifier).selectSlide(target.slideIndex);
    ref
        .read(editorControllerProvider.notifier)
        .selectComment(target.comment.id);
  }

  void _toggleShowComments() {
    ref.read(editorControllerProvider.notifier).toggleCommentsPane();
  }

  Future<void> _showCommentsMenu(BuildContext anchor) async {
    final choice = await showRibbonMenu<String>(
      anchor: anchor,
      items: [
        ribbonMenuItem(
          value: 'show',
          label: 'Show Comments Pane',
          icon: Icons.comment_outlined,
        ),
        ribbonMenuItem(
          value: 'hide',
          label: 'Hide Comments Pane',
          icon: Icons.visibility_off_outlined,
        ),
        const PopupMenuDivider(),
        ribbonMenuItem(
          value: 'previous',
          label: 'Previous Comment',
          icon: Icons.navigate_before,
        ),
        ribbonMenuItem(
          value: 'next',
          label: 'Next Comment',
          icon: Icons.navigate_next,
        ),
      ],
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'show':
        ref.read(editorControllerProvider.notifier).toggleCommentsPane(true);
      case 'hide':
        ref.read(editorControllerProvider.notifier).toggleCommentsPane(false);
      case 'previous':
        _navigateComment(-1);
      case 'next':
        _navigateComment(1);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }

  // â”€â”€ Compare â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Future<void> _comparePresentation() async {
    final other = await DocumentService.open();
    if (other == null || !mounted) return;
    _compareWith(other);
  }

  Future<void> _compareWithRecent() async {
    final decks = LocalDeckStorage.getSavedDecks()
        .where((deck) => !deck.id.startsWith('autosave_'))
        .toList();
    if (decks.isEmpty) {
      _showInfo(
        'Compare',
        'No saved presentations are available. Save a copy first, then compare '
            'against it.',
      );
      return;
    }
    final selected = await showDialog<SavedDeckInfo>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Compare with a recent presentation',
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 520,
          height: 320,
          child: ListView.builder(
            itemCount: decks.length,
            itemBuilder: (context, index) {
              final deck = decks[index];
              return ListTile(
                dense: true,
                leading: const Icon(Icons.slideshow, size: 18),
                title: Text(
                  deck.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
                ),
                subtitle: Text(
                  '${deck.modifiedFormatted} Â· ${deck.slideCount} slides',
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 10.5,
                  ),
                ),
                onTap: () => Navigator.pop(ctx, deck),
              );
            },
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
    if (selected == null || !mounted) return;
    final other = await DocumentService.openRecent(selected.id);
    if (other == null) {
      if (mounted) {
        _showInfo('Compare', 'The selected presentation could not be opened.');
      }
      return;
    }
    if (!mounted) return;
    _compareWith(other);
  }

  Future<void> _showCompareMenu(BuildContext anchor) async {
    final choice = await showRibbonMenu<String>(
      anchor: anchor,
      items: [
        ribbonMenuItem(
          value: 'file',
          label: 'Compare with File...',
          icon: Icons.file_open_outlined,
        ),
        ribbonMenuItem(
          value: 'recent',
          label: 'Compare with Recent Deck...',
          icon: Icons.history,
        ),
      ],
    );
    if (!mounted || choice == null) return;
    if (choice == 'file') {
      _comparePresentation();
    } else {
      _compareWithRecent();
    }
  }

  void _compareWith(Presentation other) {
    final current = ref.read(presentationControllerProvider);

    final differences = <String>[];
    if (other.title != current.title) {
      differences.add('Presentation title changed.');
    }
    if (other.slides.length != current.slides.length) {
      differences.add(
        'Slide count: ${current.slides.length} in this deck, '
        '${other.slides.length} in the compared file.',
      );
    }
    if (other.themeName != current.themeName) {
      differences.add('Theme: ${current.themeName} \u2192 ${other.themeName}.');
    }
    final common = current.slides.length < other.slides.length
        ? current.slides.length
        : other.slides.length;
    for (int i = 0; i < common; i++) {
      final a = _slideFingerprint(current.slides[i].elements);
      final b = _slideFingerprint(other.slides[i].elements);
      if (a != b) {
        differences.add('Slide ${i + 1} content differs.');
      }
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Compare',
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Comparing with "${other.title}".',
                style: const TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              if (differences.isEmpty)
                const Text(
                  'No differences were found. The presentations match.',
                  style: TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
                )
              else
                for (final difference in differences)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.compare_arrows,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            difference,
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _slideFingerprint(List<SlideElement> elements) {
    final texts = elements
        .where((element) => element.text.trim().isNotEmpty)
        .map((element) => '${element.type.name}:${element.text.trim()}')
        .toList();
    return texts.join('|');
  }

  // â”€â”€ Ink and Linked Notes â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  void _toggleInk() {
    ref.read(hideInkProvider.notifier).toggle();
    final hidden = ref.read(hideInkProvider);
    final strokeCount = ref
        .read(presentationControllerProvider)
        .slides
        .fold<int>(0, (sum, slide) => sum + slide.inkStrokes.length);
    _showMessage(
      hidden
          ? 'Ink annotations are hidden. $strokeCount '
                '${strokeCount == 1 ? 'stroke is' : 'strokes are'} kept and will '
                'reappear when you show ink again.'
          : 'Ink annotations are visible again ($strokeCount '
                '${strokeCount == 1 ? 'stroke' : 'strokes'}).',
    );
  }

  void _showLinkedNotes() {
    final presentation = ref.read(presentationControllerProvider);
    if (presentation.slides.isEmpty) {
      _showInfo(
        'Linked Notes',
        'Add a slide before creating linked notes for this presentation.',
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => const _LinkedNotesDialog(),
    );
  }

  // â”€â”€ Ribbon â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorControllerProvider);
    final hideInk = ref.watch(hideInkProvider);

    return Container(
      height: 128,
      color: AppColors.ribbon,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: SizedBox(
          height: 124,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Proofing
              RibbonGroupBox(
                title: 'Proofing',
                height: 124,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RibbonLargeButton(
                      label: 'Spelling',
                      icon: Icons.spellcheck,
                      width: 62,
                      onPressed: _runSpelling,
                    ),
                    RibbonLargeButton(
                      label: 'Thesaurus',
                      icon: Icons.menu_book_outlined,
                      width: 68,
                      onPressed: _showThesaurus,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),

              // 2. Accessibility
              RibbonGroupBox(
                title: 'Accessibility',
                height: 124,
                child: RibbonLargeButton(
                  label: 'Check\nAccessibility',
                  icon: Icons.accessibility_new,
                  width: 84,
                  hasDropdown: true,
                  onPressed: _checkAccessibility,
                  onDropdownPressed: _showAccessibilityMenu,
                ),
              ),
              const SizedBox(width: 4),

              // 3. Insights
              RibbonGroupBox(
                title: 'Insights',
                height: 124,
                child: RibbonLargeButton(
                  label: 'Search',
                  icon: Icons.search,
                  width: 62,
                  onPressed: _showSearch,
                ),
              ),
              const SizedBox(width: 4),

              // 4. Language
              RibbonGroupBox(
                title: 'Language',
                height: 124,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RibbonLargeButton(
                      label: 'Translate',
                      icon: Icons.translate,
                      width: 64,
                      onPressed: _showTranslate,
                    ),
                    RibbonLargeButton(
                      key: _languageButtonKey,
                      label: 'Language',
                      icon: Icons.language,
                      width: 72,
                      hasDropdown: true,
                      onPressed: () {
                        final anchor = _languageButtonKey.currentContext;
                        if (anchor != null) _showLanguageMenu(anchor);
                      },
                      onDropdownPressed: _showLanguageMenu,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),

              // 5. Activity
              RibbonGroupBox(
                title: 'Activity',
                height: 124,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RibbonLargeButton(
                      label: 'Mark All\nas Read',
                      icon: Icons.done_all,
                      width: 80,
                      onPressed: _markAllAsRead,
                    ),
                    RibbonLargeButton(
                      label: 'Show\nChanges',
                      icon: Icons.track_changes,
                      width: 72,
                      onPressed: _showChanges,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),

              // 6. Comments
              RibbonGroupBox(
                title: 'Comments',
                height: 124,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RibbonLargeButton(
                      label: 'New\nComment',
                      icon: Icons.add_comment_outlined,
                      width: 64,
                      onPressed: _newComment,
                    ),
                    RibbonLargeButton(
                      label: 'Delete',
                      icon: Icons.delete_outline,
                      width: 60,
                      hasDropdown: true,
                      onPressed: _deleteComment,
                      onDropdownPressed: _showDeleteMenu,
                    ),
                    RibbonLargeButton(
                      label: 'Previous',
                      icon: Icons.navigate_before,
                      width: 62,
                      onPressed: () => _navigateComment(-1),
                    ),
                    RibbonLargeButton(
                      label: 'Next',
                      icon: Icons.navigate_next,
                      width: 56,
                      onPressed: () => _navigateComment(1),
                    ),
                    RibbonLargeButton(
                      label: 'Show\nComments',
                      icon: Icons.comment_outlined,
                      width: 88,
                      hasDropdown: true,
                      isToggled: editorState.isCommentsPaneOpen,
                      onPressed: _toggleShowComments,
                      onDropdownPressed: _showCommentsMenu,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),

              // 7. Compare
              RibbonGroupBox(
                title: 'Compare',
                height: 124,
                child: RibbonLargeButton(
                  label: 'Compare',
                  icon: Icons.compare_arrows,
                  width: 70,
                  hasDropdown: true,
                  onPressed: _comparePresentation,
                  onDropdownPressed: _showCompareMenu,
                ),
              ),
              const SizedBox(width: 4),

              // 8. Ink
              RibbonGroupBox(
                title: 'Ink',
                height: 124,
                child: RibbonLargeButton(
                  label: 'Hide Ink',
                  icon: Icons.brush_outlined,
                  width: 70,
                  isToggled: hideInk,
                  onPressed: _toggleInk,
                ),
              ),
              const SizedBox(width: 4),

              // 9. OneNote
              RibbonGroupBox(
                title: 'OneNote',
                height: 124,
                child: RibbonLargeButton(
                  label: 'Linked\nNotes',
                  icon: Icons.note_alt_outlined,
                  width: 72,
                  onPressed: _showLinkedNotes,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// â”€â”€ Small widgets â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _TipRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TipRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 10.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangeRow extends StatelessWidget {
  final String label;
  final String value;

  const _ChangeRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11,
                color: Color(0xFF666666),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11,
                color: Color(0xFF222222),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// â”€â”€ Search dialog â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _SearchHit {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isCommand;
  final VoidCallback onSelect;

  const _SearchHit({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onSelect,
    this.isCommand = false,
  });
}

class _SearchDialog extends StatefulWidget {
  final List<_SearchHit> hits;

  const _SearchDialog({required this.hits});

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim().toLowerCase();
    final results = widget.hits
        .where((hit) {
          if (query.isEmpty) return hit.isCommand;
          return hit.title.toLowerCase().contains(query) ||
              hit.subtitle.toLowerCase().contains(query);
        })
        .take(60)
        .toList();

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.search, size: 20),
          SizedBox(width: 8),
          Text(
            'Search',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 560,
        height: 440,
        child: Column(
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search slides, notes and commands',
                prefixIcon: Icon(Icons.search, size: 18),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Text(
                        query.isEmpty
                            ? 'Type to search slides, notes and commands.'
                            : 'No matches found.',
                        style: const TextStyle(
                          fontFamily: 'Segoe UI',
                          fontSize: 12,
                          color: Color(0xFF666666),
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: results.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final hit = results[index];
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            hit.icon,
                            size: 18,
                            color: hit.isCommand
                                ? AppColors.textSecondary
                                : AppColors.textTertiary,
                          ),
                          title: Text(
                            hit.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 12,
                            ),
                          ),
                          subtitle: Text(
                            hit.subtitle,
                            style: const TextStyle(
                              fontFamily: 'Segoe UI',
                              fontSize: 10,
                              color: Color(0xFF666666),
                            ),
                          ),
                          onTap: () {
                            Navigator.of(context).pop();
                            WidgetsBinding.instance.addPostFrameCallback(
                              (_) => hit.onSelect(),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}


class _TranslateDialog extends StatefulWidget {
  final String initialText;
  final String applyLabel;
  final void Function(String translated)? onApply;

  const _TranslateDialog({
    required this.initialText,
    required this.applyLabel,
    this.onApply,
  });

  @override
  State<_TranslateDialog> createState() => _TranslateDialogState();
}

class _TranslateDialogState extends State<_TranslateDialog> {
  static const List<MapEntry<String, String>> _languages = [
    MapEntry('English', 'en'),
    MapEntry('Spanish', 'es'),
    MapEntry('French', 'fr'),
    MapEntry('German', 'de'),
    MapEntry('Italian', 'it'),
    MapEntry('Portuguese', 'pt'),
    MapEntry('Arabic', 'ar'),
    MapEntry('Hindi', 'hi'),
    MapEntry('Chinese (Simplified)', 'zh-CN'),
    MapEntry('Japanese', 'ja'),
    MapEntry('Korean', 'ko'),
    MapEntry('Russian', 'ru'),
    MapEntry('Turkish', 'tr'),
  ];

  late final TextEditingController _source = TextEditingController(
    text: widget.initialText,
  );
  String _sourceLanguage = 'en';
  String _targetLanguage = 'es';
  String _result = '';
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _source.dispose();
    super.dispose();
  }

  Future<void> _translate() async {
    final text = _source.text.trim();
    if (text.isEmpty) {
      setState(() {
        _error = 'Enter text to translate.';
        _result = '';
      });
      return;
    }
    if (_sourceLanguage == _targetLanguage) {
      setState(() {
        _error = 'Choose a different target language.';
        _result = '';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _result = '';
    });

    final uri = Uri.https('api.mymemory.translated.net', '/get', {
      'q': text,
      'langpair': '$_sourceLanguage|$_targetLanguage',
    });

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 10));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 15));
      final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 15));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final decoded = jsonDecode(body);
      String translated = '';
      if (decoded is Map) {
        final responseData = decoded['responseData'];
        if (responseData is Map && responseData['translatedText'] is String) {
          translated = (responseData['translatedText'] as String).trim();
        }
        final status = decoded['responseStatus'];
        final details = decoded['responseDetails'];
        if ((status is num && status != 200) || (status is String && status != '200')) {
          final message = details is String && details.trim().isNotEmpty
              ? details
              : 'Translation service returned an error.';
          throw Exception(message);
        }
      }
      if (translated.isEmpty) {
        throw Exception('No translation was returned.');
      }
      if (!mounted) return;
      setState(() {
        _result = translated;
        _loading = false;
      });
    } on SocketException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not reach the translation service. Check your internet connection and try again.';
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'The translation service took too long to respond. Please try again.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Translation failed. ${e.toString().replaceFirst('Exception: ', '')}';
      });
    } finally {
      client.close(force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.translate, size: 20),
          SizedBox(width: 8),
          Text(
            'Translate',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 540,
          maxHeight: (MediaQuery.sizeOf(context).height -
                  MediaQuery.viewInsetsOf(context).bottom -
                  140)
              .clamp(220.0, 700.0),
        ),
        child: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom > 0 ? 8 : 0,
            ),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final narrow = constraints.maxWidth < 420;
                  final fromField = DropdownButtonFormField<String>(
                    value: _sourceLanguage,
                    isDense: true,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'From',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                      color: AppColors.text,
                    ),
                    items: [
                      for (final language in _languages)
                        DropdownMenuItem<String>(
                          value: language.value,
                          child: Text(
                            language.key,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _sourceLanguage = value;
                        _result = '';
                        _error = null;
                      });
                    },
                  );
                  final toField = DropdownButtonFormField<String>(
                    value: _targetLanguage,
                    isDense: true,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'To',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 12,
                      color: AppColors.text,
                    ),
                    items: [
                      for (final language in _languages)
                        DropdownMenuItem<String>(
                          value: language.value,
                          child: Text(
                            language.key,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _targetLanguage = value;
                        _result = '';
                        _error = null;
                      });
                    },
                  );
                  final swap = IconButton(
                    tooltip: 'Swap languages',
                    icon: const Icon(Icons.swap_horiz, size: 20),
                    onPressed: () {
                      setState(() {
                        final source = _sourceLanguage;
                        _sourceLanguage = _targetLanguage;
                        _targetLanguage = source;
                        _result = '';
                        _error = null;
                      });
                    },
                  );
                  if (narrow) {
                    return Column(
                      children: [
                        fromField,
                        Align(alignment: Alignment.center, child: swap),
                        toField,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: fromField),
                      swap,
                      Expanded(child: toField),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _source,
                maxLines: 4,
                minLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Text to translate',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                onChanged: (_) {
                  if (_error != null || _result.isNotEmpty) {
                    setState(() {
                      _error = null;
                      _result = '';
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _loading ? null : _translate,
                    icon: _loading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.translate, size: 16),
                    label: Text(_loading ? 'Translating...' : 'Translate'),
                  ),
                  const Text(
                    'Uses an online translation service.',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 12,
                    color: Color(0xFFA4262C),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: TextEditingController(text: _result),
                readOnly: true,
                maxLines: 4,
                minLines: 3,
                decoration: InputDecoration(
                  labelText: _loading
                      ? 'Translating...'
                      : (_result.isEmpty ? 'Translation' : 'Translation (ready)'),
                  border: const OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
      ),
        ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _result.trim().isEmpty
              ? null
              : () {
                  widget.onApply?.call(_result.trim());
                  Navigator.pop(context);
                },
          child: Text(widget.applyLabel),
        ),
      ],
    );
  }
}

class _LinkedNotesDialog extends StatelessWidget {
  const _LinkedNotesDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Linked Notes'),
      content: const Text(
        'Linked Notes requires Microsoft OneNote integration, which is not available in this app. '
        'You can use the Notes pane below the slide to keep speaker notes for this presentation.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _SpellingIssue {
  final int slideIndex;
  final String elementId;
  final String word;
  final List<String> suggestions;

  const _SpellingIssue({
    required this.slideIndex,
    required this.elementId,
    required this.word,
    required this.suggestions,
  });
}
class _SpellingDialog extends ConsumerStatefulWidget {
  final List<_SpellingIssue> issues;

  const _SpellingDialog({required this.issues});

  @override
  ConsumerState<_SpellingDialog> createState() => _SpellingDialogState();
}

class _SpellingDialogState extends ConsumerState<_SpellingDialog> {
  late final List<_SpellingIssue> _issues = List.of(widget.issues);
  int _index = 0;
  String? _selectedSuggestion;

  _SpellingIssue? get _current =>
      _issues.isEmpty ? null : _issues[_index.clamp(0, _issues.length - 1)];

  String _suggestionFor(_SpellingIssue issue) {
    if (_selectedSuggestion != null) return _selectedSuggestion!;
    return issue.suggestions.isEmpty ? issue.word : issue.suggestions.first;
  }

  void _change(bool all) {
    final issue = _current;
    if (issue == null) return;
    final replacement = _matchCase(issue.word, _suggestionFor(issue));
    final notifier = ref.read(presentationControllerProvider.notifier);
    final deck = ref.read(presentationControllerProvider);

    List<_SpellingIssue> targets;
    if (all) {
      targets = _issues
          .where(
            (candidate) =>
                candidate.word.toLowerCase() == issue.word.toLowerCase(),
          )
          .toList();
    } else {
      targets = [issue];
    }

    for (final target in targets) {
      if (target.slideIndex >= deck.slides.length) continue;
      final slide = deck.slides[target.slideIndex];
      SlideElement? element;
      for (final candidate in slide.elements) {
        if (candidate.id == target.elementId) {
          element = candidate;
          break;
        }
      }
      if (element == null) continue;
      notifier.updateElementText(
        target.slideIndex,
        target.elementId,
        element.text.replaceAll(target.word, replacement),
      );
    }

    setState(() {
      if (all) {
        _issues.removeWhere(
          (candidate) =>
              candidate.word.toLowerCase() == issue.word.toLowerCase(),
        );
      } else {
        _issues.removeAt(_index);
      }
      _selectedSuggestion = null;
      if (_index >= _issues.length) {
        _index = _issues.isNotEmpty ? _issues.length - 1 : 0;
      }
    });
  }

  void _ignore(bool all) {
    final issue = _current;
    if (issue == null) return;
    setState(() {
      if (all) {
        _issues.removeWhere(
          (candidate) =>
              candidate.word.toLowerCase() == issue.word.toLowerCase(),
        );
      } else {
        _issues.removeAt(_index);
      }
      _selectedSuggestion = null;
      if (_index >= _issues.length) {
        _index = _issues.isNotEmpty ? _issues.length - 1 : 0;
      }
    });
  }

  String _matchCase(String source, String replacement) {
    if (source.isEmpty || replacement.isEmpty) return replacement;
    final first = source[0];
    if (first == first.toUpperCase() && first != first.toLowerCase()) {
      return replacement[0].toUpperCase() + replacement.substring(1);
    }
    return replacement;
  }

  @override
  Widget build(BuildContext context) {
    final issue = _current;
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.spellcheck, size: 20),
          const SizedBox(width: 8),
          const Text(
            'Spelling',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          Text(
            _issues.isEmpty ? 'Complete' : '${_index + 1} of ${_issues.length}',
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 11,
              color: Color(0xFF666666),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: issue == null
            ? const Text(
                'Spelling check complete.',
                style: TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Not in Dictionary:',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 11,
                      color: Color(0xFF666666),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    issue.word,
                    style: const TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB3261E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Suggestions:',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 11,
                      color: Color(0xFF666666),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (issue.suggestions.isEmpty)
                    const Text(
                      'No suggestions available.',
                      style: TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 12,
                        color: Color(0xFF666666),
                      ),
                    )
                  else
                    SizedBox(
                      height: 120,
                      child: RadioGroup<String>(
                        groupValue: _suggestionFor(issue),
                        onChanged: (value) =>
                            setState(() => _selectedSuggestion = value),
                        child: ListView(
                          children: [
                            for (final suggestion in issue.suggestions)
                              RadioListTile<String>(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                                value: suggestion,
                                activeColor: AppColors.accent,
                                title: Text(
                                  suggestion,
                                  style: const TextStyle(
                                    fontFamily: 'Segoe UI',
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: issue == null ? null : () => _ignore(false),
          child: const Text('Ignore Once'),
        ),
        TextButton(
          onPressed: issue == null ? null : () => _ignore(true),
          child: const Text('Ignore All'),
        ),
        TextButton(
          onPressed: issue == null ? null : () => _change(false),
          child: const Text('Change'),
        ),
        TextButton(
          onPressed: issue == null ? null : () => _change(true),
          child: const Text('Change All'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}


