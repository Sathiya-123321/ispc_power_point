import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_layout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ribbon_group_box.dart';
import '../../../core/widgets/ribbon_large_button.dart';
import '../../../core/widgets/ribbon_small_button.dart';
import '../../../data/models/slide_element.dart';
import '../../../services/window_service.dart';
import '../../../state/editor_controller.dart';
import '../../../state/presentation_controller.dart';
import '../../../state/settings_controller.dart';

class ViewTab extends ConsumerWidget {
  const ViewTab({super.key});

  void _message(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editorState = ref.watch(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    final settings = ref.watch(settingsControllerProvider);
    final settingsNotifier = ref.read(settingsControllerProvider.notifier);

    bool isView(EditorViewMode mode) => editorState.viewMode == mode;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. Presentation Views Group
          RibbonGroupBox(
            title: 'Presentation Views',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RibbonLargeButton(
                  label: 'Normal',
                  icon: Icons.view_sidebar_outlined,
                  isToggled:
                      editorState.hasSelectedViewMode &&
                      isView(EditorViewMode.normal),
                  onPressed: () =>
                      editorNotifier.setViewMode(EditorViewMode.normal),
                ),
                RibbonLargeButton(
                  label: 'Outline',
                  icon: Icons.format_list_bulleted,
                  isToggled: isView(EditorViewMode.outline),
                  onPressed: () =>
                      editorNotifier.setViewMode(EditorViewMode.outline),
                ),
                RibbonLargeButton(
                  label: 'Slide\nSorter',
                  icon: Icons.grid_view,
                  isToggled: isView(EditorViewMode.slideSorter),
                  onPressed: () =>
                      editorNotifier.setViewMode(EditorViewMode.slideSorter),
                ),
                RibbonLargeButton(
                  label: 'Notes\nPage',
                  icon: Icons.note_outlined,
                  isToggled: isView(EditorViewMode.notesPage),
                  onPressed: () =>
                      editorNotifier.setViewMode(EditorViewMode.notesPage),
                ),
                RibbonLargeButton(
                  label: 'Reading\nView',
                  icon: Icons.chrome_reader_mode_outlined,
                  isToggled: isView(EditorViewMode.reading),
                  onPressed: () =>
                      editorNotifier.setViewMode(EditorViewMode.reading),
                ),
              ],
            ),
          ),

