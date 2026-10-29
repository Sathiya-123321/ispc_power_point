import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ContextualTab { none, pictureFormat, tableDesign, slideMaster }

class RibbonState {
  final String activeTab;
  final ContextualTab contextualTab;

  const RibbonState({
    this.activeTab = 'Home',
    this.contextualTab = ContextualTab.none,
  });

  RibbonState copyWith({
    String? activeTab,
    ContextualTab? contextualTab,
  }) {
    return RibbonState(
      activeTab: activeTab ?? this.activeTab,
      contextualTab: contextualTab ?? this.contextualTab,
    );
  }
}

class RibbonController extends Notifier<RibbonState> {
  @override
  RibbonState build() => const RibbonState();

  void setTab(String tab) {
    state = state.copyWith(activeTab: tab);
  }

  void setContextualTab(ContextualTab tab) {
    state = state.copyWith(contextualTab: tab);
  }
}

final ribbonControllerProvider =
    NotifierProvider<RibbonController, RibbonState>(RibbonController.new);
