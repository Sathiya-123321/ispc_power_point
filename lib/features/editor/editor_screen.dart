import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/responsive/app_layout.dart';
import '../../services/document_service.dart';
import '../../core/widgets/status_bar.dart';
import '../../state/editor_controller.dart';
import '../../state/presentation_controller.dart';
import '../../state/ribbon_controller.dart';
import '../../state/settings_controller.dart';
import 'title_bar.dart';
import 'tab_row.dart';
import 'ribbon_host.dart';
import 'file_page.dart';
import 'mobile_editor_shell.dart';
import 'left_pane/slides_pane.dart';
import 'canvas/slide_canvas.dart';
import 'canvas/notes_strip.dart';
import 'panes/animation_pane.dart';
import 'panes/comments_pane.dart';
import 'panes/format_text_pane.dart';
import 'panes/selection_pane.dart';
import 'panes/thesaurus_pane.dart';
import 'views/master_view.dart';
import 'views/notes_page_view.dart';
import 'views/reading_view.dart';
import 'views/slide_sorter_view.dart';

class EditorScreen extends ConsumerWidget {
  const EditorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (useMobileLayout(context)) {
      return const MobileEditorShell();
    }
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final ribbonState = ref.watch(ribbonControllerProvider);

    void startFromBeginning() {
      if (presentation.slides.isEmpty) return;
      context.go('/present-mode?slide=0');
    }

    void startFromCurrent() {
      if (presentation.slides.isEmpty) return;
      final index = editorState.currentSlideIndex.clamp(
        0,
        presentation.slides.length - 1,
      );
      context.go('/present-mode?slide=$index');
    }

    void changeZoom(double delta) {
      final current = ref.read(editorControllerProvider).zoomPercent;
      editorNotifier.setZoom((current + delta).clamp(20.0, 200.0));
    }

    Widget buildWorkspace() {
      if (ribbonState.activeTab == 'File') {
        return const FilePage();
      }
      switch (editorState.viewMode) {
        case EditorViewMode.reading:
          return const ReadingView();
        case EditorViewMode.slideMaster:
        case EditorViewMode.handoutMaster:
        case EditorViewMode.notesMaster:
          return const MasterView();
        case EditorViewMode.slideSorter:
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(child: SlideSorterView()),
              if (editorState.isCommentsPaneOpen) const CommentsPane(),
            ],
          );
        case EditorViewMode.notesPage:
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(child: NotesPageView()),
              if (editorState.isCommentsPaneOpen) const CommentsPane(),
            ],
          );
        case EditorViewMode.normal:
        case EditorViewMode.outline:
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LeftPane(),
              Expanded(
                child: Column(
                  children: const [
                    Expanded(child: SlideCanvas()),
                    NotesStrip(),
                  ],
                ),
              ),
              if (editorState.isCommentsPaneOpen) const CommentsPane(),
              if (editorState.isFormatTextPaneOpen) const FormatTextPane(),
              if (editorState.isSelectionPaneOpen) const SelectionPane(),
              if (editorState.isAnimationPaneOpen) const AnimationPane(),
              if (editorState.isThesaurusPaneOpen) const ThesaurusPane(),
            ],
          );
      }
    }

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.f5): startFromBeginning,
        const SingleActivator(LogicalKeyboardKey.f5, shift: true):
            startFromCurrent,
        const SingleActivator(LogicalKeyboardKey.equal, control: true):
            () => changeZoom(10),
        const SingleActivator(LogicalKeyboardKey.add, control: true):
            () => changeZoom(10),
        const SingleActivator(LogicalKeyboardKey.minus, control: true):
            () => changeZoom(-10),
        const SingleActivator(LogicalKeyboardKey.numpadSubtract, control: true):
            () => changeZoom(-10),
        const SingleActivator(LogicalKeyboardKey.digit0, control: true):
            editorNotifier.setFitToWindow,
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TitleBar(),
            if (ribbonState.activeTab != 'File') const TabRow(),
            const RibbonHost(),
            const _AutosaveWatcher(),
            Expanded(child: buildWorkspace()),
            AppStatusBar(
              currentSlide: editorState.currentSlideIndex + 1,
              totalSlides: presentation.slides.isNotEmpty
                  ? presentation.slides.length
                  : 1,
              themeName: presentation.themeName,
              zoomPercent: editorState.zoomPercent,
              isFitToWindow: editorState.isFitToWindow,
              fitZoomPercent: editorState.fitZoomPercent,
              onZoomChanged: (newZoom) => editorNotifier.setZoom(newZoom),
              onFitPressed: () => editorNotifier.setFitToWindow(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Periodically backs up the live deck when File â†’ Options â†’ AutoSave is on.
class _AutosaveWatcher extends ConsumerStatefulWidget {
  const _AutosaveWatcher();

  @override
  ConsumerState<_AutosaveWatcher> createState() => _AutosaveWatcherState();
}

class _AutosaveWatcherState extends ConsumerState<_AutosaveWatcher> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    final settings = ref.read(settingsControllerProvider);
    if (!settings.autosaveEnabled) return;
    _timer = Timer.periodic(Duration(seconds: settings.autosaveSeconds), (_) {
      final pres = ref.read(presentationControllerProvider);
      DocumentService.backup(pres);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
