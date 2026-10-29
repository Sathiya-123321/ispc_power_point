import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/status_bar.dart';
import '../../state/editor_controller.dart';
import '../../state/presentation_controller.dart';
import 'title_bar.dart';
import 'tab_row.dart';
import 'ribbon_host.dart';
import 'left_pane/slides_pane.dart';
import 'canvas/slide_canvas.dart';
import 'canvas/notes_strip.dart';
import 'panes/format_text_pane.dart';

class EditorScreen extends ConsumerWidget {
  const EditorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presentation = ref.watch(presentationControllerProvider);
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.activeTab,
      body: Column(
        children: [
          // 1. Title Bar
          const TitleBar(),

          // 2. Tab Row
          const TabRow(),

          // 3. Ribbon Host
          const RibbonHost(),

          // 4. Middle Workspace (Left Pane + Slide Canvas + Docked Right Format Text Pane)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 300 px Blue Gradient Left Pane (Slides & Outline)
                const LeftPane(),

                // Canvas Area with Notes Strip
                Expanded(
                  child: Column(
                    children: const [
                      // Editable Slide Canvas with 8 selection handles & rotation
                      Expanded(child: SlideCanvas()),

                      // Editable Notes Strip
                      NotesStrip(),
                    ],
                  ),
                ),

                // Docked Right Pane from design/12_text_formatting.html
                if (editorState.isFormatTextPaneOpen)
                  const FormatTextPane(),
              ],
            ),
          ),

          // 5. Status Bar at the bottom
          AppStatusBar(
            currentSlide: editorState.currentSlideIndex + 1,
            totalSlides: presentation.slides.isNotEmpty ? presentation.slides.length : 1,
            themeName: 'Office Theme',
            zoomPercent: editorState.zoomPercent,
            onZoomChanged: (newZoom) => editorNotifier.setZoom(newZoom),
            onFitPressed: () => editorNotifier.setZoom(70.0),
          ),
        ],
      ),
    );
  }
}
