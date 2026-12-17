import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_layout.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/slide_element.dart';
import '../../../services/thesaurus_service.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import '../../../state/thesaurus_controller.dart';

/// Docked Thesaurus pane. It looks up synonyms for the word that was selected
/// in a slide text box and replaces that word in place, preserving the
/// element's existing formatting.
class ThesaurusPane extends ConsumerStatefulWidget {
  const ThesaurusPane({super.key});

  @override
  ConsumerState<ThesaurusPane> createState() => _ThesaurusPaneState();
}

class _ThesaurusPaneState extends ConsumerState<ThesaurusPane> {
  ThesaurusSelection? _target;
  ThesaurusResult? _result;
  String? _lookupError;
  String? _replaceError;
  bool _loading = false;
  int _lookupId = 0;
  int _handledToken = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _handleRequest(ref.read(thesaurusRequestProvider));
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ThesaurusRequest>(thesaurusRequestProvider, (_, next) {
      _handleRequest(next);
    });

    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final hasTarget = _target?.isValid ?? false;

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
            padding: const EdgeInsets.only(left: 12, right: 4),
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.menu_book_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 7),
                const Text(
                  'Thesaurus',
                  style: TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Close Thesaurus',
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close),
                  onPressed: () => editorNotifier.toggleThesaurusPane(false),
                ),
              ],
            ),
          ),
          if (_replaceError != null) _errorBanner(_replaceError!),
          Expanded(child: _buildBody(hasTarget)),
          if (hasTarget &&
              !_loading &&
              _lookupError == null &&
              (_result?.totalCount ?? 0) > 0)
            Container(
              height: 30,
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
                      'Click a synonym to replace the selected word.',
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

  Widget _buildBody(bool hasTarget) {
    if (!hasTarget) {
      return const _PaneMessage(
        icon: Icons.text_fields,
        title: 'Select a word',
        message:
            'Select a word in a text box on the slide, then click '
            'Review > Thesaurus to see its synonyms.',
      );
    }

    final word = _target!.lookupWord;

    if (_loading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              const SizedBox(height: 14),
              Text(
                'Looking up "$word"...',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_lookupError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 42,
                color: AppColors.textTertiary,
              ),
              const SizedBox(height: 12),
              const Text(
                'Couldn\'t load synonyms',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _lookupError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Segoe UI',
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => _lookup(_target),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    final result = _result;
    if (result == null || result.isEmpty) {
      return _PaneMessage(
        icon: Icons.search_off,
        title: 'No results found',
        message:
            'No synonyms or antonyms were found for "$word". '
            'Try selecting a different word or check its spelling.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      children: [
        const Text(
          'Results for',
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 10,
            color: AppColors.textTertiary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '"${result.query}"',
          style: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 8),
        for (final part in ThesaurusPartOfSpeech.values)
          if (result.synonymsFor(part).isNotEmpty)
            _SynonymGroup(
              label: part.label,
              words: result.synonymsFor(part),
              onSelect: _replace,
            ),
        if (result.antonyms.isNotEmpty)
          _SynonymGroup(
            label: 'Antonyms',
            words: result.antonyms,
            onSelect: _replace,
          ),
      ],
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      color: const Color(0xFFFDE7E9),
      padding: const EdgeInsets.fromLTRB(10, 7, 4, 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 15, color: Color(0xFFA4262C)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 10,
                color: Color(0xFFA4262C),
              ),
            ),
          ),
          InkWell(
            onTap: () => setState(() => _replaceError = null),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(Icons.close, size: 13, color: Color(0xFFA4262C)),
            ),
          ),
        ],
      ),
    );
  }

  void _handleRequest(ThesaurusRequest request) {
    if (request.token == _handledToken) return;
    _handledToken = request.token;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _lookup(request.target);
    });
  }

  Future<void> _lookup(ThesaurusSelection? target) async {
    final lookupId = ++_lookupId;
    _replaceError = null;

    if (target == null || !target.isValid) {
      if (!mounted) return;
      setState(() {
        _target = null;
        _result = null;
        _lookupError = null;
        _loading = false;
      });
      return;
    }

    if (mounted) {
      setState(() {
        _target = target;
        _result = null;
        _lookupError = null;
        _loading = true;
      });
    }

    try {
      final result = await ref
          .read(thesaurusServiceProvider)
          .lookup(target.lookupWord);
      if (!mounted || lookupId != _lookupId) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    } on ThesaurusException catch (error) {
      if (!mounted || lookupId != _lookupId) return;
      setState(() {
        _lookupError = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || lookupId != _lookupId) return;
      setState(() {
        _lookupError =
            'Something went wrong while contacting the online thesaurus. '
            'Please try again.';
        _loading = false;
      });
    }
  }

  Future<void> _replace(String synonym) async {
    final target = _target;
    if (target == null || !target.isValid) return;

    final presentation = ref.read(presentationControllerProvider);
    if (target.slideIndex < 0 ||
        target.slideIndex >= presentation.slides.length) {
      _showReplaceError('The slide is no longer available.');
      return;
    }

    final slide = presentation.slides[target.slideIndex];
    SlideElement? element;
    for (final candidate in slide.elements) {
      if (candidate.id == target.elementId) {
        element = candidate;
        break;
      }
    }
    if (element == null || element.type != SlideElementType.text) {
      _showReplaceError('The text box is no longer available.');
      return;
    }

    final text = element.text;
    final selectedWord = target.selectedText;
    var start = -1;
    var end = -1;

    // Prefer the original range, but fall back to finding the selected word if
    // the text box was edited before the synonym was clicked.
    if (target.start >= 0 &&
        target.end > target.start &&
        target.end <= text.length &&
        text.substring(target.start, target.end).toLowerCase() ==
            selectedWord.toLowerCase()) {
      start = target.start;
      end = target.end;
    } else {
      final match = RegExp(
        RegExp.escape(selectedWord),
        caseSensitive: false,
      ).firstMatch(text);
      if (match != null) {
        start = match.start;
        end = match.end;
      }
    }

    if (start < 0) {
      _showReplaceError(
        'The selected word is no longer in this text box. '
        'Select it again and reopen the Thesaurus.',
      );
      return;
    }

    final original = text.substring(start, end);
    final replacement = _matchCase(original, synonym);
    final updated = text.replaceRange(start, end, replacement);

    ref
        .read(presentationControllerProvider.notifier)
        .updateElementText(target.slideIndex, target.elementId, updated);

    final newTarget = ThesaurusSelection(
      slideIndex: target.slideIndex,
      elementId: target.elementId,
      text: updated,
      start: start,
      end: start + replacement.length,
      selectedText: replacement,
    );
    ref.read(thesaurusSelectionProvider.notifier).setSelection(newTarget);

    await _lookup(newTarget);
  }

  void _showReplaceError(String message) {
    if (!mounted) return;
    setState(() => _replaceError = message);
  }

  /// Applies the original word's capitalization to a synonym returned by the
  /// API, so "Good" becomes "Excellent" and "GOOD" stays fully uppercase.
  String _matchCase(String original, String replacement) {
    final letters = original.replaceAll(RegExp(r'[^A-Za-z]'), '');
    if (letters.isEmpty || replacement.isEmpty) return replacement;
    if (letters == letters.toUpperCase()) {
      return replacement.toUpperCase();
    }
    final isTitleCase =
        letters[0] == letters[0].toUpperCase() &&
        letters.substring(1) == letters.substring(1).toLowerCase();
    if (isTitleCase) {
      return replacement[0].toUpperCase() + replacement.substring(1);
    }
    return replacement;
  }
}

class _PaneMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _PaneMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 11,
                height: 1.35,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SynonymGroup extends StatelessWidget {
  final String label;
  final List<String> words;
  final ValueChanged<String> onSelect;

  const _SynonymGroup({
    required this.label,
    required this.words,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 3),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.textTertiary,
            ),
          ),
        ),
        for (final word in words)
          InkWell(
            onTap: () => onSelect(word),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      word,
                      style: const TextStyle(
                        fontFamily: 'Segoe UI',
                        fontSize: 12,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward,
                    size: 12,
                    color: AppColors.textTertiary,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
