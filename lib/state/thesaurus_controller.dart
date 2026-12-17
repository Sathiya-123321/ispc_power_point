import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/thesaurus_service.dart';

/// The live text selection captured from a slide text box.
///
/// This snapshot is deliberately independent of the focused [TextField] so a
/// ribbon button (which moves focus) can still read the word that was selected.
class ThesaurusSelection {
  final int slideIndex;
  final String elementId;

  /// Full element text at the moment the selection was captured.
  final String text;
  final int start;
  final int end;
  final String selectedText;

  const ThesaurusSelection({
    required this.slideIndex,
    required this.elementId,
    required this.text,
    required this.start,
    required this.end,
    required this.selectedText,
  });

  bool get isValid =>
      selectedText.trim().isNotEmpty &&
      start >= 0 &&
      end > start &&
      end <= text.length;

  /// The word or phrase sent to the thesaurus.
  String get lookupWord => selectedText.trim();
}

class ThesaurusSelectionController extends Notifier<ThesaurusSelection?> {
  @override
  ThesaurusSelection? build() => null;

  void setSelection(ThesaurusSelection? selection) {
    final current = state;
    if (selection == null) {
      state = null;
      return;
    }
    if (current != null &&
        current.slideIndex == selection.slideIndex &&
        current.elementId == selection.elementId &&
        current.start == selection.start &&
        current.end == selection.end &&
        current.selectedText == selection.selectedText) {
      return;
    }
    state = selection;
  }

  void clear() => state = null;
}

/// One request to show synonyms in the Thesaurus pane.
///
/// [token] changes on every request so clicking Thesaurus again refreshes the
/// pane even when the selected word has not changed.
class ThesaurusRequest {
  final ThesaurusSelection? target;
  final int token;

  const ThesaurusRequest({this.target, this.token = 0});
}

class ThesaurusRequestController extends Notifier<ThesaurusRequest> {
  @override
  ThesaurusRequest build() => const ThesaurusRequest();

  void open(ThesaurusSelection? target) {
    state = ThesaurusRequest(target: target, token: state.token + 1);
  }
}

final thesaurusSelectionProvider =
    NotifierProvider<ThesaurusSelectionController, ThesaurusSelection?>(
      ThesaurusSelectionController.new,
    );

final thesaurusRequestProvider =
    NotifierProvider<ThesaurusRequestController, ThesaurusRequest>(
      ThesaurusRequestController.new,
    );

final thesaurusServiceProvider = Provider<ThesaurusService>(
  (ref) => ThesaurusService(),
);
