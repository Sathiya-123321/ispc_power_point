import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ContextualTab { none, pictureFormat, tableDesign, slideMaster }

/// Sections shown on the full-page File/Backstage screen.
const kFileSections = <String>[
  'Home',
  'New',
  'Open',
  'Recent',
  'Save',
  'Save As',
  'Print',
  'Share',
  'Export',
  'Account',
  'Options',
];

class RibbonState {
  final String activeTab;
  final ContextualTab contextualTab;

  /// Currently selected Backstage page (only meaningful when [activeTab] is File).
  final String fileSection;

  /// Ribbon tab to restore when the user leaves Backstage with Back.
  final String previousTab;

  const RibbonState({
    this.activeTab = 'File',
    this.contextualTab = ContextualTab.none,
    this.fileSection = 'Home',
    this.previousTab = 'Home',
  });

  RibbonState copyWith({
    String? activeTab,
    ContextualTab? contextualTab,
    String? fileSection,
    String? previousTab,
  }) {
    return RibbonState(
      activeTab: activeTab ?? this.activeTab,
      contextualTab: contextualTab ?? this.contextualTab,
      fileSection: fileSection ?? this.fileSection,
      previousTab: previousTab ?? this.previousTab,
    );
  }
}

class RibbonController extends Notifier<RibbonState> {
  @override
  RibbonState build() => const RibbonState();

  void setTab(String tab) {
    if (tab == 'File') {
      if (state.activeTab != 'File') {
        state = state.copyWith(
          activeTab: 'File',
          fileSection: 'Home',
          previousTab: state.activeTab,
        );
      }
      return;
    }
    state = state.copyWith(activeTab: tab);
  }

  void setFileSection(String section) {
    if (!kFileSections.contains(section)) return;
    state = state.copyWith(fileSection: section);
  }

  /// Return to the ribbon tab that was active before File was opened.
  void backFromFile() {
    state = state.copyWith(
      activeTab: state.previousTab == 'File' ? 'Home' : state.previousTab,
    );
  }
}

final ribbonControllerProvider =
    NotifierProvider<RibbonController, RibbonState>(RibbonController.new);