          // 2. Master Views Group
          RibbonGroupBox(
            title: 'Master Views',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RibbonLargeButton(
                  label: 'Slide\nMaster',
                  icon: Icons.auto_awesome_motion_outlined,
                  isToggled: isView(EditorViewMode.slideMaster),
                  onPressed: () =>
                      editorNotifier.setViewMode(EditorViewMode.slideMaster),
                ),
                RibbonLargeButton(
                  label: 'Handout\nMaster',
                  icon: Icons.print_outlined,
                  isToggled: isView(EditorViewMode.handoutMaster),
                  onPressed: () =>
                      editorNotifier.setViewMode(EditorViewMode.handoutMaster),
                ),
                RibbonLargeButton(
                  label: 'Notes\nMaster',
                  icon: Icons.edit_note_outlined,
                  isToggled: isView(EditorViewMode.notesMaster),
                  onPressed: () =>
                      editorNotifier.setViewMode(EditorViewMode.notesMaster),
                ),
              ],
            ),
          ),

          // 3. Show Group
          RibbonGroupBox(
            title: 'Show',
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RibbonSmallButton(
                  label: 'Ruler',
                  icon: Icons.straighten,
                  isToggled: editorState.showRuler,
                  onPressed: () => editorNotifier.toggleRuler(),
                ),
                RibbonSmallButton(
                  label: 'Gridlines',
                  icon: Icons.grid_on,
                  isToggled: settings.hasSelectedGridlines && settings.showGrid,
                  onPressed: () {
                    final next = !settings.showGrid;
                    settingsNotifier.setShowGrid(next);
                    _message(
                      context,
                      next ? 'Gridlines shown.' : 'Gridlines hidden.',
                    );
                  },
                ),
                RibbonSmallButton(
                  label: 'Guides',
                  icon: Icons.border_style,
                  isToggled: editorState.showGuides,
                  onPressed: () => editorNotifier.toggleGuides(),
                ),
              ],
            ),
          ),

          // 4. Zoom Group
          RibbonGroupBox(
            title: 'Zoom',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RibbonLargeButton(
                  label: 'Zoom',
                  icon: Icons.zoom_in,
                  onPressed: () => _showZoomDialog(context, ref),
                ),
                RibbonLargeButton(
                  label: 'Fit to\nWindow',
                  icon: Icons.fit_screen_outlined,
                  isToggled: editorState.isFitToWindow,
                  onPressed: () {
                    editorNotifier.setFitToWindow();
                    _message(context, 'Slide fitted to the window.');
                  },
                ),
                RibbonLargeButton(
                  label: '100%',
                  icon: Icons.crop_free,
                  isToggled: (editorState.zoomPercent - 100).abs() < 0.01,
                  onPressed: () {
                    editorNotifier.setZoom(100);
                    _message(context, 'Zoom set to 100%.');
                  },
                ),
              ],
            ),
          ),

          // 5. Color/Grayscale Group
          RibbonGroupBox(
            title: 'Color/Grayscale',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RibbonLargeButton(
                  label: 'Color',
                  icon: Icons.color_lens_outlined,
                  isToggled:
                      editorState.hasSelectedDisplayMode &&
                      editorState.displayMode == SlideDisplayMode.color,
                  onPressed: () {
                    editorNotifier.setDisplayMode(SlideDisplayMode.color);
                    _message(context, 'Slides shown in color.');
                  },
                ),
                RibbonLargeButton(
                  label: 'Grayscale',
                  icon: Icons.filter_b_and_w_outlined,
                  isToggled:
                      editorState.hasSelectedDisplayMode &&
                      editorState.displayMode == SlideDisplayMode.grayscale,
                  onPressed: () {
                    editorNotifier.setDisplayMode(SlideDisplayMode.grayscale);
                    _message(context, 'Slides shown in grayscale.');
                  },
                ),
                RibbonLargeButton(
                  label: 'Pure Black\nand White',
                  icon: Icons.contrast,
                  width: 68,
                  isToggled:
                      editorState.hasSelectedDisplayMode &&
                      editorState.displayMode ==
                          SlideDisplayMode.pureBlackAndWhite,
                  onPressed: () {
                    editorNotifier.setDisplayMode(
                      SlideDisplayMode.pureBlackAndWhite,
                    );
                    _message(context, 'Slides shown in pure black and white.');
                  },
                ),
              ],
            ),
          ),

          // 6. Window Group (desktop windows only; phones have one window)
          if (!useMobileLayout(context))
            RibbonGroupBox(
              title: 'Window',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RibbonSmallButton(
                        label: 'New Window',
                        icon: Icons.open_in_new,
                        onPressed: () => _newWindow(context),
                      ),
                      RibbonSmallButton(
                        label: 'Arrange All',
                        icon: Icons.window_outlined,
                        onPressed: () => _arrangeAll(context),
                      ),
                      RibbonSmallButton(
                        label: 'Switch Windows',
                        icon: Icons.switch_access_shortcut_outlined,
                        onPressed: () => _switchWindows(context, ref),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // 7. Macros Group
          RibbonGroupBox(
            title: 'Macros',
            child: RibbonLargeButton(
              label: 'Macros',
              icon: Icons.terminal,
              onPressed: () => _showMacros(context, ref),
            ),
          ),
        ],
      ),
    );
  }

  // â”€â”€ Zoom â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  void _showZoomDialog(BuildContext context, WidgetRef ref) {
    final editorState = ref.read(editorControllerProvider);
    final editorNotifier = ref.read(editorControllerProvider.notifier);
    double zoom = editorState.zoomPercent;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            'Zoom',
            style: TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Text(
                  '${zoom.round()}%',
                  style: const TextStyle(
                    fontFamily: 'Segoe UI',
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                Slider(
                  min: 20,
                  max: 200,
                  divisions: 36,
                  value: zoom.clamp(20, 200),
                  label: '${zoom.round()}%',
                  activeColor: AppColors.accent,
                  onChanged: (value) => setDialogState(() => zoom = value),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final value in [33.0, 50.0, 70.0, 100.0, 150.0, 200.0])
                      ChoiceChip(
                        label: Text(
                          value == 70 ? 'Fit (70%)' : '${value.toInt()}%',
                          style: const TextStyle(fontSize: 11),
                        ),
                        selected: (zoom - value).abs() < 0.01,
                        onSelected: (_) => setDialogState(() => zoom = value),
                      ),
                  ],
                ),
              ],
            ),
          ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                editorNotifier.setZoom(zoom);
                Navigator.pop(ctx);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  // â”€â”€ Window â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Future<void> _newWindow(BuildContext context) async {
    final pid = await WindowService.openNewWindow();
    if (!context.mounted) return;
    _message(
      context,
      pid == null
          ? 'A new window could not be opened.'
          : 'Opened a new presentation window (process $pid).',
    );
  }

  Future<void> _arrangeAll(BuildContext context) async {
    final result = await WindowService.arrangeAll();
    if (!context.mounted) return;
    _message(context, result);
  }

  Future<void> _switchWindows(BuildContext context, WidgetRef ref) async {
    final currentTitle = ref.read(presentationControllerProvider).title;
    final pids = await WindowService.getOpenWindowPids();
    if (!context.mounted) return;
    final selection = await showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(920, 168, 0, 0),
      items: [
        PopupMenuItem<String>(
          value: 'current',
          child: Row(
            children: [
              const Icon(Icons.check, size: 16, color: AppColors.accent),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$currentTitle (this window)',
                  style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        for (final pid in pids)
          PopupMenuItem<String>(
            value: '$pid',
            child: Text(
              'ISPC POWER POINT (process $pid)',
              style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 12),
            ),
          ),
        if (pids.isEmpty)
          const PopupMenuItem<String>(
            enabled: false,
            child: Text(
              'No other windows \u2014 use New Window first.',
              style: TextStyle(fontFamily: 'Segoe UI', fontSize: 11),
            ),
          ),
      ],
    );
    if (selection == null || !context.mounted) return;
    if (selection == 'current') {
      _message(context, 'This window is already active.');
      return;
    }
    final targetPid = int.tryParse(selection);
    if (targetPid == null) return;
    final activated = await WindowService.activateWindow(targetPid);
    if (!context.mounted) return;
    _message(
      context,
      activated
          ? 'Switched to window $targetPid.'
          : 'Window $targetPid is no longer available.',
    );
  }

  // â”€â”€ Macros â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  void _showMacros(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Macros',
          style: TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'VBA macros are not supported in this app. '
                    'These quick actions run real deck operations.',
                    style: TextStyle(
                      fontFamily: 'Segoe UI',
                      fontSize: 11,
                      color: Color(0xFF605E5C),
                    ),
                  ),
                ),
                _macroTile(
                  ctx,
                  context,
                  ref,
                  icon: Icons.visibility_off_outlined,
                  title: 'Remove Hidden Slides',
                  subtitle: 'Deletes every slide marked as hidden.',
                  run: _removeHiddenSlides,
                ),
                _macroTile(
                  ctx,
                  context,
                  ref,
                  icon: Icons.text_fields,
                  title: 'Set Minimum Text to 18pt',
                  subtitle: 'Raises all smaller slide text to 18pt.',
                  run: _raiseSmallText,
                ),
                _macroTile(
                  ctx,
                  context,
                  ref,
                  icon: Icons.delete_sweep_outlined,
                  title: 'Remove Empty Text Boxes',
                  subtitle: 'Deletes blank, non-placeholder text boxes.',
                  run: _removeEmptyTextBoxes,
                ),
                _macroTile(
                  ctx,
                  context,
                  ref,
                  icon: Icons.visibility_outlined,
                  title: 'Show All Hidden Slides',
                  subtitle: 'Makes every hidden slide visible again.',
                  run: _showHiddenSlides,
                ),
              ],
            ),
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

  Widget _macroTile(
    BuildContext dialogContext,
    BuildContext pageContext,
    WidgetRef ref, {
    required IconData icon,
    required String title,
    required String subtitle,
    required ({String message, bool ok}) Function(WidgetRef ref) run,
  }) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, size: 20, color: AppColors.textSecondary),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Segoe UI',
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontFamily: 'Segoe UI', fontSize: 10.5),
      ),
      trailing: const Icon(Icons.play_arrow, size: 18),
      onTap: () {
        final result = run(ref);
        Navigator.pop(dialogContext);
        _message(pageContext, result.message);
      },
    );
  }

  ({String message, bool ok}) _removeHiddenSlides(WidgetRef ref) {
    final presentation = ref.read(presentationControllerProvider);
    final notifier = ref.read(presentationControllerProvider.notifier);
    int removed = 0;
    for (int i = presentation.slides.length - 1; i >= 0; i--) {
      if (presentation.slides[i].isHidden &&
          presentation.slides.length - removed > 1) {
        notifier.deleteSlide(i);
        removed++;
      }
    }
    return (
      message: removed == 0
          ? 'No hidden slides were found.'
          : 'Removed $removed hidden slide${removed == 1 ? '' : 's'}.',
      ok: true,
    );
  }

  ({String message, bool ok}) _raiseSmallText(WidgetRef ref) {
    final presentation = ref.read(presentationControllerProvider);
    final notifier = ref.read(presentationControllerProvider.notifier);
    int changed = 0;
    for (
      int slideIndex = 0;
      slideIndex < presentation.slides.length;
      slideIndex++
    ) {
      for (final element in presentation.slides[slideIndex].elements) {
        if (element.type != SlideElementType.text) continue;
        if (element.fontSize >= 18) continue;
        notifier.updateElementFormatting(slideIndex, element.id, fontSize: 18);
        changed++;
      }
    }
    return (
      message: changed == 0
          ? 'All slide text is already 18pt or larger.'
          : 'Raised $changed text item${changed == 1 ? '' : 's'} to 18pt.',
      ok: true,
    );
  }

  ({String message, bool ok}) _removeEmptyTextBoxes(WidgetRef ref) {
    final presentation = ref.read(presentationControllerProvider);
    final notifier = ref.read(presentationControllerProvider.notifier);
    int removed = 0;
    for (
      int slideIndex = 0;
      slideIndex < presentation.slides.length;
      slideIndex++
    ) {
      final elements = presentation.slides[slideIndex].elements;
      for (final element in elements) {
        if (element.type != SlideElementType.text) continue;
        if (element.isPlaceholder) continue;
        if (element.text.trim().isNotEmpty) continue;
        notifier.deleteElement(slideIndex, element.id);
        removed++;
      }
    }
    return (
      message: removed == 0
          ? 'No empty text boxes were found.'
          : 'Removed $removed empty text box${removed == 1 ? '' : 'es'}.',
      ok: true,
    );
  }

  ({String message, bool ok}) _showHiddenSlides(WidgetRef ref) {
    final presentation = ref.read(presentationControllerProvider);
    final notifier = ref.read(presentationControllerProvider.notifier);
    int shown = 0;
    for (int i = 0; i < presentation.slides.length; i++) {
      if (presentation.slides[i].isHidden) {
        notifier.toggleSlideHidden(i);
        shown++;
      }
    }
    return (
      message: shown == 0
          ? 'No hidden slides were found.'
          : 'Unhid $shown slide${shown == 1 ? '' : 's'}.',
      ok: true,
    );
  }
}
